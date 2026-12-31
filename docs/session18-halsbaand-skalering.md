# Session18: Halsbåndets målte skalering

## Afgørelse

Session16s visuelle accept af halsbåndets egen skala 3 er tilbagetrukket. De efterfølgende destinationsobservationer og Session18s direkte billedkontrol viser en løs rektangulær ramme ved store skalaer.

Produktionskandidaten bruger nu egen `visual_size = {x = 1.25, y = 1.25, z = 1.25}`. Den synlige dragemodel bruger skala 3 på hver akse, så den registrerede effektive skalering er 3,75. Kandidaten er accepteret i den lokale testramme. Den nonstokastiske instans har efterfølgende godkendt visuelt alt for version `d1898a2443df119bcd000e9b9c3eb29d6f51e891`; den samlede destinationsafgørelse og dens bevisafgrænsning er registreret i [Session18s destinationsgodkendelse](session18-destinationsgodkendelse.md).

## Proveniens

- Implementering: `d1898a2443df119bcd000e9b9c3eb29d6f51e891` med arkiv fra codeload og SHA-256 `1c9a390dcf632578fecd1da5d3663caadf63fba38d0532023060404ec6e11130`.
- Destinationsscript: `a3d3286340b9360b0bae9b8dd4d43f577c13cad9` med SHA-256 `89854e59420b5c538ac9b8bf11d4210258bca797b76eb866af0c208474b89dee`.
- Grundlag: PR #17-head `8e2b2209aedc26fa56ebc71bc8bafdd55078f584` med de ændringer, som dette checkpoint dokumenterer.
- Luanti: 5.18.1-3 anylinux x86_64 med arkivkontrolsum kontrolleret af testrammen.
- VoxeLibre: `4492ce6ff8d856daa4567abe2ea689f4e7a39842` med arkivkontrolsum kontrolleret af testrammen.
- `models/dragemod_halsbaand.obj`: SHA-256 `448685db5cb6a7f5b07c94613c10c71ab9d0a9dd8fdbe518ab433dc5a7dfb725`.
- `textures/dragemod_halsbaand.png`: SHA-256 `4ff6ab670a58c14270e034e2090d9a432caa263a14e0a25785386b0c12f880b5`.
- `textures/dragemod_sadel.png`: SHA-256 `533636a1b8604e02c87e8cd72490dc3e5d483368fed9e50218424534c0441855`.

Skalereglen er kontrolleret mod Luanti i commit `d4692a50d06084b2ad422a8c6b050693563225af` i [GenericCAO::updateAttachments](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/src/client/content_cao.cpp) og [AnimatedMeshSceneNode::addJoints](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/irr/src/AnimatedMeshSceneNode.cpp). Halsbåndets matrixknude sættes under det valgte led, mens både drage og halsbånd har egen meshskalering:

```text
effektiv halsbåndsskalering = dragemodellens visual_size × halsbåndets visual_size
```

Formlen beskriver scenegrafen, men er ikke alene et pasformsbevis. Den endelige værdi er valgt efter visuelle kandidatmålinger.

## Numerisk måling

Den aktuelle produktionsmodel er aflæst med `tests/model/b3d_model.py`. Alle 48 meshhjørner med vægt 1,0 til `neck1` er transformeret til knoglens lokale koordinatsystem i neutralstillingen. Grænserne i modelenheder er:

| Akse | Minimum | Maximum |
| --- | ---: | ---: |
| X | −1,013624 | 0,986376 |
| Y | 0,125078 | 2,125078 |
| Z | −1,703567 | 1,095151 |

Disse grænser dokumenterer geometriens udgangspunkt. De bruges ikke til at vælge en skala alene ud fra OBJ’ets nominelle mål.

## Resurselet kandidatserie

Testrammen kan nu ændre halsbåndets egen skala mellem optagelser uden at genstarte klienten. En serie bruger præcist ét kamera, ingen gangfaser og højst fire kandidater. Kamera, drage, neutralstilling, belysning og tekstur holdes fast. `umask 077` begrænser midlertidige originaler og logge til ejeradgang.

Eksempel på den anvendte kandidatform:

```sh
DRAGEMOD_VISUAL_SADDLE=1 \
DRAGEMOD_VISUAL_COLLAR_SCALES='1 1.25 1.375 1.5' \
DRAGEMOD_VISUAL_VIEWS=threequarter \
DRAGEMOD_VISUAL_PHASES='' \
sh tests/visual/run.sh
```

| Egen skala | Effektiv skala | Direkte observation |
| ---: | ---: | --- |
| 1 | 3,000 | Lille, indlejret vinkelformet markering |
| 1,25 | 3,750 | Tætteste omsluttende krave i serien; valgt kandidat |
| 1,375 | 4,125 | Begyndende frigang og rektangulær ramme |
| 1,5 | 4,500 | Tydelig løs rektangulær ramme; forkastet |

[Kontaktarket](session18-halsbaand-kandidater-kontaktark.png) er 640×480. Læseretningen er 1, 1,25, 1,375 og 1,5 fra venstre mod højre og derefter næste række. Dets SHA-256 er `9cba4addc2fd7f22201db1c6b9012b7c53ba9cc93549a514b5d4bf89a592bee7`; [manifestet](session18-halsbaand-kandidater-kontaktark-manifest.json) har SHA-256 `1e776154b426732423585e785b6e8dd3c12d240e9ec0069cdf20b8160bae2ae7` og registrerer alle fire originalers kontrolsummer og placeringer.

