# Session05 gangstatus

Dette er en arbejdsindskrivning for den afbrudte forbedring af dragegang. Målingerne er bevaret her, fordi de midlertidige analysefiler ikke er en del af depotet.

## Modelkilde og koordinater

- VoxeLibre-commit: `4492ce6ff8d856daa4567abe2ea689f4e7a39842`.
- Model: `mods/ENTITIES/mobs_mc/models/mobs_mc_dragon.b3d`.
- Modellens SHA-256: `5bbe6097d1e825bb9b37af3d3703a048540254ea52bf14c7af46fd91316b3a51`.
- Kilde-URL: `https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/4492ce6ff8d856daa4567abe2ea689f4e7a39842/mods/ENTITIES/mobs_mc/models/mobs_mc_dragon.b3d`.
- Jordstillingen fryser frame 1. Modellens op-akse er Y, og hovedet peger langs positiv Z.
- B3D-kvaternioner skal konjugeres i den numeriske model for at få led og vertexvægte til at ligge på samme kropsdele.
- Kun positive knoglevægte skal medtages. Modellen har 1.856 hjørner, og hver vertex har vægtsum 1.
- Luanti bruger 1 attach-enhed pr. målt B3D-enhed for denne modelopsætning. Et attach-offset på `-2,72` placerer den validerede neutralstillings såler på jordplanet.

## Visuelt valideret neutralstilling

Sidebilledet viser vandret krop, løftet hals, vandret hoved, vandret hale og fødder på platformen. Vinklerne er relative knogleoverstyringer i grader.

| Knogle | X | Y | Z |
| --- | ---: | ---: | ---: |
| `body` | 0 | 0 | 0 |
| `neck1` | -35 | 0 | 0 |
| `head` | 35 | 0 | 0 |
| `tail1` | 0 | 0 | 0 |
| `arm.upper.left` | 61,57423 | -0,05461 | -0,10235 |
| `arm.middle.left` | -18,58475 | -0,21943 | -0,74172 |
| `hand.left` | 47,42486 | 0,35914 | 1,44131 |
| `arm.upper.right` | 61,57423 | 0,05461 | 0,10235 |
| `arm.middle.right` | -18,58475 | 0,21943 | 0,74172 |
| `hand.right` | 47,42486 | -0,35914 | -1,44131 |
| `leg.upper.left` | 23,02370 | -43,40875 | -16,26044 |
| `leg.middle.left` | 60,00000 | 29,92536 | -54,41504 |
| `foot.left` | -14,15170 | 37,58786 | -64,61183 |
| `leg.upper.right` | 23,02370 | 43,40875 | 16,26044 |
| `leg.middle.right` | 60,00000 | -29,92536 | 54,41504 |
| `foot.right` | -14,15170 | -37,58786 | 64,61183 |

De målte sålhøjder ligger mellem 2,7602 og 2,7890 modelenheder. Hele meshens laveste punkt er 2,7159 og stammer fra en afrunding på et bagben. Halsens hovedknogle når 18,7901 i Y, og halen forbliver vandret omkring 14,3205.

![Visuelt valideret neutralstilling](session05-neutral.png)

## Vingekandidater til visuel sammenligning

Den nuværende foldning er ikke brugbar under neutralstilling: Vingespidserne når Y = -2,4333, mens fødderne ligger omkring Y = 2,7. Følgende kandidater er numerisk målt over fodhøjde, men endnu ikke visuelt valideret. Højre side bruger samme X-vinkel og modsat fortegn på Y og Z.

| Kandidat | `wingbone1left` X/Y/Z | `wingbone2left` X/Y/Z | Laveste Y | Største absolutte X |
| --- | --- | --- | ---: | ---: |
| A | -2,83532 / -5,71907 / 114,70081 | 85,71068 / -153,30936 / 154,03973 | 4,8553 | 3,0563 |
| B | 103,31920 / 165,95838 / 102,37245 | -161,13435 / -142,17581 / 41,05886 | 3,7991 | 5,1461 |
| C | -59,65056 / 29,28398 / -76,72062 | 89,75625 / 88,94553 / -94,59124 | 4,5395 | 7,8531 |
| D | -84,35256 / 8,36327 / -74,77486 | -174,63569 / -159,76028 / -4,23706 | 3,7997 | 3,9134 |

Kandidat A har et lavt krydsende led og må ikke vælges alene ud fra den smalleste mesh. Kandidat B–D skal sammenlignes visuelt med særlig vægt på leddenes retning og vingernes krydsning.

## Resterende arbejde

- Sammenlign vingekandidaterne i Luanti og vælg en foldning.
- Implementér diagonal gangcyklus med svingfase og stancefase for hvert ben.
- Bevar fodkontakt og frihøjde for hale og vinger gennem hele cyklussen.
- Tilpas skridtfrekvens til fart uden at ændre skridtlængde ukontrolleret.
- Opdatér enheds- og integrationstests, dokumentation og rytteroffset efter den endelige stilling.
- Kør syntaks, enhedsafprøvninger, installationstests, reelle Luanti-sessioner og visuelle kontroller.
