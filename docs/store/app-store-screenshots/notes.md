# JobBridge App Store screenshot notes

Two sets, one per display size App Store Connect asks for:

| Folder | Device | Size | Run |
|---|---|---|---|
| `6.3-inch/` | iPhone 17 Pro | 1206 × 2622 | [46269947616](https://github.com/sherali-abdukakhkharov/headhunter-app/actions/runs/46269947616), 2026-11-29 |
| `6.9-inch/` | iPhone 17 Pro Max | 1320 × 2868 | [46055042052](https://github.com/sherali-abdukakhkharov/headhunter-app/actions/runs/46055042052), 2026-11-27 |

**Upload `6.3-inch/`.** On 2026-11-29 the version page's screenshot box was
*"iPhone with Dynamic Island (medium display)"* and refused 1320 × 2868 as
"File dimensions are invalid"; it takes 1206 × 2622 or 1179 × 2556 and scales
down from there. `6.9-inch/` is for a large-display slot if Media Manager offers
one.

- Taken by: `.github/workflows/ios-screenshots.yml` driving `test_driver/screenshots.dart`
- App: 1.36.0 (49), a debug build with `FLAVOR=production`
- Data: a throwaway headhunter-backend (`feat/m1-auth`) on the runner, with
  `pnpm seed` and `pnpm seed:demo` — **not production**, which had only the
  reviewer accounts from 2026-10-08
- Output: portrait PNG, RGB with no alpha
- Status bar: Apple's override — 9:41, Wi-Fi, full bars, full battery not
  charging, no carrier name. Light mode, default text size.
- Accounts: Aziza Karimova (`011000001`) for 1–5 and Chinor Technologies
  (`012000001`) for 6–8 in every language. The language was switched on the
  device only, so neither account's own language changed.

Which language goes where: the listing's **English** localization takes `en/`,
and **Russian** takes `ru/`. App Store Connect has no Uzbek localization
(docs/APP_STORE.md §7.1); `uz-Latn/` is there if the owner prefers to show the
Uzbek interface in the English listing.

## What each shows

- `01-vacancies` — Recommended feed: Backend Developer (Node.js) from Chinor
  Technologies, *Applied*, then Harvest crew — apricot season from Otabek
  Sattorov. Both carry their category picture and the verified-employer badge.
- `02-vacancy` — The picture band, title, pay, two openings, deadline, address,
  *About the job* and the first two requirements. The *Applied* line is below
  the fold. The description is the employer's own text and stays in English in
  every set (§2.4).
- `03-profile` — 91 %, *Visible in search*, the section list. No phone number.
- `04-applications` — The application at the **Interview** stage.
- `05-chat` — The four seeded messages with Chinor Technologies, the composer,
  no keyboard. The messages are Uzbek in every set: conversation content.
- `06-employer-home` — 1 active vacancy, 2 open positions, hiring progress
  (0 of 2), the 8-Coin wallet, *New vacancy* and *Find candidates*.
- `07-candidates` — Search with no filters: 5 candidates. **No phone number on
  any card**, and Malika Usmonova (hidden) is absent.
- `08-pipeline` — Applicants for the Backend vacancy with their stages. Phone
  numbers and CVs are shown here, and that is correct: an application is an
  entitlement to contact (the client's decision, 2026-08-20).

## Worth a look before uploading

- `02-vacancy` — the seeded description says the job will "own the
  integrations with Payme and CLICK". That is a job description, not a payment
  offer, and Guideline 3.1.1 is about paying for digital goods; but the Top up
  message dropped the same two names for App Review on 2026-11-27. Changing it
  means editing the vacancy in `headhunter-backend`'s demo seed and re-running.
- `08-pipeline` — the summary card at the top is narrower than the cards below
  it and sits centred. The vacancy feed's empty state does the same: the card
  shrinks to its text instead of taking the column's width. A layout defect,
  not a data one.
- `05-chat` — the message times are the moment the runner seeded them (00:13
  here), which reads oddly beside 9:41. Harmless.
- `06-employer-home`, `6.3-inch/ru` — "Активные вакансии" and "Открытых мест"
  run into each other: the three figures share the width with no gap, and the
  Russian labels are the longest. A layout defect on the narrower screen.
- `06-employer-home`, every set — the status bar is dark on the navy header,
  so the clock and icons are hard to see. The screen does not ask iOS for a
  light status bar. A defect in the app, not in the capture.
