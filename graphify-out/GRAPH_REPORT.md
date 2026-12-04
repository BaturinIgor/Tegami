# Graph Report - Tegami  (2026-12-04)

## Corpus Check
- 78 files · ~211,958 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 13 file(s) not represented in the graph (top: .xcstrings 3, .cer 3, (none) 2)

## Summary
- 703 nodes · 1240 edges · 34 communities (26 shown, 8 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 44 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `63d8cd97`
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
- ExplainError
- Firebase.swift
- package.json
- index.ts
- compilerOptions
- Что сделать руками (Apple, Firebase, Anthropic, GitHub)
- appstore.ts
- quota.ts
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
- ask.ts
- merge.py
- SOURCES.md
- run.sh
- shots.sh

## God Nodes (most connected - your core abstractions)
1. `Explanation` - 50 edges
2. `Letter` - 29 edges
3. `Analytics` - 28 edges
4. `AppleEngine` - 25 edges
5. `PaywallView` - 20 edges
6. `ProStore` - 20 edges
7. `Category` - 18 edges
8. `LetterFacts` - 17 edges
9. `ScanFlow` - 16 edges
10. `AppleExplainerError` - 15 edges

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

## Communities (34 total, 8 thin omitted)

### Community 0 - "View"
Cohesion: 0.05
Nodes (38): EventKit, EventKitUI, PhotosUI, StoreKit, SwiftUI, Benefit, .body, CountdownBadge (+30 more)

### Community 1 - "ProStore"
Cohesion: 0.11
Nodes (9): .trialOffered, Outcome, cancelled, failed, pending, purchased, ProStore, .monthly (+1 more)

### Community 2 - "Analytics"
Cohesion: 0.07
Nodes (20): FirebaseAnalytics, FirebaseAppCheck, FirebaseCore, .body, Analytics, .isDebugBuild, .isSimulator, .isTestFlight (+12 more)

### Community 4 - "ExplainLanguage"
Cohesion: 0.12
Nodes (10): ExplainLanguage, .current, .id, Key, Reminders, ReviewPrompt, .currentVersion, Support (+2 more)

### Community 5 - "ScanFlow"
Cohesion: 0.09
Nodes (16): Coordinator, DocumentCamera, ScanFlow, .body, .confirm, .content, .stageName, ScanRequest (+8 more)

### Community 6 - "Explanation"
Cohesion: 0.10
Nodes (24): Rules, Amount, Confidence, high, low, medium, Contact, Deadline (+16 more)

### Community 7 - "ExplainError"
Cohesion: 0.06
Nodes (19): FirebaseAuth, FirebaseFunctions, PDFKit, .scanCard, FileImport, ExplainClient, .freeRemaining, ExplainError (+11 more)

### Community 8 - "Firebase.swift"
Cohesion: 0.13
Nodes (7): CoreGraphics, Foundation, ImageIO, Observation, Eval, Expected, JSONEncoder

### Community 9 - "package.json"
Cohesion: 0.08
Nodes (23): dependencies, @anthropic-ai/sdk, @apple/app-store-server-library, firebase-admin, firebase-functions, devDependencies, @types/node, typescript (+15 more)

### Community 10 - "index.ts"
Cohesion: 0.18
Nodes (14): anthropicKey, appAppleId, callClaude(), db, explainLetter, Request, todayInTokyo(), validate() (+6 more)

### Community 11 - "compilerOptions"
Cohesion: 0.17
Nodes (11): compilerOptions, esModuleInterop, module, moduleResolution, outDir, resolveJsonModule, rootDir, skipLibCheck (+3 more)

### Community 12 - "Что сделать руками (Apple, Firebase, Anthropic, GitHub)"
Cohesion: 0.17
Nodes (10): 1. Anthropic (ключ для сервера), 5 минут, 2. Firebase: отдельный проект, 20 минут, 3. Apple, 30 минут, 4. GitHub (репозиторий BaturinIgor/Tegami), 5. Перед отправкой на ревью, Что сделать руками (Apple, Firebase, Anthropic, GitHub), Build, Layout (+2 more)

### Community 13 - "appstore.ts"
Cohesion: 0.27
Nodes (6): BUNDLE_ID, certsDir, getVerifiers(), isActivePro(), PRO_PRODUCT_IDS, rootCerts()

### Community 14 - "quota.ts"
Cohesion: 0.27
Nodes (10): decide(), decideQuestion(), Decision, FREE_SCANS, monthKey(), PRO_QUESTIONS_PER_MONTH, PRO_SCANS_PER_MONTH, QuestionDecision (+2 more)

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
Nodes (19): Build, Stack, Tegami, Tegami, Stage, capture, confirm, failed (+11 more)

### Community 19 - "Growth, analytics and roadmap"
Cohesion: 0.33
Nodes (5): Distribution (no ad budget first), Funnel (GA4 events, no letter content ever), Growth, analytics and roadmap, Roadmap (DevDash format), Why people install, and when

### Community 20 - "claude-eval.mjs"
Cohesion: 0.10
Nodes (12): client, expected, files, here, [imagesDir, modelsArg, langsArg], languages, models, names (+4 more)

### Community 22 - "AppleEngine"
Cohesion: 0.06
Nodes (40): FoundationModels, Amount, AppleEngine, auto, cloudImage, cloudText, deviceImage, deviceText (+32 more)

### Community 23 - "Explanation quality"
Cohesion: 0.40
Nodes (4): Before release and after every prompt or model change, Explanation quality, Forms (1.2), Results

### Community 27 - "Letter"
Cohesion: 0.08
Nodes (18): SwiftData, HomeView, .freeFooter, .nextDeadline, .upcoming, RootView, .body, Letter (+10 more)

### Community 28 - "NextDeadline"
Cohesion: 0.10
Nodes (8): NextDeadline, NextDeadlineTests, DeadlineEntry, DeadlineProvider, DeadlineWidgetView, .body, TegamiWidget, .body

### Community 29 - "Category"
Cohesion: 0.11
Nodes (18): Category, advertising, bank_card, city_office, court_police, delivery, employment, health_insurance (+10 more)

### Community 30 - "ask.ts"
Cohesion: 0.16
Nodes (11): ASK_SYSTEM_PROMPT, askMessages(), AskRequest, MAX_EXPLANATION, MAX_HISTORY, MAX_QUESTION, base, validateAsk() (+3 more)

## Knowledge Gaps
- **121 isolated node(s):** `PhotosUI`, `.body`, `.freeFooter`, `pay`, `act` (+116 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 303 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **8 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Explanation` connect `Explanation` to `View`, `ScanFlow`, `ExplainError`, `Firebase.swift`, `LetterFacts`, `AppleEngine`, `Letter`?**
  _High betweenness centrality (0.147) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `Explanation` (e.g. with `.explainOnce()` and `.testSampleLetterInEveryLanguage()`) actually correct?**
  _`Explanation` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PhotosUI`, `.body`, `.freeFooter` to the rest of the system?**
  _121 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `View` be split into smaller, more focused modules?**
  _Cohesion score 0.052289815447710185 - nodes in this community are weakly interconnected._
- **Why does `View` connect `View` to `Analytics`, `Letter`, `NextDeadline`, `ScanFlow`?**
  _High betweenness centrality (0.077) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `Letter` (e.g. with `.body` and `.nextDeadline`) actually correct?**
  _`Letter` has 6 INFERRED edges - model-reasoned connections that need verification._
- **Should `ProStore` be split into smaller, more focused modules?**
  _Cohesion score 0.11 - nodes in this community are weakly interconnected._