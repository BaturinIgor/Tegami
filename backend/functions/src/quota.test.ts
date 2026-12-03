import { test } from "node:test";
import assert from "node:assert/strict";
import { decide, monthKey, refund, FREE_SCANS, PRO_SCANS_PER_MONTH } from "./quota.js";

const now = new Date("2026-12-04T03:00:00Z");

test("month key uses Tokyo time", () => {
  assert.equal(monthKey(new Date("2026-11-30T16:00:00Z")), "2026-12");
  assert.equal(monthKey(new Date("2026-11-30T14:00:00Z")), "2026-11");
});

test("free scans run out", () => {
  let usage;
  for (let i = 0; i < FREE_SCANS; i++) {
    const d = decide(usage, false, now);
    assert.ok(d.allowed);
    usage = d.allowed ? d.next : usage;
  }
  const last = decide(usage, false, now);
  assert.deepEqual(last, { allowed: false, reason: "free_used_up" });
});

test("pro count resets each month and does not touch free scans", () => {
  const d = decide({ free_used: 3, month: "2026-11", pro_count: PRO_SCANS_PER_MONTH }, true, now);
  assert.ok(d.allowed);
  if (d.allowed) assert.deepEqual(d.next, { free_used: 3, month: "2026-12", pro_count: 1 });
});

test("pro fair use limit", () => {
  const d = decide({ free_used: 0, month: "2026-12", pro_count: PRO_SCANS_PER_MONTH }, true, now);
  assert.deepEqual(d, { allowed: false, reason: "pro_fair_use" });
});

test("refund gives the scan back", () => {
  assert.equal(refund({ free_used: 2, month: "2026-12", pro_count: 0 }, "free").free_used, 1);
  assert.equal(refund({ free_used: 0, month: "2026-12", pro_count: 0 }, "pro").pro_count, 0);
});
