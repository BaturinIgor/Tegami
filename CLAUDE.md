# Tegami

iOS app for foreigners in Japan: photograph an official letter (city office, tax, pension, health insurance, immigration…) and get, in your own language, what it is, what to do, by when and how much. Product docs are in `docs/`.

## Stack

- Swift and SwiftUI, iOS 18+, iPhone only. XcodeGen (`project.yml`); the `.xcodeproj` is generated and not committed.
- SwiftData on device. No accounts: Firebase anonymous Auth only identifies the install for the scan allowance.
- Backend: Firebase Cloud Functions `explainLetter` (photo → explanation) and `askLetter` (follow-up question about an explanation, Pro) in `backend/functions` (TypeScript, region asia-northeast1), both calling the Claude API. Letters go to Claude Haiku 5.5 first and to Claude Opus 5.5 when Haiku is unsure, sees a possible scam or fails (`backend/functions/src/route.ts`); questions use Opus. Measure model changes with `backend/functions/scripts/claude-eval.mjs`. App Check (App Attest) is enforced; the Anthropic key lives only in Google Secret Manager.
- Apple Intelligence (FoundationModels, iOS 27) as a free engine: `AppleExplainer` + `LetterFacts` (OCR dates/amounts/phones checked against the answer). Measure changes with `tools/apple-eval/run.sh`.
- StoreKit 2 for Tegami Pro. The server verifies the signed transaction itself (`backend/functions/src/appstore.ts`).
- Google Analytics for Firebase (`FirebaseAnalyticsCore`, no IDFA), same scheme as the other apps.

## Rules

- The explanation JSON shape lives in two places: `backend/functions/src/schema.ts` and `Tegami/Models/Explanation.swift`. Change both together and keep `TegamiTests.testDecodesServerResponse` in step.
- Never put letter content in analytics or logs: no text, names, sender, amounts, dates, phone numbers. Only enum values, counts and timings. The backend logs only page count, language, plan, duration, model (haiku/opus) and why it escalated (enum).
- Never store letter photos or explanations on the server.
- Accuracy over fluency: the prompt forbids inventing deadlines, amounts or phone numbers. Any prompt change needs a check against real letters (see docs/quality.md).
- Not legal or tax advice: keep the disclaimer on every result and the "confirm with the office" step for legal matters.
- Every UI string is localizable: SwiftUI literals or `String(localized:)`; text that comes from the server or Japanese text is `Text(verbatim:)`. No ternary of string literals inside `Text(…)`.
- Letters are never lost: soft delete (`deletedAt`, 30 days in Recently deleted), only additive SwiftData changes, every property optional or defaulted.
- Paywall only at the moment of need or from an explicit button; never at launch or in onboarding. "Not now" visible immediately.
- Ask for notification permission only when the person taps "Remind me".

## Build

```sh
xcodegen generate
xcodebuild test -project Tegami.xcodeproj -scheme Tegami -destination 'platform=iOS Simulator,name=iPhone 18 Pro' CODE_SIGNING_ALLOWED=NO
cd backend/functions && npm install && npm test
```
