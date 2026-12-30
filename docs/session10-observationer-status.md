# Session10 observationer fra manuel spillesession

## Observerede fejl

- De sammenfoldede vinger befinder sig løsrevet fra dragen cirka en kasses højde over ryggen.
- Spillerfiguren befinder sig også løsrevet over dragens ryg.
- Dragens synlige krop bevæger sig rytmisk op og ned under flyvning, mens spillerfiguren ikke følger bevægelsen.
- Ved maksimal vertikal hastighed opad ses desuden hurtigt positionsflimmer for drage og rytter.

## Bekræftet vingediagnose

- Den numeriske B3D-model viser, at vingekandidat C flytter `wingbone2left` fra Y = 15,311277 i udgangsstillingen til Y = 19,628958 i jordstillingen.
- Kroppens øverste dominerede vertex ligger på Y = 16,419107. Kandidat C når Y = 21,714165 med `wingbone2left`, altså 5,295058 rå enheder over kroppen. Ved den dokumenterede effektive skala på 0,3 verdensenheder pr. rå enhed svarer det til cirka 1,59 blokke.
- Kandidat D holder `wingbone1left` på maksimal Y = 16,848107 og `wingbone2left` på maksimal Y = 16,442567. Begge vingeled og vingespidser forbliver dermed på kroppens højde. Laveste vingevertex er Y = 3,799701 og ligger fortsat over jordplanets reference.
- En rigtig Luanti-klient reproducerer observationen: Kandidat C viser en frit svævende vinge over ryggen, mens kandidat D ligger samlet langs kroppen i samme kameravinkel. Se `session10-vingefoldning-C-D.jpg`; venstre felt er C og højre felt er D.
- De tidligere kontroller målte kun vingernes minimumshøjde og maksimale bredde. De målte ikke leddenes position i forhold til kroppen og kunne derfor ikke opdage denne fejl.

## Rytter og positionsflimmer

- Den synlige model er vedhæftet den usynlige væsenentitet med sit eget offset. Rytterankeret er separat vedhæftet samme væsenentitet med `CAMERA_ANCHOR_OFFSET`, og spilleren er derefter vedhæftet rytterankeret.
- Rytteren deler derfor ikke den synlige models `body`-knogle og kan ikke følge dennes animation. Eksisterende tests kontrollerer kun de angivne attach-offsets, ikke fælles animationsfølge eller faktisk visuel kontakt.
- Den første frie topfartsmåling var ikke gyldig som produktionsbevis, fordi flyveområdet ikke var kontrolleret og diagnosefunktionerne medførte deaktivering. Den viste positionslåsning må ikke bruges som årsagskonklusion.
- Næste måling skal bruge et explicit lufttomt og indlæst område. Den skal skelne logistisk fysik fra klientens interpolation af de separate vedhæftningskæder.

## Arbejdsretning

- Brug kandidat D som udgangspunkt for vingrettelsen og tilføj regressionstests for vingernes højde i forhold til kroppen.
- Undersøg en fælles `body`-vedhæftning for den synlige model og rytterankeret, så rytteren følger samme animation og interpolation.
- Ret først topfartsflimren, når den kontrollerede måling har isoleret den konkrete mekanisme.
