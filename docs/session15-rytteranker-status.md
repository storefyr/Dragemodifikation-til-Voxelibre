# Session15: Rytteranker og metodikforfining

## Status

Den tekniske årsag til manglende lodret rytterfølge er ændret. Den nye måling i bodyknoglens lokale rum viser en konstant positiv modelafstand på 0,050406 blokke for benene i flyvebilleder 5 og 15 og dokumenterer, at den tidligere billedafhængige afvigelse kom fra et skiftende referencepunkt. Det [andet visuelle checkpoint](session15-rytter-kandidat2-status.md) har accepteret den afgrænsede synlige kontakt for den forbedrede kandidat, som nu er overført til produktionen. Destinationsmaskinellet er ikke valideret. Se [Session15s sædemåling](session15-rytter-saedemaaling.md) og [visuelle rytterstatus](session15-rytter-visuel-status.md). Vingeobservationerne, halekollisionerne og de terrestriske stillinger er ikke ændret af dette arbejde.

Udgangspunktet er PR16 commit `bf671d4ca29225b105b9a926feaa64f59e95fab7` på `main` commit `e9a0264a0283f8bf586860ba180a8734e2966e09`. Pull request 14 og 15 er kun læst som proveniens og ikke ændret.

## Numerisk diagnose

Den tidligere kæde var spiller → rytteranker → styreentitet med faste højdeoffsets. Den synlige model var en separat vedhæftet entitet med egen animation. En fast forbindelse til styreentiteten kunne derfor ikke arve body-knoglens animation.

Den nye kæde er spiller → rytteranker → synlig models `body`-knogle. Spillerens lokale offset er nul. Ankerets fulde parent-, bone-, positions- og rotationstupel kontrolleres ved opdatering, så en gammel eller beskadiget vedhæftning genoprettes uden gentagne spilleropdateringer.

## Modelmåling

Målingen bruger den fastlåste [VoxeLibre-model](https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/4492ce6ff8d856daa4567abe2ea689f4e7a39842/mods/ENTITIES/mobs_mc/models/mobs_mc_dragon.b3d), den skrivebeskyttet [B3D-måler fra PR14](https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/f7668b4a02f4a49eeb22b171887d78422878a144/tests/model/b3d_model.py) og Luanti 5.18.1 commit `d4692a50d06084b2ad422a8c6b050693563225af`.

Motorens [vedhæftningsopdatering](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/src/client/content_cao.cpp), [jointnode](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/irr/include/BoneSceneNode.h) og [transformmatrix](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/irr/include/Transform.h) viser, at position og rotation er lokale for jointnoden. Body-hvilens quaternion svarer til +90° i matrixens Euler-konvention, så ankerets −90° ophæver hvilerotationen.

For hver kandidat beregnes den faktiske position:

```text
anker = matrix_transform(body_global, (0, 0, -offset))
afvigelse_blokke = (anker_y - målt_ryg_y) × 3 / 10
```

Faktor 3 er modellens `visual_size`, og faktor 1/10 følger Luantis dokumentation for relative vedhæftningspositioner. Positive værdier ligger over den målte ryg, negative under. Gangstillingen bruger body-rotation 30°. Alle 21 flyvebilleder fra 0 til 20 indgår.

| Offset | Største absolutte afvigelse | Middelfejl | Værste stilling |
| --- | ---: | ---: | --- |
| 3,433373 | 0,315625 blok | 0,092460 blok | Flyvebillede 5 |
| **3,6** | **0,265846 blok** | **0,103242 blok** | **Flyvebillede 5** |
| 3,8 | 0,262559 blok | 0,123021 blok | Gang |
| 4,0 | 0,314521 blok | 0,150985 blok | Gang |

Forskydningen 3,6 blev oprindeligt valgt som kompromis. Forskydningen 3,8 havde marginalt lavere maksimumsfejl, men højere middelfejl og større afvigelse i gangstillingen. Den efterfølgende måling i bodyknoglens lokale rum har dokumenteret, at referencepunktet skiftede under rotation. Kandidattabellen og de følgende værdier for den vertikale verdenskoordinat er derfor kun historiske og ikke bevis for, at 3,6 er optimal. Se [Session15s sædemåling](session15-rytter-saedemaaling.md).

### Historiske målinger for forskydning 3,6

