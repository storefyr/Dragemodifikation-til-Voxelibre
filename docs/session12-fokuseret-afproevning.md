# Fokuseret afprøvning af rotation og ridekamera

> **Trukket tilbage:** FOV ændringen er forkastet på destinationsmaskinellet og tilbagerullet. Downloadblokken og scriptcommit `723f782a1e980d3f2586a090a4c6d94e9c04d016` må ikke bruges til en ny afprøvning. Se [destinationsresultatet](session12-destinationsresultat.md) for den gældende status.

## Fastlåste versioner

- Spillogik: `8a2a432083a6b3a5b288239683eb8fd3c75ccfa4`
- Arkiv-SHA-256: `72a2f4501e3b7fa586a43fe6a43bbb8821a02141ccac03db86f57cef22e8ef24`
- Scriptcommit: `723f782a1e980d3f2586a090a4c6d94e9c04d016`
- Script-SHA-256: `cfccf820abbdc2c07e6b78a42ec0fcbd257e6675de349b12373f5dd4d9cf467d`
- VoxeLibre: `4492ce6ff8d856daa4567abe2ea689f4e7a39842`

Rotationsmeshen er kontrolleret lokalt. FOV 1,50 forbedrer det observerede overblik, men flytter ikke den fysiske kameraposition. Gang, vingeartefakter og topfartsflimmer er ikke dokumenteret løst og skal vurderes uden antagelser om rettelser.

## Forudsætninger og forsigtighed

1. Brug Fedora Silverblue med Flatpak-pakken `org.luanti.luanti`. Kontrollér med `flatpak info org.luanti.luanti`.
2. Kontrollér, at `curl`, `tar`, `sha256sum` og `mktemp` er tilgængelige, og at netværksadgang til GitHub fungerer.
3. Gem igangværende arbejde. Scriptet lukker en kørende Luanti før installation.
4. Scriptet ændrer den valgte verdens `worldmods`, kreative indstilling og vejr. Brug en verden, hvor disse ændringer er acceptable.
5. Brug den vedhæftede downloadblok og ikke en ældre lokal scriptkopi.

## Download og start

Kør hele blokken i en terminal:

```sh
(
set -eu
WORK=$(mktemp -d /tmp/dragemod-session12-XXXXXX)
trap 'rm -rf "$WORK"' EXIT
SCRIPT="$WORK/afproev-dragemodifikation.sh"
curl -fsSL "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/723f782a1e980d3f2586a090a4c6d94e9c04d016/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh" -o "$SCRIPT"
printf '%s  %s\n' 'cfccf820abbdc2c07e6b78a42ec0fcbd257e6675de349b12373f5dd4d9cf467d' "$SCRIPT" | sha256sum -c -
if [ -n "${DRAGEMOD_WORLD:-}" ]; then
	sh "$SCRIPT" "$DRAGEMOD_WORLD"
else
	sh "$SCRIPT"
fi
)
```

Hvis flere verdener findes, stopper scriptet og viser navnene. Sæt derefter verdens fulde sti før den samme blok og kør den igen:

```sh
DRAGEMOD_WORLD=/fuld/sti/til/verden
```

Kontrollér, at SHA-256-kontrollen viser `OK`, og at terminalen viser:

```text
Dragemod-version: 8a2a432083a6b3a5b288239683eb8fd3c75ccfa4
Kontrollér kameraafstand bagfra og front samt dragens retning, gang, rytterkontakt og vingeartefakter under gang og flyvning.
```

Afbryd ved SHA-256-fejl, forkert versionsnummer eller uventet verdensmappe. Det afviste arkiv eller script må ikke bruges som bevis.

## Montér startdragen

1. Vent, til verdenen er indlæst. Startdragen skal fremkomme nær spilleren med beskeden `En tæmmet og sadlet startdrage er fremkommet i nærheden.`
2. Vælg en tom hotbar-plads og højreklik på startdragen. Beskeden `Ridning: brug bevægelsestasterne, mus, hop, snig og specialtasten for flyvning.` skal vises.
3. Hvis startdragen mangler, findes i dublet eller ikke kan monteres, noteres version, verdensmappe og præcis fejltekst. Skift ikke til en ældre modversion.

## Kontrollér rotation

