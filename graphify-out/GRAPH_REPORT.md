# Graph Report - Tegami  (2026-12-04)

## Corpus Check
- 36 files · ~29,683 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 8 file(s) not represented in the graph (top: .cer 3, (none) 1, .xcstrings 1)

## Summary
- 459 nodes · 798 edges · 27 communities (24 shown, 3 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 22 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Letter
- ProStore
- Analytics
- View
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
- draw
- App Store listing
- Tegami
- Growth, analytics and roadmap
- dependencies
- scripts
- schema.ts
- Explanation quality
- add_firebase_config.sh
- fetch_apple_certs.sh
- review-notes.md

## God Nodes (most connected - your core abstractions)
1. `Explanation` - 36 edges
2. `Analytics` - 28 edges
3. `Letter` - 23 edges
4. `ProStore` - 20 edges
5. `PaywallView` - 19 edges
6. `ScanFlow` - 15 edges
7. `ExplainError` - 12 edges
8. `ResultView` - 11 edges
9. `ExplainLanguage` - 11 edges
10. `TegamiTests` - 11 edges

## Surprising Connections (you probably didn't know these)
- `.body` --calls--> `SealMark`  [INFERRED]
  Tegami/Paywall/PaywallView.swift → Tegami/App/TegamiApp.swift
- `.body` --calls--> `SealMark`  [INFERRED]
  Tegami/Scan/ScanFlow.swift → Tegami/App/TegamiApp.swift
- `.confirm` --calls--> `LanguagePickerRow`  [INFERRED]
  Tegami/Scan/ScanFlow.swift → Tegami/App/TegamiApp.swift
- `.upcoming` --references--> `Letter`  [INFERRED]
  Tegami/App/TegamiApp.swift → Tegami/Models/Letter.swift
- `.body` --calls--> `PaywallView`  [INFERRED]
  Tegami/App/TegamiApp.swift → Tegami/Paywall/PaywallView.swift

## Import Cycles
- None detected.

## Communities (27 total, 3 thin omitted)

### Community 0 - "Letter"
Cohesion: 0.06
Nodes (28): PhotosUI, Benefit, .body, .body, HomeView, .body, .freeFooter, .scanCard (+20 more)

### Community 1 - "ProStore"
Cohesion: 0.08
Nodes (15): PaywallView, .body, .ctaTitle, .finePrint, .selectedProduct, .trialOffered, Outcome, cancelled (+7 more)

### Community 2 - "Analytics"
Cohesion: 0.11
Nodes (14): .body, Analytics, .isDebugBuild, .isSimulator, .isTestFlight, .isUserEnabled, BuildType, appstore (+6 more)

### Community 3 - "View"
Cohesion: 0.10
Nodes (12): EventKit, EventKitUI, CountdownBadge, CalendarEditor, Card, .body, Coordinator, CounterCard (+4 more)

### Community 4 - "ExplainLanguage"
Cohesion: 0.09
Nodes (13): Tegami, ExplainLanguage, .current, .id, Key, Reminders, ReviewPrompt, .currentVersion (+5 more)

### Community 5 - "ScanFlow"
Cohesion: 0.09
Nodes (15): Coordinator, DocumentCamera, ScanFlow, .body, .confirm, .content, .stageName, ScanRequest (+7 more)

### Community 6 - "Explanation"
Cohesion: 0.13
Nodes (21): Amount, Confidence, high, low, medium, Contact, Deadline, Explanation (+13 more)

### Community 7 - "ExplainError"
Cohesion: 0.08
Nodes (18): FirebaseAuth, FirebaseFunctions, Stage, capture, confirm, failed, paywall, working (+10 more)

### Community 8 - "Firebase.swift"
Cohesion: 0.10
Nodes (11): FirebaseAnalytics, FirebaseAppCheck, FirebaseCore, Foundation, Observation, StoreKit, SwiftData, SwiftUI (+3 more)

### Community 9 - "package.json"
Cohesion: 0.13
Nodes (14): devDependencies, @types/node, typescript, engines, node, main, name, private (+6 more)

### Community 10 - "index.ts"
Cohesion: 0.24
Nodes (11): anthropicKey, appAppleId, callClaude(), db, explainLetter, Request, todayInTokyo(), validate() (+3 more)

### Community 11 - "compilerOptions"
Cohesion: 0.17
Nodes (11): compilerOptions, esModuleInterop, module, moduleResolution, outDir, resolveJsonModule, rootDir, skipLibCheck (+3 more)

### Community 12 - "Что сделать руками (Apple, Firebase, Anthropic, GitHub)"
Cohesion: 0.17
Nodes (10): 1. Anthropic (ключ для сервера), 5 минут, 2. Firebase: отдельный проект, 20 минут, 3. Apple, 30 минут, 4. GitHub (репозиторий BaturinIgor/Tegami), 5. Перед отправкой на ревью, Что сделать руками (Apple, Firebase, Anthropic, GitHub), Build, Layout (+2 more)

### Community 13 - "appstore.ts"
Cohesion: 0.24
Nodes (7): BUNDLE_ID, certsDir, getVerifiers(), isActivePro(), PRO_PRODUCT_IDS, rootCerts(), @apple/app-store-server-library

### Community 14 - "quota.ts"
Cohesion: 0.27
Nodes (7): decide(), Decision, FREE_SCANS, monthKey(), PRO_SCANS_PER_MONTH, now, Usage

### Community 15 - "Tegami Privacy Policy"
Cohesion: 0.22
Nodes (8): Anonymous usage statistics, Children, Contact, No account, Notifications and calendar, Purchases, Tegami Privacy Policy, Your letters

### Community 16 - "draw"
Cohesion: 0.43
Nodes (4): AppKit, c(), draw(), Look

### Community 17 - "App Store listing"
Cohesion: 0.29
Nodes (6): App Store listing, English (primary), Localized name / subtitle / keywords, Screenshots (6.9", 1320×2868), Subscriptions, What's New (1.0)

### Community 18 - "Tegami"
Cohesion: 0.33
Nodes (4): Build, Rules, Stack, Tegami

### Community 19 - "Growth, analytics and roadmap"
Cohesion: 0.33
Nodes (5): Distribution (no ad budget first), Funnel (GA4 events, no letter content ever), Growth, analytics and roadmap, Roadmap (DevDash format), Why people install, and when

### Community 20 - "dependencies"
Cohesion: 0.40
Nodes (5): dependencies, @anthropic-ai/sdk, @apple/app-store-server-library, firebase-admin, firebase-functions

### Community 21 - "scripts"
Cohesion: 0.40
Nodes (5): scripts, build, certs, deploy, test

### Community 22 - "schema.ts"
Cohesion: 0.50
Nodes (3): explanationSchema, nullableStr, str

### Community 23 - "Explanation quality"
Cohesion: 0.50
Nodes (3): Before release and after every prompt or model change, Explanation quality, Results

## Knowledge Gaps
- **64 isolated node(s):** `PhotosUI`, `.body`, `.freeFooter`, `pay`, `act` (+59 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 186 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **3 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Explanation` connect `Explanation` to `Letter`, `View`, `ExplainLanguage`, `ExplainError`, `Firebase.swift`, `Tegami`?**
  _High betweenness centrality (0.122) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `Letter` (e.g. with `.body` and `.upcoming`) actually correct?**
  _`Letter` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PhotosUI`, `.body`, `.freeFooter` to the rest of the system?**
  _64 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Letter` be split into smaller, more focused modules?**
  _Cohesion score 0.057912457912457915 - nodes in this community are weakly interconnected._
- **Why does `View` connect `View` to `Letter`, `ProStore`, `Analytics`, `ScanFlow`, `Firebase.swift`?**
  _High betweenness centrality (0.094) - this node is a cross-community bridge._
- **Should `ProStore` be split into smaller, more focused modules?**
  _Cohesion score 0.07804878048780488 - nodes in this community are weakly interconnected._
- **Why does `Letter` connect `Letter` to `Firebase.swift`, `View`, `ScanFlow`, `Explanation`?**
  _High betweenness centrality (0.061) - this node is a cross-community bridge._