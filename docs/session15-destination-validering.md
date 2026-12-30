# Session15: Destinationsvalidering

## Status og versionsstop

Modrelease `session15-rytter-v2` er tagget på commit `d8fb226457c4bb7d6792dda4ec7a3b37799058ee`. Arkivets SHA-256 er `5e2429c8a5c7805cebfc3b5e5b660e8da7f4ed852e4de54b2380a52e7d62ad2e`.

Destinationsscriptets revision er `e6280fd215931cda585701379cb1a7fea2dd91a6` med SHA-256 `ecbc454e73e5bc25d0ce7f4730a8c763421ce65e02d3b3375d7a4c609f04b69a`. Scriptet henter modarkivet med den fulde commit-SHA ovenfor og kontrollerer arkivsummen før installation.

`session15-rytter-v1`, scriptrevision `34cc3ccd169d0e73bb75dc58c6a8a8cd4765c0fc` og `c3985521bb8f804e416e06220f7d9c48acf19a3b` er tilbagetrukket og må ikke bruges. Den gamle tag slettes ikke.

Destinationskørslen er ikke udført endnu. Lokale tests og billeder er ikke en destinationsgodkendelse. Regressionen lukkes først efter ny visuel bekræftelse på destinationsmaskinellen.

## Kør på destinationsmaskinellen

Standardforløbet bruger én offerbar testverden og opretter ingen sikkerhedskopi. Brug ikke standardforløbet for en værdifuld verden. Scriptets tilvalg `--sikkerhedskopi` findes til et separat forløb, hvor hele verdenen skal bevares.

Kør følgende samlede kommando i en terminal. Den opretter en entydig midlertidig fil, henter scriptet med fuld commit-SHA, kontrollerer scriptets SHA-256 og starter derefter forløbet:

```sh
SCRIPT=$(mktemp /tmp/dragemod-destination-XXXXXX.sh) &&
curl -fsSL https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/e6280fd215931cda585701379cb1a7fea2dd91a6/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh -o "$SCRIPT" &&
printf '%s  %s\n' 'ecbc454e73e5bc25d0ce7f4730a8c763421ce65e02d3b3375d7a4c609f04b69a' "$SCRIPT" | sha256sum -c - &&
sh "$SCRIPT"
```

Scriptet kontrollerer selv `flatpak`, `curl`, `tar`, `sha256sum`, `python3`, `cmp`, `diff` og de øvrige nødvendige standardkommandoer. Det standser med en fejlbesked, hvis en kommando eller Flatpakprogrammet `org.luanti.luanti` mangler.

Hvis flere verdener findes, stopper scriptet og viser deres navne. Kør derefter samme hentede script med ét navn som argument:

```sh
sh "$SCRIPT" Verdensnavn
```

Erstat `Verdensnavn` med præcist ét af de viste navne. Brug ikke dette argument, hvis verdenen er værdifuld og standardforløbets manglende sikkerhedskopi ikke er acceptabel.

## Kontrollér versionen før spillet bruges

Før Luanti starter, skal terminaluddata indeholde disse linjer:

```text
Installerede programfiler og moddata matcher det verificerede arkiv.
Dragemod-version: d8fb226457c4bb7d6792dda4ec7a3b37799058ee
Dragemod-arkiv SHA-256: 5e2429c8a5c7805cebfc3b5e5b660e8da7f4ed852e4de54b2380a52e7d62ad2e
Luanti startes nu med dragemod-version d8fb226457c4bb7d6792dda4ec7a3b37799058ee...
```

Scriptet sammenligner `init.lua`, `movement.lua`, `gait.lua`, `mod.conf`, `README.md`, `LICENSE`, `locale`, `textures`, `models` og den kreative testudvidelse med det downloadede arkiv før start.

Hvis en anden commit eller arkivsum vises, eller hvis sammenligningen fejler, skal Luanti lukkes uden visuel godkendelse. Notér den viste versionslinje og fejlbeskeden. Brug ikke den startet mod til at bedømme v2.

## Automatiseret del

Scriptet udfører følgende trin:

1. En kørende Luanti lukkes kontrolleret med en tidsgrænse på 10 sekunder.
2. Én eksisterende verden vælges, eller den offerbare verden `dragemod` oprettes. Ved flere verdener kræves et entydigt navn.
3. VoxeLibre, dragemodifikationen og billedanalyseværktøjet hentes med faste commit-SHA og verificeres med SHA-256.
4. Verdenen opdateres med kreativtilstand, dragemodifikationen, den kreative testudvidelse og klart vejr.
5. Installerede programfiler og moddata sammenlignes med arkivet. Den fulde modcommit og arkivsum udskrives før Luanti starter.
6. Efter Luantis afslutning udvælges højst de seneste fire nye PNG-skærmbilleder. Ét kontaktark og ét manifest oprettes automatisk.

