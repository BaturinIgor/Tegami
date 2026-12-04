# Что сделать руками (Apple, Firebase, Anthropic, GitHub)

Код, сервер, CI и тексты готовы. Ниже то, что требует доступа к аккаунтам. Порядок важен: Firebase нужен раньше всего, без него нельзя проверить сканирование даже в симуляторе.

## 1. Anthropic (ключ для сервера), 5 минут

1. [console.anthropic.com](https://console.anthropic.com) → Workspaces → создать workspace **Tegami** → в нём Settings → Limits: месячный лимит расходов, например $100.
2. API keys → Create key в этом workspace. Ключ никуда не вставлять, кроме шага 2.7: он хранится только в Google Secret Manager.

Цена: Claude Opus 5.5, письмо в 1–2 страницы ≈ $0.05–0.10. Pro-пользователь с 3–5 письмами в месяц обходится в $0.3–0.5 при выручке ≈ $2.1 в месяц с годовой подписки.

## 2. Firebase: отдельный проект, 20 минут

Отдельный проект, а не общий `zenhab-59f87`: у Tegami платный сервер (тариф Blaze), его расходы и лимиты лучше держать отдельно. DevDash умеет читать GA4 каждого приложения по своему Property ID.

1. [console.firebase.google.com](https://console.firebase.google.com) → Add project → **tegami** → Google Analytics: включить, создать новый property.
2. Upgrade → **Blaze**. Сразу Google Cloud → Billing → Budgets → бюджет $30 с оповещениями на 50/90/100%.
3. Project settings → Add app → iOS → bundle ID **com.tegami.tegami**, App Store ID пока пусто → скачать **GoogleService-Info.plist** и положить в `~/Developer/Apps/Tegami/tools/analytics/` (файл в .gitignore).
4. Build → Authentication → Get started → Sign-in method → **Anonymous** → Enable.
5. Build → Firestore Database → Create → Production mode → регион **asia-northeast1 (Tokyo)**.
6. Build → App Check → Apps → com.tegami.tegami → **App Attest** → Save (Team ID 46V47ZSX5V). Включать enforcement в консоли не нужно: функция проверяет App Check сама (`enforceAppCheck: true`).
7. Ключ Anthropic и первый деплой, в терминале:
   ```sh
   npm install -g firebase-tools
   firebase login
   cd ~/Developer/Apps/Tegami/backend
   firebase use --add            # выбрать проект tegami, alias default
   firebase functions:secrets:set ANTHROPIC_API_KEY   # вставить ключ из шага 1
   cd functions && npm install && npm run deploy
   ```
   Если хотите, утром это сделаю я: нужен только `firebase login` в вашем терминале (`! firebase login`) и ключ, введённый вами в запрос `secrets:set`.
8. Google Analytics → Admin → Custom definitions → Create custom dimension, scope **User**: `build_type` (обязательно, иначе DevDash покажет предупреждение), а также `plan`, `explain_language`, `app_language`, `first_seen_week`. В Events пометить как key events: `scan_completed`, `purchase`. Пользовательский параметр события (Custom dimension, scope **Event**): `reason` — для причин 👎 (если ещё не заведён).
9. DevDash: Analytics → Property access management → добавить email сервисного аккаунта DevDash с ролью Viewer; в карточке Tegami → Изменить → GA4 Property ID (Firebase → Project settings → Integrations → Google Analytics).

Проверка в симуляторе: собрать в Xcode, при первом запуске в консоли будет строка `App Check debug token: …` → Firebase → App Check → Apps → ⋮ → Manage debug tokens → добавить. После этого сканирование из «Choose photos» работает в симуляторе.

## 3. Apple, 30 минут

Запись «Tegami: Japan Mail Explained» в App Store Connect уже есть.

1. developer.apple.com → Identifiers → com.tegami.tegami → включить **App Attest** (нужен для App Check).
   Там же (1.1+): App Groups → **group.com.tegami.tegami**, и включить его у `com.tegami.tegami` и `com.tegami.tegami.widget` (виджет «Next deadline»). Автоподпись в CI обычно создаёт их сама; если сборка TestFlight упадёт на provisioning, создайте вручную.
2. App Store Connect → Tegami → **App Information**: Category **Utilities**, вторая **Reference**. Не Finance и не Medical: лишние вопросы на ревью. Скопировать **Apple ID** (число) и прислать мне: он нужен в `Support.appStoreID` (ссылка в «поделиться») и в серверной проверке покупок (`APP_APPLE_ID`).
3. Monetization → Subscriptions → группа **Tegami Pro**:
   - `com.tegami.pro.yearly` — $29.99 в год, Introductory Offer: Free, 1 week, все страны;
   - `com.tegami.pro.monthly` — $4.99 в месяц.
   Названия и описания возьмите из `docs/appstore/listing.md`. Первые подписки добавляются на странице версии при отправке на ревью (только в веб-интерфейсе).
4. Pricing and Availability: **все страны**. Многие иностранцы в Японии пользуются App Store своей страны (вьетнамский, филиппинский, бразильский аккаунт).
5. App Privacy: Photos or Videos (App Functionality), User ID (App Functionality, анонимный ID Firebase для счётчика бесплатных сканов), Device ID, Product Interaction, Coarse Location (Analytics), Purchase History (App Functionality, Analytics). Везде: Not linked to you, No tracking.
6. Декларация AI-generated content: да, контент генерируется ИИ (веб-интерфейс, раздел App Information / App Review).
7. Age rating: везде None → 4+. Copyright: `2026 Igor Baturin`.
8. Тексты, ключевые слова и заметки для ревью — в `docs/appstore/listing.md` и `docs/appstore/review-notes.md`.

## 4. GitHub (репозиторий BaturinIgor/Tegami)

Код я запушил в `main`. Нужно добавить в Settings → Secrets and variables → Actions:

| Секрет | Откуда |
|---|---|
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_PRIVATE_KEY` | те же значения, что в Gumption / Kinledger (ключ App Store Connect API с ролью Admin) |
| `GOOGLE_SERVICE_INFO_PLIST` | содержимое GoogleService-Info.plist из шага 2.3 |
| `FIREBASE_SERVICE_ACCOUNT` | Google Cloud (проект tegami) → IAM → Service accounts → создать `github-deploy`, роли: Firebase Admin, Cloud Functions Admin, Service Account User, Secret Manager Viewer, Cloud Build Editor → Keys → Add key → JSON |

И переменную (вкладка Variables): `FIREBASE_PROJECT_ID` = ID проекта из шага 2.1.

Settings → Pages → Deploy from a branch → `main`, папка `/docs`. Политика приватности будет по адресу `https://baturinigor.github.io/Tegami/privacy`; эта ссылка уже вписана в приложение.

Что делают workflow:
- **CI** — тесты iOS и сервера на каждый push.
- **TestFlight** — Actions → TestFlight → Run workflow (или push в ветку `release/testflight`): сборка, подпись в облаке, загрузка в App Store Connect.
- **Deploy backend** — деплой функции при изменениях в `backend/` в main.

## 5. Перед отправкой на ревью

- [ ] Реальная проверка на 10–15 настоящих письмах (налог, пенсия, страховка, иммиграция, школа) на 3–4 языках: даты, суммы и телефоны совпадают с письмом (`docs/quality.md`).
- [ ] Скриншоты (подписи в `docs/appstore/listing.md`).
- [ ] Покупка в Sandbox: пробный период → функция видит Pro (в логах функции `plan: "pro"`).
