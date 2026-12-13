# README screenshots · 0.8.0

All nine images are unedited PNG captures from the [0.8.0 Web Player](https://github.com/woodk123/lcs-underground-edition/releases/tag/underground-v0.8.0) on the Release channel, built from `a4a9aaca64a15ec3b534342bcc0b310eb1f8b7fd`. The loaded `main.dart.js` SHA-256 was `bcf20606a6dca041d50066ea0db6a9c055533897f7020b58beb4bb827ab3525a`.

The scenes come from separate disposable browser campaigns. Follow the [browser review setup](../TESTING.md#browser-regressions) with the extracted release web directory and the hash above. Each helper lives in `scripts/`. Portraits, maps, encounters and outcomes can vary.

| Image | Capture and setup |
|---|---|
| [Cover](cover.png) | `screen_browser_review.mjs`, title with empty browser storage. |
| [Founder](founder.png) | `creation_browser_review.mjs`, manual founder portrait gallery before choosing a face. |
| [Headquarters](headquarters.png), [activism](activism.png), [network](network.png), [agenda](agenda.png) | `screen_browser_review.mjs`, respectively headquarters, Orders → Activism, Network and Agenda. The bundled Felix save has a parked Jeep, cleared charges, heat and orders, and prepared press stories. No car is assigned to the squad. |
| [Police station](police-station-combat.png) | `mission_browser_review.mjs --only operation` with an extra capture after the combat reports, before retreat. At 1280 × 800, zoom in five steps and move the pointer off the controls. The Felix copy starts with charges, heat and orders cleared. The encounter and injuries occurred during play. |
| [Pursuit](pursuit.png) | `car_chase_browser_review.mjs --only fight`, after the first exchange in an actual pursuit at 150% reading size. The helper adds an experienced driver from the bundled EQ campaign and supplies equipment. The vehicle, pursuit and outcome arise in play. |
| [Injury dossier](injury-dossier.png) | `injury_browser_review.mjs`, desktop medical plate. The helper prepares Chaz’s wounds, blood loss and collapsed lung independently of the police-station scene. |
