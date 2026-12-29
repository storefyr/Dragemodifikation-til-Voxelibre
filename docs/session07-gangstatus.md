# Session07 gangstatus

## Genbygget og valideret numerisk model

`tests/model/b3d_model.py` genbygger B3D-indlæsningen og Luantis skinning med Python-standardbiblioteket alene. `tests/model/run.sh` henter modellen fra den fastlåste VoxeLibre-commit med commit-SHA i raw-URL'en, verificerer SHA-256 og kører hårde valideringer.

Kildegrundlag:

- VoxeLibre: `4492ce6ff8d856daa4567abe2ea689f4e7a39842`.
- Luanti 5.18.1: `d4692a50d06084b2ad422a8c6b050693563225af`.
- Model-SHA-256: `5bbe6097d1e825bb9b37af3d3703a048540254ea52bf14c7af46fd91316b3a51`.
- Modellen har 40 knogler og 1.856 vertices. Alle normaliserede vertexvægter summerer til 1.

Kør valideringen med:

```sh
sh tests/model/run.sh
```

Følgende resultater er reproduceret:

| Måling | Session05 | Session07 |
| --- | ---: | ---: |
| Hele meshens minimum Y | 2,715869 | 2,715869 |
| `head` global Y | 18,790077 | 18,790077 |
| `tail1` global Y | 14,320489 | 14,320489 |
| Laveste forsohl (`hand.right`) | 2,7602 | 2,760169 |
| Højeste forsohl (`hand.left`) | 2,7890 | 2,788978 |

Vingekandidaterne måles på de 128 vertices, som domineres af en af de fire vingeknogler. Det reproducerer Session05s filter; hele meshens minimum forbliver benenes lavere punkt.

| Kandidat | Minimum Y | Største absolutte X |
| --- | ---: | ---: |
| A | 4,855360 | 3,056656 |
| B | 3,799165 | 5,146875 |
| C | 4,539495 | 7,863205 |
| D | 3,799701 | 3,913384 |

Session05s tabel angiver 7,8531 for kandidat Cs største absolutte X. Den autoritative genberegning giver 7,863205; de øvrige vingemål matcher inden for dokumentationens afrunding. Kandidat C er stadig det visuelt valgte udgangspunkt, men forskellen er bevaret her i stedet for at blive skjult.

## Matematiske konventioner

- Basisvertices transformeres med `NODE`-hierarkiets bindglobalmatrix under indlæsningen.
- Bind-inversmatrix bygges fra `NODE`-posituren, ikke fra animationsnøglerne.
- Jordstillingen evaluerer animationsframe 0, som svarer til B3D-frame 1.
- Relative rotationsoverstyringer følger `BoneOverride`, `BoneSceneNode` og `AnimatedMeshSceneNode` fra den fastlåste Luanti-kilde.
- Skinmatrix er animeret globalmatrix multipliceret med bind-inversmatrix efter Irrlights matrixkonvention.
- Op til fire positive vægte beholdes pr. vertex i filens oprindelige knoglerekkefølge og normaliseres derefter.

## Næste afgrænsede arbejde

Den effektive sammenhæng mellem rå modelkoordinater, `visual_size`, attach-offset og verdensenheder er stadig ikke empirisk afsluttet. Gangdata må ikke implementeres med Session05s rå offset -2,72 eller -4,1, før denne måling er færdig. Dernæst genereres 32 gangnøgler med kandidat C, diagonale benpar, flade såler og numerisk kontrol af hele meshen.
