# App Store listing

Lessons applied from the other apps: name = "Brand: keyword phrase"; subtitle states the job in ≤30 characters; keywords never repeat words from the name or subtitle; no prices in the description; the first two screenshots carry the whole pitch (our page-open rate on the other apps is 8–10%, so icon + first screenshots matter most). The name under the icon must match the store name (2.3.8): CFBundleDisplayName is "Tegami", which is allowed as the short form.

## English (primary)

- **Name (30):** Tegami: Japan Mail Explained
- **Subtitle (30):** Understand letters from Japan
- **Keywords (100):** translate,japanese,document,scan,tax,pension,city,office,ward,insurance,visa,bill,mynumber,foreigner
- **Promotional text (170):** Got a letter from the city office or tax office? Take a photo and know what it says, what to do and by when — in Vietnamese, Chinese, Nepali, Tagalog and 19 more languages.

**Description**

Got a letter in Japanese and no idea what it wants?

Take a photo. Tegami tells you in your own language:

• What it is — a tax bill, a pension notice, a health insurance card, an immigration letter, school mail…
• Do you need to act — pay, visit an office, send a reply, keep it, or nothing at all
• The deadline and the amount — with a countdown, reminders and one tap to add it to your calendar
• What to do, step by step — where to go, what to bring, how to pay at a convenience store or with a payment app
• What happens if you ignore it
• A phrase to show at the counter — a polite Japanese sentence the staff can read, so you don't have to speak Japanese
• The key Japanese words, with readings, and the full translation

Tegami also warns you when a letter looks like a scam.

EXPLAINED IN 23 LANGUAGES
English, 简体中文, 繁體中文, Tiếng Việt, 한국어, Filipino, Português, नेपाली, Bahasa Indonesia, မြန်မာ, ไทย, සිංහල, Español, हिन्दी, বাংলা, اردو, Монгол, Oʻzbek, Русский, Українська, Français, Deutsch and easy Japanese (やさしいにほんご).

PRIVATE BY DESIGN
No account. Your letters stay on your iPhone. The photo is sent securely only to explain it and is not stored on our servers.

Your first 3 letters are free. Tegami Pro explains every letter you get.

Tegami helps you understand your mail. It is not legal or tax advice; for anything important, confirm with the office that sent the letter.

Terms of use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy: https://baturinigor.github.io/Tegami/privacy

## Localized name / subtitle / keywords

| Locale | Subtitle | Keywords |
|---|---|---|
| vi | Hiểu thư từ cơ quan Nhật Bản | dịch,tiếng nhật,thuế,lương hưu,bảo hiểm,thị chính,visa,hóa đơn,thực tập sinh,du học,quét,giấy tờ |
| zh-Hans | 看懂日本政府寄来的信 | 翻译,日语,税金,年金,保险,区役所,签证,账单,住民税,留学,扫描,文件 |
| zh-Hant | 看懂日本政府寄來的信 | 翻譯,日語,稅金,年金,保險,區役所,簽證,帳單,住民稅,留學,掃描,文件 |
| ko | 일본 관공서 우편 쉽게 이해 | 번역,일본어,세금,연금,보험,구청,비자,청구서,주민세,유학,스캔,서류 |
| pt-BR | Entenda cartas do Japão | traduzir,japonês,imposto,pensão,seguro,prefeitura,visto,conta,dekassegui,escanear,documento |
| id | Pahami surat dari Jepang | terjemah,jepang,pajak,pensiun,asuransi,kantor kota,visa,tagihan,magang,pelajar,pindai,dokumen |
| th | เข้าใจจดหมายจากญี่ปุ่น | แปล,ภาษาญี่ปุ่น,ภาษี,บำนาญ,ประกัน,ที่ว่าการ,วีซ่า,บิล,ฝึกงาน,นักเรียน,สแกน,เอกสาร |

Name stays "Tegami: Japan Mail Explained" in every locale (brand + English keyword phrase people search for in Japan).

## Subscriptions

| Product | Display name | Description |
|---|---|---|
| com.tegami.pro.yearly | Tegami Pro Yearly | Explain every letter, all year |
| com.tegami.pro.monthly | Tegami Pro Monthly | Explain every letter |

Group display name: Tegami Pro.

## Screenshots (6.9", 1320×2868)

Generated: `tools/screenshots/shots.sh [locales]` → `docs/appstore/screenshots/<locale>/` (not committed; captions in `tools/screenshots/captions.json`). English has 6 shots, vi/zh-Hans/ko/pt-BR have the first 4 with the explanation in that language.

Launch with `-Screenshots <scene>`; captions above the device, large, one idea each. The first two must sell the app alone.

1. **"What does this letter want?"** — result of the resident tax letter: "Payment needed", ¥18,400, deadline badge.
2. **"Pay ¥18,400 by June 30. Here's how."** — the steps card.
3. **"Show this at the counter"** — the counter card in large Japanese.
4. **"Never miss a deadline"** — home with "Coming up" countdowns.
5. **"In your language"** — language menu with native names.
6. **"Spots scam letters"** — the red warning banner.

Localize captions for vi, zh-Hans, ko, pt-BR first: those communities are the largest that do not read kanji comfortably.

## What's New (1.0)

First release.
