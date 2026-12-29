# Session12 kameraafstand og FOV-kandidater

## Fastlagt mekanisme

- [Luantis API-dokumentation](https://raw.githubusercontent.com/luanti-org/luanti/81b84b8e8a5e17c09e56dbb14dd3090b2a87f2ba/doc/lua_api.md) begrænser tredjepersonsoffset til X = −10…10, Y = −10…15 og Z = −5…5. Det eksisterende offset `(0,0,-5)` kan derfor ikke øges i samme felt.
- [Klientens kamerakode](https://raw.githubusercontent.com/luanti-org/luanti/81b84b8e8a5e17c09e56dbb14dd3090b2a87f2ba/src/client/camera.cpp) flytter standardkameraet højst 2,75 blokke bag referencepunktet, medmindre en blok afkorter afstanden yderligere.
- Samme API dokumenterer `set_fov(fov, is_multiplier, transition_time)` og `get_fov()`. En multiplikator er en understøttet måde at ændre det observerede overblik uden at omskrive klientens kamerakode.
- [Klientens positionspakke](https://raw.githubusercontent.com/luanti-org/luanti/81b84b8e8a5e17c09e56dbb14dd3090b2a87f2ba/src/client/client.cpp) synkroniserer et frontflag, men ikke et pålideligt skel mellem førsteperson og tredjeperson bagfra. En FOV-rettelse kan derfor ikke betinges sikkert af den manuelle C-tast via serverens kameraapi.

## A/B-resultat for rotationsmesh

- Produktionsmesh ændrer ikke kameraafstanden markant i forhold til spritecontrolleren. De monterede billeder viser primært ændret retning og placering.
- Kameraoffset, rytteranker og førstepersonsoffsets er ikke ændret som en del af rotationsrettelsen.

## Afprøvede FOV-kandidater

Alle kandidater bruger samme monterede scene, produktionsmesh, kameraoffset `(0,0,-5)` og øjeblikkelig FOV-overgang. Validatoren kontrollerer den faktiske returværdi fra `get_fov()`.

| Multiplikator | Tredjeperson bagfra | Tredjeperson front |
| --- | --- | --- |
| 1,00 | For stram framing | For stram framing |
| 1,25 | Bedre, men stadig beskåret | Bedre, men mindre overblik end 1,50 |
| 1,50 | Bedste kompromis mellem overblik og læsbar rytterkontakt | Bedste kompromis mellem overblik og læsbar rytterkontakt |
| 2,00 | Hele dragen synlig, men figurerne bliver for små og perspektivet mere forvrænget | Samme afvejning som bagfra |

- [Bagfra med 1,00, 1,25, 1,50 og 2,00](session12-fov-third-series.jpg)
- [Front med 1,00, 1,25, 1,50 og 2,00](session12-fov-front-series.jpg)
- [Valgt kandidat 1,50 bagfra og front](session12-fov150-both.jpg)
- [Førsteperson med standard-FOV og 1,50](session12-fov-first-comparison.jpg)
- [Produktion med 1,50 bagfra, front og i førsteperson](session12-production-fov-contact.jpg)

Kontaktarkene er reduceret til højst 968×608 JPEG. Rækkefølgen i seriesarkene er 1,00, 1,25, 1,50 og 2,00 i læserækkefølge.

## Produktionsrettelse og verifikation

- Ridning sætter FOV-multiplikator 1,50 med øjeblikkelig overgang i alle kameraretninger. Rytterankeret gemmer spillerens tidligere værdi, multiplikatortype og overgangstid før ændringen.
- Rytterankerets detach-forløb genopretter den gemte værdi ved almindelig afstigning og ved VoxeLibres tvungne frigørelse. En tidligere værdi på 0 nulstilles med `set_fov(0)`.
- 44 enhedstests består, inklusive genmontering, genoprettelse af en brugerdefineret FOV på 1,20 med overgang 0,25 og genoprettelse af standardværdien 0.
- Begge faktiske VoxeLibre-integrationssessioner består med reelle `set_fov`- og `get_fov`-kald. Integrationen kontrollerer 1,50 under ridning og den tidligere værdi 1,20 efter afstigning.
- Produktion består visuelle ridekontroller bagfra, front og i førsteperson med faktisk FOV 1,50, multiplikatortype `true` og overgang 0. Produktionsbillederne afviger 4,814 %, 4,009 % og 4,173 % RMSE fra de separate kandidatkørsler og bruges ikke som pixelidentisk bevis.

- Automationsscriptet kører nu også alle tre ridekontroller og er fastlåst til spillogik `8a2a432083a6b3a5b288239683eb8fd3c75ccfa4`.

## Resterende bevisgrænser

- Førsteperson får også bredere synsfelt, fordi klientens manuelle kameraskift ikke kan betinges sikkert på serveren. Stillbillederne viser intet blokeret udsyn, men komfort under bevægelse er ikke dokumenteret.
- FOV flytter ikke den fysiske kameraposition. Rettelsen ændrer det observerede overblik og skal ikke dokumenteres som en længere kameradistance.
- Den endelige vurdering af overblik, rytterkontakt og komfort under gang og flyvning skal foretages på destinationsmaskinellet.
