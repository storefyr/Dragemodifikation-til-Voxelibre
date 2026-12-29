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
- Lua- og skalsyntaks samt `git diff --check` bestod.

## Åbne punkter

- Den kontinuerlige visuelle bevægelsesserie blev afbrudt før et resultat forelå og skal køres igen med `MOTION_PHASE_RATE = 0.12`.
- Flyveserien skal køres igen mod den nye gangfil, selv om flyveanimationen ikke er ændret.
- Tredjepersonskameraerne står fortsat for tæt på spillerfiguren. Kameraoffsets må ikke forveksles med det bekræftede rytteroffset.
- Flimmer ved maksimal opstigning er fortsat ikke årsagsisoleret. Flyvehastigheden må ikke sænkes uden en ny mekanismemåling.
- Egentlig geometrisk klipning på destinationsmaskinellet er ikke udelukket efter belysningsrettelsen.
- Det manuelle afprøvningsskript peger stadig på ældre commit `d9692a4c5457dd7e232851e7d64a4922e95cd1bf` og skal først opdateres efter den endelige spillogikcommit.
- Pull request #14 forbliver et udkast indtil manuel afprøvning er gennemført.
