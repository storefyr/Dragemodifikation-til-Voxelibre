# Session16: Destinationsvalidering af C/D

> **Historisk halsbåndsversion:** Guidens fastlåste modcommit `663493ac3fe6e55739b896849e6a2938f996f88b` bruger den i Session18 forkastede halsbåndsskala 3 og må ikke bruges til ny halsbåndsvalidering. Øvrige historiske C/D-observationer bevares. Brug [Session18s destinationsvejledning](session18-destination-validering.md) for den aktuelle kandidat og dens fastlåste versionsstop.

## Status og versionsstop

- Modcommit for C/D med monteringsrettelse, sadelmarkering og halsbåndsskalering: `663493ac3fe6e55739b896849e6a2938f996f88b`.
- Modarkivets SHA-256: `38da2e2f3a04cdc1671d2f1f47b7eeaaef929ddf2fd909ac0fb5d3efe2cc177e`. To uafhængige codeload-hentninger gav identiske arkiver.
- Destinationsscriptets revision: `3e0af44409c2db7be5acf8db9b21584604556b1a`.
- Destinationsscriptets SHA-256: `524d46fd6d22861e23ac7324f14f634a9492d242db66c700731bd0d385100450`.
- Det automatiske syntetisatorscript på samme revision har SHA-256 `2c76ffcf56e1bb07e0f5a2ad49641fb4a7cca1062ff10c504bbe2a749bf3d263` og bruger samme modcommit og arkivsum.
- `session15-rytter-v2` på `d8fb226457c4bb7d6792dda4ec7a3b37799058ee` er stadig den seneste fastlåste udgivelse, men dens script må ikke bruges til at validere C/D. `session15-rytter-v1` er tilbagetrukket. Der er ikke oprettet et nyt versionsmærke.
- Den første destinationskørsel rapporterede godkendte foldede vinger og manglende montering. Efter monteringsrettelsen rapporterer den nonstokastiske instans, at en sadlet drage fungerer, men at sadlede og usadlede drager ikke kunne skelnes, og at de aerielle vingerødder virker løsrevne. En senere observation rapporterer en smal ringstribe gennem ryggen. Årsag og rettelse er dokumenteret i [monteringscheckpointet](session16-monteringsrettelse.md), [checkpointet for sadel og vinger](session16-sadel-og-vinger.md) og [halsbåndcheckpointet](session16-halsbaand-skalering.md). Den endelige revision er lokalt valideret, men en fornyet destinationskørsel er ikke udført. Lokal validering og CI er ikke en destinationsgodkendelse.

## Kør på destinationsmaskinellen

Standardforløbet bruger én offerbar testverden og opretter ingen sikkerhedskopi. Brug ikke standardforløbet for en værdifuld verden. Tilvalget `--sikkerhedskopi` hører til et separat forløb, hvor hele verdenen skal bevares.

Når CI for den endelige gren med scriptrevision `3e0af44409c2db7be5acf8db9b21584604556b1a` er bestået, køres følgende samlede kommando i en terminal. Den opretter en entydig midlertidig fil, henter scriptet med fuld commit-SHA, kontrollerer scriptets SHA-256 og starter forløbet:

