# Tegami: Japan Mail Explained

Got a letter in Japanese? Take a photo. Tegami tells you what it is, what to do and by when — in your language.

Almost 4 million foreign residents live in Japan, and most official mail (resident tax, National Pension, health insurance, My Number, immigration, school) comes only in Japanese. Tegami turns one photo into:

- **What is this** — plain summary and whether it is a payment, a required action, a reply, something to keep, just information, or a possible scam
- **By when and how much** — deadline with countdown, reminders, calendar; every amount and installment
- **What to do** — numbered steps: where to go, what to bring, how to pay
- **Show at the counter** — a polite Japanese sentence to show office staff
- Key Japanese words with readings, the full translation, and what happens if you ignore it

Explanations in 23 languages (Vietnamese, Chinese, Korean, Filipino, Portuguese, Nepali, Indonesian, Burmese, Thai, Sinhala…). The app UI ships in English first; see docs/roadmap.md.

## Layout

- `Tegami/` — iOS app (SwiftUI, SwiftData, StoreKit 2, Firebase)
- `backend/` — Firebase project files and the `explainLetter` Cloud Function (TypeScript, Claude API)
- `docs/` — setup checklist, App Store listing, privacy policy, growth plan, roadmap
- `tools/` — icon renderer, Firebase config injector

## Build

Requires Xcode 26+ and XcodeGen (`brew install xcodegen`).

```sh
xcodegen generate
open Tegami.xcodeproj
```

Scanning needs `Tegami/Resources/GoogleService-Info.plist` (not committed): put it in `tools/analytics/` and run
`tools/analytics/add_firebase_config.sh com.tegami.tegami`. In the simulator App Check uses a debug token, printed to the
Xcode console on first launch; add it in Firebase -> App Check -> Apps -> Manage debug tokens.

Launch with `-Screenshots home` for in-memory sample data (no network, no analytics).

## Setup

What has to be done by hand in Apple, Firebase, Anthropic and GitHub: [docs/setup.md](docs/setup.md).
