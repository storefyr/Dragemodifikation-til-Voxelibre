# Session15: Visuel ryttervalidering

> Aktuel status: Det [andet visuelle checkpoint](session15-rytter-kandidat2-status.md) har fjernet okklusionen og accepteret den afgrænsede synlige kontakt for kandidaten `(−0,5, −1,25, −3,6)`. Produktionsforskydningen er ændret. Afsnittene nedenfor dokumenterer den tidligere runde og er historiske.

## Resultat

Rytteren er synlig i gangbilledet og flyvebillederne 0, 5 og 15 fra den gyldige serie. En konstant kontaktflade mellem fødder og drageryg er ikke dokumenteret. Skærmpositioner kan ikke skelne reel afstand fra rotation, projektion og okklusion, og navneskiltet dækker en del af kontaktområdet. Produktionskoden er derfor ikke ændret efter denne billedrunde.

Den tidligere vedhæftning til bodyknoglen og dens numeriske tests er ikke tilbagekaldt. Den efterfølgende [sædemåling](session15-rytter-saedemaaling.md) viser en konstant positiv modelafstand og en historisk referencefejl, men ændrer ikke den manglende destinationsvalidering. Den visuelle accept af rytterkontakt forbliver åben. Vingeobservationerne og de terrestriske stillinger er ikke undersøgt i denne runde.

## Gyldig optagelse

Udgangspunktet er PR16 revision `bd84357546da8f3fc328bd92f78bad95f737bb1b`. Spillogikken kommer fra installationsarkiv `f13b5a2fc26de9217661ddbb3e3330962a3443eb` med SHA-256 `87242b20fe36bb0f2438b24ac7c57ded7769a4781496622fba0b8d8f5d626321`.

To klienter kørte sekventielt i samme verden:

- `visual` monterede dragen som den faktiske spillerrytter.
- `observer` stod frit på `(25, 81.375, 0)` med horisontal vinkel `+1,571`, vertikal vinkel `−0,160` og diagnostisk multiplikator for FOV på 1,50.
- Styreenheden brugte `sprite`, så den usynlige styreentitet ikke skjulte spillermodellen for observatøren.
- Billedsekvensen ventede på `DRAGEMOD_OBSERVER_READY`. PID for det valgte vindue svarede til PID for observatørens klient.
- Flyvebillederne havde områderne `0,0`, `5,5` og `15,15` med animationshastighed 0. Klientloggene havde ingen fejl ved indlæsning af net.

FOV og kameraindstillinger er kun diagnostiske og er ikke overført til produktion.

## Afledte beviser

[Kontaktarket](session15-rytter-kontaktark.png) har læserækkefølgen gang, flyvning 0, flyvning 5 og flyvning 15. Dets [manifest](session15-rytter-kontaktark-manifest.json) registrerer alle fire originale værdier for SHA-256 og feltplaceringer.

De to detaljer i original opløsning bruger identiske koordinater `(288, 192)` og størrelse 384×384:

- [Flyvebillede 5](session15-rytter-frame05.png) med [manifest](session15-rytter-frame05-manifest.json), SHA-256 for resultatet `21daf9a9a19ae3e03fef0dbf8004aa864fd5221b623a0a95680e6c0b1a8109dd`.
- [Flyvebillede 15](session15-rytter-frame15.png) med [manifest](session15-rytter-frame15-manifest.json), SHA-256 for resultatet `da06bc2b564bbb99ce598467b3cb23fb954051e64a0a6b718d12ccbe05fed34e`.

SHA-256 for kontaktarkets resultat er `a53c393a112745f1eff105f4716fe1989ba863085a9d3bfc942889b5b9e5bc8d`.

## Observation og begrænsning

- Rytterens spillermodel kan skelnes fra dragekroppen i alle fire felter.
- Detaljerne i original opløsning viser ændringer i den relative placering mellem spiller og dragekrop. De beviser ikke entydigt et frit luftmellemrum eller en gennemtrængning.
- En rækkevis farvesegmentering understøtter, at billedpunkter for spiller og drage skifter placering, men den kan ikke entydigt tildele alle mørke og blå billedpunkter til fødder, bukser eller drage.
- Et automatisk billedanalysesvar angav koordinat y = 546 i et billede med højden 384 billedpunkter. Svaret blev forkastet som dimensionsfejl og bruges ikke som bevis.
- Den dengang manglende diskriminering er senere udført i [sædemålingen](session15-rytter-saedemaaling.md). Lokale modelmålinger var nødvendige, fordi flere målinger af skærmens vertikale koordinat fra samme vinkel ikke var tilstrækkelige.

## Kasserede optagelser og afvigelser

Følgende serier er kasseret som optagelsesfejl og ikke som bevis for dragens opførsel:

- Tredjepersonskamera med Z = −5 og −20 gav samme beskårne silhuet, fordi Luanti begrænser forskydningen til Z = −5…5.
- Diagnostiske forsøg med FOV ændrede ikke den grundlæggende okklusion.
- En observatør blev optaget, før den var logget ind, og billedsekvensen var derfor ikke synkroniseret.
- Forkert vertikalt fortegn og den modsatte horisontale vinkel gav ubrugelige udsnit.
- Styreenheden med tilstanden `hidden` skjulte spillermodellen for observatøren.

Der blev brugt flere opsætningsforsøg, før optagelsesvalideringen var tilstrækkelig eksplicit. Dette registreres som en afvigelse. Fremover tillades højst to opsætningsforsøg pr. checkpoint, før optagelsen stoppes og årsagen dokumenteres.

## Metodikforfining

1. **Valider optagelsen før detaljebudgettet bruges.** Motivet skal være identificerbart. Silhuet, beskæring eller okklusion er en optagelsesfejl, ikke et negativt visuelt bevis.
2. **Kontrollér grænser i API'et før kameraændringer.** Tredjepersonskameraets forskydning langs Z ligger inden for −5…5. Positive vertikale vinkler peger nedad.
3. **Log observatørens position, vinkler og PID for vinduet.** Billedsekvensen må ikke starte før `DRAGEMOD_OBSERVER_READY`.
4. **Adskil rytter og observatør.** En monteret klient og en fri observatør undersøger spillermodellen uden tredjepersonskameraets okklusion.
5. **Kontrollér automatiske analysesvar mod billeddimensioner og synligt indhold.** Dimensionsfejl og modsætningsfyldte koordinater forkastes.
6. **Brug ikke skærmens vertikale koordinat som entydigt kontaktbevis under rotation.** Projektionsændringer kræver lokale modelmålinger eller en ny visning.
7. **Registrer kasserede serier og opsætningsforbrug.** Højst to opsætningsforsøg pr. checkpoint; derefter stoppes optagelsen.

## Bevisopbevaring og næste handling

Originalerne og loggene opbevares adskilt med mappeadgang 700 under bevis-ID `session15-rytter-visual-UeAzcm/evidence/originaler` og publiceres ikke. Kun de tre afledte billeder og deres manifester er overført til depotet. Kasserede originaler og midlertidige filer for AppImage er fjernet fra arbejdsområdet.

[Sædemålingen i bodyknoglen](session15-rytter-saedemaaling.md) og [kandidatens motorvalidering](session15-rytter-kandidat-status.md) er udført. Det [andet checkpoint](session15-rytter-kandidat2-status.md) brugte reduceret okklusion og loggede skilt- og HUD-egenskaber. Den afgrænsede visuelle accept er nu givet, og produktionsforskydningen er ændret til `(−0,5, −1,25, −3,6)`. Halekollisionerne og destinationsvalideringen forbliver åbne.
