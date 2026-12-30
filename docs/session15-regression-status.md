# Session15: Regression og forkert releasegrundlag

## Status og stopregel

`session15-rytter-v1` på commit `f5b7ab65274aa72c47f79c0b9124bd001d19905d` er defekt og må ikke bruges. Destinationskommandoerne med scriptrevision `c3985521bb8f804e416e06220f7d9c48acf19a3b` og `34cc3ccd169d0e73bb75dc58c6a8a8cd4765c0fc` er trukket tilbage. En erstattet udgivelse må først oprettes efter integration og fornyet validering.

Orkestratoren har valgt fuld integration af PR14 og PR15 i PR16. De oprindelige PR-grene ændres ikke.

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

PR15 ændrer den synlige model og styreentiteten til `dragemod_drage.b3d` og `dragemod_drage.png`. Den rettede model flytter inderste membranhjørner udad og dæmper vingens rotationsudsving. Teksturen gør de tre halvtransparente tekler fuldt transparente.

PR14 indeholder allerede et rytteranker på den synlige models `body`-knogle. PR16s tidligere ankerændring og kandidatmåling er derfor udført på et ældre grundlag og må ikke overføres ukritisk.

## Integrationsplan

1. Integrér PR14 som grundlag for gang, rotation, identitet og eksisterende ryttervedhæftning.
2. Integrér PR15s model og tekstur uden at erstatte PR14s bevægelses- og identitetslogik.
3. Bevar PR14s målte `gait.rider_offset`, indtil en ny måling på det integrerede grundlag viser noget andet. Den gamle kandidat `(−0,5, −1,25, −3,6)` er ikke automatisk gyldig.
4. Kør numeriske modelkontroller, enheds- og integrationsafprøvninger samt visuelle serier for gang, flyvning, genindlogging og rytter.
5. Opdatér destinationsscript og dokumentation til en ny tagget udgivelse først efter grønne kontroller.
6. Kræv ny destinationsbekræftelse før regressionen lukkes.

## Nuværende afgrænsning

Integrationen er ikke gennemført, og ingen ny destinationskommando er godkendt. De tidligere lokale billeder og målinger dokumenterer kun deres egne commits og kan ikke bruges som bevis for den integrerede version.
