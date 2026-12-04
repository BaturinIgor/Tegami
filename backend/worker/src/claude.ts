// Calls to Claude. Letters: Haiku first, Opus when Haiku is unsure, sees a possible scam or fails (route.ts).
// Follow-up questions: Opus.
import Anthropic from "@anthropic-ai/sdk";
import { ApiError } from "./errors.js";
import { ASK_SYSTEM_PROMPT, askMessages, type AskRequest } from "./ask.js";
import { SYSTEM_PROMPT, userText } from "./prompt.js";
import { escalation, FIRST_MODEL, SECOND_MODEL, tidy, type Escalation } from "./route.js";
import { explanationSchema } from "./schema.js";

export const ASK_MODEL = "claude-opus-5-5";
export const MAX_PAGES = 4;
export const MAX_PAGE_BASE64 = 3_000_000; // ~2.2 MB JPEG; the app sends ~1800 px pages at ~300-500 KB

export interface ExplainRequest {
  pages: string[]; // base64 JPEG
  languageCode: string; // BCP-47, e.g. "vi", "pt-BR", "ne"
  languageName: string; // "Vietnamese (Tiếng Việt)"
  transaction?: string; // StoreKit 2 JWS of the current Pro entitlement
}

export function validateExplain(data: unknown): ExplainRequest {
  const r = data as Partial<ExplainRequest> | null;
  if (!r || !Array.isArray(r.pages) || r.pages.length === 0 || r.pages.length > MAX_PAGES)
    throw new ApiError("invalid-argument", "pages");
  for (const p of r.pages)
    if (typeof p !== "string" || p.length > MAX_PAGE_BASE64) throw new ApiError("invalid-argument", "page_size");
  if (typeof r.languageCode !== "string" || !/^[a-zA-Z-]{2,12}$/.test(r.languageCode))
    throw new ApiError("invalid-argument", "language");
  const languageName = typeof r.languageName === "string" ? r.languageName.slice(0, 60) : r.languageCode;
  const transaction = typeof r.transaction === "string" ? r.transaction : undefined;
  return { pages: r.pages, languageCode: r.languageCode, languageName, transaction };
}

export function todayInTokyo(now = Date.now()): string {
  return new Date(now + 9 * 3600 * 1000).toISOString().slice(0, 10);
}

/** Haiku first; Opus when Haiku is unsure, sees a possible scam or fails. Opus failing after a usable Haiku answer keeps Haiku's. */
export async function explain(apiKey: string, input: ExplainRequest): Promise<{ explanation: unknown; model: "haiku" | "opus"; escalated: Escalation }> {
  // The app waits 180 s; both calls together must answer before that.
  const deadline = Date.now() + 170_000;
  let first: Record<string, unknown> | undefined;
  let reason: Escalation;
  try {
    first = (await callClaude(apiKey, input, FIRST_MODEL, Math.min(60_000, deadline - Date.now()))) as Record<string, unknown>;
    reason = escalation(first as { confidence?: string; urgency?: string });
    if (reason === "none") return { explanation: tidy(first), model: "haiku", escalated: reason };
  } catch {
    reason = "failed"; // includes a refusal: Opus has a server-side fallback for those
  }
  try {
    const second = (await callClaude(apiKey, input, SECOND_MODEL, deadline - Date.now())) as Record<string, unknown>;
    return { explanation: tidy(second), model: "opus", escalated: reason };
  } catch (err) {
    if (first) return { explanation: tidy(first), model: "haiku", escalated: reason };
    throw err;
  }
}

async function callClaude(apiKey: string, input: ExplainRequest, model: string, timeoutMs: number): Promise<unknown> {
  if (timeoutMs < 20_000) throw new ApiError("deadline-exceeded", "no_time");
  const client = new Anthropic({ apiKey, maxRetries: 1, timeout: timeoutMs });
  const response = await client.beta.messages.create({
    model,
    max_tokens: 16000,
    // Server-side refusal fallback exists for Opus, not for Haiku.
    ...(model === SECOND_MODEL ? { betas: ["server-side-fallback-2026-07-01"], fallbacks: "default" as const } : {}),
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
  if (response.stop_reason === "refusal") throw new ApiError("failed-precondition", "refused");
  if (response.stop_reason === "max_tokens") throw new ApiError("unavailable", "too_long");
  const text = response.content.flatMap((b) => (b.type === "text" ? [b.text] : [])).join("");
  try {
    return JSON.parse(text);
  } catch {
    throw new ApiError("unavailable", "bad_json");
  }
}

export async function answer(apiKey: string, input: AskRequest): Promise<string> {
  const client = new Anthropic({ apiKey, maxRetries: 2, timeout: 60_000 });
  const response = await client.beta.messages.create({
    model: ASK_MODEL,
    max_tokens: 16000,
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    output_config: { effort: "low" }, // a short chat answer about facts already in the explanation
    system: [{ type: "text", text: ASK_SYSTEM_PROMPT, cache_control: { type: "ephemeral" } }],
    messages: askMessages(input),
  });
  if (response.stop_reason === "refusal") throw new ApiError("failed-precondition", "refused");
  const text = response.content.flatMap((b) => (b.type === "text" ? [b.text] : [])).join("").trim();
  if (!text) throw new ApiError("unavailable", "empty");
  return text;
}
