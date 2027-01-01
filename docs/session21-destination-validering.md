# Session21: Destinationsvalidering af halebølge

> **Aktuel status:** Destinationskandidaten er forberedt for dragemodversion `3ae6db9eec536cc3c5b482eef34841ce6846ae7d` og afventer visuel godkendelse fra den nonstokastiske instans. Session18s godkendelse af `d1898a2443df119bcd000e9b9c3eb29d6f51e891` er historisk proveniens og dækker ikke den nye haleændring.

## Fastlåst tilstand

Destinationskørslen skal bruge præcist disse versioner:

| Del | Commitidentifikator | SHA-256 |
| --- | --- | --- |
| Dragemodifikation | `3ae6db9eec536cc3c5b482eef34841ce6846ae7d` | Arkiv: `c21227969ab1f64ad5ecb02513a5b0ccfe0d609340a18a4c5c234f301ad8b7ba` |
| Destinationsscript | `ee132de309554bb4e1ff2d2faee7876774b6823a` | Script: `4bc8ca2af1db16c437921b66eaa87bf285802d5f45a4c8f3b0a2fe10a56fe90d` |
| VoxeLibre | `4492ce6ff8d856daa4567abe2ea689f4e7a39842` | Arkiv: `3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98` |

Den uforanderlige adresse for scriptet er:

`https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/ee132de309554bb4e1ff2d2faee7876774b6823a/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh`

Scriptet henter dragemodifikationen fra codeload med den fastlåste commitidentifikator og kontrollerer arkivets SHA-256 før installation.

## Forudsætninger og sikkerhed

Destinationsmaskinellen skal være Fedora Silverblue med Flatpakprogrammet `org.luanti.luanti` samt `flatpak`, `curl`, `tar`, `sha256sum` og `python3`. Gem åbent arbejde før start. Scriptet lukker selv en kørende Luanti før installation.

Brug en offerbar testverden. Startkommandoen bruger `--sikkerhedskopi`, så en eksisterende valgt verden bevares før ændringer. Hvis flere verdener findes, standser scriptet og viser navnene. Vælg derefter udtrykkeligt en offerbar testverden som beskrevet nedenfor. Sikkerhedskopiens sti udskrives og skal bevares.

## Samlet startkommando

Kopiér hele blokken til en terminal på destinationsmaskinellen:

```sh
DRAGEMOD_WORK=$(mktemp -d /tmp/dragemod-session21-destination-XXXXXX) || exit 1
DRAGEMOD_SCRIPT="$DRAGEMOD_WORK/afproev.sh"
curl -fsSL "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/ee132de309554bb4e1ff2d2faee7876774b6823a/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh" -o "$DRAGEMOD_SCRIPT" &&
printf '%s  %s\n' '4bc8ca2af1db16c437921b66eaa87bf285802d5f45a4c8f3b0a2fe10a56fe90d' "$DRAGEMOD_SCRIPT" | sha256sum -c - &&
sh "$DRAGEMOD_SCRIPT" --sikkerhedskopi
```

Hvis scriptet viser flere verdener, køres det igen med navnet på en offerbar testverden. Eksemplet `dragemod` skal erstattes med det viste navn:

```sh
sh "$DRAGEMOD_SCRIPT" --sikkerhedskopi dragemod
```

Stop ved kontrolsumfejl, versionsafvigelse eller installationsfejl. Et billede fra en afvigende tilstand må ikke bruges som bevis for den fastlåste kandidat.

## Nødvendige observationer i spillet

1. Kontrollér at versionlinjerne viser modcommit `3ae6db9eec536cc3c5b482eef34841ce6846ae7d` og arkivkontrolsum `c21227969ab1f64ad5ecb02513a5b0ccfe0d609340a18a4c5c234f301ad8b7ba`.
2. Find den tæmmede og sadlede startdrage nær startpositionen. Kontrollér at halsbåndet er guldfarvet.
3. Højreklik med tom hånd for at stige op, og brug `C` for tredjepersonskamera. Gå fremad på fladt land, og se dragen fra siden, så hele halen kan ses.
4. Følg halen gennem en hel gangcyklus. Halen skal bøje løbende gennem hele halekæden, og halespidsen skal bevæge sig op og ned. Den må ikke forblive helt lige og stiv.
5. Tag det første skærmbillede med `F12` fra siden, når halespidsen er hævet, og det andet skærmbillede med `F12` fra samme relative kameraposition, når halespidsen er sænket.
6. Stig af med højreklik og tom hånd. Brug højst to yderligere skærmbilleder med `F12` for halsbånd, montering, rytterkontakt, vinger eller flyveovergang. Afslut Luanti efter højst fire nye skærmbilleder.

Scriptet opretter derefter automatisk ét kontaktark og et manifest af de seneste højst fire nye skærmbilleder. Originalerne forbliver i Luantis skærmbilledmappe med adgangsbegrænsning og kopieres ikke.

## Acceptkriterier

| Observation | Accepteret | Afvist eller uafklaret |
| --- | --- | --- |
| Terrestrisk hale | Løbende bøjning gennem hele halekæden og synlig bevægelse af spidsen op og ned | Helt lige eller stiv hale, frossen halekæde eller uafklaret bevægelse |
| Fasebilleder | To sidebilleder viser hævet og sænket halespids | Manglende faseforskel eller kamera, som skjuler halen |
| Version | Begge versionlinjer matcher tabellen ovenfor | Enhver afvigelse eller manglende versionslinje |
| Øvrige observationer | Registreres særskilt efter synlighed | Session18s tidligere godkendelse bruges ikke som bevis for den nye haleændring |

## Returnering af bevis

Returnér kun:

- versionlinjerne for mod og arkiv,
- det afledte kontaktark og dets manifest,
- en kort observation af halebølgen med godkendt, afvist eller uafklaret status,
- eventuel fejltekst og sikkerhedskopiens sti, hvis forløbet standser.

Originaler og fulde logge skal forblive på destinationsmaskinellen. Lokal CI og lokale billeder er ikke destinationsgodkendelse.