Billedanalyseværktøjet er fastlåst til commit `bf671d4ca29225b105b9a926feaa64f59e95fab7` med SHA-256 `c0d88857ad7b247f956893e2c61f21b82007bd13ba96195e0ad3046be87599a3`.

## Nødvendig visuel handling

Følg alle trin i den rækkefølge, som scriptet også viser før start:

1. Find den tæmmede og sadlede startdrage nær startpositionen. Kontrollér, om der er én eller flere startdrager, og notér antallet. Højreklik med tom hånd for at montere.
2. Brug `C` for tredjepersonskamera. Tag første skærmbillede med `F12` under gang.
3. Gå og drej. Tag andet `F12`-skærmbillede af den terrestriske stilling.
4. Brug `E` for flyvning, mellemrum for at stige og venstre Shift for at synke. Tag tredje og fjerde `F12`-skærmbillede ved forskellige vingefaser med synlig rytter og vinger.
5. Tag højst fire skærmbilleder, og afslut Luanti. Kontaktark og manifest oprettes derefter automatisk.

Dette er Luantis standardtaster, verificeret mod commit `d4692a50d06084b2ad422a8c6b050693563225af`. Hvis destinationsmaskinellen bruger ændrede taster, udføres de tilsvarende handlinger med de ændrede taster, og afvigelsen registreres.

Kontrollér rytterens kontakt med dragens ryg, om rytteren følger de lodrette bevægelser, tredjepersonskameraets afstand, inderste vingespidser, vingernes forbindelse til kroppen og terrestriske stillinger. Hvis en vinge skjuler rytteren, er den pågældende observation uafklaret og ikke accepteret. Overskrid ikke billedbudgettet på fire skærmbilleder.

Ældre `Elyra`/`tail1`-målinger stammer fra et andet modelgrundlag og er ikke en aktuel destinationsdom. En eventuel kollision skal måles igen på v2, før den rapporteres som en resterende fejl.

## Bevismateriale og tilbagemelding

Originalerne forbliver i:

```text
~/.var/app/org.luanti.luanti/.minetest/screenshots/
```

Alle nye originaler og skærmbilledmappen sættes til filadgang 600 og mappeadgang 700. Originalerne kopieres ikke til kontaktarket eller til samtalen.

Det afledte resultat oprettes i en entydig mappe:

```text
~/.var/app/org.luanti.luanti/.minetest/dragemod-validering-XXXXXX/kontaktark/kontaktark.png
~/.var/app/org.luanti.luanti/.minetest/dragemod-validering-XXXXXX/kontaktark/manifest.json
```

Scriptet udskriver de faktiske stier samt de anvendte originalers stier. Vedlæg kun det afledte `kontaktark.png` og `manifest.json` i tilbagemeldingen til orkestreringen. Tilføj den viste modcommit, antallet af observerede startdrager og eventuelle uafklarede vingefaser. Upload ikke originaler, adgangskoder eller fulde logge.

Manifestet registrerer originalernes filnavne, dimensioner og SHA-256 samt resultatets SHA-256. De afledte filer får filadgang 600, og deres mapper får mappeadgang 700.

## Verifikation og åbne observationer

- Tagget `session15-rytter-v2` er kontrolleret til commit `d8fb226457c4bb7d6792dda4ec7a3b37799058ee`. Hele det hentede arkiv er sammenlignet med committen, inklusive `gait.lua`, `models/dragemod_drage.b3d`, `models/dragemod_usynlig.obj` og `textures/dragemod_drage.png`.
- Scriptrevision `e6280fd215931cda585701379cb1a7fea2dd91a6` er kontrolleret med SHA-256 `ecbc454e73e5bc25d0ce7f4730a8c763421ce65e02d3b3375d7a4c609f04b69a`.
- 48 Lua-afprøvninger, numerisk model- og gangvalidering, ni billedanalyseafprøvninger, installationskontroller og begge scriptattrapper er bestået.
- Almindelig motorintegration, fjern genindlogging med afstand 200 og opgradering fra `d3b612133d565c6dd1507502ad7ab0297aa2c03c` med afstand 200 er kørt sekventielt med bestået resultat.
- Destinationsmockens fem skærmbilleder bekræfter udvælgelse af højst fire kilder, manifestkæde og filadgang 600 for alle fem originaler.
- Lokale flyve- og gangserier er accepteret inden for billedbudgettet. Monteret frame 15 er stadig visuelt uafklaret på grund af vingokklusion.
- Destinationsbilleder, entitetsantal, rytterkontakt, kameraafstand, vinger og terrestriske stillinger forbliver uvaliderede, indtil forløbet er kørt på destinationsmaskinellen.
