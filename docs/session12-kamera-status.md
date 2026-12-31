# Session12 kameraafstand og FOV-kandidater

## Aktuel status efter destinationsafprøvning

- FOV ændringen er forkastet på destinationsmaskinellet i både tredjeperson bagfra og front som en subjektivt dårlig visuel løsning.
- Produktionsændringen med FOV 1,50 er derfor tilbagerullet. Nuværende produktion kalder ikke `set_fov`, og regressionstests kræver, at ridning bevarer spillerens FOV.
- Rotationsmeshen beholdes. Den bekræftede rotationsrettelse er uafhængig af det forkastede kameraforsøg.
- Den faktiske kameraafstand er stadig et åbent problem. [Destinationsresultatet](session12-destinationsresultat.md) er den gældende status.

## Fastlagt mekanisme

- [Luantis API-dokumentation](https://raw.githubusercontent.com/luanti-org/luanti/81b84b8e8a5e17c09e56dbb14dd3090b2a87f2ba/doc/lua_api.md) begrænser tredjepersonsoffset til X = −10…10, Y = −10…15 og Z = −5…5. Det eksisterende offset `(0,0,-5)` kan derfor ikke øges i samme felt.
- [Klientens kamerakode](https://raw.githubusercontent.com/luanti-org/luanti/81b84b8e8a5e17c09e56dbb14dd3090b2a87f2ba/src/client/camera.cpp) flytter standardkameraet højst 2,75 blokke bag referencepunktet, medmindre en blok afkorter afstanden yderligere.
- Samme API dokumenterer `set_fov` og `get_fov`. Den mekanisme er ikke længere en kandidat efter destinationens visuelle vurdering.
- [Klientens positionspakke](https://raw.githubusercontent.com/luanti-org/luanti/81b84b8e8a5e17c09e56dbb14dd3090b2a87f2ba/src/client/client.cpp) synkroniserer et frontflag, men ikke et pålideligt skel mellem førsteperson og tredjeperson bagfra.

## A/B-resultat for rotationsmesh

- Produktionsmesh ændrede ikke kameraafstanden markant i forhold til spritecontrolleren. De monterede billeder viste primært ændret retning og placering.
- Kameraoffset, rytteranker og førstepersonsoffsets blev ikke ændret som en del af rotationsrettelsen.

## Historiske FOV-kandidater

Alle kandidater brugte samme monterede scene, produktionsmesh, kameraoffset `(0,0,-5)` og øjeblikkelig FOV-overgang. Validatoren kontrollerede den faktiske returværdi fra `get_fov()`.

| Multiplikator | Lokal vurdering bagfra | Lokal vurdering front |
| --- | --- | --- |
| 1,00 | For stram framing | For stram framing |
| 1,25 | Bedre, men stadig beskåret | Bedre, men mindre overblik end 1,50 |
| 1,50 | Lokalt bedste kompromis | Lokalt bedste kompromis |
| 2,00 | For små figurer og mere forvrængning | For små figurer og mere forvrængning |

- [Bagfra med 1,00, 1,25, 1,50 og 2,00](session12-fov-third-series.jpg)
- [Front med 1,00, 1,25, 1,50 og 2,00](session12-fov-front-series.jpg)
- [Historisk kandidat 1,50 bagfra og front](session12-fov150-both.jpg)
- [Førsteperson med standard-FOV og 1,50](session12-fov-first-comparison.jpg)
- [Tilbagerullet produktion med 1,50](session12-production-fov-contact.jpg)

Billedserierne er reduceret til højst 968×608 JPEG og beholdes kun som historisk kandidatdokumentation. Destinationens efterfølgende vurdering underkender FOV ændringen som løsning.

## Tilbagerullet produktionsforsøg

- Spillogik `8a2a432083a6b3a5b288239683eb8fd3c75ccfa4` indførte FOV 1,50 og gemte spillerens tidligere værdi til genoprettelse.
- 44 enhedstests, to integrationssessioner og visuelle kontroller bestod teknisk. Destinationen bekræftede også genoprettelse ved afstigning, men forkastede den visuelle løsning.
- Nuværende enheds- og integrationstests kontrollerer i stedet, at en brugerdefineret FOV på 1,20 og standardværdien 0 er uændret under og efter ridning.
- Den visuelle standardforventning er igen FOV 0. Diagnostiske FOV-kørsler kan stadig genskabe det forkastede forsøg, men bruges ikke i produktion.

## Næste kameraspor

- En acceptabel løsning skal ændre den faktiske kameraposition eller vedhæftningskæden gennem dokumenterede API-kald, ikke blot synsvinklen.
- Kandidater skal sammenlignes bagfra og front med uændret FOV, fast rytterkontakt og kontrollerede offsetværdier.
- Klientens kamerakode må ikke omskrives eller omgås. Den endelige visuelle vurdering skal foretages på destinationsmaskinellet.
