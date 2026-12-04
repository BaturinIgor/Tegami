// Which model explains a letter. Haiku answers first (fast, ~40× cheaper); Opus gets a second look
// only when Haiku is unsure, sees a possible scam, or fails. Measured on real samples in docs/quality.md.

export const FIRST_MODEL = "claude-haiku-5-5";
export const SECOND_MODEL = "claude-opus-5-5";

export type Escalation = "none" | "confidence" | "suspicious" | "failed";

interface Checked {
  confidence?: string;
  urgency?: string;
}

/** Why the first answer needs Opus, or "none" to keep it. */
export function escalation(e: Checked): Escalation {
  if (e.urgency === "suspicious") return "suspicious"; // telling a scam from a real reminder is the costliest mistake
  if (e.confidence !== "high") return "confidence";
  return "none";
}

// 03-1234-5678, 0120-123-456, 090-1234-5678, 03(1234)5678, full-width digits included.
const PHONE = /(?<!\d)(0\d{1,4})[-(\s]\s*(\d{1,4})[-)\s]\s*(\d{3,4})(?!\d)/;

/** Keeps only the number, so the app can dial it: models sometimes append a note such as "(booking line)". */
export function cleanPhone(phone: string | null | undefined): string | null {
  if (!phone) return null;
  const m = phone.normalize("NFKC").replace(/[ー−‐—]/g, "-").match(PHONE);
  if (!m) return null;
  return `${m[1]}-${m[2]}-${m[3]}`;
}

/** Applies cleanPhone to an explanation in place and returns it. */
export function tidy<T extends { contact?: { phone?: string | null } }>(e: T): T {
  if (e.contact) e.contact.phone = cleanPhone(e.contact.phone);
  return e;
}
