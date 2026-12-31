# Fokuseret afprøvning på Fedora Silverblue

## Formål og fastlåst version

Afprøvningen kontrollerer den aktuelle kamerarettelse uden at ændre rytterens kontaktmål. Den er ikke en endelig godkendelse af topfartsflimmer eller alle tidligere observationer.

- Dragemodifikation: `a4a1e19eb3dd4c553a81438e3f4bab5b2e75510c`
- Arkiv-SHA-256: `303cb7870b4e6688a5db50fe02b0bba06ee4303cd882a71d9c19e93c2ced75f3`
- VoxeLibre: `4492ce6ff8d856daa4567abe2ea689f4e7a39842`
- Script: `scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh`

Scriptet lukker en kørende Luanti, henter begge arkiver med SHA-256-kontrol, installerer dragemodifikationen i den valgte verden, aktiverer kreativ tilstand og klart vejr og starter derefter spillet. Den valgte verdens `worldmods` og kreative indstilling ændres. Brug derfor en verden, hvor disse ændringer er acceptable.

## Forudsætninger

1. Fedora Silverblue med Flatpak-pakken `org.luanti.luanti` installeret. Kommandoen `flatpak info org.luanti.luanti` skal vise pakkeoplysninger.
2. `curl`, `tar` og `sha256sum` skal være tilgængelige. Scriptet kontrollerer selv disse forudsætninger.
3. Netværksadgang til GitHub og ledig diskplads til VoxeLibre og midlertidige arkiver.
4. Den opdaterede version af `afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh`, hentet fra den commit-SHA, som udleveres sammen med denne vejledning. Brug ikke en ældre lokal kopi.
5. Eventuelt åbent spil skal være gemt. Scriptet kan lukke Luanti automatisk, men ikke gemme igangværende arbejde.

## Start scriptet

1. Åbn en terminal og gå til mappen med det opdaterede script.
2. Kør:

   ```sh
   sh scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh
   ```

3. Hvis flere verdener findes, stopper scriptet med `Flere verdener fundet` og viser navnene. Kør igen med den ønskede verdens fulde sti som argument:

   ```sh
   sh scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh /fuld/sti/til/verden
   ```

   Standardstien for en verden ved navn `dragemod` er:

   ```text
   $HOME/.var/app/org.luanti.luanti/.minetest/worlds/dragemod
   ```

4. Kontrollér, at terminalen viser:

   ```text
   Dragemod-version: a4a1e19eb3dd4c553a81438e3f4bab5b2e75510c
   ```

   Derefter skal verdensmappen og teksten `Kontrollér kameraafstand bagfra og front samt rytterkontakt under gang og flyvning.` vises, før Luanti starter.

### Fejl under start

- **SHA-256-fejl:** Afbryd afprøvningen og gem den præcise fejltekst. Det afviste arkiv må ikke bruges.
- **Luanti lukkes ikke inden for 10 sekunder:** Luk processen med `flatpak kill org.luanti.luanti` og kør scriptet igen.
- **Manglende Flatpak-pakke eller værktøj:** Installér den manglende forudsætning og kontrollér den med kommandoen fra forudsætningerne, før scriptet gentages.
- **Forkert versionsnummer:** Afbryd afprøvningen. En ældre scriptkopi er ikke gyldigt bevis for denne rettelse.

## Montér startdragen

1. Vent, til verdenen er indlæst. Startdragen skal fremkomme nær den første spiller med beskeden `En tæmmet og sadlet startdrage er fremkommet i nærheden.`
2. Startdragen er allerede tæmmet og har sadel. Fodring og sadelmontering skal derfor ikke gentages.
3. Vælg en tom hotbar-plads, så hånden er tom, og højreklik på startdragen. Beskeden `Ridning: brug bevægelsestasterne, mus, hop, snig og specialtasten for flyvning.` skal vises.
4. Hvis startdragen mangler efter genindlogging, eller montering kræver en sadel trods startdragens status, skal observationen og versionsnummeret arkiveres som en fejl. Skift ikke til en ældre modversion eller en anden drage for at skjule fejlen.

## Kontrollér jordstilling og kamera

