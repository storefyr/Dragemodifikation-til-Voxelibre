# Session08 gangstatus

## Genoptagelse fra Session07

- Opgavegrenen er `vibe/drage-gangstilling-9a9f8c`, og det åbne udkast til pull request er #14.
- Checkpoint `f74e444` adskiller server- og scenemarkører, så klienten først starter, når scenen er klar.
- Checkpoint `0737d40` retter den fundne PNG-fejl: Runneren kopierede filen, mens Luanti stadig skrev den. Nu kræves PNG'ens IEND-markør både før og efter kopiering.
- Session07 sluttede under inspektion af fase 12. En ny visuel kørsel skal levere neutralbilledet plus otte fasebilleder, altså ni komplette PNG-filer.

## Foreløbige observationer, som endnu ikke er godkendt

- Neutralstillingen og fase 4 viser en stabil sidepositur med synlige fodsåler og jordkontakt.
- Fase 0 ligner neutralstillingen, men bagbenet virker mere bøjet. Fase 8 har begge fødder fladt på jorden og kun små ændringer fra de tidligere faser.
- Sidebilledet viser en smal, trekantet vingespids opad og bagud. Det er uafklaret, om dette er den foldede vinge set fra siden.
- Modellens hoved peger langs positiv Z. Sidekameraet ligger ved positiv X og ser mod origo, så vingerne langs X kan fremstå som en smal spids på grund af projektionen.
- Sidebillederne alene kan derfor ikke godkende vingefoldning eller diagonale benpar. Front- og trekvartbilleder er nødvendige.

## Næste arbejde

1. Kør `tests/visual/run.sh` med en entydig midlertidig outputmappe og bevar kørselsfilerne til inspektion.
2. Kontrollér ni komplette PNG-filer samt konstante spiller-, controller- og modelpositioner i serverloggen.
3. Inspektér alle sidefaser og tilføj derefter front- og trekvartoptagelser før vingefoldningen vurderes.
4. Ret konstaterede fejl, kør numeriske og visuelle kontroller igen og arkivér hvert væsentligt resultat som et GitHub-checkpoint.

## Verificeret første kørsel

- `tests/visual/run.sh` afsluttede uden fejl og leverede neutralbilledet plus fase 0, 4, 8, 12, 16, 20, 24 og 28.
- Alle ni PNG-filer er 960×720, har gyldig CRC for samtlige chunks og slutter med den korrekte IEND-markør.
- Serverloggen viser for alle ni markører spillerposition `(14,81.375,0)`, controllerposition `(0,80,0)` og modelposition `(0,80,0)`.
- Begge arbejdsgange i CI afsluttede med succes for checkpoint `3f2d234`.
- De midlertidige billeder er endnu ikke en del af depotet. Udvalgte billeder arkiveres efter den visuelle inspektion, så næste session ikke er afhængig af midlertidige mapper.
