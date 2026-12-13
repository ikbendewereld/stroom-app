# Stroom

Een kleine Mac-app om YouTube-livestreams te kijken of alleen te luisteren, zonder browser.

- Zenders toevoegen met een YouTube-link (livestream of kanaal)
- Wisselen tussen zenders
- Schakelen tussen **kijken** en **luisteren**; speelt door als het venster dicht is
- Bediening via de menubalk, mediatoetsen en sneltoetsen

## Downloaden

Download de nieuwste [Stroom.dmg](https://github.com/ikbendewereld/stroom-app/releases/latest/download/Stroom.dmg). Zie `scripts/LEES-MIJ.txt` voor de eerste keer openen
(de app is ad-hoc ondertekend, zonder Apple Developer-account).

## Bouwen

De app wordt automatisch gebouwd door GitHub Actions (`.github/workflows/build.yml`).
Lokaal: `brew install xcodegen && xcodegen generate && open Stroom.xcodeproj`.
