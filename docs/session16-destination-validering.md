# Session16: Destinationsvalidering af C/D

## Status og versionsstop

- Modcommit for C/D med monteringsrettelsen: `b483f2ea8eecb2ced4b88e99249b345acc983f1c`.
- Modarkivets SHA-256: `8d46ade8b33d661e271e49468c7dcbdf31f0980dcd9338dab5865fcb3d0987aa`. To uafhængige codeload-hentninger gav identiske arkiver.
- Destinationsscriptets revision: `e8a6f18f14fda924604c43f0ff8518283a25173d`.
- Destinationsscriptets SHA-256: `2608c252a6273f4c9aab0f78e3a747c95f8085e53a40a222069814318e6b5742`.
- Det automatiske syntetisatorscript på samme revision har SHA-256 `edf9b5ca8f44ac709a42307565e0634f90df5991da4064adb5f7643815ac9d4a` og bruger samme modcommit og arkivsum.
- `session15-rytter-v2` på `d8fb226457c4bb7d6792dda4ec7a3b37799058ee` er stadig den seneste fastlåste udgivelse, men dens script må ikke bruges til at validere C/D. `session15-rytter-v1` er tilbagetrukket. Der er ikke oprettet et nyt versionsmærke.
- Den første destinationskørsel rapporterede godkendte foldede vinger og manglende montering. Årsag og rettelse er dokumenteret i [monteringscheckpointet](session16-monteringsrettelse.md). Rettelsen er lokalt valideret, men en fornyet destinationskørsel er ikke udført. Lokal validering og CI er ikke en destinationsgodkendelse.

## Kør på destinationsmaskinellen

Standardforløbet bruger én offerbar testverden og opretter ingen sikkerhedskopi. Brug ikke standardforløbet for en værdifuld verden. Tilvalget `--sikkerhedskopi` hører til et separat forløb, hvor hele verdenen skal bevares.

Når CI for den endelige gren med scriptrevision `e8a6f18f14fda924604c43f0ff8518283a25173d` er bestået, køres følgende samlede kommando i en terminal. Den opretter en entydig midlertidig fil, henter scriptet med fuld commit-SHA, kontrollerer scriptets SHA-256 og starter forløbet:

```sh
SCRIPT=$(mktemp /tmp/dragemod-destination-XXXXXX.sh) &&
curl -fsSL https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/e8a6f18f14fda924604c43f0ff8518283a25173d/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh -o "$SCRIPT" &&
printf '%s  %s\n' '2608c252a6273f4c9aab0f78e3a747c95f8085e53a40a222069814318e6b5742' "$SCRIPT" | sha256sum -c - &&
sh "$SCRIPT"
```

Scriptet kontrollerer selv `flatpak`, `curl`, `tar`, `sha256sum`, `python3`, `cmp`, `diff` og de øvrige nødvendige standardkommandoer. Det standser med en fejlbesked, hvis en kommando eller Flatpakprogrammet `org.luanti.luanti` mangler.

Hvis flere verdener findes, stopper scriptet og viser deres navne. Kør derefter samme hentede script med præcist ét vist navn som argument:

```sh
sh "$SCRIPT" Verdensnavn
```

Erstat `Verdensnavn` med ét af de viste navne. Brug ikke argumentet, hvis verdenen er værdifuld og standardforløbets manglende sikkerhedskopi ikke er acceptabel.

## Kontrollér versionen før spillet bruges

Før Luanti starter, skal terminaluddata indeholde disse linjer:

```text
Installerede programfiler og moddata matcher det verificerede arkiv.
Dragemod-version: b483f2ea8eecb2ced4b88e99249b345acc983f1c
Dragemod-arkiv SHA-256: 8d46ade8b33d661e271e49468c7dcbdf31f0980dcd9338dab5865fcb3d0987aa
Luanti startes nu med dragemod-version b483f2ea8eecb2ced4b88e99249b345acc983f1c...
```

Scriptet sammenligner `init.lua`, `movement.lua`, `gait.lua`, `mod.conf`, `README.md`, `LICENSE`, `locale`, `textures`, `models` og den kreative testudvidelse med det downloadede arkiv før start.

Hvis en anden commit eller arkivsum vises, eller hvis sammenligningen fejler, skal Luanti lukkes uden visuel godkendelse. Notér den viste versionslinje og fejlbeskeden. Den startede modifikation må ikke bruges til at bedømme C/D.

## Automatiseret del

Scriptet udfører følgende trin:

1. En kørende Luanti lukkes kontrolleret med en tidsgrænse på 10 sekunder.
2. Én eksisterende verden vælges, eller den offerbare verden `dragemod` oprettes. Ved flere verdener kræves et entydigt navn.
3. VoxeLibre, dragemodifikationen og billedanalyseværktøjet hentes med faste commit-SHA og verificeres med SHA-256.
4. Verdenen opdateres med kreativtilstand, dragemodifikationen, den kreative testudvidelse og klart vejr.
5. Installerede programfiler og moddata sammenlignes med arkivet. Den fulde modcommit og arkivsum udskrives før Luanti starter.
6. Efter Luantis afslutning udvælges højst de seneste fire nye PNG-skærmbilleder. Ét kontaktark og ét manifest oprettes automatisk.

