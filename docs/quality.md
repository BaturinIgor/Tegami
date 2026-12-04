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
| — | claude-opus-5-5 | — | — | not yet run |

## Forms (1.2)

For letters that come with a form (国民年金 免除申請書, 児童手当 現況届, 住民税 申告書, school surveys): every box on the form appears in "How to fill in the form" in the printed order; office-only boxes (記入不要, 職員記入欄) are marked as such; the example uses the correct script and date style for that box; nothing invents the person's data.
