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

Kontaktarkene er reduceret til højst 968×608 JPEG. Rækkefølgen i seriesarkene er 1,00, 1,25, 1,50 og 2,00 i læserækkefølge.

## Kandidat og bevisgrænser

- FOV 1,50 er den valgte kandidat til produktionsafprøvning. Den giver mere synlig drage og rytter uden 2,00’s meget små figurer.
- Førsteperson får også bredere synsfelt, fordi klientens manuelle kameraskift ikke kan betinges sikkert på serveren. Stillbilledet viser intet blokeret udsyn, men komfort under bevægelse er ikke dokumenteret.
- FOV flytter ikke den fysiske kameraposition. Rettelsen ændrer det observerede overblik og skal ikke dokumenteres som en længere kameradistance.
- Produktionslogik og genoprettelse af spillerens tidligere FOV er ikke ændret i dette checkpoint. Det kræver separate enheds-, integrations- og destinationskontroller.
