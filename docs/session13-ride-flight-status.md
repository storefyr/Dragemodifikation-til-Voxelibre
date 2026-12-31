# Monteret flyveserie for Session13

## Formål

Den eksterne flyveserie kunne ikke gengive destinationsmaskinellets nær visning af venstre skulder og ryg. Det visuelle testmod har derfor fået en selvstændig `ride-flight`-tilstand, som monterer spilleren før ni flyveframes fryses i tredjepersonskameraet.

Produktionens controller, model, rytteranker, kameraoffsets og FOV ændres ikke af testtilstanden.

## Afprøvet kommando

```sh
DRAGEMOD_VISUAL_RIDE_FLIGHT=1 DRAGEMOD_VISUAL_CAMERA_MODE=third sh tests/visual/run.sh
```

Resultatet var ni komplette 960×720 PNG-filer med gyldige CRC- og IEND-kontroller. Validatorens ni markører havde de forventede frameområder `00, 04, 05, 06, 10, 12, 15, 16, 20`, hastighed 0 og faste modelpositioner.

## Visuel observation

[Samlet kontaktark](session13-ride-flight-contact.jpg) viser frames i læserækkefølge:

```text
00  04  05
06  10  12
15  16  20
```

- Rytteren er stærkt beskåret, hvilket bekræfter behovet for en separat kameraundersøgelse.
- Vingegeometri dækker næsten hele billedet i frames 15 og 16. Dette er kameraokklusion og ikke i sig selv bevis for penetration gennem ryggen.
- Den inderste vings gennemtrængning af ryggen og den løsrevne sorte eller halvtransparente pixel kunne ikke afgørende identificeres fra denne vinkel.
- Fravær af et tydeligt artefakt i dette kontaktark modbeviser ikke destinationsobservationerne.

## Varieret blikretsning

Testmodet understøtter nu `DRAGEMOD_VISUAL_LOOK_HORIZONTAL` og `DRAGEMOD_VISUAL_LOOK_VERTICAL`. Produktionens controller, model, rytteranker, kameraoffsets og FOV ændres ikke af indstillingerne.

- [Bagvisning med faste kropudsnit](session13-rygmaerke-frames.jpg) viser det lille mærke formet som et L i frames 00, 04, 05, 06, 10 og 12. Mærkets placering følger kroppens halsbånd og ryglandmærker på tværs af frames, mens vingenes rødder ændrer stilling. Dette er ikke bevis for, at mærket følger vingen. Statiske billeder kan stadig ikke skelne en vinge gennem kroppen fra en separat tekstureret flade.
- [Modsat sidevisning](session13-ride-side-contact.jpg) har vingeokklusion i frames 12, 15 og 16. Okklusionen alene er ikke et bevis for rygpenetration.
- [Frontvisning](session13-ride-front-contact.jpg) domineres af spillermodellen og er ikke egnet til at afgøre de to vingeobservationer.

Destinationspixels, som følger venstre vinge, og den inderste vings gennemtrængning ved vingeslagets bund er derfor stadig ikke reproduceret entydigt. Ingen vingedata eller flyvehastighed er ændret.

## Relaterede kontroller

Genindlogningscheckpoint `8146cf77a1d49ec05f8996452a563107cfa6a24f` har grønne [push-](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52639329266) og [pull request-kørsler](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52639337716). Den monterede visuelle serie er kørt lokalt og er ikke en del af disse CI-jobs.

Kameraets Y-serie er dokumenteret separat i [Session13 kamerahøjde](session13-kamera-y-status.md). Højde alene gav ikke et acceptabelt overblik og er ikke overført til produktion.
