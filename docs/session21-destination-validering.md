# Session21: Destinationsvalidering af fælles terrestre haleanimation

> **Aktuel status:** Den visuelle destinationsafprøvning af dragemodversion `277f2ac53fceb4099c0cf5bc51273fc8c42d0889` er godkendt i Session21. Se [destinationsgodkendelsen](session21-destinationsgodkendelse.md) for afgørelsens omfang og bevisafgrænsning. Vejledningen nedenfor bevares som proveniens for den afprøvede kandidat. Session18s godkendelse af `d1898a2443df119bcd000e9b9c3eb29d6f51e891` er separat historisk proveniens.

## Fastlåst tilstand

Destinationskørslen skal bruge præcist disse versioner:

| Del | Commitidentifikator | SHA-256 |
| --- | --- | --- |
| Dragemodifikation | `277f2ac53fceb4099c0cf5bc51273fc8c42d0889` | Arkiv: `febd9fd7a7d00b3d1d028c327dee06c22522d3230c2bfc3aabe79fb914a772b6` |
| Destinationsscript | `74a83dfcb30033f52ac25834e2d0aa7948d05166` | Script: `1335d990bcbb33676098469ec22588436e1c6ac61bd68d1df436dd53cdb843fd` |
| VoxeLibre | `4492ce6ff8d856daa4567abe2ea689f4e7a39842` | Arkiv: `3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98` |

Den uforanderlige adresse for scriptet er:

`https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/74a83dfcb30033f52ac25834e2d0aa7948d05166/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh`

Scriptet henter dragemodifikationen fra codeload med den fastlåste commitidentifikator og kontrollerer arkivets SHA-256 før installation.

## Forudsætninger og sikkerhed

Destinationsmaskinellen skal være Fedora Silverblue med Flatpakprogrammet `org.luanti.luanti` samt `flatpak`, `curl`, `tar`, `sha256sum` og `python3`. Gem åbent arbejde før start. Scriptet lukker selv en kørende Luanti før installation.

Brug en offerbar testverden. Startkommandoen bruger `--sikkerhedskopi`, så en eksisterende valgt verden bevares før ændringer. Hvis flere verdener findes, standser scriptet og viser navnene. Vælg derefter udtrykkeligt en offerbar testverden som beskrevet nedenfor. Sikkerhedskopiens sti udskrives og skal bevares.

## Samlet startkommando

Kopiér hele blokken til en terminal på destinationsmaskinellen:

```sh
DRAGEMOD_WORK=$(mktemp -d /tmp/dragemod-session21-destination-XXXXXX) || exit 1
DRAGEMOD_SCRIPT="$DRAGEMOD_WORK/afproev.sh"
curl -fsSL "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/74a83dfcb30033f52ac25834e2d0aa7948d05166/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh" -o "$DRAGEMOD_SCRIPT" &&
printf '%s  %s\n' '1335d990bcbb33676098469ec22588436e1c6ac61bd68d1df436dd53cdb843fd' "$DRAGEMOD_SCRIPT" | sha256sum -c - &&
sh "$DRAGEMOD_SCRIPT" --sikkerhedskopi
```

Hvis scriptet viser flere verdener, køres det igen med navnet på en offerbar testverden. Eksemplet `dragemod` skal erstattes med det viste navn:

```sh
sh "$DRAGEMOD_SCRIPT" --sikkerhedskopi dragemod
```

Stop ved kontrolsumfejl, versionsafvigelse eller installationsfejl. Et billede fra en afvigende tilstand må ikke bruges som bevis for den fastlåste kandidat.

## Nødvendige observationer i spillet

1. Kontrollér at versionlinjerne viser modcommit `277f2ac53fceb4099c0cf5bc51273fc8c42d0889` og arkivkontrolsum `febd9fd7a7d00b3d1d028c327dee06c22522d3230c2bfc3aabe79fb914a772b6`.
2. Find den tæmmede og sadlede startdrage nær startpositionen. Kontrollér at halsbåndet er guldfarvet. Lad dragen stå stille, og følg hvilehalen gennem en hel rolig cyklus.
3. Højreklik med tom hånd for at stige op, og brug `C` for tredjepersonskamera. Gå fremad på fladt land, og se dragen fra siden, så hele halen kan ses.
4. Følg halen under gang. Den skal bruge samme rolige hvileanimation som før montering, med samme amplitude og fasehastighed gennem hele halekæden. Halespidsen skal bevæge sig op og ned uden at skifte til en hurtigere ganganimation eller svinge voldsomt.
5. Tag det første skærmbillede med `F12` fra siden, når halespidsen er hævet, og det andet skærmbillede med `F12` fra samme relative kameraposition, når halespidsen er sænket.
6. Stig af med højreklik og tom hånd. Lad dragen stå stille, og tag det tredje skærmbillede med `F12` fra siden i hvile. Brug højst ét yderligere skærmbillede for halsbånd, montering, rytterkontakt, vinger eller flyveovergang. Afslut Luanti efter højst fire nye skærmbilleder.

Scriptet opretter derefter automatisk ét kontaktark og et manifest af de seneste højst fire nye skærmbilleder. Originalerne forbliver i Luantis skærmbilledmappe med adgangsbegrænsning og kopieres ikke.

## Acceptkriterier

| Observation | Accepteret | Afvist eller uafklaret |
| --- | --- | --- |
| Terrestrisk hale | Samme rolige bølge gennem alle 12 led i hvile og gang uden skift i amplitude eller tempo | Frossen hale, voldsomme udsving, hurtigere ganganimation eller uafklaret bevægelse |
| Fasebilleder | To gangbilleder og ét hvilebillede viser bevægelse og samme halekarakter | Manglende faseforskel, forskellige animationer eller kamera, som skjuler halen |
| Version | Begge versionlinjer matcher tabellen ovenfor | Enhver afvigelse eller manglende versionslinje |
| Øvrige observationer | Registreres særskilt efter synlighed | Session18s tidligere godkendelse bruges ikke som bevis for den nye haleændring |

## Lokal validering i Session21

- 52 Lua-enhedstests kræver identiske halevinkler ved samme fase i hvile og gang samt fasehastigheden 0,25 cyklus/s under gang.
- Den deterministiske modelkontrol måler 3,878309 rå enheder i terrestrisk spidsbevægelse og maksimalt 2,4° pr. led.
- Faktisk Luanti-loopbackintegration og visuelle hvile- og gangserier er bestået. Det visuelle overblik viser samme haleform ved samme fase.
- Opgradering fra `d3b612133d565c6dd1507502ad7ab0297aa2c03c` med `DRAGEMOD_TEST_RELOGIN_DISTANCE=200` er bestået. Halekravene kører kun på den aktuelle model og ikke på det historiske udgangspunkt.
- Lokal validering er ikke i sig selv destinationsgodkendelse; den separate destinationsafgørelse er registreret i [destinationsgodkendelsen](session21-destinationsgodkendelse.md).

## Returnering af bevis

Returnér kun:

- versionlinjerne for mod og arkiv,
- det afledte kontaktark og dets manifest,
- en kort observation af både hvile- og ganghalen med godkendt, afvist eller uafklaret status,
- eventuel fejltekst og sikkerhedskopiens sti, hvis forløbet standser.

Originaler og fulde logge skal forblive på destinationsmaskinellen. Lokal CI og lokale billeder er ikke destinationsgodkendelse.
