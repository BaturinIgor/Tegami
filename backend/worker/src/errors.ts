// Errors the app understands. The status code says what kind; `reason` says which (e.g. "free_used_up").
export type ErrorCode =
  | "unauthenticated" | "invalid-argument" | "resource-exhausted" | "failed-precondition"
  | "unavailable" | "deadline-exceeded" | "not-found" | "payload-too-large";

export const STATUS: Record<ErrorCode, number> = {
  "unauthenticated": 401,
  "invalid-argument": 400,
  "not-found": 404,
  "payload-too-large": 413,
  "failed-precondition": 422,
  "resource-exhausted": 429,
  "unavailable": 503,
  "deadline-exceeded": 504,
};

export class ApiError extends Error {
  constructor(readonly code: ErrorCode, readonly reason: string) {
    super(reason);
  }
}
