# Session15: Sædemåling i bodyknoglen

## Resultat

De 120 punkter med udelukkende vægt på bodyknoglen har samme lokale koordinater i flyvebilleder 5 og 15. Den største lokale drift er `9,07×10⁻¹⁵` modelos enheder. Med spillerens `sit_mount`-stilling i billede 484 og den nuværende ankerforskydning `(0, 0, −3,6)` er minimumsafstandene til bodyknoglens trekantgeometri:

| Måling | Flyvebillede 5 | Flyvebillede 15 |
| --- | ---: | ---: |
| Ben | 0,050405845 blokke | 0,050405845 blokke |
| Krop | 0,232062447 blokke | 0,232062447 blokke |
| Lokal drift fra billede 5 | 0 | 9,07×10⁻¹⁵ modelos enheder |

Der er positiv afstand og ingen fladekrydsning i den ideelle modelstilling. Afstanden ændrer sig ikke mellem de to flyvebilleder. Resultatet understøtter derfor ikke en billedafhængig følgefejl i den nuværende vedhæftning, men det viser heller ikke kontakt i modelsammenligningen.

Produktionskoden og installationsarkivet er ikke ændret. Destinationsmaskinellets visuelle kontakt er stadig ikke valideret.

De maskinlesbare resultater og kildekontrollsummer findes i [sædemålingens manifest i JSON](session15-rytter-saedemaaling.json) med SHA-256 `d82d9ea48a9a7a1889a1db2d3e9a58692d66e7b81afb247441754f0b0ddaece6`.

## Kilder og konventioner

Målingen bruger VoxeLibre commit `4492ce6ff8d856daa4567abe2ea689f4e7a39842` og Luanti commit `d4692a50d06084b2ad422a8c6b050693563225af`:

- [Dragemodellen](https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/4492ce6ff8d856daa4567abe2ea689f4e7a39842/mods/ENTITIES/mobs_mc/models/mobs_mc_dragon.b3d), [mandlig spillermodel](https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/4492ce6ff8d856daa4567abe2ea689f4e7a39842/mods/ITEMS/mcl_armor/models/mcl_armor_character.b3d) og [kvindelig spillermodel](https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/4492ce6ff8d856daa4567abe2ea689f4e7a39842/mods/ITEMS/mcl_armor/models/mcl_armor_character_female.b3d).
- Den skrivebeskyttede [måler for B3D fra PR14](https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/f7668b4a02f4a49eeb22b171887d78422878a144/tests/model/b3d_model.py).
- VoxeLibres [monteringsfunktion](https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/4492ce6ff8d856daa4567abe2ea689f4e7a39842/mods/ENTITIES/mcl_mobs/mount.lua), som vælger `sit_mount`, og [spillermodellens animationsdefinition](https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/4492ce6ff8d856daa4567abe2ea689f4e7a39842/mods/ITEMS/mcl_armor/player.lua), som fastlægger stillingen til billede 484.
- Luantis [API for vedhæftning](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/doc/lua_api.md), [klientens vedhæftningsopdatering](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/src/client/content_cao.cpp), [indlæser for B3D](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/irr/src/CB3DMeshFileLoader.cpp) og [rotationsmatrix](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/irr/include/matrix4.h).

API'et angiver, at modelmål og relative vedhæftningspositioner er faktoren 10 i forhold til verdenspositioner. Dragens `visual_size = 3` giver derfor 0,3 blokke pr. modelos enhed, mens spillerens `visual_size = 1` giver 0,1 blokke. Spillerpunkter skaleres med 1/3, når de udtrykkes i bodyknoglens lokale enheder. Indlæseren for B3D trækker én fra filens billednummer, præcis som den anvendte måler.

## Metode

For hvert flyvebillede beregnes dragens punkter i bodyknoglens lokale rum:

```text
body_lokal = invers(body_global(billede)) × hudpunkt(billede)
```

Spillerens `sit_mount`-punkter transformeres gennem det nuværende anker:

```text
spiller_lokal = (0, 0, −3,6) + R_x(−90°) × (spillerpunkt(484) / 3)
afvigelse_blokke = minimumsafstand_mellem_trekantflader × 0,3
```

Ankerets rotationsmatrix er kontrolleret mod Luantis `setRotationDegrees`. Alle 120 punkter i bodyknoglen har udelukkende bodyvægt, og deres 60 trekanter indgår. Spillermodellerne har 216 trekanter hver; delmængden bruger 72 trekanter i benene og 24 i kroppen. Afstandsberegningen kontrollerer punkt mod flade, kant mod kant og kant gennem flade, så en positiv afstand ikke forveksles med en overset krydsning.

De nærmeste punkter for benmålingen er i begge billeder:

| Punkt | Lokal X | Lokal Y | Lokal Z |
| --- | ---: | ---: | ---: |
| Spiller | −0,284556190 | 2,503096964 | −3,580269741 |
| Drage | −0,202996233 | 2,503096963 | −3,433373451 |

Mandlige og kvindelige spillermodeller giver samme minimumsafstande.

## Korrektion af den tidligere modelmåling

Den tidligere måling brugte den højeste vertikale verdenskoordinat blandt punkter med dominant bodyvægt som rygreferencen. Det er ikke et fast semantisk sædepunkt under rotation:

- I billede 5 valgte den tidligere metode punkt 1602 med lokal position `(−0,202996, 11,519330, −3,433373)` i bodyknoglen. Sædeområdet ved ankeret ligger ved lokal Y `1,115379`. Målingen sammenlignede derfor forskellige steder på kroppen.
- I billede 15 indgik projektionen af den lokale koordinat Y i den vertikale verdenskoordinat. Den derved opståede ændring er ikke en ændring af den lokale sædeafstand.

De tidligere værdier `−0,265846` og `+0,077433` blokke er derfor ikke bevis for ændret sædekontakt. Den tidligere kandidattabel beholdes kun som historisk dokumentation i [rytterankerstatus](session15-rytteranker-status.md) og er ikke længere et bevis for, at forskydningen 3,6 er optimal.

## Verifikation

- Grundvalideringen af B3D bestod med 40 knogler, 1.856 dragepunkter og kontrollerede vægtsummer.
- Bodyknoglens og rodens skalering er `(1, 1, 1)` i begge billeder, så blokfaktoren 0,3 er uændret.
- Fladeindlæsningen fandt 928 trekanter i dragen, 60 i bodyknoglen og 216 i hver spillermodel.
- En fuldstændig beregning af alle 4.320 fladepar mellem ben og bodyknogle gav samme minimum, `0,168019482543921` modelos enheder, som den optimerede beregning.
- De rapporterede nærmeste punkter ligger på de registrerede trekanter, og alle målte minimumsafstande er positive.
- Syntakskontrollen af måleprogrammet bestod. Programmets SHA-256 er registreret i manifestet i JSON.
- Måleprogram og råresultat er bevaret under bevisidentifikation `dragemod-saedemaaling-kxKM0D` med mappeadgang 700. Der er ikke brugt nye billeder.

## Næste handling

Kandidatsøgningen og den funktionelle motorvalidering er dokumenteret i [Session15s kandidatstatus](session15-rytter-kandidat-status.md). Det [andet visuelle checkpoint](session15-rytter-kandidat2-status.md) har accepteret den afgrænsede synlige kontakt, og produktionsforskydningen er ændret til `(−0,5, −1,25, −3,6)`. Destinationsrelease `session15-rytter-v1` er fastlåst til commit `f5b7ab65274aa72c47f79c0b9124bd001d19905d`. De numeriske halekollisioner og destinationsvalideringen forbliver åbne krav.
