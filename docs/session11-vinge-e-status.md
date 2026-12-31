# Session11 vingekandidat E

## Årsag til skiftet fra D

- Den manuelle afprøvning placerede kandidat D's vinger nede mellem bagbenene.
- Numerisk måling viser, at D's dominante vingevertex når ned på Y = 3,799701, mens kroppen begynder på Y = 10,426000 og fødderne ligger nær Y = 2,7.
- De tidligere krav målte kun udvalgte led og øverste punkter. De målte ikke hele vingens vertikale udstrækning og kunne derfor godkende den forkerte placering.

## Kandidat E

- `wingbone1left`: `(-69.22317, 9.41200, -24.01258)`.
- `wingbone2left`: `(180.15165, 144.18388, -20.95465)`.
- Hele vingen måler Y = 10,024004–17,041233, Z = −9,011668–5,033953 og maksimal |X| = 7,991918.
- Det andet vingeled ligger på Y = 15,335947.
- Modelvalideringen kontrollerer nu hele vingens højde, bredde og længde mod kroppens mål. Kandidat D opfylder ikke det nye nedre højdekrav.

## Klientsammenligning

- Kandidat D og E er optaget i samme fuldt oplyste Luanti-scene med uændret kamera, model, belysning og gangdata.
- `docs/session11-vinge-D-E.jpg` viser D til venstre og E til højre fra side, front og trekvart. Billedet er nedskaleret til 732×828.
- Den visuelle gennemgang placerer E højere ved skulder og krop og væk fra den lave placering ved bagbenene. E er synlig og ikke ekstremt bred i de kontrollerede billeder.
- Alle 27 PNG-filer og positionsmarkører består for E. 43 enhedstests og deterministisk modelgenerering består også.

## Bevarede data og resterende kontrol

- Bensving, jordoffset, rytteroffset 2,8 og `body`-vedhæftningen er uændrede.
- Generatoren har nu `--wing-candidate`, og `gait.lua` arkiverer den valgte kandidat som `wing_candidate = "E"`.
- `DRAGEMOD_WING_CANDIDATE` kan vælge en alternativ kandidat ved diagnostik. Standard er E.
- Den endelige placering skal stadig kontrolleres i destinationsmaskinellets tredjepersonskamera, fordi de automatiserede kameraer ikke er de samme som spillerens manuelle visning.
