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

## Detaljeret visuel vurdering

- `docs/session10-front-detalje.jpg` og `docs/session10-trekvart-detalje.jpg` er 984×807 JPEG-ark på henholdsvis 84.351 og 101.362 bytes. Hvert felt er beskåret fra originalen med `480x360+240+150` og nedskaleret til 320×240.
- Frontarket viser to symmetriske, samlede vingekonturer nær kroppen. Trekvartarket viser en smal vinge set på langs af kroppen. Det understøtter den valgte foldede stil frem for udstrakte flyvevinger, men billederne måler ikke de eksakte knoglevinkler.
- Trekvartarkets otte faser viser skiftende løftede og sænkede ben med synlige, overvejende flade såler. Frontarket viser de tilsvarende højre/venstre ændringer. Ingen tydelig jordpenetration er synlig i stikprøverne.
- Statiske billeder kan ikke udelukke fodslæb mellem de otte faser eller bevise de diagonale par alene. Diagonalparrene er derfor også kontrolleret numerisk: `hand.left` og `foot.right` har faseforskydning 0, mens `hand.right` og `foot.left` har 0,5.

## Endelig verifikation

- `tests/visual/validate.py` kontrollerer automatisk filantal, PNG-signatur, chunk-CRC, IEND, dimensions samt alle positionsmarkører. `tests/visual/run.sh` kalder validatoren efter optagelsen.
- Den afsluttende `tests/visual/run.sh` afsluttede med status 0; alle 27 billeder og positioner blev valideret automatisk.
- `sh tests/model/run.sh` bestod både B3D-valideringen og den deterministiske kontrol af `gait.lua`. Største sålcenterfejl er 0,018167 rå enheder, største sålhældning 0,005824 og største vinkelspring 9,133°.
- Alle 41 enhedsafprøvninger består, og begge CI-kørsler for checkpoint `47f4963` er grønne.
- Session10 har ikke ændret `init.lua` eller `gait.lua`, fordi de nye visuelle og numeriske kontroller ikke konstaterede en konkret produktionsfejl. De arkiverede stikprøver godkendes inden for de nævnte grænser; kontinuerlig fodglidning kræver stadig en realtidsvurdering.
