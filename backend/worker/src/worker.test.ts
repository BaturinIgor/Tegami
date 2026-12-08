import { test } from "node:test";
import assert from "node:assert/strict";
import { handle, type Deps } from "./worker.js";
import { MemoryUsageStore, updateUsage } from "./store.js";
import { ApiError } from "./errors.js";

const page = "/9j/" + "A".repeat(100);
const body = JSON.stringify({ pages: [page], languageCode: "vi", languageName: "Vietnamese" });

function deps(over: Partial<Deps> = {}): Deps {
  return {
    store: new MemoryUsageStore(),
    apiKey: "test",
    project: { projectId: "p", projectNumber: "1", appIds: [] },
    checkApp: async () => {},
    checkUser: async (t) => t,
    isPro: async () => false,
    explain: async () => ({ explanation: { summary: "ok" }, model: "haiku", escalated: "none" }),
    answer: async () => "answer",
    now: () => new Date(Date.UTC(2026, 11, 4)),
    ...over,
  };
}

function post(path: string, data: string, uid = "u1", appCheck = "ac") {
  return new Request(`https://w.example${path}`, {
    method: "POST", body: data,
    headers: { "content-type": "application/json", authorization: `Bearer ${uid}`, "x-firebase-appcheck": appCheck },
  });
}

test("three free letters, then free_used_up (429)", async () => {
  const d = deps();
  for (const left of [2, 1, 0]) {
    const r = await handle(post("/v1/explain", body), d);
    assert.equal(r.status, 200);
    assert.deepEqual(await r.json(), { explanation: { summary: "ok" }, plan: "free", remainingFree: left, model: "haiku" });
  }
  const r = await handle(post("/v1/explain", body), d);
  assert.equal(r.status, 429);
  assert.deepEqual(await r.json(), { error: "resource-exhausted", reason: "free_used_up" });
});

test("a failed explanation gives the letter back", async () => {
  const d = deps({ explain: async () => { throw new Error("boom"); } });
  assert.equal((await handle(post("/v1/explain", body), d)).status, 503);
  const row = await d.store.get("u1");
  assert.equal(row.usage?.free_used, 0);
});

test("requests without the app's tokens are refused before anything else", async () => {
  const d = deps({ checkApp: async () => { throw new Error("bad"); } });
  const r = await handle(post("/v1/explain", body), d);
  assert.equal(r.status, 401);
  assert.equal((await r.json() as { reason: string }).reason, "app_check");
  const noHeaders = new Request("https://w.example/v1/explain", { method: "POST", body });
  assert.equal((await handle(noHeaders, deps())).status, 401);
});

test("bad input and unknown routes", async () => {
  assert.equal((await handle(post("/v1/explain", "{"), deps())).status, 400);
  assert.equal((await handle(post("/v1/explain", JSON.stringify({ pages: [] })), deps())).status, 400);
  assert.equal((await handle(post("/v1/nope", body), deps())).status, 404);
  assert.equal((await handle(new Request("https://w.example/"), deps())).status, 200);
});

test("questions are Pro only; Pro gets an answer", async () => {
  const ask = JSON.stringify({ explanation: "{}", question: "Can I pay later?", history: [], languageCode: "en", languageName: "English" });
  const free = await handle(post("/v1/ask", ask), deps());
  assert.equal(free.status, 429);
  assert.equal((await free.json() as { reason: string }).reason, "pro_only");
  const pro = await handle(post("/v1/ask", ask), deps({ isPro: async () => true }));
  assert.deepEqual(await pro.json(), { answer: "answer" });
});

test("model refusal is 422 refused", async () => {
  const d = deps({ explain: async () => { throw new ApiError("failed-precondition", "refused"); } });
  const r = await handle(post("/v1/explain", body), d);
  assert.equal(r.status, 422);
});

test("parallel writers cannot both take the last free letter", async () => {
  const store = new MemoryUsageStore();
  store.rows.set("u", { usage: { free_used: 2, month: "2026-12", pro_count: 0 }, version: 1 });
  const take = () => updateUsage(store, "u", (cur) => {
    const used = cur?.free_used ?? 0;
    return used >= 3 ? { result: false } : { next: { ...cur!, free_used: used + 1 }, result: true };
  });
  const results = await Promise.all([take(), take(), take()]);
  assert.equal(results.filter(Boolean).length, 1);
  assert.equal((await store.get("u")).usage?.free_used, 3);
});
