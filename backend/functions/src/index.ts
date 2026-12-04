import Anthropic from "@anthropic-ai/sdk";
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { defineSecret, defineString } from "firebase-functions/params";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { logger } from "firebase-functions/v2";
import { isActivePro } from "./appstore.js";
import { SYSTEM_PROMPT, userText } from "./prompt.js";
import { decide, decideQuestion, refund, type Usage } from "./quota.js";
import { ASK_SYSTEM_PROMPT, askMessages, validateAsk } from "./ask.js";
import { explanationSchema } from "./schema.js";

initializeApp();
const db = getFirestore();

const anthropicKey = defineSecret("ANTHROPIC_API_KEY");
// Numeric Apple ID of the app (App Store Connect -> App Information). Needed to verify production purchases.
const appAppleId = defineString("APP_APPLE_ID", { default: "" });

const MODEL = "claude-opus-5-5";
const MAX_PAGES = 4;
const MAX_PAGE_BASE64 = 3_000_000; // ~2.2 MB JPEG; the app sends ~1600 px pages at ~300 KB

interface Request {
  pages: string[]; // base64 JPEG
  languageCode: string; // BCP-47, e.g. "vi", "pt-BR", "ne"
  languageName: string; // "Vietnamese (Tiếng Việt)"
  transaction?: string; // StoreKit 2 JWS of the current Pro entitlement
}

function validate(data: unknown): Request {
  const r = data as Partial<Request> | null;
  if (!r || !Array.isArray(r.pages) || r.pages.length === 0 || r.pages.length > MAX_PAGES)
    throw new HttpsError("invalid-argument", "pages");
  for (const p of r.pages)
    if (typeof p !== "string" || p.length > MAX_PAGE_BASE64) throw new HttpsError("invalid-argument", "page_size");
  if (typeof r.languageCode !== "string" || !/^[a-zA-Z-]{2,12}$/.test(r.languageCode))
    throw new HttpsError("invalid-argument", "language");
  const languageName = typeof r.languageName === "string" ? r.languageName.slice(0, 60) : r.languageCode;
  return { pages: r.pages, languageCode: r.languageCode, languageName, transaction: r.transaction };
}

function todayInTokyo(): string {
  return new Date(Date.now() + 9 * 3600 * 1000).toISOString().slice(0, 10);
}

export const explainLetter = onCall(
  {
    region: "asia-northeast1",
    secrets: [anthropicKey],
    enforceAppCheck: true, // only the real app on a real device (App Attest) can call this
    consumeAppCheckToken: false,
    timeoutSeconds: 180,
    memory: "512MiB",
    maxInstances: 20,
  },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "sign_in");
    const input = validate(req.data);

    const appId = Number(appAppleId.value()) || undefined;
    const pro = await isActivePro(input.transaction, appId).catch(() => false);

    // Count the scan before the model call, in a transaction, so parallel calls cannot overspend.
    const ref = db.collection("usage").doc(uid);
    const decision = await db.runTransaction(async (t) => {
      const snap = await t.get(ref);
      const d = decide(snap.exists ? (snap.data() as Usage) : undefined, pro, new Date());
      if (d.allowed) t.set(ref, d.next);
      return d;
    });
    if (!decision.allowed) throw new HttpsError("resource-exhausted", decision.reason);

    const started = Date.now();
    try {
      const explanation = await callClaude(input);
      // Log sizes and timings only: never the letter or the explanation.
      logger.info("explained", { pages: input.pages.length, lang: input.languageCode, plan: decision.plan, ms: Date.now() - started });
      return { explanation, plan: decision.plan, remainingFree: decision.remainingFree };
    } catch (err) {
      await ref.set(refund(decision.next, decision.plan));
      if (err instanceof HttpsError) throw err;
      logger.error("explain_failed", { name: (err as Error)?.name, status: (err as { status?: number })?.status });
      throw new HttpsError("unavailable", "model");
    }
  },
);

async function callClaude(input: Request): Promise<unknown> {
  const client = new Anthropic({ apiKey: anthropicKey.value(), maxRetries: 2, timeout: 150_000 });
  const response = await client.beta.messages.create({
    model: MODEL,
    max_tokens: 16000,
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    output_config: {
      effort: "medium",
      format: { type: "json_schema", schema: explanationSchema as unknown as Record<string, unknown> },
    },
    system: [{ type: "text", text: SYSTEM_PROMPT, cache_control: { type: "ephemeral" } }],
    messages: [
      {
        role: "user",
        content: [
          ...input.pages.map((data) => ({
            type: "image" as const,
            source: { type: "base64" as const, media_type: "image/jpeg" as const, data },
          })),
          { type: "text" as const, text: userText(input.languageCode, input.languageName, todayInTokyo()) },
        ],
      },
    ],
  });

  if (response.stop_reason === "refusal") throw new HttpsError("failed-precondition", "refused");
  if (response.stop_reason === "max_tokens") throw new HttpsError("unavailable", "too_long");
  const text = response.content.flatMap((b) => (b.type === "text" ? [b.text] : [])).join("");
  try {
    return JSON.parse(text);
  } catch {
    throw new HttpsError("unavailable", "bad_json");
  }
}

export const askLetter = onCall(
  {
    region: "asia-northeast1",
    secrets: [anthropicKey],
    enforceAppCheck: true,
    consumeAppCheckToken: false,
    timeoutSeconds: 90,
    memory: "256MiB",
    maxInstances: 20,
  },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "sign_in");
    const input = validateAsk(req.data);
    const appId = Number(appAppleId.value()) || undefined;
    const pro = await isActivePro(input.transaction, appId).catch(() => false);

    const ref = db.collection("usage").doc(uid);
    const decision = await db.runTransaction(async (t) => {
      const snap = await t.get(ref);
      const d = decideQuestion(snap.exists ? (snap.data() as Usage) : undefined, pro, new Date());
      if (d.allowed) t.set(ref, d.next);
      return d;
    });
    if (!decision.allowed) throw new HttpsError("resource-exhausted", decision.reason);

    const started = Date.now();
    try {
      const client = new Anthropic({ apiKey: anthropicKey.value(), maxRetries: 2, timeout: 60_000 });
      const response = await client.beta.messages.create({
        model: MODEL,
        max_tokens: 16000,
        betas: ["server-side-fallback-2026-07-01"],
        fallbacks: "default",
        output_config: { effort: "low" }, // a short chat answer about facts already in the explanation
        system: [{ type: "text", text: ASK_SYSTEM_PROMPT, cache_control: { type: "ephemeral" } }],
        messages: askMessages(input),
      });
      if (response.stop_reason === "refusal") throw new HttpsError("failed-precondition", "refused");
      const answer = response.content.flatMap((b) => (b.type === "text" ? [b.text] : [])).join("").trim();
      if (!answer) throw new HttpsError("unavailable", "empty");
      // Sizes and timings only: never the question or the answer.
      logger.info("answered", { lang: input.languageCode, turns: input.history.length + 1, ms: Date.now() - started });
      return { answer };
    } catch (err) {
      const snap = await ref.get();
      const usage = snap.data() as Usage | undefined;
      if (usage) await ref.set({ ...usage, questions: Math.max(0, (usage.questions ?? 1) - 1) });
      if (err instanceof HttpsError) throw err;
      logger.error("ask_failed", { name: (err as Error)?.name, status: (err as { status?: number })?.status });
      throw new HttpsError("unavailable", "model");
    }
  },
);