```sh
SCRIPT=$(mktemp /tmp/dragemod-destination-XXXXXX.sh) &&
curl -fsSL https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/3e0af44409c2db7be5acf8db9b21584604556b1a/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh -o "$SCRIPT" &&
printf '%s  %s\n' '524d46fd6d22861e23ac7324f14f634a9492d242db66c700731bd0d385100450' "$SCRIPT" | sha256sum -c - &&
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
Dragemod-version: 663493ac3fe6e55739b896849e6a2938f996f88b
Dragemod-arkiv SHA-256: 38da2e2f3a04cdc1671d2f1f47b7eeaaef929ddf2fd909ac0fb5d3efe2cc177e
Luanti startes nu med dragemod-version 663493ac3fe6e55739b896849e6a2938f996f88b...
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

Følg alle trin nedenfor i den angivne rækkefølge. Scriptet viser en kortere oversigt før start. Luantis standardtaster er verificeret mod commit `d4692a50d06084b2ad422a8c6b050693563225af`. Hvis destinationsmaskinellen bruger ændrede taster, udføres de tilsvarende handlinger med de ændrede taster, og afvigelsen registreres.

1. Find den tæmmede og sadlede startdrage nær startpositionen, og notér antallet af startdrager før flere drager oprettes. Kontrollér at startdragens halsbånd er guldfarvet. Hold tom hånd, højreklik på en foldet vinge, og kontrollér at montering sker. Højreklik igen for at stige ned. Højreklik derefter på kroppen, kontrollér montering, og stig ned igen. Hvis et af forsøgene fejler, stands og registrér forskellen før billeder tages.
2. Åbn kreativbeholdningen med `I`, vælg `Drageæg`, og placér én ekstra drage på fast grund et par blokke fra startdragen. Hold ikke snig nede under placering, for det ville frembringe en vild drage. Luk beholdningen med `I` igen. Den ekstra drage skal være tæmmet uden sadel og have rødt halsbånd. Notér det nye totale antal drager.
3. Brug `C` for tredjepersonskamera. Placér kameraet, så begge halsbånd og dragernes jordstilling kan ses samtidig, og tag første `F12`-skærmbillede. Kontrollér farveforskellen mellem rød og guld, inderste vingespidser, vingernes forbindelse til skulderområdet, et eventuelt X-formet kryds samt hale og hals/hoved. Hvis begge farver ikke kan ses, er farveobservationen uafklaret; tag ikke et ekstra billede.
4. Montér startdragen med tom hånd, gå og drej, og tag andet `F12`-skærmbillede fra siden under gang. Kontrollér benkæder, terrestrisk stilling, eventuel vinge–ben-gennemtrængning og halen i den målte gangfase.
5. Brug `E` for flyvning, mellemrum for at stige og venstre Shift for at synke. Tag tredje `F12`-skærmbillede i en vingefase med synlig rytter. Kontrollér rytterens kontakt med ryggen, vertikal følge, kameraafstand og vingernes forbindelse til kroppen. Vurdér det accepterede kompromis mellem åbne vingerødder og vingeender gennem ryggen.
6. Tag fjerde og sidste `F12`-skærmbillede i en anden vingefase, fortrinsvis hvor vingen tidligere dækkede rytteren. Hvis rytteren stadig er skjult, er observationen uafklaret og ikke accepteret. Notér den synlige vingefase uden at optage ekstra billeder. Afslut Luanti efter højst fire skærmbilleder; kontaktark og manifest oprettes derefter automatisk.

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

Scriptet udskriver de faktiske stier samt de anvendte originalers stier. Vedlæg kun det afledte `kontaktark.png` og `manifest.json` i tilbagemeldingen til orkestreringen. Tilføj den viste modcommit, destinationsscriptets revision, antallet af observerede startdrager før og efter den ekstra drage, resultaterne af montering på vinge og krop samt afstigning, sammenligningen mellem rød og guld, de målte jord- og flyvefaser, haleobservationen, det aerielle vingekompromis og eventuelle uafklarede rytter- eller vingeobservationer. Upload ikke originaler, adgangskoder eller fulde logge.

Manifestet registrerer originalernes filnavne, dimensioner og SHA-256 samt resultatets SHA-256. De afledte filer får filadgang 600, og deres mapper får mappeadgang 700.

## Verifikation og åbne observationer

- Modarkivets kontrolsum er bekræftet ved to identiske hentninger.
- Skalsyntaks, destinationsattrap, automatisk scriptattrap og `git diff --check` er bestået for scriptpinnet.
- Modcommit `663493ac3fe6e55739b896849e6a2938f996f88b` med monteringsrettelse, sadelmarkering og halsbåndsskalering har bestået lokale kontroller af enheder, model, integration og visuelle forhold. CI for den endelige gren med scriptrevision `3e0af44409c2db7be5acf8db9b21584604556b1a` skal være bestået før kommandoen ovenfor køres.
- Den første destinationskørsel godkendte foldede vinger, men montering fejlede. En senere observation bekræftede ridning med sadel. Den endelige revisions montering på vinge og krop, afstigning, entitetsantal, farveforskel mellem rød og guld, halsbåndets kontakt med ryggen, rytterkontakt, kameraafstand, aerielle vingerødder, terrestriske stillinger og visuelle haleobservation skal valideres på destinationsmaskinellen.
- Ingen destinationslukning eller nyt versionsmærke må registreres, før de nye afledte billeder og manifester er vurderet.
