# Session16: Sadelmarkering og vingeobservation

## Status

- Den nonstokastiske instans rapporterer, at montering nu virker, når dragen har sadel. Beskeden om påkrævet sadel blev overset, fordi tydelige blå og grønne pile samtidig var synlige. Den tidligere kildeundersøgelse er lukket, fordi observationen ikke længere er aktuel; der er intet åbent pilepunkt.
- Sadlede og usadlede tæmmede drager kunne ikke skelnes visuelt. Halsbåndet bruger nu rød tekstur uden sadel og guldfarvet tekstur med sadel. Der er ikke tilføjet ny sadlegeometri.
- Den nonstokastiske instans rapporterer løsrevede vingerødder under flyvning, men foretrækker åbne mellemrum frem for vingeender gennem ryggen. De direkte målinger berettiger ikke en ny spekulativ geometriændring. C/D bevares derfor.
- Lokal validering er bestået. Destinationsvalidering af den endelige revision, rytter-frame 15, halen og det aerielle kompromis er stadig åben. Der er ikke oprettet et nyt versionsmærke.

## Observationsproveniens

Det uploadede billede `Løsrevede vinger.jpg` er på 27.483 bytes med SHA-256 `bdccdc834335a07d845e38eb6d77c60203e35992b2dbb5ed7aa5c657155c1aa2`. Det viser en rød halsring og himmelmellemrum på begge sider af kroppen. Billedet indeholder ingen fysisk sadlegeometri og ingen identificerbare blå eller grønne pile. Originalen er ikke kopieret til depotet.

Den tidligere visuelle pijleundersøgelse fandt ingen pile, markeringsbokse eller monteringsikoner med deaktiveret sigtekorn og grundlæggende fejlsøgning. Resultatet kan ikke bruges til at tilskrive pilene selectionboxen eller monteringsfunktionen. Den nonstokastiske instans har senere oplyst, at kilderne ikke længere er aktuelle. Den historiske observation bevares derfor kun som proveniens og ikke som et åbent arbejdspunkt.

## Sadelmarkering

`dragemod:drage_halsbaand` vælger tekstur ud fra dragens `_saddle`-værdi ved hver `on_step`:

| Tilstand | Tekstur | RGBA |
| --- | --- | --- |
| Tæmmet uden sadel | `dragemod_halsbaand.png` | Rød |
| Tæmmet med sadel | `dragemod_sadel.png` | `(255, 196, 0, 255)` |

Den nye guldtekstur er en 1×1 RGBA PNG på 70 bytes med SHA-256 `533636a1b8604e02c87e8cd72490dc3e5d483368fed9e50218424534c0441855`. Produktionsmodellens SHA-256 er uændret `23b50e5da87f87c4e5e7c921c784b6f344709c592107ee1c1b12e27debf8c6a6`.

## Begrænset visuel validering

Bevis-ID `dragemod-sadel-visual-W3ZjSX` omfatter to opsætninger og præcis fire originaler på 960×720: rød og guld i neutral stilling samt rød og guld i fase 00. Mapper har adgang 700, og originaler samt logge har adgang 600.

| Original | SHA-256 |
| --- | --- |
| Rød neutral | `ebdafe790823b1deadd503df57424f3d6966b73bbd35ffc6df9ce9b4621e9865` |
| Rød fase 00 | `819b62809b7726c9b22951bb56987f527870617e832af9ab821bf0d17fbc5e8c` |
| Guld neutral | `0c4a8837fc1a5520836c4fec3ec511fd3e18bca99d9d22191c2479f2e9556d61` |
| Guld fase 00 | `0280bdfd033d2c843d9d19111b23eb3c263f906b911eea6a3c76f129f799a2b2` |

[Kontaktarket](session16-sadel-kontaktark.png) er 640×480 med fire kilder i 320×240-felter. Læseretningen er rød neutral, guld neutral, rød fase 00 og guld fase 00. Dets SHA-256 er `0e223d26c989bfb8d2d43632ec2b02d32a1fe4910a31306f6df3d38bc7b49f2c`; [manifestet](session16-sadel-kontaktark-manifest.json) har SHA-256 `5a7c21a80d6b41661f0a1af657bbf2c4db9d45a2fdd9c895e8a080fd14c51d62`.

