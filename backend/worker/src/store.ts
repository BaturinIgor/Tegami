// Where the scan allowance (quota.ts) is kept: Cloudflare D1 (SQLite). Optimistic concurrency with a version column,
// so two scans sent at the same moment cannot both use the last free letter.
import { ApiError } from "./errors.js";
import type { Usage } from "./quota.js";

export interface UsageStore {
  get(uid: string): Promise<{ usage?: Usage; version: number }>;
  /** Writes if the stored version is still `version` (0 = no row yet). False if someone else wrote first. */
  put(uid: string, usage: Usage, version: number): Promise<boolean>;
}

/** Reads the usage, lets `change` decide, writes `next` if any; retries when a parallel request wrote in between. */
export async function updateUsage<T>(store: UsageStore, uid: string, change: (current: Usage | undefined) => { next?: Usage; result: T }): Promise<T> {
  for (let attempt = 0; attempt < 5; attempt++) {
    const { usage, version } = await store.get(uid);
    const { next, result } = change(usage);
    if (!next || (await store.put(uid, next, version))) return result;
  }
  throw new ApiError("unavailable", "busy");
}

interface Row { free_used: number; month: string; pro_count: number; questions: number; version: number }

export class D1UsageStore implements UsageStore {
  constructor(private readonly db: D1Database) {}

  async get(uid: string) {
    const row = await this.db
      .prepare("SELECT free_used, month, pro_count, questions, version FROM usage WHERE uid = ?")
      .bind(uid)
      .first<Row>();
    if (!row) return { version: 0 };
    return { usage: { free_used: row.free_used, month: row.month, pro_count: row.pro_count, questions: row.questions }, version: row.version };
  }

  async put(uid: string, u: Usage, version: number) {
    const result = version === 0
      ? await this.db
          .prepare("INSERT INTO usage (uid, free_used, month, pro_count, questions, version) VALUES (?, ?, ?, ?, ?, 1) ON CONFLICT(uid) DO NOTHING")
          .bind(uid, u.free_used, u.month, u.pro_count, u.questions ?? 0)
          .run()
      : await this.db
          .prepare("UPDATE usage SET free_used = ?, month = ?, pro_count = ?, questions = ?, version = version + 1 WHERE uid = ? AND version = ?")
          .bind(u.free_used, u.month, u.pro_count, u.questions ?? 0, uid, version)
          .run();
    return result.meta.changes === 1;
  }
}

/** For tests. */
export class MemoryUsageStore implements UsageStore {
  rows = new Map<string, { usage: Usage; version: number }>();
  async get(uid: string) {
    const row = this.rows.get(uid);
    return row ? { usage: { ...row.usage }, version: row.version } : { version: 0 };
  }
  async put(uid: string, usage: Usage, version: number) {
    if ((this.rows.get(uid)?.version ?? 0) !== version) return false;
    this.rows.set(uid, { usage: { ...usage }, version: version + 1 });
    return true;
  }
}
