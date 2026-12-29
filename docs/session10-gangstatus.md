# Session10 gangstatus

## Verificeret udgangspunkt

- Session10 overtager `vibe/drage-gangstilling-9a9f8c` på checkpoint `ca90912` uden omskrivning af historikken.
- Pull request #14 er åben mod `main`, og begge CI-kørsler for `ca90912` er grønne.
- Session09 reproducerede neutralbilledet plus otte sidefaser i `/tmp/dragemod-visual-SZOpw0`, men den midlertidige mappe kan ikke forudsættes at findes i en ny sandkasse.
- Sidebillederne alene kan ikke afgøre vingefoldning eller diagonale benpar. Front- og trekvartoptagelser er stadig nødvendige.

## Kontekstbegrænsning

- De foregående sessioners afbrud håndteres som et mulig samspil mellem voksende samtalekontekst og komprimeringssvigt, ikke som en dokumenteret PNG-dekodningsfejl.
- Visuel validering bruger derfor små, nedskalerede eller beskårne billedderivater i stedet for gentagne fulde skærmbilleder.
- Store logge og billeddata holdes uden for samtalen; kun korte, kontrollerede resultater og konstaterede observationer arkiveres.
- Væsentlig viden checkpoints på GitHub før installationer, lange kørsler og visuelle inspektioner.

## Arbejdsplan

1. Kontrollér lokale værktøjer og kør den uændrede visuelle test i en entydig midlertidig mappe.
2. Validér PNG-integritet og konstante positioner programmatisk uden at indlæse store logge.
3. Frembring små billedderivater og udvid derefter testen med front- og trekvartkamera.
4. Ret kun konstaterede fejl, kør numeriske og visuelle kontroller igen og arkivér hvert væsentligt resultat.
