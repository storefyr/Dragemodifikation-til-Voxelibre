# Session10 gangstatus

## Verificeret udgangspunkt

- Session10 overtager `vibe/drage-gangstilling-9a9f8c` på checkpoint `ca90912` uden omskrivning af historikken.
- Pull request #14 er åben mod `main`, og begge CI-kørsler for `ca90912` er grønne.
- Session09 reproducerede neutralbilledet plus otte sidefaser i `/tmp/dragemod-visual-SZOpw0`, men den midlertidige mappe kan ikke forudsættes at findes i en ny sandkasse.
- Sidebillederne alene kan ikke afgøre vingefoldning eller diagonale benpar. Front- og trekvartoptagelser er stadig nødvendige.

## Kontekstbegrænsning

- De foregående sessioners afbrud håndteres som et muligt samspil mellem voksende samtalekontekst og komprimeringssvigt, ikke som en dokumenteret PNG-dekodningsfejl.
- Visuel validering bruger derfor små, nedskalerede eller beskårne billedderivater i stedet for gentagne fulde skærmbilleder.
- Store logge og billeddata holdes uden for samtalen; kun korte, kontrollerede resultater og konstaterede observationer arkiveres.
- Væsentlig viden checkpoints på GitHub før installationer, lange kørsler og visuelle inspektioner.

## Arbejdsplan

1. Kontrollér lokale værktøjer og kør den uændrede visuelle test i en entydig midlertidig mappe.
2. Validér PNG-integritet og konstante positioner programmatisk uden at indlæse store logge.
3. Frembring små billedderivater og udvid derefter testen med front- og trekvartkamera.
4. Ret kun konstaterede fejl, kør numeriske og visuelle kontroller igen og arkivér hvert væsentligt resultat.

## Reproduceret sidekørsel

- Lua 5.1, Xvfb, `xdotool`, `xauth` og ImageMagick er installeret. Lua-syntaksen og alle 41 enhedsafprøvninger består.
- Den uændrede `tests/visual/run.sh` afsluttede med status 0 og leverede neutralbilledet plus fase 0, 4, 8, 12, 16, 20, 24 og 28.
- Alle ni PNG-filer er 960×720, har gyldig CRC for samtlige chunks og slutter præcist med IEND.
- Alle ni positionsmarkører er entydige og konstante: spiller `(14,81.375,0)`, controller `(0,80,0)` og synlig model `(0,80,0)`.
- Det arkiverede `docs/session10-side-kontakt.jpg` er et 744×627 JPEG-kontaktark på 54.815 bytes. Rækkefølgen er neutral, 00, 04 øverst; 08, 12, 16 i midten; 20, 24, 28 nederst.
- Kontaktarket viser en stabil, mørk sideprofil med små bensving og en smal vingespids. Det er ikke tilstrækkeligt til at godkende sålkontakt, diagonale benpar eller vingefoldning; front- og trekvartoptagelser er næste trin.

## Udvidede kameravinkler

- `tests/visual/run.sh` og `tests/visual/worldmods/dragemod_visualtest/init.lua` er udvidet med tre automatiske serier: side, front og trekvart. De oprindelige sidemarkører og filnavne er bevaret.
- Spillerpositionerne er side `(14,81.375,0)`, front `(0,81.375,14)` og trekvart `(10,81.375,10)`. Controller og synlig model forbliver `(0,80,0)`.
- CI kontrollerer nu også syntaksen for det visuelle runnerscript og dets Lua-modul.
- Den udvidede kørsel afsluttede med status 0 og leverede 27 komplette 960×720 PNG-filer med gyldige chunk-CRC og IEND.
- Alle 27 positionsmarkører er entydige og har de forventede konstante positioner pr. kameravinkel.
- `docs/session10-front-kontakt.jpg` og `docs/session10-trekvart-kontakt.jpg` arkiverer de to nye serier som 744×627 JPEG-kontaktark på henholdsvis 52.727 og 57.124 bytes. Rækkefølgen er den samme som for sidearket.
- Front- og trekvartarkene viser mere af kroppens bredde og benenes indbyrdes faser. De mørke miniaturesilhuetter er dog stadig ikke tilstrækkelige til endelig godkendelse af sålkontakt, diagonale benpar eller vingefoldning; et beskåret detaljeark er næste trin.
