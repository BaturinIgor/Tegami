import { test } from "node:test";
import assert from "node:assert/strict";
import { askMessages, validateAsk } from "./ask.js";

const base = { explanation: JSON.stringify({ summary: "x" }), question: "Can I pay later?", languageCode: "vi", languageName: "Vietnamese" };

test("rejects bad input", () => {
  assert.throws(() => validateAsk({ ...base, explanation: "not json" }));
  assert.throws(() => validateAsk({ ...base, question: " " }));
  assert.throws(() => validateAsk({ ...base, question: "x".repeat(501) }));
  assert.throws(() => validateAsk({ ...base, languageCode: "../../" }));
});

test("explanation first and cached, turns alternate, question last", () => {
  const input = validateAsk({ ...base, history: [{ q: "Where?", a: "At a konbini." }] });
  const m = askMessages(input);
  assert.deepEqual(m.map((x) => x.role), ["user", "assistant", "user"]);
  const first = m[0].content as { type: string; text: string; cache_control?: unknown }[];
  assert.ok(first[0].cache_control && first[0].text.includes("Explanation of the letter"));
  assert.equal(first[1].text, "Question: Where?");
  assert.equal(m[2].content, "Question: Can I pay later?");
});

test("history is limited", () => {
  const history = Array.from({ length: 20 }, (_, i) => ({ q: `q${i}`, a: `a${i}` }));
  assert.equal(validateAsk({ ...base, history }).history.length, 6);
});
