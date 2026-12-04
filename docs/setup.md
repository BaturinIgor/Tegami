# Что сделать руками (Anthropic, Firebase, Cloudflare, Apple, GitHub)

Код, сервер, CI и тексты готовы. Ниже то, что требует доступа к аккаунтам. Порядок важен: Firebase и Cloudflare нужны раньше всего, без них нельзя проверить сканирование даже в симуляторе.

## 1. Anthropic (ключ для сервера), 5 минут

1. [console.anthropic.com](https://console.anthropic.com) → Workspaces → workspace **tegami** (создан) → Limits: месячный лимит $50 и письмо на $25.
2. API keys → Create key в workspace tegami. Ключ никуда не вставлять, кроме шага 3.4: он хранится только в секретах Cloudflare.

Цена: письмо через Haiku ≈ $0.002, с переходом на Opus ≈ $0.07 (`docs/quality.md`).

## 2. Firebase: бесплатный тариф Spark, 10 минут

Только аналитика, анонимный вход и App Check, всё бесплатно. Тариф Blaze и Google Cloud не нужны: сервер живёт в Cloudflare (Google Cloud не принимает российские карты).

1. Проект **tegami** (ID `tegami-1a8ba`) создан, тариф Spark.
2. Project Overview → **+ Add app** → iOS → bundle ID **com.tegami.tegami** → скачать **GoogleService-Info.plist** и положить в `~/Developer/Apps/Tegami/tools/analytics/` (файл в .gitignore). Остальные шаги мастера пропустить.
3. Слева **Security → Authentication** → Get started → Sign-in method → **Anonymous** → Enable → Save.
4. Слева **Security → App Check** → Apps → Tegami → **App Attest** → Team ID `46V47ZSX5V` → Save. Кнопку Enforce не нажимать: токен проверяет сервер.
5. ⚙ **Project settings → General**: прислать мне **Project number** и **App ID** iOS-приложения (`1:…:ios:…`). Они не секретные, пойдут в `backend/worker/wrangler.jsonc`.

## 3. Cloudflare: сервер, 10 минут

1. [dash.cloudflare.com/sign-up](https://dash.cloudflare.com/sign-up) — регистрация по почте, без карты. Подтвердить почту.
2. В терминале: `! npx wrangler login` (откроется браузер → Allow).
3. Дальше это могу сделать я: база счётчика и первая выкладка.
   ```sh
   cd ~/Developer/Apps/Tegami/backend/worker
   npm install
   npm run db:create          # вывести database_id → вписать в wrangler.jsonc
   npm run db:migrate
   ```
4. Ключ Anthropic — **только вы, в своём терминале**: `npx wrangler secret put ANTHROPIC_API_KEY` и вставить ключ из шага 1.2 по запросу.
5. `npm run deploy` → адрес вида `https://tegami-api.<имя>.workers.dev`. Его я впишу в `project.yml` (`TEGAMI_SERVER_URL`).

Бесплатный тариф Workers: 100 000 запросов в день, D1 — 5 млн чтений и 100 000 записей в день. Тегами нужны сотни. Логи: dash.cloudflare.com → Workers → tegami-api → Logs (только размеры, время, модель — без писем).

6. Google Analytics → Admin → Custom definitions → Create custom dimension, scope **User**: `build_type` (обязательно, иначе DevDash покажет предупреждение), а также `plan`, `explain_language`, `app_language`, `first_seen_week`. В Events пометить как key events: `scan_completed`, `purchase`. Параметры событий (Custom dimension, scope **Event**): `reason` (причины 👎) и `engine` (какая модель ответила).
7. DevDash: Analytics → Property access management → добавить email сервисного аккаунта DevDash с ролью Viewer; в карточке Tegami → Изменить → GA4 Property ID (Firebase → Project settings → Integrations → Google Analytics).

Проверка в симуляторе: собрать в Xcode, при первом запуске в консоли будет строка `App Check debug token: …` → Firebase → App Check → Apps → ⋮ → Manage debug tokens → добавить. После этого сканирование из «Choose photos» работает в симуляторе.

## 3. Apple, 30 минут

Запись «Tegami: Japan Mail Explained» в App Store Connect уже есть.

1. developer.apple.com → Identifiers → com.tegami.tegami → включить **App Attest** (нужен для App Check).
   Там же: App Groups → **group.com.tegami.tegami**, и включить его у `com.tegami.tegami`, `com.tegami.tegami.widget` (виджет) и `com.tegami.tegami.share` («Поделиться → Tegami»). Автоподпись в CI обычно создаёт их сама; если сборка TestFlight упадёт на provisioning, создайте вручную.
2. App Store Connect → Tegami → **App Information**: Category **Utilities**, вторая **Reference**. Не Finance и не Medical: лишние вопросы на ревью. Скопировать **Apple ID** (число) и прислать мне: он нужен в `Support.appStoreID` (ссылка в «поделиться»).
3. Monetization → Subscriptions → группа **Tegami Pro**:
   - `com.tegami.pro.yearly` — $29.99 в год, без пробного периода (3 бесплатных письма и есть проба);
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
| `GOOGLE_SERVICE_INFO_PLIST` | содержимое GoogleService-Info.plist из шага 2.2 |
| `CLOUDFLARE_API_TOKEN` | по желанию, для автодеплоя: dash.cloudflare.com → My Profile → API Tokens → шаблон «Edit Cloudflare Workers» + права D1 Edit |
| `CLOUDFLARE_ACCOUNT_ID` | dash.cloudflare.com → Workers & Pages → справа Account ID |

Settings → Pages → Deploy from a branch → `main`, папка `/docs`. Политика приватности будет по адресу `https://baturinigor.github.io/Tegami/privacy`; эта ссылка уже вписана в приложение.

Что делают workflow:
- **CI** — тесты iOS и сервера на каждый push.
- **TestFlight** — Actions → TestFlight → Run workflow (или push в ветку `release/testflight`): сборка, подпись в облаке, загрузка в App Store Connect.
- **Deploy backend** — выкладка сервера в Cloudflare при изменениях в `backend/` в main (если заданы секреты Cloudflare; иначе `npm run deploy` руками).

## 5. Перед отправкой на ревью

- [ ] Реальная проверка на 10–15 настоящих письмах (налог, пенсия, страховка, иммиграция, школа) на 3–4 языках: даты, суммы и телефоны совпадают с письмом (`docs/quality.md`).
- [ ] Скриншоты (подписи в `docs/appstore/listing.md`).
- [ ] Покупка в Sandbox → сервер видит Pro (в логах Worker `plan: "pro"`).
