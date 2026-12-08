# Graph Report - Tegami  (2026-12-09)

## Corpus Check
- 106 files · ~239,054 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 15 file(s) not represented in the graph (top: .xcstrings 3, .cer 3, (none) 2)

## Summary
- 896 nodes · 1661 edges · 40 communities (33 shown, 7 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 72 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `72fee44b`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Explanation
- ProStore
- Analytics
- CalendarEditor
- ExplainLanguage
- ScanFlow
- TegamiApp.swift
- ExplainClient
- claude.ts
- package.json
- worker.ts
- worker.test.ts
- Что сделать руками (Apple, Firebase, Anthropic, GitHub)
- ask.ts
- auth.test.ts
- Tegami Privacy Policy
- render.swift
- App Store listing
- LetterFacts
- Growth, analytics and roadmap
- claude-eval.mjs
- compilerOptions
- AppleEngine
- Explanation quality
- add_firebase_config.sh
- Letter
- review-notes.md
- Foundation
- NextDeadline
- Category
- .pages
- listing.py
- SOURCES.md
- run.sh
- shots.sh
- quota.ts
- View
- .body
- ResultView.swift
- fetch_apple_certs.sh

## God Nodes (most connected - your core abstractions)
1. `Explanation` - 55 edges
2. `Letter` - 32 edges
3. `main()` - 31 edges
4. `Analytics` - 28 edges
5. `AppleEngine` - 25 edges
6. `ref()` - 20 edges
7. `PaywallView` - 19 edges
8. `ResultView` - 19 edges
9. `ProStore` - 19 edges
10. `Category` - 18 edges

## Surprising Connections (you probably didn't know these)
- `Stack` --references--> `AppleExplainer`  [INFERRED]
  CLAUDE.md → Tegami/Services/AppleExplainer.swift
- `Stack` --references--> `LetterFacts`  [INFERRED]
  CLAUDE.md → Tegami/Services/LetterFacts.swift
- `Explanation` --references--> `JSONEncoder`  [EXTRACTED]
  Tegami/Models/Explanation.swift → tools/apple-eval/eval.swift
- `HomeView` --references--> `NextDeadline`  [EXTRACTED]
  Tegami/App/TegamiApp.swift → Shared/NextDeadline.swift
- `ShareView` --implements--> `View`  [EXTRACTED]
  TegamiShare/ShareViewController.swift → Tegami/Services/Firebase.swift

## Import Cycles
- None detected.

## Communities (40 total, 7 thin omitted)

### Community 0 - "Explanation"
Cohesion: 0.07
Nodes (30): Rules, Tegami, Amount, Confidence, high, low, medium, Contact (+22 more)

### Community 1 - "ProStore"
Cohesion: 0.08
Nodes (14): PaywallView, .body, .ctaTitle, .finePrint, .selectedProduct, Outcome, cancelled, failed (+6 more)

### Community 2 - "Analytics"
Cohesion: 0.11
Nodes (14): Analytics, .isDebugBuild, .isSimulator, .isTestFlight, .isUserEnabled, BuildType, appstore, debug (+6 more)

### Community 4 - "ExplainLanguage"
Cohesion: 0.07
Nodes (22): info, ExplainLanguage, .current, .id, Key, Kind, .id, idea (+14 more)

### Community 5 - "ScanFlow"
Cohesion: 0.14
Nodes (8): done, Coordinator, DocumentCamera, ScanFlow, .body, .confirm, .content, .stageName

### Community 6 - "TegamiApp.swift"
Cohesion: 0.11
Nodes (13): PhotosUI, Benefit, .body, .scanCard, LanguagePickerRow, .body, OnboardingView, .body (+5 more)

### Community 7 - "ExplainClient"
Cohesion: 0.19
Nodes (3): ExplainClient, .freeRemaining, .serverURL

### Community 8 - "claude.ts"
Cohesion: 0.15
Nodes (18): ASK_MODEL, callClaude(), explain(), ExplainRequest, MAX_PAGE_BASE64, MAX_PAGES, todayInTokyo(), SYSTEM_PROMPT (+10 more)

### Community 9 - "package.json"
Cohesion: 0.06
Nodes (36): dependencies, @anthropic-ai/sdk, jose, @peculiar/x509, reflect-metadata, devDependencies, @cloudflare/workers-types, @types/node (+28 more)

### Community 10 - "worker.ts"
Cohesion: 0.36
Nodes (13): validateAsk(), validateExplain(), ApiError, decideQuestion(), body(), caller(), Env, fetch() (+5 more)

### Community 11 - "worker.test.ts"
Cohesion: 0.15
Nodes (10): ErrorCode, STATUS, Usage, D1UsageStore, MemoryUsageStore, Row, updateUsage(), UsageStore (+2 more)

### Community 12 - "Что сделать руками (Apple, Firebase, Anthropic, GitHub)"
Cohesion: 0.15
Nodes (11): 1. Anthropic (ключ для сервера), 5 минут, 2. Firebase: бесплатный тариф Spark, 10 минут, 3. Apple, 30 минут, 3. Cloudflare: сервер, 10 минут, 4. GitHub (репозиторий BaturinIgor/Tegami), 5. Перед отправкой на ревью, Что сделать руками (Anthropic, Firebase, Cloudflare, Apple, GitHub), Build (+3 more)

### Community 13 - "ask.ts"
Cohesion: 0.17
Nodes (9): ASK_SYSTEM_PROMPT, askMessages(), AskRequest, MAX_EXPLANATION, MAX_HISTORY, MAX_QUESTION, base, answer() (+1 more)

### Community 14 - "auth.test.ts"
Cohesion: 0.23
Nodes (8): appCheckKeys, FirebaseProject, idTokenKeys, project, verifyAppCheck(), verifyIdToken(), Deps, jose

### Community 15 - "Tegami Privacy Policy"
Cohesion: 0.20
Nodes (9): Anonymous usage statistics, Children, Contact, Feedback, No account, Notifications and calendar, Purchases, Tegami Privacy Policy (+1 more)

### Community 16 - "render.swift"
Cohesion: 0.15
Nodes (8): AppKit, CoreText, page(), photo(), save(), c(), draw(), Look

### Community 17 - "App Store listing"
Cohesion: 0.29
Nodes (6): App Store listing, English (primary), Localized name / subtitle / keywords, Screenshots (6.9", 1320×2868), Subscriptions, What's New (1.0)

### Community 18 - "LetterFacts"
Cohesion: 0.07
Nodes (24): Build, Stack, Tegami, Stage, capture, confirm, failed, paywall (+16 more)

### Community 19 - "Growth, analytics and roadmap"
Cohesion: 0.33
Nodes (5): Distribution (no ad budget first), Funnel (GA4 events, no letter content ever), Growth, analytics and roadmap, Roadmap (DevDash format), Why people install, and when

### Community 20 - "claude-eval.mjs"
Cohesion: 0.08
Nodes (12): client, expected, files, here, [imagesDir, modelsArg, langsArg], languages, models, names (+4 more)

### Community 21 - "compilerOptions"
Cohesion: 0.14
Nodes (13): compilerOptions, esModuleInterop, lib, module, moduleResolution, outDir, resolveJsonModule, rootDir (+5 more)

### Community 22 - "AppleEngine"
Cohesion: 0.05
Nodes (43): CoreGraphics, FoundationModels, ImageIO, Amount, AppleEngine, auto, cloudImage, cloudText (+35 more)

### Community 23 - "Explanation quality"
Cohesion: 0.40
Nodes (4): Before release and after every prompt or model change, Explanation quality, Forms (1.2), Results

### Community 25 - "Letter"
Cohesion: 0.06
Nodes (31): HomeView, .found, .freeFooter, .isFiltering, .nextDeadline, .upcoming, LetterFilter, all (+23 more)

### Community 27 - "Foundation"
Cohesion: 0.06
Nodes (18): FirebaseAnalytics, FirebaseAppCheck, FirebaseAuth, FirebaseCore, Foundation, Observation, StoreKit, SwiftData (+10 more)

### Community 28 - "NextDeadline"
Cohesion: 0.11
Nodes (7): NextDeadline, DeadlineEntry, DeadlineProvider, DeadlineWidgetView, .body, TegamiWidget, .body

### Community 29 - "Category"
Cohesion: 0.11
Nodes (18): Category, advertising, bank_card, city_office, court_police, delivery, employment, health_insurance (+10 more)

### Community 30 - ".pages"
Cohesion: 0.07
Nodes (14): PDFKit, SharedInbox, .folder, FileImport, ShareModel, ShareView, .body, ShareViewController (+6 more)

### Community 31 - "listing.py"
Cohesion: 0.06
Nodes (39): all_territories(), ApiError, ASC, check(), editable_app_info(), editable_version(), find_app(), main() (+31 more)

### Community 35 - "quota.ts"
Cohesion: 0.29
Nodes (9): decide(), Decision, FREE_SCANS, monthKey(), PRO_QUESTIONS_PER_MONTH, PRO_SCANS_PER_MONTH, QuestionDecision, refund() (+1 more)

### Community 36 - "View"
Cohesion: 0.22
Nodes (6): Card, .body, ResultView, .body, .feedbackRow, View

### Community 37 - ".body"
Cohesion: 0.20
Nodes (8): CountdownBadge, .body, .body, LetterRow, .body, RecentlyDeletedView, .body, SettingsView

### Community 38 - "ResultView.swift"
Cohesion: 0.40
Nodes (4): EventKit, EventKitUI, CounterCard, .body

## Knowledge Gaps
- **142 isolated node(s):** `.folder`, `PhotosUI`, `.body`, `all`, `pay` (+137 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 374 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **7 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Explanation` connect `Explanation` to `CalendarEditor`, `View`, `ScanFlow`, `ResultView.swift`, `TegamiApp.swift`, `ExplainClient`, `LetterFacts`, `AppleEngine`, `Letter`, `Foundation`?**
  _High betweenness centrality (0.107) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `Explanation` (e.g. with `.explainOnce()` and `.testSampleLetterInEveryLanguage()`) actually correct?**
  _`Explanation` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.folder`, `PhotosUI`, `.body` to the rest of the system?**
  _142 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Explanation` be split into smaller, more focused modules?**
  _Cohesion score 0.06558441558441558 - nodes in this community are weakly interconnected._
- **Why does `View` connect `View` to `ProStore`, `Analytics`, `CalendarEditor`, `ExplainLanguage`, `.body`, `ResultView.swift`, `TegamiApp.swift`, `ScanFlow`, `Letter`, `Foundation`, `NextDeadline`, `.pages`?**
  _High betweenness centrality (0.075) - this node is a cross-community bridge._
- **Are the 7 inferred relationships involving `Letter` (e.g. with `.body` and `.found`) actually correct?**
  _`Letter` has 7 INFERRED edges - model-reasoned connections that need verification._
- **Should `ProStore` be split into smaller, more focused modules?**
  _Cohesion score 0.08392603129445235 - nodes in this community are weakly interconnected._