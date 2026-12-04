# Graph Report - Tegami  (2026-12-04)

## Corpus Check
- 103 files · ~227,887 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 15 file(s) not represented in the graph (top: .xcstrings 3, .cer 3, (none) 2)

## Summary
- 820 nodes · 1508 edges · 42 communities (34 shown, 8 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 53 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `dcab7817`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- LetterRow
- ProStore
- Analytics
- Coordinator
- ExplainLanguage
- ScanFlow
- Explanation
- ExplainClient
- claude.ts
- package.json
- auth.test.ts
- worker.test.ts
- Что сделать руками (Apple, Firebase, Anthropic, GitHub)
- .pages
- worker.ts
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
- TegamiApp.swift
- NextDeadline
- Category
- HomeView
- merge.py
- SOURCES.md
- run.sh
- shots.sh
- quota.ts
- Foundation
- ask.ts
- AskCard
- LetterFilter
- .explanation
- fetch_apple_certs.sh

## God Nodes (most connected - your core abstractions)
1. `Explanation` - 55 edges
2. `Letter` - 32 edges
3. `Analytics` - 28 edges
4. `AppleEngine` - 25 edges
5. `PaywallView` - 19 edges
6. `ResultView` - 19 edges
7. `ProStore` - 19 edges
8. `Category` - 18 edges
9. `HomeView` - 17 edges
10. `LetterFacts` - 17 edges

## Surprising Connections (you probably didn't know these)
- `Stack` --references--> `AppleExplainer`  [INFERRED]
  CLAUDE.md → Tegami/Services/AppleExplainer.swift
- `Stack` --references--> `LetterFacts`  [INFERRED]
  CLAUDE.md → Tegami/Services/LetterFacts.swift
- `Explanation` --references--> `JSONEncoder`  [EXTRACTED]
  Tegami/Models/Explanation.swift → tools/apple-eval/eval.swift
- `HomeView` --references--> `NextDeadline`  [EXTRACTED]
  Tegami/App/TegamiApp.swift → Shared/NextDeadline.swift
- `.upcoming` --references--> `Letter`  [INFERRED]
  Tegami/App/TegamiApp.swift → Tegami/Models/Letter.swift

## Import Cycles
- None detected.

## Communities (42 total, 8 thin omitted)

### Community 0 - "LetterRow"
Cohesion: 0.20
Nodes (8): CountdownBadge, .body, LetterRow, .body, RecentlyDeletedView, .body, SettingsView, .body

### Community 1 - "ProStore"
Cohesion: 0.10
Nodes (13): PaywallView, .body, .ctaTitle, .finePrint, .selectedProduct, Outcome, cancelled, failed (+5 more)

### Community 2 - "Analytics"
Cohesion: 0.09
Nodes (15): .body, Analytics, .isDebugBuild, .isSimulator, .isTestFlight, .isUserEnabled, BuildType, appstore (+7 more)

### Community 3 - "Coordinator"
Cohesion: 0.08
Nodes (5): TegamiApp, .body, Coordinator, AppAttestFactory, FirebaseSetup

### Community 4 - "ExplainLanguage"
Cohesion: 0.11
Nodes (11): info, ExplainLanguage, .current, .id, Key, Reminders, ReviewPrompt, .currentVersion (+3 more)

### Community 5 - "ScanFlow"
Cohesion: 0.08
Nodes (18): done, Coordinator, DocumentCamera, ScanFlow, .body, .confirm, .content, .stageName (+10 more)

### Community 6 - "Explanation"
Cohesion: 0.07
Nodes (35): Rules, EventKit, EventKitUI, Amount, Confidence, high, low, medium (+27 more)

### Community 7 - "ExplainClient"
Cohesion: 0.19
Nodes (3): ExplainClient, .freeRemaining, .serverURL

### Community 8 - "claude.ts"
Cohesion: 0.15
Nodes (18): ASK_MODEL, callClaude(), explain(), ExplainRequest, MAX_PAGE_BASE64, MAX_PAGES, todayInTokyo(), SYSTEM_PROMPT (+10 more)

### Community 9 - "package.json"
Cohesion: 0.06
Nodes (37): dependencies, @anthropic-ai/sdk, jose, @peculiar/x509, reflect-metadata, devDependencies, @cloudflare/workers-types, @types/node (+29 more)

### Community 10 - "auth.test.ts"
Cohesion: 0.15
Nodes (10): askMessages(), base, appCheckKeys, FirebaseProject, idTokenKeys, project, verifyAppCheck(), verifyIdToken() (+2 more)

### Community 11 - "worker.test.ts"
Cohesion: 0.18
Nodes (8): Usage, D1UsageStore, MemoryUsageStore, Row, updateUsage(), UsageStore, body, deps()

### Community 12 - "Что сделать руками (Apple, Firebase, Anthropic, GitHub)"
Cohesion: 0.15
Nodes (11): 1. Anthropic (ключ для сервера), 5 минут, 2. Firebase: бесплатный тариф Spark, 10 минут, 3. Apple, 30 минут, 3. Cloudflare: сервер, 10 минут, 4. GitHub (репозиторий BaturinIgor/Tegami), 5. Перед отправкой на ревью, Что сделать руками (Anthropic, Firebase, Cloudflare, Apple, GitHub), Build (+3 more)

### Community 13 - ".pages"
Cohesion: 0.12
Nodes (6): Tegami, FileImport, FileImportTests, LocalizationTests, YenFormatTests, XCTest

### Community 14 - "worker.ts"
Cohesion: 0.36
Nodes (13): validateAsk(), validateExplain(), ApiError, refund(), body(), caller(), Env, fetch() (+5 more)

### Community 15 - "Tegami Privacy Policy"
Cohesion: 0.22
Nodes (8): Anonymous usage statistics, Children, Contact, No account, Notifications and calendar, Purchases, Tegami Privacy Policy, Your letters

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
Cohesion: 0.21
Nodes (5): .found, Letter, .explanation, .isOpen, .questions

### Community 27 - "TegamiApp.swift"
Cohesion: 0.13
Nodes (11): PhotosUI, Benefit, .body, .scanCard, LanguagePickerRow, OnboardingView, .body, ScreenshotData (+3 more)

### Community 28 - "NextDeadline"
Cohesion: 0.10
Nodes (9): NextDeadline, NextDeadlineTests, DeadlineEntry, DeadlineProvider, DeadlineWidgetView, .body, TegamiWidget, .body (+1 more)

### Community 29 - "Category"
Cohesion: 0.11
Nodes (18): Category, advertising, bank_card, city_office, court_police, delivery, employment, health_insurance (+10 more)

### Community 30 - "HomeView"
Cohesion: 0.23
Nodes (8): HomeView, .body, .freeFooter, .isFiltering, .nextDeadline, .upcoming, RootView, .body

### Community 35 - "quota.ts"
Cohesion: 0.31
Nodes (9): decide(), decideQuestion(), Decision, FREE_SCANS, monthKey(), PRO_QUESTIONS_PER_MONTH, PRO_SCANS_PER_MONTH, QuestionDecision (+1 more)

### Community 36 - "Foundation"
Cohesion: 0.06
Nodes (23): FirebaseAnalytics, FirebaseAppCheck, FirebaseAuth, FirebaseCore, Foundation, Observation, PDFKit, SharedInbox (+15 more)

### Community 37 - "ask.ts"
Cohesion: 0.20
Nodes (8): ASK_SYSTEM_PROMPT, AskRequest, MAX_EXPLANATION, MAX_HISTORY, MAX_QUESTION, ErrorCode, STATUS, @anthropic-ai/sdk

### Community 38 - "AskCard"
Cohesion: 0.24
Nodes (6): AskCard, .body, .route, Route, apple, claude

### Community 39 - "LetterFilter"
Cohesion: 0.22
Nodes (6): LetterFilter, all, .id, pay, .title, todo

## Knowledge Gaps
- **133 isolated node(s):** `.folder`, `PhotosUI`, `.body`, `all`, `pay` (+128 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 352 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **8 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Explanation` connect `Explanation` to `Foundation`, `ScanFlow`, `AskCard`, `LetterFilter`, `.explanation`, `ExplainClient`, `.pages`, `LetterFacts`, `AppleEngine`, `Letter`, `TegamiApp.swift`?**
  _High betweenness centrality (0.125) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `Explanation` (e.g. with `.explainOnce()` and `.testSampleLetterInEveryLanguage()`) actually correct?**
  _`Explanation` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.folder`, `PhotosUI`, `.body` to the rest of the system?**
  _133 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `ProStore` be split into smaller, more focused modules?**
  _Cohesion score 0.09659090909090909 - nodes in this community are weakly interconnected._
- **Why does `View` connect `Explanation` to `LetterRow`, `ProStore`, `Analytics`, `Foundation`, `ScanFlow`, `AskCard`, `TegamiApp.swift`, `NextDeadline`, `HomeView`?**
  _High betweenness centrality (0.080) - this node is a cross-community bridge._
- **Are the 7 inferred relationships involving `Letter` (e.g. with `.body` and `.found`) actually correct?**
  _`Letter` has 7 INFERRED edges - model-reasoned connections that need verification._
- **Should `Analytics` be split into smaller, more focused modules?**
  _Cohesion score 0.09487179487179487 - nodes in this community are weakly interconnected._