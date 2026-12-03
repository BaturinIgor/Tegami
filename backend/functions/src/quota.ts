// Scan allowance, kept server-side so a modified app cannot get free scans.
// Free: FREE_SCANS for the life of the anonymous account. Pro: fair use per calendar month (Tokyo time).

export const FREE_SCANS = 3;
export const PRO_SCANS_PER_MONTH = 100;

export interface Usage {
  free_used: number;
  month: string; // "2026-12", Asia/Tokyo
  pro_count: number;
}

export type Decision =
  | { allowed: true; plan: "free" | "pro"; next: Usage; remainingFree: number }
  | { allowed: false; reason: "free_used_up" | "pro_fair_use" };

export function monthKey(date: Date): string {
  // Tokyo is UTC+9 all year (no DST).
  const tokyo = new Date(date.getTime() + 9 * 3600 * 1000);
  return `${tokyo.getUTCFullYear()}-${String(tokyo.getUTCMonth() + 1).padStart(2, "0")}`;
}

export function decide(current: Usage | undefined, isPro: boolean, now: Date): Decision {
  const month = monthKey(now);
  const usage: Usage = current ?? { free_used: 0, month, pro_count: 0 };
  const proCount = usage.month === month ? usage.pro_count : 0;
  if (isPro) {
    if (proCount >= PRO_SCANS_PER_MONTH) return { allowed: false, reason: "pro_fair_use" };
    return {
      allowed: true,
      plan: "pro",
      next: { free_used: usage.free_used, month, pro_count: proCount + 1 },
      remainingFree: Math.max(0, FREE_SCANS - usage.free_used),
    };
  }
  if (usage.free_used >= FREE_SCANS) return { allowed: false, reason: "free_used_up" };
  return {
    allowed: true,
    plan: "free",
    next: { free_used: usage.free_used + 1, month, pro_count: proCount },
    remainingFree: FREE_SCANS - usage.free_used - 1,
  };
}

/** The scan failed after it was counted: give it back. */
export function refund(next: Usage, plan: "free" | "pro"): Usage {
  return plan === "free"
    ? { ...next, free_used: Math.max(0, next.free_used - 1) }
    : { ...next, pro_count: Math.max(0, next.pro_count - 1) };
}
