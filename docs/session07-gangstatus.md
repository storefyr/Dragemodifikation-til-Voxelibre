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
| Laveste forsålhøjde (`hand.right`) | 2,7602 | 2,760169 |
| Højeste forsålhøjde (`hand.left`) | 2,7890 | 2,788978 |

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

## Afklaret skala og attach-offset

Den fastlåste Luanti-kilde afgør enhedsomregningen uden pixelgæt:

- `src/constants.h` definerer `BS = 10.0f`: 10 interne Irrlight-enheder svarer til én spilblok.
- `ObjectRef::l_set_attach` og `UnitSAO::generateUpdateAttachmentCommand` sender attach-offset uændret. Offsettet er derfor i interne enheder, ikke i blokke.
- `GenericCAO::updateAttachments` placerer barnets matrixnode under forælderens scenenode med det uændrede offset. Den synlige dragemodels egen `visual_size` ligger på den underliggende meshnode og skalerer derfor ikke attach-offsettet.
- Repoets styrentitet har `visual_size = 1`, mens den synlige model har `visual_size = 3`.

For en vertex uden knogleattach er sammenhængen dermed:

```text
verden_Y_i_blokke = forælder_Y + attach_offset / 10 + 3 × rå_Y / 10
attach_offset_ved_jordkontakt = -3 × råt_meshminimum
```

Session05s offset -2,72 svarer til neutralstillingens rå minimum ved skala 1. Ved repoets faktiske skala 3 er det korrekte neutraloffset **-8,147606 interne enheder**, svarende til -0,814761 blokke. Session06s sammenligning af rå enheder ganget med `visual_size` direkte med blokke manglede faktoren `BS = 10` og forklarer de mikroskopiske måledrager. Den tidligere foreslåede gangoffset -4,1 skal på samme måde omregnes og må ikke overføres uændret.

## Genereret gangcyklus

`tests/model/generate_gait.py` bruger vingekandidat C og numerisk IK for hver bens tre knogler. Sålernes fire unikke bundhjørner styres mod et vandret plan. Diagonalen er venstre forben + højre bagben mod højre forben + venstre bagben. Hver løsning starter fra forrige stilling, og hele cyklussen gennemløbes tre gange for at undgå forskellige IK-grene ved lukningen.

Den numerisk godkendte version i `gait.lua` har:

- 64 uafhængigt løste stillinger plus lukket sløjfe og 32 udtagne nøgler.
- Skridtlængde 1,0 rå enhed = 0,3 blok ved `visual_size = 3`.
- Svingløft 0,5 rå enhed og fælles planlagt sålhøjde 2,888978 rå enheder.
- Største sålcenterfejl efter interpolation: 0,018167 rå enheder.
- Største sålhældning efter interpolation: 0,005824 rå enheder.
- Største vinkelspring mellem nabonøgler: 9,133°.
- Meshminimum 2,708453 fra `leg.middle.left`, som også er den kendte laveste del i neutralmodellen.
- Attach-offset -8,125360 interne enheder og målt sålafstand 0,054158 blok.

`sh tests/model/run.sh` kontrollerer både den numeriske grundmodel og at `gait.lua` kan genskabes deterministisk med `--check`. Den visuelle kontrol og selve implementeringen i `init.lua` er endnu ikke udført; de korte skridt skal især bedømmes for fodslæb og naturlig rytme.