1. Tastaturets kameratast hedder `keymap_camera_mode` og er normalt `C`. Hvis en anden tast er valgt i kontrolindstillingerne, bruges den valgte tast.
2. Skift med `C`, til tredjepersonskameraet ses bagfra. Standardrækkefølgen er førsteperson → tredjeperson bagfra → tredjeperson front → førsteperson.
3. Stå stille og kontrollér:
   - Afstanden skal give et bedre overblik end den tidligere nærhed, hvor rytterens hoved og dragen blev beskåret.
   - Rytterens såler skal have kontakt med ryggen uden et synligt svævende mellemrum.
   - De foldede vinger skal ligge ved skulder og krop, ikke nede mellem bagbenene.
   - Dragens farver skal være synlige. Notér særskilt, om et mørkt område ligner skygge eller en del, der faktisk skjules af en blok eller kameraets nærplan.
4. Hold den normale fremadtast nede i nogle sekunder, normalt `W`. Kontrollér, at skridtene er længere og roligere end de tidligere små hurtige trip, og at rytteren fortsat følger kroppen med sålkontakt.
5. Tryk på `C` én gang for at skifte til frontvisning. Kontrollér afstand, rytterkontakt og vingernes placering igen. Frontvisningen kan stadig være strammere end bagvisningen; notér den faktiske oplevelse i stedet for at antage, at begge vinkler er identiske.
6. Tag kun skærmbilleder med `F12`, når en observation skal dokumenteres eller afviger. Standardmappen er `$HOME/.var/app/org.luanti.luanti/.minetest/screenshots`. Hvis ImageMagick allerede er installeret, kan et bilag nedskaleres før deling med:

   ```sh
   convert "/fuld/sti/billede.png" -resize '960x720>' -quality 85 "/fuld/sti/billede.jpg"
   ```

   Uden ImageMagick er en præcis teksobservation tilstrækkelig. Installation af billedværktøj er ikke en del af afprøvningen.

## Kontrollér flyvning og overgange

1. Skift tilbage til tredjeperson bagfra med `C`.
2. Tryk på specialtasten `aux1`, normalt `E`, for at lette. Hvis tasten er ændret i kontrolindstillingerne, bruges den valgte `aux1`-tast.
3. Hold hoppetasten nede, normalt mellemrum, for at stige. Kontrollér under flere vingeslag:
   - Rytterens sålkontakt og følge med kroppen.
   - Om det inderste vingestykke stikker gennem ryggen.
   - Om en sort halvtransparent pixel er løsrevet nær venstre skulder eller vingeforkant.
   - Om positionen flimrer ved maksimal opstigning. Notér dette som en selvstændig observation uden at ændre flyvehastigheden.
4. Slip hoppetasten og tryk på `aux1` igen for at lande. Kontrollér, at overgangen til jordstilling bevarer rytterkontakt og kameraoffset.

## Kontrollér genindlogging

1. Stig af med højreklik og tom hånd.
2. Luk verdenen og genåbn den samme verden uden at udskifte mod-filerne.
3. Kontrollér, at startdragen genbruges uden en dublet.
4. Montér igen og gentag den stille kontrol af rytterkontakt og tredjepersonskamera. Dette dækker genvedhæftning af et eksisterende rytteranker.

## Resultat der skal arkiveres

Notér versionsnummer, verdensmappe og hvert punkt som `ja`, `nej` eller `ikke kontrolleret`:

```text
Version:
Verden:
Kamera bagfra har tilstrækkelig afstand:
Kamera front har tilstrækkelig afstand:
Rytterkontakt under gang:
Rytterkontakt under flyvning:
Roligere og længere skridt:
Foldede vinger ved skulder og krop:
Synlige farver uden sort visning:
Vinge gennem ryggen under flyvning:
Løsrevet sort pixel:
Flimmer ved maksimal opstigning:
Korrekt landing:
Genindlogging uden dublet og med korrekt rytteranker:
Fejltekst og skærmbilledfiler:
```

Resultatet skal gemmes som et nyt checkpoint. En automatisk test eller et billede fra sandkassen erstatter ikke disse destinationsobservationer.
