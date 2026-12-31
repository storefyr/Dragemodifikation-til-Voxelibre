# Fokuseret destinationsafprøvning af genindlogging

> **Aktuel udgave:** Denne vejledning erstatter den tilbagetrukne kandidat `84cabda06bbe6e8403a2a71764bb7a69f2406bd6`. Kandidat `98b0e035cb3922cb4e1e096eccd949bf7554e782` har bestået både push- og PR-CI inklusive nær, fjern og fjern opgradering.
>
> **Resultat:** Kameraafstand og genindlogging er efterfølgende valideret på destinationen. Se [destinationsvalideringen](session13-destinationsvalidering.md). Vejledningen beholdes som reproduktionsvejledning.

## Formål og bevisgrænse

Denne afprøvning kontrollerer de to meldte fejl: startdragen dubleres eller mangler efter genindlogging, og montering eller rytterankeret er forkert efter genindlogging.

Automationen og CI var bestået før destinationsafprøvningen. Destinationen har efterfølgende valideret genindlogging og kameraafstand. FOV, gang og vingeartefakter er ikke ændret af denne kandidat; de to vingeartefakter er fortsat åbne.

## Fastlåste versioner

- Spillogik og testgrundlag: `98b0e035cb3922cb4e1e096eccd949bf7554e782`
- Arkiv-SHA-256: `7ffce766b098879d9bdd8a86fd43bd737179d576f7f27c085fc698b33f414fb8`
- Scriptcommit: `247e7f75de866502a7cb8121bb15c4abe4b62d4a`
- Script-SHA-256: `c55c346d52791fd08d2cd2ee8cbd027a1abd1d906ca5758f0853ca368a4373fe`
- VoxeLibre: `4492ce6ff8d856daa4567abe2ea689f4e7a39842`

[Teknisk status og CI-beviser](session13-genindlogging-status.md)

## Forudsætninger og offerbar testverden

1. Afprøvningen bruger Fedora Silverblue med Flatpak-pakken `org.luanti.luanti`, `curl`, `tar`, `sha256sum`, `mktemp` og netværksadgang til GitHub.
2. **`afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh` afprøves på en offerbar testverden.** Der laves ingen sikkerhedskopi som standard.
3. Vælg en VoxeLibre-verden, som kan slettes og genskabes uden tab af værdifuldt arbejde. Genåbn den på samme sted, hvor startdragen sidst blev efterladt.
4. Scriptet lukker selv Luanti og ændrer verdens `worldmods`, kreative indstilling og vejr. Brug ikke en verden med data, som skal bevares. Tilvalget `--sikkerhedskopi` findes kun for værdifulde verdener og er ikke en del af dette standardforløb.

## Hentning, kontrol og start

Kør hele blokken i en terminal. Hvis `DRAGEMOD_WORLD` ikke er sat, vælger scriptet selv den eneste eksisterende verden eller opretter en ny offerbar testverden:

```sh
(
set -eu
WORK=$(mktemp -d /tmp/dragemod-session13-XXXXXX)
trap 'rm -rf "$WORK"' EXIT
SCRIPT="$WORK/afproev-dragemodifikation.sh"
curl -fsSL "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/247e7f75de866502a7cb8121bb15c4abe4b62d4a/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh" -o "$SCRIPT"
printf '%s  %s\n' 'c55c346d52791fd08d2cd2ee8cbd027a1abd1d906ca5758f0853ca368a4373fe' "$SCRIPT" | sha256sum -c -
if [ -n "${DRAGEMOD_WORLD:-}" ]; then
	sh "$SCRIPT" "$DRAGEMOD_WORLD"
else
	sh "$SCRIPT"
fi
)
```

Hvis flere verdener findes, stopper scriptet og viser deres navne. Sæt `DRAGEMOD_WORLD=Verdensnavn` eller den fulde verdenssti, og kør samme blok igen. Der skal ikke laves nogen manuel sikkerhedskopi.

Afbryd ved SHA-256-fejl eller uventet verdensmappe. Terminalen skal vise:

```text
Dragemod-version: 98b0e035cb3922cb4e1e096eccd949bf7554e782
Sikkerhedskopi: ikke oprettet (offerbar testverden).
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

Efter genindlogging er det forventet, at spilleren er frigjort. Automatisk genmontering er ikke et krav; den manuelle montering i trin 3 er den accepterede kontrol.

Hvis en fejl opstår, noteres det præcise trin, antallet af drager, spillerens og dragernes positioner samt ordlyden af fejlmeddelelsen. Skift ikke til en ældre modversion under forløbet.

## Resultatskema

Udfyld hvert punkt med `ja`, `nej` eller `ikke kontrolleret` og tilføj præcise observationer:

```text
Version:
Offerbar testverden:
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