1. Vælg et fast pejlemærke i landskabet og notér dragens starretning.
2. Hold den normale fremadtast nede kort, normalt `W`, og drej musen cirka 90° mod højre. Slip fremadtasten.
3. Gentag drejningen, så dragens controller har været omkring 0°, 90°, 180° og 270°.
4. Kontrollér, at den synlige drage og rytteren følger hver ny retning. En drage, der bliver ved med at pege mod nord uanset controllerens retning, er en fejl.
5. Kontrollér samtidig, at modellens størrelse og farver er uændrede, og at der ikke fremkommer en ekstra synlig controller eller sort silhuet.

## Kontrollér kamera og rytterkontakt

1. Kameratasten hedder `keymap_camera_mode` og er normalt `C`. Rækkefølgen er førsteperson → tredjeperson bagfra → tredjeperson front → førsteperson.
2. Kontrollér tredjeperson bagfra. Hele dragen og rytteren skal give et bedre overblik end den tidligere beskårne visning, og rytterens såler skal have kontakt med ryggen.
3. Kontrollér tredjeperson front med samme krav. Notér forskelle mellem retningerne i stedet for at antage, at de er identiske.
4. Kontrollér førsteperson. FOV 1,50 gælder også her. Notér blokeret udsyn, ubehag eller uacceptabel forvrængning under bevægelse.
5. Hold `W` nede i nogle sekunder i hver tredjepersonsretning. Kontrollér framing, rytterkontakt og om skridtene opleves roligere og længere end de tidligere små hurtige trip.
6. Stig af med højreklik og tom hånd. Standard-FOV og spillerens normale kameraværdi skal være genoprettet. Ved brug af zoom eller en anden FOV-ændring skal den tidligere værdi genoprettes i stedet.

## Kontrollér flyvning og vinger

1. Montér igen og skift til tredjeperson bagfra.
2. Tryk på specialtasten `aux1`, normalt `E`, for at lette. Hold hoppetasten nede, normalt mellemrum, for at stige.
3. Observer flere fulde vingeslag og notér hvert punkt separat:
   - Rytterens kontakt og følge med kroppen.
   - Om det inderste vingestykke stikker gennem ryggen i vingebaskets bundstilling.
   - Om en sort eller halvtransparent pixel er løsrevet nær venstre skulder eller vingeforkant, og om den følger vingen.
   - Om positionen flimrer ved maksimal opstigning.
   - Om kameraets overblik og rytterkontakt bevares under bevægelse.
4. Slip hoppetasten og tryk på `aux1` igen for at lande. Kontrollér landing, rytterkontakt og kameraoffset.
5. Flyvehastigheden må ikke ændres under observationen. Topfartsflimmer registreres som et selvstændigt resultat.

## Kontrollér genindlogging

1. Stig af med højreklik og tom hånd.
2. Luk verdenen og genåbn samme verden uden at udskifte mod-filerne.
3. Kontrollér, at startdragen genbruges uden dublet.
4. Montér igen og kontrollér rotation, rytterkontakt, FOV og kameraoffset. Stig af, og kontrollér at FOV igen er genoprettet.

## Billeddokumentation

Tag kun skærmbilleder med `F12`, når en observation skal dokumenteres eller afviger. Standardmappen er:

```text
$HOME/.var/app/org.luanti.luanti/.minetest/screenshots
```

Hvis ImageMagick allerede er installeret, kan et bilag nedskaleres før deling:

```sh
convert "/fuld/sti/billede.png" -resize '960x720>' -quality 85 "/fuld/sti/billede.jpg"
```

Installation af billedværktøj er ikke en del af afprøvningen. En præcis teksobservation er tilstrækkelig, når et billede ikke er nødvendigt.

## Resultat der skal arkiveres

Udfyld hvert punkt med `ja`, `nej` eller `ikke kontrolleret` og tilføj præcise observationer:

```text
Version:
Verden:
Rotation ved 0°, 90°, 180° og 270°:
Modelstørrelse og farver uændrede:
Kamera bagfra har acceptabelt overblik:
Kamera front har acceptabelt overblik:
Førsteperson er acceptabel under bevægelse:
FOV genoprettet ved afstigning:
Rytterkontakt under gang:
Rytterkontakt under flyvning:
Roligere og længere skridt:
Foldede vinger ved skulder og krop:
Vinge gennem ryggen under flyvning:
Løsrevet sort eller halvtransparent pixel:
Flimmer ved maksimal opstigning:
Korrekt landing:
Genindlogging uden dublet og med korrekt rytteranker:
Fejltekst og skærmbilledfiler:
```

Resultatet skal arkiveres som et nyt checkpoint. Lokale automatiserede billeder erstatter ikke destinationsobservationerne.
