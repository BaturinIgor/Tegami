import { test } from "node:test";
import assert from "node:assert/strict";
import { cleanPhone, escalation, tidy } from "./route.js";

test("Haiku's confident answer is kept", () => {
  assert.equal(escalation({ confidence: "high", urgency: "pay" }), "none");
});

test("unsure answers and possible scams go to Opus", () => {
  assert.equal(escalation({ confidence: "medium", urgency: "pay" }), "confidence");
  assert.equal(escalation({ confidence: "low", urgency: "info" }), "confidence");
  assert.equal(escalation({ urgency: "act" }), "confidence");
  assert.equal(escalation({ confidence: "high", urgency: "suspicious" }), "suspicious");
});

test("phone keeps only the number", () => {
  assert.equal(cleanPhone("0853-21-6082 (booking line for main office)"), "0853-21-6082");
  assert.equal(cleanPhone("Tel: ０３－０００１－１２３４"), "03-0001-1234");
  assert.equal(cleanPhone("03(1234)5678"), "03-1234-5678");
  assert.equal(cleanPhone("call the ward office"), null);
  assert.equal(cleanPhone(null), null);
});

test("tidy cleans the explanation's phone", () => {
  const e = tidy({ contact: { phone: "045-847-6262 weekdays" } });
  assert.equal(e.contact.phone, "045-847-6262");
});
