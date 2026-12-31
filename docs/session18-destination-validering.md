# Session18: Destinationsvalidering af halsbånd

> **Afsluttet status:** Den nonstokastiske instans har efterfølgende godkendt visuelt alt for den fastlåste version `d1898a2443df119bcd000e9b9c3eb29d6f51e891`. Vejledningen bevares som proveniens for den anvendte versionskontrol og observationsramme. Den samlede afgørelse findes i [Session18s destinationsgodkendelse](session18-destinationsgodkendelse.md).

## Fastlåst tilstand

Destinationskørslen skal bruge præcist disse versioner:

| Del | Commitidentifikator | SHA-256 |
| --- | --- | --- |
| Dragemodifikation | `d1898a2443df119bcd000e9b9c3eb29d6f51e891` | Arkiv: `1c9a390dcf632578fecd1da5d3663caadf63fba38d0532023060404ec6e11130` |
| Destinationsscript | `a3d3286340b9360b0bae9b8dd4d43f577c13cad9` | Script: `89854e59420b5c538ac9b8bf11d4210258bca797b76eb866af0c208474b89dee` |

Den uforanderlige adresse for scriptet er:

`https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/a3d3286340b9360b0bae9b8dd4d43f577c13cad9/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh`

Den forventede tilstand har egen halsbåndsskala 1,25, drageskala 3 og registreret effektiv skala 3,75. Baggrund og målemetode findes i [halsbåndcheckpointet](session18-halsbaand-skalering.md).

## Forudsætninger og sikkerhed

Destinationsmaskinellen skal være Fedora Silverblue med Flatpakprogrammet `org.luanti.luanti` samt `flatpak`, `curl`, `tar`, `sha256sum` og `python3`. Gem åbent arbejde før start. Scriptet lukker selv en kørende Luanti før installation.

Kommandoen bruger `--sikkerhedskopi`, så en eksisterende valgt verden bevares før ændringer. Hvis flere verdener findes, standser scriptet og viser navnene. Vælg da en offerbar testverden som beskrevet nedenfor. Sikkerhedskopiens sti udskrives og skal bevares.

## Samlet startkommando

Kopiér hele blokken til en terminal på destinationsmaskinellen:

```sh
DRAGEMOD_WORK=$(mktemp -d /tmp/dragemod-session18-destination-XXXXXX) || exit 1
DRAGEMOD_SCRIPT="$DRAGEMOD_WORK/afproev.sh"
curl -fsSL "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/a3d3286340b9360b0bae9b8dd4d43f577c13cad9/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh" -o "$DRAGEMOD_SCRIPT" &&
printf '%s  %s\n' '89854e59420b5c538ac9b8bf11d4210258bca797b76eb866af0c208474b89dee' "$DRAGEMOD_SCRIPT" | sha256sum -c - &&
sh "$DRAGEMOD_SCRIPT" --sikkerhedskopi
```

Hvis scriptet viser flere verdener, køres det igen med navnet på en offerbar testverden. Eksemplet `dragemod` skal erstattes med det viste navn:

```sh
sh "$DRAGEMOD_SCRIPT" --sikkerhedskopi dragemod
```

Stop ved kontrolsumfejl, versionsafvigelse eller installationsfejl. Et billede fra en afvigende tilstand må ikke bruges som bevis for den fastlåste kandidat.

## Nødvendige observationer i spillet

1. Kontrollér at versionlinjerne viser modcommit `d1898a2443df119bcd000e9b9c3eb29d6f51e891` og arkivkontrolsum `1c9a390dcf632578fecd1da5d3663caadf63fba38d0532023060404ec6e11130`.
2. Find den tæmmede og sadlede startdrage nær startpositionen. Kontrollér at halsbåndet er guldfarvet. Lad dragen stå i neutralstilling uden rytter.
3. Brug `C` for tredjepersonskamera. Placér kameraet i trekvart, så hals og forparti kan ses, og tag det første skærmbillede med `F12`.
4. Drej kameraet til bagvisning uden at flytte dragen eller ændre dens stilling. Tag det andet skærmbillede med `F12`.
5. Tag højst to yderligere skærmbilleder, kun hvis montering, rytterkontakt, vinger eller terrestriske stillinger også skal observeres. Afslut Luanti efter højst fire nye skærmbilleder.

Scriptet opretter derefter automatisk ét kontaktark og et manifest af de seneste højst fire nye skærmbilleder. Originalerne forbliver i Luantis skærmbilledmappe med adgangsbegrænsning og kopieres ikke.

## Acceptkriterier

| Observation | Accepteret | Afvist eller uafklaret |
| --- | --- | --- |
| Trekvart | Halsbåndet ligger tæt om halsen uden stor frigang eller løs rektangulær ramme | Synlig løs ramme, indlejret markering eller usikker kontakt |
| Bagvisning | Ingen guld stribe gennem ryggen | Synlig stribe gennem ryggen |
| Skjulte dele | Skjulte dele registreres som ikke bedømt | Fuld ringslutning må ikke påstås, når halsbåndet er skjult |
| Version | Begge versionlinjer matcher tabellen ovenfor | Enhver afvigelse eller manglende versionslinje |

## Returnering af bevis

Returnér kun:

- versionlinjerne for mod og arkiv,
- det afledte kontaktark og dets manifest,
- en kort observation for trekvart og bagvisning med godkendt, afvist eller uafklaret status,
- eventuel fejltekst og sikkerhedskopiens sti, hvis forløbet standser.

Store originaler og fulde logge skal forblive på destinationsmaskinellen. Lokal CI og lokale billeder er ikke destinationsgodkendelse. Den efterfølgende udtrykkelige godkendelse fra den nonstokastiske instans er registreret i [Session18s destinationsgodkendelse](session18-destinationsgodkendelse.md); pull request #17 er dermed ikke længere blokeret af dette visuelle valideringskrav.