Tidligere observationer af skala 2 og 3 forbliver forkastet. Nye store billedserier er ikke optaget for at genbekræfte dem.

## Produktionskontrol uden overstyring

Efter ændringen af `init.lua` er standardtilstanden kontrolleret uden `DRAGEMOD_VISUAL_COLLAR_SCALES`:

```sh
DRAGEMOD_VISUAL_SADDLE=1 \
DRAGEMOD_VISUAL_VIEWS='threequarter rear' \
DRAGEMOD_VISUAL_PHASES='' \
sh tests/visual/run.sh
```

| Afledt fil | SHA-256 |
| --- | --- |
| [Trekvart med produktionsskala 1,25](session18-halsbaand-produktion-trekvart.png) | `4954ddca28c5163fe5069fc704067e8bbdb27b812cd6f15bf05d4d98283047b8` |
| [Bagvisning med produktionsskala 1,25](session18-halsbaand-produktion-bag.png) | `d7ac4f541b420b4b1c1ee5589166e93a12257f09b027afdc2ac67df7154592a6` |

[Trekvartmanifestet](session18-halsbaand-produktion-trekvart-manifest.json) har SHA-256 `094721a6277344f4ada73c330075c86b24132f7bfdf22023ff5399b7ef20e871`. [Bagmanifestet](session18-halsbaand-produktion-bag-manifest.json) har SHA-256 `f940171e797530d297eeb3784aa7f5f83b781f714cd4db199298044d9cc4cf13`.

Begge udsnit er 360×280 og bruger samme kildekoordinater `(340,220)` uden skalering. Trekvartudsnittet viser den valgte krave. Bagudsnittet viser ingen guld stribe gennem ryggen. Halsbåndet er skjult af kroppen i bagvisningen, så fuld ringslutning bagfra er ikke bevist.

Originalerne ligger uden for depotet under bevisidentifikation `dragemod-session18-collar-CIP38j` med mappeadgang 700 og filadgang 600. Kun afledte billeder og manifester er kopieret til depotet.

## Verifikation

- `lua5.1 tests/run.lua`: 50 afprøvninger bestået, inklusive egen skala 1,25 og effektiv skala 3,75.
- Kandidatserierne bestod PNG-, positions-, tekstur- og skalamarkørkontrol. Den effektive skala blev registreret som 3,000, 3,750, 4,125 og 4,500 for de fire arkiverede kandidater.
- Den separate serie med skala 2 og 3 bestod teknisk kontrol og viste effektive skalaer 6 og 9.
- Produktionskørslen uden overstyring bestod med ét neutralt billede fra trekvart og ét fra bagvisning.
- Den første bagvalidering manglede `--views` i scriptkaldet. Årsagen er rettet, og hele bagserien er genkørt med bestået fuldstændig validering.
- `python3 tests/model/collar_geometry.py models/dragemod_drage.b3d models/dragemod_halsbaand.obj init.lua`: 48 halshjørner, OBJ-kontrolsum samt egen og effektiv skalering bestået. Målingen er permanent gentagelig og kaldes fra `tests/model/run.sh`.
- `sh tests/model/run.sh`: numerisk B3D-, vinge-, selectionbox- og gangvalidering bestået.
- `sh tests/install_test.sh`, `sh tests/test_af_dragemodifikation_til_voxelibre_paa_fedora_silverblue.sh` og `sh tests/test_af_dragemod_automatisk.sh`: bestået.
- Ni tests af billedanalyse, 13 tests af grundlag og syv tests af preflight samt offline grundlagskontrol: bestået.
- `sh tests/integration/run.sh`: to integrationssessioner med automatisk klient bestået, inklusive startdragens egen og effektive halsbåndsskalering.
- Lua- og skalsyntaks, Pythonkompilering og `git diff --check` er bestået.

CI for implementering og destinationsscripts bestod på head `469e09406cf17db8b24d3c8f6dfb7f28ea547445`: [pushkørsel 53045630574](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/53045630574) og [PR-kørsel 53045635163](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/53045635163). Begge omfattede nær, fjern og opgraderet genindlogging. En efterfølgende indskrivning ændrer kun denne status og ingen programmel- eller scriptfiler. Implementeringens commitidentifikator, installationsarkivets kontrolsum og destinationsscriptets revision er fastlåst ovenfor. Den samlede kommando og acceptkriterierne findes i [destinationsvejledningen](session18-destination-validering.md).

## Afsluttet status

- Den nonstokastiske instans har godkendt visuelt alt for den fastlåste version `d1898a2443df119bcd000e9b9c3eb29d6f51e891`.
- Den samlede afgørelse lukker også de øvrige registrerede visuelle emner for denne version uden at tilføje nye separate billedobservationer.
- Pull request #17 er ikke længere blokeret af destinationsvalidering eller visuelle restpunkter. Den separate preflight for Vibe app-serveren er ikke omfattet af den visuelle godkendelse.
- Afgørelsens bevisafgrænsning findes i [Session18s destinationsgodkendelse](session18-destinationsgodkendelse.md).
