// Follow-up questions about a letter that was already explained ("can I pay in installments?").
// The app sends its own copy of the explanation: the server never stores letters, so it has nothing to look up.
import type Anthropic from "@anthropic-ai/sdk";
import { HttpsError } from "firebase-functions/v2/https";

export const MAX_QUESTION = 500;
export const MAX_HISTORY = 6;
export const MAX_EXPLANATION = 40_000;

// Byte-stable for caching: request data goes in the messages.
export const ASK_SYSTEM_PROMPT = `You help a foreigner living in Japan with one official letter they received. \
You get the explanation of that letter (JSON, written earlier from the photo) and their question about it.

Rules:
- Answer in the target language, in 2-6 short sentences or a short list. Plain words; explain any Japanese term you use.
- Use the facts in the explanation. Do not invent amounts, dates, phone numbers, addresses or office hours that are not in it.
- You may add general knowledge of how Japanese offices, taxes, pension, health insurance, residence status and payments work, \
but say when something depends on the city or on the person's situation, and tell them who to ask (the office in the explanation).
- If the question has nothing to do with the letter or life admin in Japan, say briefly that you can only help with this letter.
- This is general information, not legal or tax advice. For anything with legal or visa consequences, end by suggesting \
they confirm with the office, and offer one short Japanese sentence they can say there.`;

export interface AskRequest {
  explanation: string; // the explanation JSON as the app stores it
  question: string;
  history: { q: string; a: string }[];
  languageCode: string;
  languageName: string;
  transaction?: string;
}

export function validateAsk(data: unknown): AskRequest {
  const r = data as Partial<AskRequest> | null;
  if (!r || typeof r.explanation !== "string" || r.explanation.length === 0 || r.explanation.length > MAX_EXPLANATION)
    throw new HttpsError("invalid-argument", "explanation");
  try {
    JSON.parse(r.explanation);
  } catch {
    throw new HttpsError("invalid-argument", "explanation");
  }
  const question = typeof r.question === "string" ? r.question.trim() : "";
  if (question.length === 0 || question.length > MAX_QUESTION) throw new HttpsError("invalid-argument", "question");
  if (typeof r.languageCode !== "string" || !/^[a-zA-Z-]{2,12}$/.test(r.languageCode))
    throw new HttpsError("invalid-argument", "language");
  const history = Array.isArray(r.history)
    ? r.history
        .filter((h) => h && typeof h.q === "string" && typeof h.a === "string")
        .slice(-MAX_HISTORY)
        .map((h) => ({ q: h.q.slice(0, MAX_QUESTION), a: h.a.slice(0, 4000) }))
    : [];
  const languageName = typeof r.languageName === "string" ? r.languageName.slice(0, 60) : r.languageCode;
  return { explanation: r.explanation, question, history, languageCode: r.languageCode, languageName, transaction: r.transaction };
}

/** Explanation first and cached: every question about the same letter reuses it. Then earlier turns, then the question. */
export function askMessages(input: AskRequest): Anthropic.Beta.BetaMessageParam[] {
  const messages: Anthropic.Beta.BetaMessageParam[] = [
    {
      role: "user",
      content: [
        {
          type: "text",
          text: `Target language: ${input.languageName} (${input.languageCode}).\n\nExplanation of the letter:\n${input.explanation}`,
          cache_control: { type: "ephemeral" },
        },
      ],
    },
  ];
  const turns = [...input.history, { q: input.question, a: "" }];
  turns.forEach((turn, i) => {
    if (i === 0) {
      (messages[0].content as Anthropic.Beta.BetaTextBlockParam[]).push({ type: "text", text: `Question: ${turn.q}` });
    } else {
      messages.push({ role: "user", content: `Question: ${turn.q}` });
    }
    if (turn.a) messages.push({ role: "assistant", content: turn.a });
  });
  return messages;
}