Den visuelle inspektion af kun det nedskalerede kontaktark viser samme påsatte ringplacering og tydelig farveforskel. En streng farvemåling af originalerne giver 110 markørbilledpunkter i hvert billede med samme afgrænsning `(543,357)–(556,378)`:

| Billeder | Målte farver |
| --- | --- |
| Rød neutral og fase 00 | 110 billedpunkter med `(255, 0, 0)` |
| Guld neutral og fase 00 | 102 billedpunkter med `(255, 196, 0)` og otte med `(255, 197, 0)` |

En sammenligning af rå billedpunkter mellem separate kørsler blev udtrykkeligt forkastet som lokaliseringsbevis. Himmel og belysning ændrede 405.274 billedpunkter i neutral og 405.482 billedpunkter i fase 00. Farvemålingen og teksturmarkørerne bruger derfor ikke denne differens som bevis.

Den visuelle test har nu `DRAGEMOD_VISUAL_SADDLE=1` som diagnostisk tilstand. Validatoren kontrollerer den faktiske tekstur i servermarkøren `DRAGEMOD_VISUAL_SADDLE`; begge tilstande bestod validering af PNG, markører og positioner.

## Aerielle vingemålinger

- Både den oprindelige model og produktionsmodellen har vingekontakt med kroppen i alle 21 flyvebilleder. Produktionsmodellens 40 kontaktpar i de fleste billeder mod oprindelig 76–92 beviser ikke i sig selv synlig løsrivelse.
- PR15 ændrede præcist hjørneindeks `49, 50, 58, 59, 574, 575, 581, 582`. Den største lokale forøgelse ved disse hjørner er målt i frame 09 ved indeks 49/59: afstand 0,006249 oprindeligt, 0,393233 i produktion og forøgelse 0,386984 rå enheder, cirka 0,116 blokke.
- Den største målte afstand ved de ændrede hjørner er ikke forøget: produktion 0,9217764485727136 i frame 15 ved indeks 58 mod oprindelig 1,0308709863225598 i frame 5 ved samme indeks.
- Det samlede antal vingetrekkanter er ikke brugt som løsrivelsesmål, fordi ydre membrantrekkanter naturligt ligger langt fra kroppen.

Beslutningen er at bevare C/D og dokumentere det observerede kompromis. Destinationen skal vurdere de synlige vingerødder uden at genindføre gennemtrængning af ryggen.

## Verifikation og rettet testafvigelse

- 50 Lua-afprøvninger, numerisk validering af B3D, selectionbox og vingegeometri samt deterministisk ganggenerering er bestået.
- Almindelig integration, fjern genindlogging med afstand 200 og opgradering fra `d3b612133d565c6dd1507502ad7ab0297aa2c03c` med afstand 200 er bestået.
- Integration kontrollerer guld på startdragen, rød efter tæmning uden sadel og guld efter sadelmontering. De modelspecifikke kontroller springes over på det bevidst gamle opgraderingsgrundlag.
- Første integrationskørsel afslørede, at de nye manuelle halsbåndskald manglede `dtime`, som VoxeLibres omslutning af tilbagekald kræver. Kaldene er rettet til `on_step(entity, 0)`; alle efterfølgende integrationskørsler er bestået.
- Billedanalyseafprøvninger, installation, destinationsattrap, automatisk attrap, skalsyntaks og `git diff --check` er bestået.

## Åbne destinationskrav

Den endelige fastlåste revision skal afprøve montering på både vinge og krop, afstigning, synlig rød/guld-forskel, aerielle vingerødder, rytterkontakt i frame 15 og halen. Budgettet er stadig højst fire destinationsskærmbilleder. Lokal validering og CI er ikke destinationsgodkendelse, og ingen udgivelse må registreres før resultaterne er vurderet.
