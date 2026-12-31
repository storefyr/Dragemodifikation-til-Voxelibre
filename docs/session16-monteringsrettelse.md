# Session16: Vingeobservation og monteringsrettelse

## Observation og status

- Udgangspunkt: `f561f7fe9a2d6dd8625e213dc95a24ced2098a82` på PR16.
- Destinationsobservationen rapporterer foldede dragevinger som visuelt godkendte og samtidig manglende montering ved højreklik. Ingen destinationsfiler var vedlagt, så observationen er registreret som en rapport fra samtalen.
- Den manglende montering er reproduceret lokalt før rettelsen med fejlen `Vingepunktet ramte ikke den synlige dragemodel`.
- Årsagen er rettet, og alle lokale automatiserede kontroller er bestået. Montering på destinationsmaskinellen skal gentestes med den nye fastlåste revision. Der er ikke oprettet et versionsmærke.

Den tidligere vingeaccept gælder den observerede C/D-geometri, som er uændret. En ny begrænset rytteroptagelse efter rettelsen viser ingen tydelig rektangulær markeringsramme i det valgte udsnit, men er ikke en ny destinationsgodkendelse.

## Dokumenteret årsag

Den synlige dragemodel havde `pointable = false` og en nulstillet selectionbox. Den usynlige styreenhed havde kun en markeringsboks på 3×2×3 blokke. C/D-modellens neutrale ydre mål er cirka 6,2 blokke brede, 5,5 blokke høje og 15,4 blokke lange. Højreklik på vinger, hals eller hale kunne derfor ramme tom luft, mens eksisterende tests kaldte `right_click` direkte på styreenhedens objekt og omgik spillerens sigtekorn.

Den nye regressionstest sigter mod et vingepunkt uden for styreenhedens gamle boks. Før rettelsen fejlede raycast-kontrollen. Efter rettelsen rammer samme punkt den synlige model, og højreklik på modellen monterer og afmonterer spilleren én gang.

## Rettelse

Den synlige entitet er nu pegbar og videresender ét højreklik med `parent:right_click(clicker)`. Dermed genbruges VoxeLibres fulde højreklikkæde, herunder navneskilte og siddestilling, uden at ændre styreenhedens kollisionsboks, vingegeometri eller rytteranker.

Selectionboxen er `{-7.406, 0.693, -9.231, 7.406, 6.967, 6.933, rotate = true}` i blokke fra den synlige models position. `tests/model/selection_geometry.py` genberegner grænsen fra 257 gangstillinger og alle 21 flyvebilleder med 0,1 bloks margin og kontrollerer den faktiske Lua-værdi. De yderste punkter kommer fra flyveanimationen, ikke de foldede vinger.

## Verifikation

- Regressionstesten var rød før rettelsen og er grøn efter rettelsen.
- Almindelig integration med automatisk klient er bestået.
- Fjern genindlogging med afstand 200 er bestået.
- Opgradering fra `d3b612133d565c6dd1507502ad7ab0297aa2c03c` med afstand 200 er bestået. Raycast-kontrollen kører kun i fasen med den aktuelle produktionsmodel, ikke på det bevidst gamle udgangsgrundlag.
- 49 Lua-afprøvninger, numerisk B3D- og vingegeometrivalidering, selectionboxkontrol, deterministisk ganggenerering og ni billedanalyseafprøvninger er bestået.
- Installation, begge scriptattrapper, Lua-, Python- og skalsyntaks samt `git diff --check` er bestået.
- Én visuel rytteroptagelse på 960×720 bestod PNG-, markør- og kameravalidering. Det afledte 320×240-kontaktark viser ingen tydelig rektangulær markeringsramme i det valgte udsnit.

Bevis-ID `dragemod-mount-visual-xnki7X` indeholder originalen med SHA-256 `6f1fb95a01c340cf13202c7eb832bdf5cf12a7498b34eff74da0c85d035d351e`. Det afledte kontaktark under `dragemod-mount-analysis-ZLtwxj` har SHA-256 `c8872f4733461786b315563f6a0625ca910cfa7eef055121d2981dc553cc4e7b`; manifestet har SHA-256 `bace340e77e8e2d6b2fdb1f06164eefb2113772c4d2f0e4a6304bc173a31c30d`. Mapper har adgang 700 og filer adgang 600. Originalen er ikke kopieret til depotet.

## Åbent destinationskrav

Den nye revisionspin skal bruges til en fornyet destinationskørsel. Højreklik skal afprøves på en foldet vinge og på kroppen med tom hånd. Montering og afstigning skal begge bekræftes, og de fire billeders budget skal stadig dække jord, gang, synlig rytter og den tidligere okkluderede vingefase samt halen. Ingen destinationslukning eller udgivelse må registreres før resultatet er vurderet.
