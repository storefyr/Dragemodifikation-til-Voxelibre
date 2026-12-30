# Session15: Destinationsvalidering

## Status

Det samlede installations- og valideringsforløb er klar til Fedora Silverblue med Flatpakprogrammet `org.luanti.luanti`. Destinationskørslen er ikke udført endnu, så ingen destinationsobservation er på nuværende tidspunkt accepteret eller forkastet.

Scriptrevisionen er `c3985521bb8f804e416e06220f7d9c48acf19a3b` med SHA-256 `5c4be348f7eb4105c26513447e2052cf704216994f74a0844002775905c8f546`.

## Kør på destinationsmaskinellen

Kør følgende samlede kommando i en terminal. Den opretter en entydig midlertidig fil, henter scriptet med fuld commit-SHA, kontrollerer dets SHA-256 og starter derefter forløbet:

```sh
SCRIPT=$(mktemp /tmp/dragemod-destination-XXXXXX.sh) &&
curl -fsSL https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/c3985521bb8f804e416e06220f7d9c48acf19a3b/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh -o "$SCRIPT" &&
printf '%s  %s\n' '5c4be348f7eb4105c26513447e2052cf704216994f74a0844002775905c8f546' "$SCRIPT" | sha256sum -c - &&
sh "$SCRIPT"
```

De nødvendige kommandoer er `flatpak`, `curl`, `tar`, `sha256sum` og `python3`. Scriptet standser med en fejlbesked, hvis en kommando eller Flatpakprogrammet mangler.

## Automatiseret del

Scriptet udfører følgende trin:

1. En kørende Luanti lukkes kontrolleret, med en tidsgrænse på 10 sekunder.
2. Der oprettes en entydig arbejdsmappe. VoxeLibre og dragemodifikationen hentes med fuld commit-SHA og verificeres med SHA-256.
3. Dragemodifikationens arkiv er fastlåst til `e53c3d5a7215452fcda37f5ff7c20e0f819aeef3` med SHA-256 `eed34b22834b9f62dc8a0f41cbdf3cde9d9c6023e8a835b43be41c4078a38fb5`.
4. Verdenen `dragemod` oprettes eller opdateres med kreativtilstand, dragemodifikationen, den kreative testudvidelse og klart vejr. Luanti starter derefter automatisk.
5. Billedanalyseværktøjet hentes fra commit `1177cff9986f127a0f2e638cfdceea4d24e203d2` med SHA-256 `c0d88857ad7b247f956893e2c61f21b82007bd13ba96195e0ad3046be87599a3`.
6. Efter Luantis afslutning udvælges højst fire nye PNG-skærmbilleder. Ét kontaktark og ét manifest oprettes automatisk. Hvis flere end fire nye billeder findes, bruges de seneste fire.

## Nødvendig visuel handling

Den faktiske visuelle bedømmelse på destinationsmaskinellen kan ikke udføres i sandkassen. Følg de samme trin, som scriptet også viser før start:

1. Find den tæmmede og sadlede startdrage nær startpositionen. Højreklik med tom hånd for at montere.
2. Brug `C` for tredjepersonskamera. Tag første skærmbillede med `F12` under gang.
3. Gå og drej. Tag andet `F12`-skærmbillede af den terrestriske stilling.
4. Brug `E` for flyvning, mellemrum for at stige og venstre Shift for at synke. Tag tredje og fjerde `F12`-skærmbillede ved forskellige højder.
5. Tag højst fire skærmbilleder, og afslut Luanti. Kontaktarket oprettes derefter automatisk.

Dette er Luantis standardtaster, verificeret mod commit `d4692a50d06084b2ad422a8c6b050693563225af`. Hvis destinationsmaskinellen bruger ændrede taster, udføres de tilsvarende handlinger med de ændrede taster, og afvigelsen registreres.

Kontrollér rytterens kontakt med dragens ryg, om rytteren følger de lodrette bevægelser, tredjepersonskameraets afstand, inderste vingespidser og terrestriske stillinger. Den kendte `Elyra`/`tail1`-kollision skal vurderes separat og må ikke forveksles med en ny fejl.

## Bevismateriale

Originalerne forbliver i:

```text
~/.var/app/org.luanti.luanti/.minetest/screenshots/
```

De udvalgte originaler og mappen sættes til filadgang 600 og mappeadgang 700. Originalerne kopieres ikke til kontaktarket eller til samtalen.

Det afledte resultat oprettes i en entydig mappe:

```text
~/.var/app/org.luanti.luanti/.minetest/dragemod-validering-XXXXXX/kontaktark/kontaktark.png
~/.var/app/org.luanti.luanti/.minetest/dragemod-validering-XXXXXX/kontaktark/manifest.json
```

Scriptet udskriver de faktiske stier. Kun det afledte kontaktark og manifestet skal bruges til efterfølgende billedgennemgang. Manifestet registrerer originalernes filnavne, dimensioner og SHA-256 samt resultatets SHA-256.

## Verifikation og åbne observationer

- Scriptets hentede indhold er sammenlignet med arbejdstræet, og dets SHA-256 er kontrolleret.
- Attrapafprøvningen gennemfører installation, gentagen installation, automatisk lukning, fejl ved manglende lukning og fire PNG-kilder. Den kontrollerer kontaktark, manifestkæde og adgangsbegrænsning.
- 41 Lua-afprøvninger, ni billedanalyseafprøvninger, installationskontroller og begge reelle VoxeLibre-integrationssessioner bestod før overførslen.
- Installationsarkivets filer matcher stadig arbejdstræet. Scriptændringen ændrer ikke selve dragemodifikationen.
- Destinationsbilleder, rytterkontakt, kameraafstand, vinger og terrestriske stillinger forbliver uvaliderede, indtil forløbet er kørt på destinationsmaskinellen.
