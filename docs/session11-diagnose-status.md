# Session11 diagnosestatus efter manuel afprøvning

## Vinger i jordstilling

- Kandidat D har dominante vingevertex fra Y = 3,799701 til Y = 16,848107.
- Kroppens dominante vertex ligger fra Y = 10,426000 til Y = 16,419107, mens fødderne ligger nær Y = 2,7.
- Vingernes laveste punkt ligger derfor nær fødderne og ikke langs ryggen. Dette understøtter den manuelle observation af vinger mellem bagbenene.
- De tidligere kontaktkrav kontrollerede kun det andet led og den øverste vingespids. De kontrollerede ikke hele vingens vertikale udstrækning og kunne derfor ikke afvise fejlen.

## Belysning og sort visning

- Den visuelle testscene er ændret til at genanvende fuld belysning efter hvert modelskridt. Ændringen ligger udelukkende i `tests/visual/worldmods/dragemod_visualtest/init.lua` og ikke i produktionskoden.
- Alle 27 billeder og positionsmarkører består stadig med den fuldt oplyste scene.
- VoxeLibres originale tekstur er overvejende mørk lilla. De tidligere næsten sorte silhuetter kan derfor ikke bruges til at skelne naturlig teksturfarve, utilstrækkelig belysning og egentlig geometrisk blokklipning.
- Belysningstilstandene skal sammenlignes hver for sig, før produktionsændringer foretages.

## Aerial animation

- Den originale B3D-animation er målt numerisk for frames 0–20.
- En enkel akseljusteret kropskasse viser ikke vingevertex over kroppens globale maksimum. Det udelukker ikke penetration gennem en lokal rygflade og er ikke et visuelt bevis.
- En kontrolleret klientserie af flyveframes er derfor nødvendig for at reproducere det inderste vingestykke gennem ryggen og den sorte halvtransparente pixel.

## Topfartsflimmer

- Den tidligere manuelle godkendelse er trukket tilbage. Flimmer ved maksimal opstigning er igen observeret, og den udløsende tilstandsændring er ukendt.
- Ingen hastighedsændring er foretaget. En ny kontrolleret klientmåling skal skelne serverposition, logistisk fysik og klientinterpolation.
