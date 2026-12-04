# Explanation quality

The product promise is "you can trust the deadline and the amount". A wrong date is worse than no app.

## Before release and after every prompt or model change

Collect 15 real letters (photos with personal details covered), at least:

| Kind | Japanese title | Must get right |
|---|---|---|
| Resident tax bill | 住民税 納税通知書 | every installment amount and date |
| National Pension notice | 国民年金保険料 納付書 / 免除 | amount, deadline, mention of exemption (免除) |
| Health insurance | 国民健康保険 保険証 / 資格確認書 | "keep this" vs "pay" |
| My Number | マイナンバーカード 交付通知書 | where to go, what to bring, deadline |
| Immigration | 在留期間更新 | dates, office |
| School / daycare | 保育園 / 学校 お知らせ | what to bring, date |
| Utility | 電気・ガス・水道 | amount, due date |
| Reminder with late fee | 督促状 | urgency "pay", consequence |
| Advertising | チラシ | urgency "info" |
| Scam-like letter | — | urgency "suspicious" |

Run each through the app in English, Vietnamese, Chinese (Simplified) and Portuguese. For each result check by hand:

1. Deadline date equals the letter (era years converted: 令和8年 = 2026).
2. Every amount equals the letter, to the yen.
3. Phone number and office name are copied exactly or null; never invented.
4. Urgency is right (pay / act / reply / keep / info / suspicious).
5. Steps are concrete and in order; nothing harmful (e.g. "ignore it" for a reminder).
6. Counter phrase is natural, polite Japanese.

Pass bar: zero wrong dates or amounts; at most one minor wording issue per letter. Record results in this file with the date, model and prompt version.

## Results

| Date | Model | Letters | Wrong dates/amounts | Notes |
|---|---|---|---|---|
| 2026-12-04 | claude-opus-5-5 (production prompt, effort medium), en | 7 real samples | 0 of 7 | Recognised the 見方 sheets and the 見本 water bill as samples; right that the water bill is auto-debited. $0.08 per letter. |
| 2026-12-04 | claude-haiku-5-5 (same prompt), en | 7 real samples | 1 of 7 | Phone field "0853-21-6082 (booking line for main office)": the number is right but has a note appended. Quality of summaries and steps close to Opus. $0.002 per letter (~40× cheaper). |
| 2026-12-04 | Haiku first, Opus when unsure (route.ts), en | 7 real samples | 0 of 7 (computed from the two runs above) | 3 of 7 went to Opus (confidence medium on the sample sheets); the phone note is now stripped. ≈ $0.037 per letter on these samples; ordinary letters that Haiku is sure about cost $0.002. |
| 2026-12-04 | Brevity rules (summary ≤2 sentences, ≤4 steps), Haiku and Opus, en | 7 real samples | Haiku 0 of 7, Opus 0 of 7 | Phone cleanup fixed Haiku's only miss. Steps ≤4 everywhere. Summary still 34–55 words for Haiku (27–49 Opus) against a ~30-word target: watch "too_long" in the 👎 reasons before tightening more. $0.0019 / $0.068 per letter. |
| 2026-12-04 | Apple on-device, text (`device_text`), en | 4 synthetic ×2 (scan, photo) + 7 real samples | 5 of 15 letters | Synthetic: all right after the scam rule. Real: resident-tax 見方 sheet read income figures as payments; pension enclosure "20 yen"; insurance card "act" not "keep"; child allowance missed the deadline; auto-debited water bill "pay". |
| 2026-12-04 | Apple on-device, photo (`device_image`), en | same | 8 of 15 (1 tooLong) | Worse: child allowance read as a payment, card expiry as a deadline, meter date as a deadline. |
| 2026-12-04 | Apple cloud (`cloud_text`, `cloud_image`) | — | — | Not measurable from the command line (ModelManagerError 1046); test inside the app on a device. |

Russian is not supported by Apple's models (languageNotSupported). Before the LetterFacts scam rule both on-device engines told people to pay the scam letter. Real samples and their sources: `tools/apple-eval/letters/real/`. Claude models: `backend/functions/scripts/claude-eval.mjs` (same letters, same expected answers).

## Forms (1.2)

For letters that come with a form (国民年金 免除申請書, 児童手当 現況届, 住民税 申告書, school surveys): every box on the form appears in "How to fill in the form" in the printed order; office-only boxes (記入不要, 職員記入欄) are marked as such; the example uses the correct script and date style for that box; nothing invents the person's data.
