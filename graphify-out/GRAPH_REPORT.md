# Graph Report - Tegami  (2026-12-04)

## Corpus Check
- 96 files · ~225,259 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 15 file(s) not represented in the graph (top: .xcstrings 3, .cer 3, (none) 2)

## Summary
- 761 nodes · 1366 edges · 32 communities (24 shown, 8 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 51 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `e8ba20c9`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- View
- ProStore
- Analytics
- Coordinator
- ExplainLanguage
- ScanFlow
- Explanation
- ExplainClient
- package.json
- index.ts
- compilerOptions
- Что сделать руками (Apple, Firebase, Anthropic, GitHub)
- .pages
- Tegami Privacy Policy
- render.swift
- App Store listing
- LetterFacts
- Growth, analytics and roadmap
- claude-eval.mjs
- AppleEngine
- Explanation quality
- add_firebase_config.sh
- fetch_apple_certs.sh
- review-notes.md
- Letter
- NextDeadline
- Category
- merge.py
- SOURCES.md
- run.sh
- shots.sh
- Foundation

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
- `.selectedProduct` --references--> `ProStore`  [INFERRED]
  Tegami/Paywall/PaywallView.swift → Tegami/Services/ProStore.swift

## Import Cycles
- None detected.

## Communities (32 total, 8 thin omitted)

### Community 0 - "View"
Cohesion: 0.06
Nodes (31): EventKit, EventKitUI, CountdownBadge, .body, .body, LetterRow, .body, PaywallView (+23 more)

### Community 1 - "ProStore"
Cohesion: 0.13
Nodes (8): Outcome, cancelled, failed, pending, purchased, ProStore, .monthly, .yearly

### Community 2 - "Analytics"
Cohesion: 0.10
Nodes (15): .body, Analytics, .isDebugBuild, .isSimulator, .isTestFlight, .isUserEnabled, BuildType, appstore (+7 more)

### Community 3 - "Coordinator"
Cohesion: 0.11
Nodes (5): TegamiApp, .body, Coordinator, AppAttestFactory, FirebaseSetup

### Community 4 - "ExplainLanguage"
Cohesion: 0.11
Nodes (11): info, ExplainLanguage, .current, .id, Key, Reminders, ReviewPrompt, .currentVersion (+3 more)

### Community 5 - "ScanFlow"
Cohesion: 0.08
Nodes (18): done, Coordinator, DocumentCamera, ScanFlow, .body, .confirm, .content, .stageName (+10 more)

### Community 6 - "Explanation"
Cohesion: 0.10
Nodes (24): Rules, Amount, Confidence, high, low, medium, Contact, Deadline (+16 more)

### Community 9 - "package.json"
Cohesion: 0.08
Nodes (23): dependencies, @anthropic-ai/sdk, @apple/app-store-server-library, firebase-admin, firebase-functions, devDependencies, @types/node, typescript (+15 more)

### Community 10 - "index.ts"
Cohesion: 0.07
Nodes (42): ASK_SYSTEM_PROMPT, askMessages(), AskRequest, MAX_EXPLANATION, MAX_HISTORY, MAX_QUESTION, base, validateAsk() (+34 more)

### Community 11 - "compilerOptions"
Cohesion: 0.17
Nodes (11): compilerOptions, esModuleInterop, module, moduleResolution, outDir, resolveJsonModule, rootDir, skipLibCheck (+3 more)

### Community 12 - "Что сделать руками (Apple, Firebase, Anthropic, GitHub)"
Cohesion: 0.17
Nodes (10): 1. Anthropic (ключ для сервера), 5 минут, 2. Firebase: отдельный проект, 20 минут, 3. Apple, 30 минут, 4. GitHub (репозиторий BaturinIgor/Tegami), 5. Перед отправкой на ревью, Что сделать руками (Apple, Firebase, Anthropic, GitHub), Build, Layout (+2 more)

### Community 13 - ".pages"
Cohesion: 0.13
Nodes (6): Tegami, FileImport, FileImportTests, LocalizationTests, YenFormatTests, XCTest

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
Cohesion: 0.07
Nodes (18): client, expected, files, here, [imagesDir, modelsArg, langsArg], languages, models, names (+10 more)

### Community 22 - "AppleEngine"
Cohesion: 0.05
Nodes (43): CoreGraphics, FoundationModels, ImageIO, Amount, AppleEngine, auto, cloudImage, cloudText (+35 more)

### Community 23 - "Explanation quality"
Cohesion: 0.40
Nodes (4): Before release and after every prompt or model change, Explanation quality, Forms (1.2), Results

### Community 27 - "Letter"
Cohesion: 0.05
Nodes (30): PhotosUI, Benefit, .body, HomeView, .found, .freeFooter, .isFiltering, .nextDeadline (+22 more)

### Community 28 - "NextDeadline"
Cohesion: 0.10
Nodes (9): NextDeadline, NextDeadlineTests, DeadlineEntry, DeadlineProvider, DeadlineWidgetView, .body, TegamiWidget, .body (+1 more)

### Community 29 - "Category"
Cohesion: 0.11
Nodes (18): Category, advertising, bank_card, city_office, court_police, delivery, employment, health_insurance (+10 more)

### Community 36 - "Foundation"
Cohesion: 0.05
Nodes (24): FirebaseAnalytics, FirebaseAppCheck, FirebaseAuth, FirebaseCore, FirebaseFunctions, Foundation, Observation, PDFKit (+16 more)

## Knowledge Gaps
- **132 isolated node(s):** `.folder`, `PhotosUI`, `.body`, `all`, `pay` (+127 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 323 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **8 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Explanation` connect `Explanation` to `View`, `Foundation`, `ScanFlow`, `ExplainClient`, `LetterFacts`, `AppleEngine`, `Letter`?**
  _High betweenness centrality (0.141) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `Explanation` (e.g. with `.explainOnce()` and `.testSampleLetterInEveryLanguage()`) actually correct?**
  _`Explanation` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.folder`, `PhotosUI`, `.body` to the rest of the system?**
  _132 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `View` be split into smaller, more focused modules?**
  _Cohesion score 0.05754527162977867 - nodes in this community are weakly interconnected._
- **Why does `View` connect `View` to `Analytics`, `Foundation`, `ScanFlow`, `Explanation`, `Letter`, `NextDeadline`?**
  _High betweenness centrality (0.094) - this node is a cross-community bridge._
- **Are the 7 inferred relationships involving `Letter` (e.g. with `.body` and `.found`) actually correct?**
  _`Letter` has 7 INFERRED edges - model-reasoned connections that need verification._
- **Should `ProStore` be split into smaller, more focused modules?**
  _Cohesion score 0.12554112554112554 - nodes in this community are weakly interconnected._