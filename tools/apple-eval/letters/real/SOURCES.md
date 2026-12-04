# Real sample letters

Official samples (見本 / 記載例) published by Japanese municipalities and the Japan Pension Service, with dummy names and numbers. Used only to measure the explainers (`../../run.sh letters/real`); expected answers are in `../expected.json` under the `real_` keys.

| File | What it is | Source |
|---|---|---|
| real_01_juminzei_notice.png | 住民税 納税通知書, 見方 sheet with callouts (Edogawa) | https://www.city.edogawa.tokyo.jp/documents/40/r8_nozeitsuchisho.pdf p.1 |
| real_02_nenkin_special_reminder.png | 国民年金 特別催告状 enclosure, amounts blank | https://www.nenkin.go.jp/tokusetsu/English/tokubetu_saikokujo04.html |
| real_03_kokuho_shikaku_kakuninsho.png | 国民健康保険 資格確認書 (insurance card) (Fukuoka) | https://www.city.fukuoka.lg.jp/hofuku/kokuho/hp/seido/documents/kokuminkenkohokenshikakukakuninsyonokoushinnitsuite.pdf p.5 |
| real_03b_kokuho_hokenryo_kettei_tsuchi.png | 国民健康保険料 決定通知書兼納入通知書, 見方 sheet (Hamada) | https://www.city.hamada.shimane.jp/www/contents/1748568327176/simple/r7ketteituuti.pdf p.1 |
| real_04_mynumber_card_pickup.png | マイナンバーカード受取のご案内 (Izumo) | https://www.city.izumo.shimane.jp/www/contents/1746769334401/simple/mainauketori.pdf p.1 |
| real_05_jidouteate_genkyo_notice.png | 児童手当 現況届のご案内 (Yokohama) | https://www.city.yokohama.lg.jp/kosodate-kyoiku/oyakokenko/teate/teate/jite-genkyo.files/0110_20260526.pdf p.1 |
| real_06_water_meter_notice.png | 水道・下水道使用水量等のお知らせ, 見本 (Yokohama) | https://www.city.yokohama.lg.jp/kurashi/sumai-kurashi/suido-gesui/suido/ryokin/oshirasehyo.html |

## Expected answers

In `../expected.json`, `deadline` lists the accepted dates: `""` in the list means no date is also right, an empty list means there must be none. `real_01` and `real_03b` are 見方 sheets (how to read your notice) with sample figures, so "info" without amounts is a right answer as well as "pay".
