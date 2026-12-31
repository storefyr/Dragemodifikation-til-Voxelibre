# Forlænget dragegang

## Realisering

- Ganggeneratoren bruger nu rå skridtlængde 2,0, som svarer til `stride_blocks = 0.600000`.
- Der genereres 257 stillinger med 128 nøgler og to løsningsomgange. Svingløft er 0,5 og jordtillæg er 0,1.
- `ground_offset = -7.931878`. Vingekandidat E, rytteroffset 2,8 og den fælles `body`-vedhæftning er uændrede.
- Ved hastighed 6 og gangstyrke 1 er frekvensen nu 6 cyklusser pr. sekund mod tidligere 12. Ved hastighed 2,4 er frekvensen 2,4 cyklusser pr. sekund.
- Standardværdierne i `tests/model/generate_gait.py` og `tests/model/run.sh` svarer til den genererede `gait.lua`.

## Numerisk validering

| Kontrol | Grænse | Målt |
| --- | ---: | ---: |
| Største sålcenterfejl | højst 0,020000 | 0,011429 |
| Største sålspredning | højst 0,007500 | 0,005949 |
| Største vinkelspring | højst 15,000° | 7,354° |
| Sålfrigang | højst 0,075000 blokke | 0,073506 blokke |

Planlagt sålhøjde er 2,888978. Meshminimum er 2,643959 på `leg.middle.left`, så det laveste meshpunkt tilhører fortsat et ben.

## Gennemførte kontroller

- `lua5.1 tests/run.lua`: 43 afprøvninger bestået, 0 fejlede.
- `sh tests/model/run.sh`: numerisk validering og reproducerbar generering bestået.
- `DRAGEMOD_CACHE=/tmp/dragemod-session11-cache-e2b8c33 sh tests/integration/run.sh`: VoxeLibre-integration med automatisk klient bestået.
- Den faste visuelle serie bestod 27 komplette PNG-filer og alle 27 positionsmarkører med faserne 0, 16, 32, 48, 64, 80, 96 og 112.
- Den kontinuerlige visuelle bevægelsesserie bestod ni komplette PNG-filer og ni markører med `MOTION_PHASE_RATE = 0.12`. Tiden løb fra 1,015 til 24,980 sekunder, Z fra -1,378 til 1,498, og kameraet stod fast.
- Flyveserien bestod 27 komplette PNG-filer og 27 markører. Alle ni frames blev kontrolleret fra tre kameravinkler med præcise frameområder, animationshastighed 0 og faste positioner.
- Lua- og skalsyntaks samt `git diff --check` bestod.

## CI for checkpoint 2cd1ca9

- [Pushkørsel 52581079455](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52581079455): `success` efter 1 minut og 54 sekunder.
- [Pull request-kørsel 52581088737](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52581088737): `success` efter 2 minutter og 26 sekunder.
- Begge kørsler brugte commit `2cd1ca9af780b125271ca0b888b7c63519ea020d`.

## Åbne punkter

- Den automatiserede visuelle validering kontrollerer billedintegritet, positioner, faser og frameområder. Den erstatter ikke manuel destinationskontrol af de resterende observationer.
- Tredjepersonskameraerne har fået et separat bagudoffset på fem blokke. Måling og billedbevis ligger i `docs/session11-kamera-status.md`; den endelige afstand skal stadig bekræftes manuelt uden at ændre det bekræftede rytteroffset.
- Flimmer ved maksimal opstigning er fortsat ikke årsagsisoleret. Flyvehastigheden må ikke sænkes uden en ny mekanismemåling.
- Egentlig geometrisk klipning på destinationsmaskinellet er ikke udelukket efter belysningsrettelsen.
- Det manuelle afprøvningsskript er opdateret til `a4a1e19eb3dd4c553a81438e3f4bab5b2e75510c` med verificeret arkiv-SHA-256. Den fokuserede destinationskontrol beskrives i `docs/session11-fokuseret-afproevning.md`.
- Pull request #14 forbliver et udkast indtil manuel afprøvning er gennemført.
