# Growth, analytics and roadmap

## Why people install, and when

Nobody searches for "letter explainer" on a quiet day. People install **the moment a scary envelope arrives**. Everything below is built around that moment:

- Seasonal peaks (plan posts and Apple Search Ads budget around them):
  - **June** — resident tax bills (住民税 納税通知書) reach every working foreigner. Biggest peak.
  - **February–March** — tax return season (確定申告), year-end adjustment papers.
  - **April** — new arrivals, students, school and childcare paperwork, pension enrollment.
  - **Monthly** — National Pension payment notices and reminders (国民年金), health insurance (国民健康保険).
  - **Immigration** — residence card renewal notices.
- First value in under a minute: "See an example" in onboarding shows a complete explanation without a letter in hand; the first 3 real letters are free, no sign-up.

## Distribution (no ad budget first)

1. **Share = ad.** Every shared explanation ends with "Explained by Tegami … <link>". People forward letters to friends and Facebook/Zalo/WeChat/LINE groups asking "what is this?"; the answer now carries the app.
2. **Communities where the question is asked daily:**
   - Facebook groups: Vietnamese in Japan (Cộng đồng người Việt tại Nhật), Filipinos in Japan, Nepali in Japan, Brazilians in Japan (Brasileiros no Japão), Indonesian students in Japan.
   - Reddit: r/japanlife, r/movingtojapan, r/japanresidents, r/teachinginjapan. Rule: answer the question first, mention the app second.
   - Zalo and WeChat groups for technical intern trainees (技能実習生) and students.
3. **Short video (TikTok, Reels, Shorts), one format, repeat weekly:** "I got this letter from the city office 😰" → photo → explanation appears in Vietnamese/Tagalog/Portuguese → "pay ¥18,400 at 7-Eleven by June 30". Hook = the scary envelope; each video in one language. Titles are concrete and a little alarming ("This letter costs you ¥50,000 if you ignore it"), never false.
4. **Organisations that already help foreigners:** international associations (国際交流協会) of big wards, Japanese language schools, staffing and trainee supervising organisations (監理団体), university international offices. Offer a free Pro code for staff; they get fewer "what is this letter" questions.
5. **ASO** in the storefronts of the largest communities: vi, zh-Hans, ko, pt-BR, id, th (see listing.md). Name keeps the English phrase "Japan Mail Explained" everywhere.
6. **Apple Search Ads** (after organic conversion is known): Japan storefront, English and Vietnamese keywords: "translate japanese letter", "japanese document scanner", "dịch tiếng nhật", "住民税 英語".

## Funnel (GA4 events, no letter content ever)

| Step | Event | Key parameters |
|---|---|---|
| Install | `app_installed` | — |
| Onboarding done | `onboarding_completed` | `choice` (sample / scan), `language` |
| Saw value | `sample_opened`, `screen_view` result_sample | `source` |
| Started a scan | `scan_started` | `source` (camera / photos) |
| Sent it | `scan_submitted` | `pages`, `language` |
| Got it | `scan_completed` | `seconds`, `urgency`, `category`, `confidence`, `readable`, `has_deadline`, `has_amount`, `engine` (claude_haiku / claude_opus / apple engine) |
| Failed | `scan_failed` | `reason`, `seconds` |
| Used it | `result_action` | `action` (remind, calendar, share, counter, call, map, step_checked, done, open_payments / open_form / open_ignored / open_contact / open_words / open_translation) |
| Was it clear | `result_action` | `action` feedback_up / feedback_down, `reason` (wrong_fact, unclear, too_long, wrong_letter, other) |
| Rating | `review_prompt_shown` | — (after done / reminder / 👍, from the 2nd letter, never within 30 days of 👎) |
| Paywall | `paywall_shown`, `paywall_plan_selected`, `paywall_closed` | `source` (scan_limit, home_footer, settings), `purchased`, `seconds` |
| Paid | `purchase`, `purchase_cancelled`, `purchase_failed`, `purchase_restored` | `item_id`, `source` |
| Habit | `active_day` | `open_letters`, `days_since_first_seen` |

User properties: `build_type` (DevDash keeps only `appstore`), `plan` (free / pro), `explain_language`, `app_language`, `first_seen_week`.

DevDash funnel steps: `onboarding_completed → scan_submitted → scan_completed → paywall_shown → purchase`. No free trial: the 3 free letters are the trial. No new event names: the GA4 property is close to its limit, new signals go into `result_action` parameters.

Targets for the first month: 60% of installs see a full explanation (sample or real); 35% submit a real letter; scan success ≥ 95%; paywall → purchase ≥ 6%; 👍 share of answered "Was this clear?" ≥ 85%.

## Roadmap (DevDash format)

```
# Tegami: Japan Mail Explained
## 1.0
- [x] Scan or choose photos, up to 4 pages
- [x] Explanation in 23 languages: summary, urgency, deadline, amounts, steps, contact, key words, full translation
- [x] Counter card in Japanese
- [x] Deadline reminders and calendar
- [x] Scam warning
- [x] 3 free letters, Tegami Pro (monthly, yearly; no trial, the free letters are the trial), server-side checks
- [x] Firebase Analytics with build_type
- [ ] Firebase project, Anthropic key, first deploy
- [ ] Quality check on 15 real letters in 4 languages
- [x] Screenshots and listing in en, vi, zh-Hans, ko, pt-BR (`tools/screenshots/shots.sh`)
## 1.1
- [x] App UI localized: vi, zh-Hans, zh-Hant, ko, pt-BR, id, th, ne, fil, es
- [x] Example letter in the chosen language (not only English)
- [x] Ask a follow-up question about a letter ("can I pay in installments?"): Pro via Claude (`askLetter`), free via Apple Intelligence
- [x] Widget: next deadline (home and lock screen)
## 1.2
- [x] Draft the reply form (書き方): what to write in each box (needs the docs/quality.md check on real forms)
- [x] PDF and image import from Files (several files become pages of one letter; separate letters per file: later)
- [x] Answer-first result: one card with action, amount, date and 2 sentences; the rest folded
- [x] "Was this clear?" 👍/👎 with a reason; rating request at good moments
- [x] Search and filters in letters
- [x] Share to Tegami from Mail, Files, LINE (share extension)
- [x] UI in 10 more languages
- [ ] Family sharing of letters with a partner
## Later
- [?] Pay-per-letter pack for people with 1–2 letters a year
- [?] Same mechanics for the USA (IRS, DMV) and Germany (Finanzamt, Bürgeramt)
```
