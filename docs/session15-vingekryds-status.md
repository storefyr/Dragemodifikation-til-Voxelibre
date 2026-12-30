# Session15: Bagkryds i foldede vinger

## Observation og status

Destinationsobservationen `drageanus.jpg` viser et X-formet forløb bag på dragen mellem bagbenene. Originalen måler 702×446 billedpunkter og har SHA-256 `e7acb426092a9468951228701d9aeb9a62fb5ceec3f30adc9fd47734445c7c52`. Originalen er ikke kopieret til depotet.

Det native kontrolibillede af den nuværende E/E-model bekræfter et synligt X-formet vingekryds bagfra. Fundet er ikke det samme som den tidligere rytterobservation med `Elyra_Left`/`Elyra_Right` mod `tail1`. Produktionens model og `gait.lua` er ikke ændret.

B/D er ikke visuelt accepteret. Dets native bagbillede er for mørkt til en sikker bedømmelse af vingekonturer og kropsgennemtrængning. Ingen kandidat er valgt som ny produktion.

## Numerisk afgrænsning

Målingerne bruger den integrerede model med SHA-256 `23b50e5da87f87c4e5e7c921c784b6f344709c592107ee1c1b12e27debf8c6a6`. Hver vingeside har 32 rent knogle-dominerede trekanter ud af modellens 928 trekanter. Trekantsnit registreres med tolerance `1e-7`. Bagregionen er `abs(x) < 0.25` og `z < -6.0` i modelenheder.

E/E har 72 ving-mod-vinge-treffpar, heraf to i bagregionen. Et centralt snit ligger nær `(0, 12,491, −7,564)` mellem trekanter domineret af `wingbone1left` og `wingbone1right`. Trekantenes arealer er ikke nul, så fundet er ikke en degenereret fladeartefakt. Den samme grundlæggende kontakt findes i VoxeLibre-originalen; PR15 reducerer antallet af treffpar, men fjerner ikke bagkrydset.

| Kandidat | Vinge–vinge | Bagtreff | Krop | Ben | min Y | max Y | max abs X | min Z | max Z | Synlig vinge bag | Synlig vinge side |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| E/E | 72 | 2 | 186 | 192 | 10,076 | 17,041 | 7,421 | −9,012 | 5,034 | 22,7 % | 25,2 % |
| B/D | 0 | 0 | 78 | 252 | 4,375 | 18,104 | 6,004 | −8,508 | 5,014 | 24,0 % | 52,6 % |
| C/A | 0 | 0 | 38 | 216 | 5,554 | 20,479 | 7,863 | −9,485 | 6,383 | 43,2 % | 54,2 % |
| C/D | 0 | 0 | 38 | 144 | 5,130 | 20,479 | 10,323 | −9,485 | 5,476 | 50,8 % | 58,9 % |

Kontakterne mod krop og ben er optalt separat, så en forbedring ikke blot flytter gennemtrængningen fra vingerne til kroppen. C/D har færrest samlede kontakter i denne afgrænsning, men også den største ændring i højde og bredde. B/D ligger tættere på E i bredde og maksimal højde, men har flere benkontakter end E. C/A ligger mellem dem.

Synlighedstallene kommer fra en ortografisk 128×128 z-buffer uden tekstur og perspektiv. De er kun komparative estimater og ikke en visuel godkendelse. De viser, at B/D ikke kan afvises som usynlig alene ud fra det mørke native billede.

De fulde maskinlesbare værdier findes i [målingsmanifestet](session15-vingekryds-målinger.json).

## Visuelt bevis og budget

Observationen har brugt to opsætninger, ét kontaktark med fire kilder og to native bagdetaljer. Der optages ikke flere billeder i dette checkpoint.

- [Kontaktark med E/E og B/D fra bag og side](session15-vingekryds-kontaktark.png), SHA-256 `f922381b76859db0bded749b57c91366f619fc4dd1768a200c891acc12a8f8a8`.
- [Native E/E-bagdetalje](session15-vingekryds-E-rear.png), SHA-256 `6bb9567c4763a4fc0cd6a3fff0c8880ca0c5d0f2de0e76e2c77d222d55f3aa6a`.
- [Native B/D-bagdetalje](session15-vingekryds-BD-rear.png), SHA-256 `057324906e12a1271f67ec0f35c41bf6ccf92b6d61776a8a55fd1ce9df29c6cd`.

Kontaktarket er for nedskaleret og mørkt til at afgøre små konturer. De native billeder er derfor de afgørende visuelle kilder. B/D’s manglende tydelighed er registreret som uafklaret, ikke som bevis for hverken skjulte eller accepterede vinger.

## Diagnostisk testramme

Den visuelle testramme kan nu vælge `rear` og en kombination af de dokumenterede første- og andetledsrotationer uden at ændre produktionen. Et eksempel på en begrænset diagnostisk kørsel er:

```sh
DRAGEMOD_VISUAL_VIEWS='rear side' \
DRAGEMOD_VISUAL_PHASES='' \
DRAGEMOD_VISUAL_WING_PAIR='B/D' \
sh tests/visual/run.sh
```

Standardkørsler beholder `side front threequarter` og faserne `0 16 32 48 64 80 96 112`. Validatoren kontrollerer de valgte filer, markører og positioner. Begge diagnostiske kørsler samt en standardrøgtest med ni sidebilleder er bestået. De 48 Lua-afprøvninger og ni billedanalyseafprøvninger er også bestået.

## Beslutning før næste checkpoint

1. Bevar E/E som produktion, indtil en erstatning er numerisk og visuelt valideret.
2. Vælg B/D, C/A eller C/D til et nyt, separat visuelt checkpoint. B/D har den mindste ændring i bredde og maksimal højde; C/D har de laveste kontakttal; C/A er mellemalternativet.
3. Det nye checkpoint skal kontrollere bagkrydset, vingernes synlighed, krops- og benkontakter samt gang og flyvning. Det gamle billedbudget må ikke genbruges som bevis for en ny kandidat.