| Stilling | Anker minus ryg | Body-leddets lodrette ændring |
| --- | ---: | ---: |
| Gang | +0,210598 blok | 0,000000 blok |
| Flyvebillede 0 | +0,049988 blok | 0,000000 blok |
| Flyvebillede 5 | −0,265846 blok | +0,550424 blok |
| Flyvebillede 10 | +0,049988 blok | 0,000000 blok |
| Flyvebillede 15 | +0,077433 blok | −0,348602 blok |
| Flyvebillede 20 | +0,049988 blok | 0,000000 blok |

Disse historiske værdier kan ikke bruges som sædekontaktsbevis, fordi referencepunktet ikke var fast. Den nye måling viser, at ankeret og bodygeometrien har en konstant lokal relation mellem flyvebilleder 5 og 15. Den tidligere billedafhængige afvigelse er derfor ikke understøttet som en lokal følgefejl.

## Implementeret ændring

- Rytterankeret bruger parent `dragemod:drage_visual`, bone `body`, position `(−0,5, −1,25, −3,6)` og rotation `(−90°, 0, 0)`.
- Spillerens position fra ankeret er `(0, 0, 0)` i både gang og flyvning.
- Kameraets øjenforskydninger er uændret: 20 under gang og 10 under flyvning.
- Ankerets `on_step` genkender både styreentiteten og den synlige models `_dragon`-reference.
- Ingen vinge-, gang-, svømme- eller flyvehastighedsparametre er ændret.

## Metodikforfining

1. Scenegrafmåling udføres før billedoptagelse. Parent, bone, position og rotation kan afgøre en teknisk hypotese uden billedtokens.
2. Den faktiske transformerede ankerposition måles. En forskel mellem to referencehøjder er ikke tilstrækkelig, når rotationen projicerer forskydningen.
3. Kandidater sammenlignes over hele den relevante animationsserie, ikke kun i neutral stilling.
4. En test, som gentager den samme konstant som produktionen, er ikke uafhængigt geometrisk bevis. Modelmåling og visuel validering skal supplere hinanden.
5. Billedrammen bruges kun til det resterende spørgsmål. Den numeriske iteration brugte nul destinationsbilleder, fordi målingen kunne afgrænse den tekniske årsag først. Den efterfølgende lokale billedrunde brugte ét kontaktark og to detaljer i original opløsning uden at ændre produktionskoden.
6. Optagelsens motiv, observatørberedskab og analysekvalitet valideres før billedbudgettet bruges. Højst to opsætningsforsøg tillades pr. checkpoint.
7. Et semantisk landemærke skal have samme identitet gennem hele serien. Verdens højeste Y må ikke skifte til et andet punkt under rotation; lokale knoglekoordinater og hele flader skal bruges til kontaktmåling.

## Verifikation og næste handling

Lokalt bestod 41 Lua-afprøvninger, ni billedanalyseafprøvninger, Lua-syntaks, VoxeLibre-integrationen med automatisk klient og `git diff --check`. Integrationen kontrollerede parent, bone, offset, modrotation og spillerens nuleoffset i den faktiske motor. Den nye sædemåling bestod grundvalidering af B3D, syntakskontrol og en fuldstændig kontrol af 4.320 fladepar.

Destinationsrelease `session15-rytter-v1` er fastlåst til commit `f5b7ab65274aa72c47f79c0b9124bd001d19905d` med arkiv-SHA-256 `a30d6832070f85edfa2a2ce30df8066f20671801909e96381e0511417c577bd3`. Arkivets installationsfiler og kreative testudvidelse er sammenlignet med arbejdstræet og matcher.

Den lokale billedrunde er dokumenteret i [Session15s visuelle rytterstatus](session15-rytter-visuel-status.md). Den efterfølgende [sædemåling](session15-rytter-saedemaaling.md) viser en konstant positiv modelafstand og en historisk referencefejl. [Kandidatstatussen](session15-rytter-kandidat-status.md) dokumenterer en strengt forbedret kandidat og en bestået funktionel motorintegration. Det [andet visuelle checkpoint](session15-rytter-kandidat2-status.md) har accepteret den afgrænsede synlige kontakt, og produktionsforskydningen er ændret. Destinationsvalidering med det nye fastlåste installationsarkiv forbliver et separat krav. Observationerne for vinger, halekollisioner og terrestriske stillinger kræver separate serier.
