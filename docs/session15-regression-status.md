# Session15: Regression og forkert releasegrundlag

## Status og stopregel

`session15-rytter-v1` på commit `f5b7ab65274aa72c47f79c0b9124bd001d19905d` er defekt og må ikke bruges. Destinationskommandoerne med scriptrevision `c3985521bb8f804e416e06220f7d9c48acf19a3b` og `34cc3ccd169d0e73bb75dc58c6a8a8cd4765c0fc` er trukket tilbage. Den gamle tag må ikke bruges eller slettes.

Orkestratoren har valgt fuld integration af PR14 og PR15 i PR16. De oprindelige PR-grene ændres ikke. Integrationen er gennemført lokalt i commit `5e2ff97e404d42962c5bfb72bcc1697bffe0a8e3` og `db7b3a798f88c8e0cf4751a51e70508bec779183`; modelkontrollerne er opdateret i `d8fb226457c4bb7d6792dda4ec7a3b37799058ee`.

Destinations- og CI-funktionerne er genpåført og valideret lokalt. `session15-rytter-v2` er oprettet på `d8fb226457c4bb7d6792dda4ec7a3b37799058ee`. Det hentede arkiv har SHA-256 `5e2429c8a5c7805cebfc3b5e5b660e8da7f4ed852e4de54b2380a52e7d62ad2e`, og hele arkivindholdet er sammenlignet med den validerede commit. Begge afprøvningsscripts er fastlåst til disse værdier i revision `e6280fd215931cda585701379cb1a7fea2dd91a6`. [Destinationsvejledningen](session15-destination-validering.md) angiver den kontrollerede scriptkommando og versionsstop før start. Regressionen lukkes først efter en ny destinationsbekræftelse.

## Destinationsobservation

Det vedhæftede billede hedder `regression f5b7ab65274aa72c47f79c0b9124bd001d19905d.jpg`, måler 1614×868 billedpunkter og har SHA-256 `29fffb3f66c48fe4a5ef326e86078aa765724b0b79bf867697ad70dfd4025d24`. Originalen er ikke kopieret til depotet.

Billedet viser to store dragelignende figurer med afvigende krops- og vingestillinger. Ingen rytter kan skelnes i den synlige opløsning. Billedet alene kan ikke afgøre, om figurerne er separate entiteter, gamle og nye modeller eller samme entitet fra forskellige visninger.

De rapporterede regressioner er:

- Løsrevet vingepixel.
- Vinger gennem ryggen.
- Deform gangart.

En entitetsdublet efter opgradering er en hypotese, ikke et bevist billedfund. Entitetsidentiteter, data fra verdenen og destinationslogge kræves for at afgøre den del.

## Konkrete versionsfejl

| Reference | Commit | Betydning |
| --- | --- | --- |
| Fælles udgangspunkt | `e9a0264a0283f8bf586860ba180a8734e2966e09` | `main` og fælles merge-base for PR14, PR15 og PR16 |
| Defekt udgivelse | `f5b7ab65274aa72c47f79c0b9124bd001d19905d` | `session15-rytter-v1`, bygget uden PR14 og PR15 |
| PR14 | `f7668b4a02f4a49eeb22b171887d78422878a144` | Målte gangnøgler, rotationsmesh, startdrageidentitet, migrering og body-anker |
| PR15 | `7a88aa4711a22fc1d2cc51bc7f7de8a3f283b507` | Rettet vingemodel og tekstur mod gennemtrængning og løsrevet pixel |

Versionsårsagen er dermed bekræftet: Den defekt udgivelse udelod både PR14s gang- og identitetsrettelser og PR15s rettede vingemodel. PR16 duplicerede desuden et body-anker, som PR14 allerede indeholdt.

I integrationen bruger den synlige model `dragemod_drage.b3d` og `dragemod_drage.png`. PR14s styreentitet med `models/dragemod_usynlig.obj`, `gait.rider_offset = 2.800000` og body-ankeret er bevaret. PR15s ældre controllerændring og den gamle rytterkandidat `(−0,5, −1,25, −3,6)` er ikke overført.

## Numerisk afgrænsning af PR15

Den integrerede model og tekstur er sammenlignet direkte med VoxeLibre-originalen fra commit `4492ce6ff8d856daa4567abe2ea689f4e7a39842`. Arkivets SHA-256 er `3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98`.

- Præcist de otte 0-baserede vertexindeks `49, 50, 58, 59, 574, 575, 581, 582` har ændret position. Det svarer til PR15s dokumenterede `V50, V49, V58, V59, V574, V575, V581, V582`. Alle øvrige vertexpositioner er uændrede.
- Inderste membranhjørner flyttes fra `X=∓0,736976/∓1,907699` til `∓2,8`. Y- og Z-koordinaterne er uændrede.
- Knoglenavne, hierarki, hvilestillinger, bind-positurer, positions- og skaleringsnøgler samt alle vertexvægte er uændrede. Kun rotationsnøglerne på `wingbone1left` og `wingbone1right` er ændrede. De svarer til 20 % dæmpning omkring frame 0 med maksimal komponentafvigelse på henholdsvis `0,000000040` og `0,000000057`.
- Rå `TRIS`-, `TEXS`- og `BONE`-chunkdata er uændrede. Flader, teksturkoordinater og knogle-vægtposter er dermed ikke ændret.
- Kroppens målinger er identiske med originalen. Ryggens maksimum Y er `16,419107`, og `rider_reference_offset` er uændret på `3,433373451`.
- Efter udpakning af originalens PNG-palette til RGBA er præcist tre tekler ændrede: `(112,42)`, `(32,88)` og `(127,88)`. De ændres fra `(94,64,79,51)` til `(0,0,0,0)`. Alle øvrige 65.533 RGBA-tekler er uændrede. Den målte udgangsalpha er altså 51, ikke 128.

