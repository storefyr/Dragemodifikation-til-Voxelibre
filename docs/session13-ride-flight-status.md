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

## Næste diagnostiske trin

Blikretsning og vertikal vinkel skal kunne varieres i testmodet, og frontvisning skal sammenlignes med bagvisning. Formålet er at skelne vinge foran kameraet fra vinge gennem kroppen og at lokalisere en eventuel løsrevet pixel. Ingen vingedata eller flyvehastighed ændres før et artefakt er reproduceret og målt.

Genindlogningscheckpoint `8146cf77a1d49ec05f8996452a563107cfa6a24f` har grønne [push-](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52639329266) og [pull request-kørsler](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52639337716). Den monterede visuelle serie er kørt lokalt og er ikke en del af disse CI-jobs.
