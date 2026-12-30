# Fokuseret destinationsafprøvning af genindlogging

> **Trukket tilbage:** Kandidat `84cabda06bbe6e8403a2a71764bb7a69f2406bd6` og downloadblokken nedenfor må ikke bruges. En efterfølgende CI-kørsel reproducerede erstatning og fjernelse af originalen fra den ældre version. En ny fastlåst vejledning udstedes efter rettelse og grøn CI.

## Formål og bevisgrænse

Denne afprøvning kontrollerer de to meldte fejl: startdragen dubleres eller mangler efter genindlogging, og montering eller rytterankeret er forkert efter genindlogging.

Automationen og CI er bestået for den fastlåste kandidat. Destinationens egen verden skal stadig bekræfte resultatet. Kameraafstand, FOV, gang og vingeartefakter er ikke ændret af denne kandidat og må ikke bruges som skjulte acceptkriterier her.

## Fastlåste versioner

- Spillogik og testgrundlag: `84cabda06bbe6e8403a2a71764bb7a69f2406bd6`
- Arkiv-SHA-256: `0f7aecce9b1a19948cdef847695b1988ade868185971749732f9fba230d3e7d7`
- Scriptcommit: `1bafaa730dc9d74dbafec6fa366cb2f3fff33d38`
- Script-SHA-256: `56357adb977db9b548dbe19f44cd37d0b142a40517ab51606e66507261084449`
- VoxeLibre: `4492ce6ff8d856daa4567abe2ea689f4e7a39842`

[Teknisk status og CI-beviser](session13-genindlogging-status.md)

## Forudsætninger og sikkerhedskopi

1. Afprøvningen bruger Fedora Silverblue med Flatpak-pakken `org.luanti.luanti`, `curl`, `tar`, `sha256sum`, `mktemp` og netværksadgang til GitHub.
2. Luk Luanti før verdensmappen kopieres. Scriptet lukker også en kørende Luanti, men en sikkerhedskopi skal laves før scriptet ændrer verdenen.
3. Vælg den eksisterende VoxeLibre-verden, som har vist fejlen. Genåbn den på samme sted, hvor startdragen sidst blev efterladt.
4. Scriptet ændrer verdens `worldmods`, kreative indstilling og vejr. Det kan ikke rulle ændringer i entiteter og modlager tilbake.

Sæt verdens fulde sti og lav en entydig sikkerhedskopi, hvis originalen skal bevares:

```sh
DRAGEMOD_WORLD=/fuld/sti/til/verden
BACKUP=$(mktemp -d "${DRAGEMOD_WORLD%/}-sikkerhedskopi-XXXXXX")
cp -a "$DRAGEMOD_WORLD/." "$BACKUP/"
printf 'Sikkerhedskopi: %s\n' "$BACKUP"
```

Kontrollér, at kopien er færdig og angiver den ventede verdensmappe, før næste blok køres.

## Hentning, kontrol og start

Kør hele blokken med samme `DRAGEMOD_WORLD` i terminalen:

```sh
(
set -eu
: "${DRAGEMOD_WORLD:?Sæt DRAGEMOD_WORLD til verdens fulde sti}"
WORK=$(mktemp -d /tmp/dragemod-session13-XXXXXX)
trap 'rm -rf "$WORK"' EXIT
SCRIPT="$WORK/afproev-dragemodifikation.sh"
curl -fsSL "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/1bafaa730dc9d74dbafec6fa366cb2f3fff33d38/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh" -o "$SCRIPT"
printf '%s  %s\n' '56357adb977db9b548dbe19f44cd37d0b142a40517ab51606e66507261084449' "$SCRIPT" | sha256sum -c -
sh "$SCRIPT" "$DRAGEMOD_WORLD"
)
```

Afbryd ved SHA-256-fejl eller uventet verdensmappe. Terminalen skal vise:

```text
Dragemod-version: 84cabda06bbe6e8403a2a71764bb7a69f2406bd6
```

## Første genindlogging med den nye version

1. Vent, til verdenen er indlæst. Tæl startdrager nær spillerens og dragens tidligere position. Der skal være præcis én.
2. Kontrollér, at det er den tidligere drage ud fra position, ejer, sadel og halsbånd. Beskeden `En tæmmet og sadlet startdrage er fremkommet i nærheden.` må ikke betyde, at en erstatning er fremkommet, mens originalen stadig findes.
3. Kontrollér, at ingen rytter sidder fastlåst på dragen før montering.
4. Vælg en tom plads i hotbaren og højreklik på startdragen. Montering skal kunne gennemføres.
5. Kontrollér rytterens placering mod ryggen og kontakten med knoglen `body`, rytterens nuleoffset og dragens rotation. Rytteren må ikke være forskudt, roteret forkert eller efterladt ved den gamle position.
6. Kontrollér, at spillerens FOV er uændret. Stig af med højreklik og tom hånd.

## Anden genindlogging uden ny installation

1. Luk verdenen og genåbn samme verden uden at køre installationsscriptet igen og uden at udskifte programfilerne.
2. Gentæl startdrager og kontrollér, at samme drage genbruges uden dublet eller erstatning.
3. Montér igen og gentag kontrollen af rytteranker, rytterkontakt, rotation og FOV.
4. Stig af og kontrollér, at spilleren ikke stadig er vedhæftet.

Hvis en fejl opstår, noteres det præcise trin, antallet af drager, spillerens og dragernes positioner samt ordlyden af fejlmeddelelsen. Skift ikke til en ældre modversion under forløbet.

## Resultatskema

Udfyld hvert punkt med `ja`, `nej` eller `ikke kontrolleret` og tilføj præcise observationer:

```text
Version:
Verden og sikkerhedskopi:
Position ved genindlogging:
Præcis én startdrage efter første genindlogging:
Samme startdrage genbrugt efter første genindlogging:
Ingen fastlåst rytter før montering:
Montering mulig efter første genindlogging:
Rytteranker og rytterkontakt korrekte:
Rotation og modelstørrelse uændrede:
FOV uændret under og efter ridning:
Præcis én startdrage efter anden genindlogging:
Samme startdrage genbrugt efter anden genindlogging:
Montering og rytteranker korrekte efter anden genindlogging:
Fejltekst og skærmbilledfiler:
Øvrige observationer:
```

Tag kun skærmbilleder, når en observation skal dokumenteres. Nedskalér bilag før deling. Resultatet skal arkiveres som et nyt checkpoint; lokale tests erstatter ikke denne destinationsobservation.