Den numeriske kontrol viser derfor ingen skjult ændring af krop, ganggeometri eller rytterreference i PR15. Den kan ikke alene bevise den visuelle rytterkontakt under alle vingefaser.

## Validering på det integrerede grundlag

Følgende kontroller er bestået på commit `d8fb226457c4bb7d6792dda4ec7a3b37799058ee`:

- `lua5.1 tests/run.lua`: 48 afprøvninger bestået, 0 fejlede.
- `sh tests/model/run.sh`: numerisk B3D-validering, numerisk gangvalidering og reproducerbare gangdata bestået.
- `sh tests/install_test.sh` og begge scriptattrapper: bestået.
- `python3 tests/test_billedanalyse.py`: 9 afprøvninger bestået.
- Almindelig motorintegration, fjern genindlogging med afstand 200 og opgradering fra `d3b612133d565c6dd1507502ad7ab0297aa2c03c` med afstand 200: bestået.

Efter genpåføringen af destinationskontaktark, CI-billedanalyse og begrænsede fejllogge er hele den lette kontrolrække gentaget med bestået resultat. Destinationsmockens fem skærmbilleder bekræfter udvælgelse af højst fire kilder, SHA-256-manifest og filadgang 600 for alle fem originaler. Alle tre motorforløb er også gentaget sekventielt med bestået resultat. Integrationen ændrer ingen runtime-filer; ændringerne omfatter kun afprøvning, destinationsscript, CI og dokumentation.

De visuelle serier bruger ét kontaktark med højst fire kilder og højst to native detaljer pr. observation. Budgetterne er opbrugt; der oprettes ikke flere udsnit i disse serier.

| Observation | Resultat | Afledt kontaktark |
| --- | --- | --- |
| Flyvning | Accepteret: sammenhængende membran og vingerod uden tydelig fri spalte, ryggennemtrængning eller isoleret pixel | [Kontaktark](session15-integreret-flyvning-kontaktark.png), SHA-256 `5bf739bf50905dab06a8eea824cde5191ef8a820f4b9546507cafda047edd490` |
| Gang | Accepteret: sammenhængende hofte–ben–fod-kæder og fod nær eller i kontakt med underlaget uden tydelig forvredning | [Kontaktark](session15-integreret-gang-kontaktark.png), SHA-256 `ccc00af4a09b52b3ccb408e3cec5264e835bda0e59466b8f76b2327b2c945cd8` |
| Monteret flyvning | Delvist: frame 00, 05 og 10 viser en siddende rytter uden tydeligt svæv eller grov gennemtrængning. Frame 15 er uafklaret på grund af mørk vingokklusion | [Kontaktark](session15-integreret-rytter-kontaktark.png), SHA-256 `98b705b9503d0f885d97f0c3d79fb932298361e0c2d14c0182a9fded3246cf5c` |

For monteret flyvning viser markørerne for frame 00, 05, 10 og 15 samme spiller-, controller- og visualposition samt korrekt fastlåst frameområde og hastighed 0. Frame 15 kan ikke skelne okklusion fra reel fejlplacering og må ikke rapporteres som visuelt accepteret. De to eksisterende native rytterdetaljer er bevaret som [frame 05](session15-integreret-rytter-frame05.png) og [frame 15](session15-integreret-rytter-frame15.png).

## Efterfølgende B/D-kandidat

B/D er implementeret på `bacbe0a60f139f1251ab59d48b3887e0ce151a26` uden ændring af krop, bengangnøgler, controller eller rytteroffset. Det numeriske og native visuelle bagkryds er fjernet i neutral stilling, men kandidat har flere benkontaktpar end E/E i alle 257 gangstillinger. C/A har samme forværring. C/D er det eneste målte alternativ med nul bagtreff og færre krop- og benkontakter gennem hele cyklussen, men er ikke visuelt afprøvet. [B/D-checkpointet](session15-BD-checkpoint.md) dokumenterer billedbudget, native beviser og den åbne kandidatbeslutning. Regressionen og destinationskravet er ikke lukket, og v2-tag samt scriptpins er ikke flyttet.

## Resterende arbejde

1. Orkestratoren skal vælge C/D til et nyt visuelt checkpoint, tilbageføring til E/E eller bevarelse af B/D som uaccepteret kladde.
2. Overvåg push- og PR-CI og kræv ny destinationskørsel med billedbekræftelse før regressionslukning.
3. Genmål gamle `Elyra_Left`/`Elyra_Right` mod `tail1`-observationer på den integrerede model, før de bæres videre som aktuelle fejl.
