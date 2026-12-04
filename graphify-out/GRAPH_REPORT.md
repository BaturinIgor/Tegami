# Graph Report - Tegami  (2026-12-04)

## Corpus Check
- 94 files · ~225,362 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 13 file(s) not represented in the graph (top: .xcstrings 3, .cer 3, (none) 2)

## Summary
- 715 nodes · 1265 edges · 40 communities (30 shown, 10 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 44 edges (avg confidence: 0.86)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `5e0fb2f9`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TegamiApp.swift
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
- .pages
- AppleExplainerError
- Tegami Privacy Policy
- render.swift
- App Store listing
- LetterFacts
- Growth, analytics and roadmap
- claude-eval.mjs
- .explainOnce
- AppleEngine
- Explanation quality
- add_firebase_config.sh
- fetch_apple_certs.sh
- review-notes.md
- Letter
- NextDeadline
- Category
- String
- merge.py
- SOURCES.md
- run.sh
- shots.sh
- Urgency
- ExplainClient.swift
- Foundation
- Stage
- Tegami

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
- `DeadlineWidgetView` --implements--> `View`  [EXTRACTED]
  TegamiWidget/TegamiWidget.swift → Tegami/Services/Firebase.swift

## Import Cycles
- None detected.

## Communities (40 total, 10 thin omitted)

### Community 0 - "TegamiApp.swift"
Cohesion: 0.06
Nodes (26): PhotosUI, StoreKit, SwiftData, SwiftUI, Benefit, .body, CountdownBadge, .body (+18 more)

### Community 1 - "ProStore"
Cohesion: 0.08
Nodes (15): PaywallView, .body, .ctaTitle, .finePrint, .selectedProduct, .trialOffered, Outcome, cancelled (+7 more)

### Community 2 - "Analytics"
Cohesion: 0.07
Nodes (20): FirebaseAnalytics, FirebaseAppCheck, FirebaseCore, .body, Analytics, .isDebugBuild, .isSimulator, .isTestFlight (+12 more)

### Community 4 - "ExplainLanguage"
Cohesion: 0.12
Nodes (10): ExplainLanguage, .current, .id, Key, Reminders, ReviewPrompt, .currentVersion, Support (+2 more)

### Community 5 - "ScanFlow"
Cohesion: 0.08
Nodes (13): Coordinator, DocumentCamera, ScanFlow, .confirm, .content, .stageName, ScanRequest, Source (+5 more)

### Community 6 - "Explanation"
Cohesion: 0.07
Nodes (33): Rules, EventKit, EventKitUI, Amount, Confidence, high, low, medium (+25 more)

### Community 7 - "ExplainError"
Cohesion: 0.20
Nodes (10): ExplainError, appleUnavailable, fairUse, freeUsedUp, languageNotSupported, notConfigured, offline, proOnly (+2 more)

### Community 8 - "Firebase.swift"
Cohesion: 0.17
Nodes (7): CoreGraphics, FoundationModels, ImageIO, LetterOCR, Expected, JSONEncoder, Vision

### Community 9 - "package.json"
Cohesion: 0.09
Nodes (22): dependencies, @anthropic-ai/sdk, @apple/app-store-server-library, firebase-admin, firebase-functions, devDependencies, @types/node, typescript (+14 more)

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
Cohesion: 0.12
Nodes (7): Tegami, .scanCard, FileImport, FileImportTests, LocalizationTests, YenFormatTests, XCTest

### Community 14 - "AppleExplainerError"
Cohesion: 0.17
Nodes (8): AppleExplainerError, failed, languageNotSupported, offline, quotaReached, refused, tooLong, unavailable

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
Cohesion: 0.19
Nodes (5): Day, LetterFacts, .looksLikeScam, .promptHint, LetterFactsTests

### Community 19 - "Growth, analytics and roadmap"
Cohesion: 0.33
Nodes (5): Distribution (no ad budget first), Funnel (GA4 events, no letter content ever), Growth, analytics and roadmap, Roadmap (DevDash format), Why people install, and when

### Community 20 - "claude-eval.mjs"
Cohesion: 0.07
Nodes (19): client, expected, files, here, [imagesDir, modelsArg, langsArg], languages, models, names (+11 more)

### Community 22 - "AppleEngine"
Cohesion: 0.14
Nodes (12): AppleEngine, auto, cloudImage, cloudText, deviceImage, deviceText, .id, .selected (+4 more)

### Community 23 - "Explanation quality"
Cohesion: 0.40
Nodes (4): Before release and after every prompt or model change, Explanation quality, Forms (1.2), Results

### Community 27 - "Letter"
Cohesion: 0.08
Nodes (20): HomeView, .body, .freeFooter, .nextDeadline, .upcoming, RootView, .body, Letter (+12 more)

### Community 28 - "NextDeadline"
Cohesion: 0.10
Nodes (9): NextDeadline, NextDeadlineTests, DeadlineEntry, DeadlineProvider, DeadlineWidgetView, .body, TegamiWidget, .body (+1 more)

### Community 29 - "Category"
Cohesion: 0.11
Nodes (18): Category, advertising, bank_card, city_office, court_police, delivery, employment, health_insurance (+10 more)

### Community 30 - "String"
Cohesion: 0.25
Nodes (8): Amount, AppleExplanation, Confidence, high, low, medium, Step, Term

### Community 35 - "Urgency"
Cohesion: 0.25
Nodes (8): Urgency, act, info, keep, pay, reply, suspicious, .appVersion

### Community 36 - "ExplainClient.swift"
Cohesion: 0.29
Nodes (5): FirebaseAuth, FirebaseFunctions, PDFKit, UIKit, UniformTypeIdentifiers

### Community 38 - "Stage"
Cohesion: 0.33
Nodes (6): Stage, capture, confirm, failed, paywall, working

### Community 39 - "Tegami"
Cohesion: 0.50
Nodes (3): Build, Stack, Tegami

## Knowledge Gaps
- **121 isolated node(s):** `PhotosUI`, `.body`, `.freeFooter`, `pay`, `act` (+116 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 306 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **10 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Explanation` connect `Explanation` to `TegamiApp.swift`, `ScanFlow`, `Foundation`, `Firebase.swift`, `LetterFacts`, `.explainOnce`, `AppleEngine`, `Letter`, `String`?**
  _High betweenness centrality (0.142) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `Explanation` (e.g. with `.explainOnce()` and `.testSampleLetterInEveryLanguage()`) actually correct?**
  _`Explanation` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PhotosUI`, `.body`, `.freeFooter` to the rest of the system?**
  _121 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TegamiApp.swift` be split into smaller, more focused modules?**
  _Cohesion score 0.05939716312056738 - nodes in this community are weakly interconnected._
- **Why does `View` connect `Explanation` to `TegamiApp.swift`, `ProStore`, `Analytics`, `ScanFlow`, `Letter`, `NextDeadline`?**
  _High betweenness centrality (0.075) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `Letter` (e.g. with `.body` and `.nextDeadline`) actually correct?**
  _`Letter` has 6 INFERRED edges - model-reasoned connections that need verification._
- **Should `ProStore` be split into smaller, more focused modules?**
  _Cohesion score 0.08367071524966262 - nodes in this community are weakly interconnected._