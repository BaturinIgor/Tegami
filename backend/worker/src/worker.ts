// Tegami server on Cloudflare Workers (free plan): POST /v1/explain (photo -> explanation) and POST /v1/ask
// (follow-up question, Pro). Letters and explanations pass through and are never stored or logged.
import { verifyAppCheck, verifyIdToken, type FirebaseProject } from "./auth.js";
import { isActivePro } from "./appstore.js";
import { validateAsk } from "./ask.js";
import { answer, explain, validateExplain } from "./claude.js";
import { ApiError, STATUS } from "./errors.js";
import { decide, decideQuestion, refund, type Usage } from "./quota.js";
import { D1UsageStore, updateUsage, type UsageStore } from "./store.js";

export interface Env {
  ANTHROPIC_API_KEY: string; // secret: npx wrangler secret put ANTHROPIC_API_KEY
  DB: D1Database;
  FIREBASE_PROJECT_ID: string;
  FIREBASE_PROJECT_NUMBER: string;
  FIREBASE_APP_IDS?: string; // comma-separated
}

const MAX_BODY = 14_000_000; // 4 pages of up to 3 MB base64, plus JSON

export interface Deps {
  store: UsageStore;
  project: FirebaseProject;
  apiKey: string;
  // Swappable in tests.
  checkApp?: (token: string, project: FirebaseProject) => Promise<void>;
  checkUser?: (token: string, project: FirebaseProject) => Promise<string>;
  isPro?: (jws: string | undefined) => Promise<boolean>;
  explain?: typeof explain;
  answer?: typeof answer;
  now?: () => Date;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json; charset=utf-8" } });
}

function log(event: string, fields: Record<string, unknown>) {
  // Sizes, timings and enum values only: never the letter, the explanation, the question or the answer.
  console.log(JSON.stringify({ event, ...fields }));
}

/** The caller's uid, after checking the request comes from the real app. */
async function caller(request: Request, deps: Deps): Promise<string> {
  const appCheck = request.headers.get("x-firebase-appcheck");
  const bearer = request.headers.get("authorization")?.match(/^Bearer (.+)$/)?.[1];
  if (!appCheck || !bearer) throw new ApiError("unauthenticated", "missing_token");
  try {
    await (deps.checkApp ?? verifyAppCheck)(appCheck, deps.project);
  } catch {
    throw new ApiError("unauthenticated", "app_check");
  }
  try {
    return await (deps.checkUser ?? verifyIdToken)(bearer, deps.project);
  } catch {
    throw new ApiError("unauthenticated", "sign_in");
  }
}

async function body(request: Request): Promise<unknown> {
  const length = Number(request.headers.get("content-length") ?? "0");
  if (length > MAX_BODY) throw new ApiError("payload-too-large", "body");
  const text = await request.text();
  if (text.length > MAX_BODY) throw new ApiError("payload-too-large", "body");
  try {
    return JSON.parse(text);
  } catch {
    throw new ApiError("invalid-argument", "json");
  }
}

async function handleExplain(request: Request, deps: Deps): Promise<Response> {
  const uid = await caller(request, deps);
  const input = validateExplain(await body(request));
  const pro = await (deps.isPro ?? isActivePro)(input.transaction).catch(() => false);
  const now = deps.now?.() ?? new Date();

  // Count the letter before the model call, so parallel calls cannot overspend.
  const decision = await updateUsage(deps.store, uid, (current) => {
    const d = decide(current, pro, now);
    return { next: d.allowed ? d.next : undefined, result: d };
  });
  if (!decision.allowed) throw new ApiError("resource-exhausted", decision.reason);

  const started = Date.now();
  try {
    const { explanation, model, escalated } = await (deps.explain ?? explain)(deps.apiKey, input);
    log("explained", { pages: input.pages.length, lang: input.languageCode, plan: decision.plan, ms: Date.now() - started, model, escalated });
    return json({ explanation, plan: decision.plan, remainingFree: decision.remainingFree, model });
  } catch (err) {
    // The letter was counted but not explained: give it back.
    await updateUsage(deps.store, uid, (current) => ({ next: current ? refund(current, decision.plan) : undefined, result: null }));
    if (err instanceof ApiError) throw err;
    log("explain_failed", { name: (err as Error)?.name, status: (err as { status?: number })?.status });
    throw new ApiError("unavailable", "model");
  }
}

async function handleAsk(request: Request, deps: Deps): Promise<Response> {
  const uid = await caller(request, deps);
  const input = validateAsk(await body(request));
  const pro = await (deps.isPro ?? isActivePro)(input.transaction).catch(() => false);
  const now = deps.now?.() ?? new Date();

  const decision = await updateUsage(deps.store, uid, (current) => {
    const d = decideQuestion(current, pro, now);
    return { next: d.allowed ? d.next : undefined, result: d };
  });
  if (!decision.allowed) throw new ApiError("resource-exhausted", decision.reason);

  const started = Date.now();
  try {
    const text = await (deps.answer ?? answer)(deps.apiKey, input);
    log("answered", { lang: input.languageCode, turns: input.history.length + 1, ms: Date.now() - started });
    return json({ answer: text });
  } catch (err) {
    await updateUsage(deps.store, uid, (current: Usage | undefined) => ({
      next: current ? { ...current, questions: Math.max(0, (current.questions ?? 1) - 1) } : undefined,
      result: null,
    }));
    if (err instanceof ApiError) throw err;
    log("ask_failed", { name: (err as Error)?.name, status: (err as { status?: number })?.status });
    throw new ApiError("unavailable", "model");
  }
}

export async function handle(request: Request, deps: Deps): Promise<Response> {
  const path = new URL(request.url).pathname;
  try {
    if (request.method === "GET" && path === "/") return json({ ok: true });
    if (request.method !== "POST") throw new ApiError("not-found", "route");
    if (path === "/v1/explain") return await handleExplain(request, deps);
    if (path === "/v1/ask") return await handleAsk(request, deps);
    throw new ApiError("not-found", "route");
  } catch (err) {
    if (err instanceof ApiError) return json({ error: err.code, reason: err.reason }, STATUS[err.code]);
    log("unhandled", { name: (err as Error)?.name });
    return json({ error: "unavailable", reason: "server" }, 503);
  }
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (!env.ANTHROPIC_API_KEY || !env.FIREBASE_PROJECT_ID || !env.FIREBASE_PROJECT_NUMBER) {
      return json({ error: "unavailable", reason: "not_configured" }, 503);
    }
    return handle(request, {
      store: new D1UsageStore(env.DB),
      apiKey: env.ANTHROPIC_API_KEY,
      project: {
        projectId: env.FIREBASE_PROJECT_ID,
        projectNumber: env.FIREBASE_PROJECT_NUMBER,
        appIds: (env.FIREBASE_APP_IDS ?? "").split(",").map((s) => s.trim()).filter(Boolean),
      },
    });
  },
};
