# Session11 status for vinger og rytter

## Udgangspunkt og checkpoint

- Session11 genoptog pull request #14 fra checkpoint `7263974379bc08de0f5f3451d8d8292a6ae84dcb` uden at omskrive grenens historik.
- Produktionsrettelsen og regressionstestene er arkiveret som `e2b8c33c18e48164f69d12249b11fd424aefd0ca`.
- Session10s ikke-arkiverede arbejde med vingekandidat D, rytterhøjde og fælles kropsvedhæftning er genetableret og kontrolleret.

## Realiserede rettelser

- Generatoren bruger nu vingekandidat D. Kandidat C placerede det andet vingeled på Y = 19,628958 og vingespidsen på Y = 21,714165. Kandidat D placerer det andet led på Y = 15,899957 inden for kroppens vertikale udstrækning og spidsen på Y = 16,442567 nær ryggens maksimum på Y = 16,419107.
- Modelvalideringen kontrollerer nu begge vingeled, vingespidsernes højde, kroppens udstrækning og en utilsigtet tilbagevenden til kandidat C.
- Kropsleddet ligger på Y = 12,985734. Forskellen til ryggens øverste dominerede punkt er derfor 3,433373 rå enheder og er arkiveret som `rider_reference_offset`.
- Det empiriske kontaktmål er 2,8 rå enheder og genereres gennem den eksplicitte parameter `--rider-offset 2.8`. Ved modellens skala 3 svarer den teoretiske reference til cirka 1,03 blokke.
- Rytterankeret vedhæftes den synlige models `body`-knogle med kontaktmålet og en modrotation på −90°. Spillerens relative offset fra ankeret er nul.
- Den synlige model oprettes før montering. Ældre ankere findes på både styreentiteten og den synlige model og genvedhæftes til `body`.
- Ankerkonfigurationen kører efter bevægelsesopdateringen, så kameraoffset ikke bliver ét skridt forsinket. Uændrede stillinger gentager hverken anker- eller spilleropdateringer.

## Verificerede kontroller

- `lua5.1 tests/run.lua`: 43 afprøvninger bestået, inklusive genvedhæftning af et ældre anker, fælles `body`-kæde under gang og flyvning samt fravær af gentagne spilleropdateringer.
- `sh tests/model/run.sh`: numerisk B3D-validering, kontaktkrav og deterministisk genskabelse af `gait.lua` bestået. Største sålcenterfejl er 0,018167, største sålhældning 0,005824 og største vinkelspring 9,133°.
- `sh tests/integration/run.sh`: faktisk Luanti 5.18.1-server og -klient med fastlåst VoxeLibre bestået. Tæmning, sadel, montering, rytteranker, ridning, flyvning og afstigning blev gennemført gennem spillets funktioner.
- `sh tests/visual/run.sh`: 27 komplette 960×720 PNG-filer med gyldige CRC-, IEND- og positionsmarkører bestået.
- `docs/session11-vinger-side.jpg`, `docs/session11-vinger-front.jpg` og `docs/session11-vinger-trekvart.jpg` er reducerede kontaktark på 732×552. Visuel gennemgang fandt vingerne tæt langs kroppen uden den tidligere løse vinge over ryggen.
- Lua-syntaks og `git diff --check` bestod før checkpoint `e2b8c33`.

## Bevisgrænser og resterende afprøvning

- Session10s kontrollerede måling ved 25 blokke/s viste en jævn logistisk stigning på cirka 1,26 blokke pr. 0,05 s uden oscillation. Topfartsflimren skal derfor ikke rettes med lavere hastighed. Den fælles kropskæde fjerner den separate animationsforælder, men en ny topfartsmåling er ikke udført i Session11.
- Session10s midlertidige klientkopi med offset 2,8 og −90° viste sålkontakt i jordstilling og to flyvefaser samt følge med kroppens bevægelse. Session11 har verificeret den endelige produktionskæde gennem integrationstesten, men ikke gentaget optagelsen med to klienter.
- Den endelige visuelle vurdering af rytterkontakt, animationsfølge og vertikalt flimmer samt genindlogging af et eksisterende anker afventer derfor destinationsmaskinellet:

```sh
sh scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh
```

- Afprøvningen skal dække foldede vinger, sålkontakt under gang og flyvning, rytterens følge med kroppen, maksimal opstigning, overgangen mellem gang og flyvning samt genindlogging. Resultatet skal arkiveres som et nyt checkpoint.
