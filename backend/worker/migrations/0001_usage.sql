-- Scan allowance per anonymous Firebase user. No letters, no explanations: counts only.
CREATE TABLE IF NOT EXISTS usage (
  uid TEXT PRIMARY KEY,
  free_used INTEGER NOT NULL DEFAULT 0,
  month TEXT NOT NULL,
  pro_count INTEGER NOT NULL DEFAULT 0,
  questions INTEGER NOT NULL DEFAULT 0,
  version INTEGER NOT NULL
);