## Nødvendig visuel handling inden for fire billeder

Følg alle trin i den rækkefølge, som scriptet også viser før start. Luantis standardtaster er verificeret mod commit `d4692a50d06084b2ad422a8c6b050693563225af`. Hvis destinationsmaskinellen bruger ændrede taster, udføres de tilsvarende handlinger med de ændrede taster, og afvigelsen registreres.

1. Find den tæmmede og sadlede startdrage nær startpositionen, og notér antallet af startdrager. Hold tom hånd, højreklik på en foldet vinge, og kontrollér at montering sker. Højreklik igen for at stige ned. Højreklik derefter på kroppen, og kontrollér montering igen. Hvis et af forsøgene fejler, stands og registrér forskellen før billeder tages.
2. Brug `C` for tredjepersonskamera. Stå ved dragen i neutral jordstilling, og tag første skærmbillede med `F12` bagfra. Kontrollér inderste vingespidser, vingernes forbindelse til skulderområdet, et eventuelt X-formet kryds samt hale og hals/hoved.
3. Gå og drej. Tag andet `F12`-skærmbillede fra siden under gang. Kontrollér benkæder, terrestrisk stilling, eventuel vinge–ben-gennemtrængning og halen i den målte gangfase.
4. Brug `E` for flyvning, mellemrum for at stige og venstre Shift for at synke. Tag tredje `F12`-skærmbillede i en vingefase med synlig rytter. Kontrollér rytterens kontakt med ryggen, vertikal følge, kameraafstand og vingernes forbindelse til kroppen.
5. Tag fjerde og sidste `F12`-skærmbillede i en anden vingefase, fortrinsvis hvor vingen tidligere dækkede rytteren. Hvis rytteren stadig er skjult, er observationen uafklaret og ikke accepteret. Notér den synlige vingefase uden at optage ekstra billeder.
6. Afslut Luanti efter højst fire skærmbilleder. Kontaktark og manifest oprettes derefter automatisk.

De gamle `Elyra`/`tail1`-observationer stammer fra et andet modelgrundlag. De to jordbilleder skal bruges til at genmåle halen på C/D, før en kollision rapporteres som en resterende destinationsfejl. Numeriske kontaktpar er ikke i sig selv bevis for synlig gennemtrængning.

## Bevismateriale og tilbagemelding

Originalerne forbliver i:

```text
~/.var/app/org.luanti.luanti/.minetest/screenshots/
```

Alle nye originaler og skærmbilledmappen sættes til filadgang 600 og mappeadgang 700. Originalerne kopieres ikke til kontaktarket eller samtalen.

Det afledte resultat oprettes i en entydig mappe:

```text
~/.var/app/org.luanti.luanti/.minetest/dragemod-validering-XXXXXX/kontaktark/kontaktark.png
~/.var/app/org.luanti.luanti/.minetest/dragemod-validering-XXXXXX/kontaktark/manifest.json
```

Scriptet udskriver de faktiske stier samt de anvendte originalers stier. Vedlæg kun det afledte `kontaktark.png` og `manifest.json` i tilbagemeldingen til orkestreringen. Tilføj den viste modcommit, destinationsscriptets revision, antallet af observerede startdrager, resultaterne af montering på vinge og krop samt afstigning, de fire vingefaser, haleobservationen og eventuelle uafklarede rytter- eller vingeobservationer. Upload ikke originaler, adgangskoder eller fulde logge.

Manifestet registrerer originalernes filnavne, dimensioner og SHA-256 samt resultatets SHA-256. De afledte filer får filadgang 600, og deres mapper får mappeadgang 700.

## Verifikation og åbne observationer

- Modarkivets kontrolsum er bekræftet ved to identiske hentninger.
- Skalsyntaks, destinationsattrap, automatisk scriptattrap og `git diff --check` er bestået for scriptpinnet.
- Monteringsrettelsen `b483f2ea8eecb2ced4b88e99249b345acc983f1c` har bestået lokale enheds-, model- og integrationskontroller. CI for den endelige gren med scriptrevision `e8a6f18f14fda924604c43f0ff8518283a25173d` skal være bestået før kommandoen ovenfor køres.
- Den første destinationskørsel godkendte foldede vinger, men montering fejlede. Den nye revisions montering på vinge og krop, afstigning, entitetsantal, rytterkontakt, kameraafstand, vinger, terrestriske stillinger og visuelle haleobservation skal valideres på destinationsmaskinellen.
- Ingen destinationslukning eller nyt versionsmærke må registreres, før de nye afledte billeder og manifester er vurderet.
