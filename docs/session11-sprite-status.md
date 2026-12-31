# Session11 sprite-styreentitet og flyvetest

## Isoleret årsag

- Styreentiteten og den synlige model brugte samme dragonmesh i henholdsvis skala 1 og 3. De overlappende flader kunne ses som en løs halvtransparent pixel og et inderste vingestykke gennem ryggen.
- `is_visible = false` på styreentiteten skjulte også den vedhæftede synlige model og blev derfor forkastet.
- En gennemsigtig sprite i skala 1 fjernede den overlappende dragonmesh uden at ændre den synlige models størrelse eller position.

## Produktionsrettelse

- `dragemod:drage` bruger nu `visual = "sprite"` med `dragemod_usynlig.png`.
- Meshdefinitionen og animationsdata beholdes for VoxeLibres motor og kompatibilitet.
- Den synlige `dragemod:drage_visual` bruger fortsat `mobs_mc_dragon.b3d` i skala 3.
- Unittest og integrationstest kontrollerer udtrykkeligt, at styreentiteten er sprite, mens den synlige model er mesh.

## Visuelt bevis

- Frame 05 er sammenlignet fra side, front og trekvart med den gamle mesh-styreentitet til venstre og produktionssprite til højre i `docs/session11-flight-mesh-sprite.jpg`.
- Den forudgående gennemgang af mesh og sprite viste, at den løse mørke pixel og det inderste stykke gennem ryggen forsvandt med sprite, mens den synlige model og animation blev bevaret.
- Den efterfølgende produktionsserie består alle 27 PNG-filer og 27 markører med præcise frameområder og faste positioner.
- Produktionsbillederne afviger 1,35–1,94 % RMSE fra den uafhængige spritetestserie i de tre sammenlignede frame 05-billeder. Forskellen kan skyldes separate klientkørsler og bruges ikke som et pixelidentisk bevis.

## Verificerede kontroller

- 43 enhedstests bestået.
- Numerisk model- og determinismevalidering med vingekandidat E bestået.
- Faktisk VoxeLibre-server og -klient bestået med produktionssprite, inklusive tæmning, sadel, montering, ridning, flyvning og afstigning.
- `DRAGEMOD_VISUAL_FLIGHT=1 sh tests/visual/run.sh` består 27 frames 0, 4, 5, 6, 10, 12, 15, 16 og 20 fra side, front og trekvart.
- `DRAGEMOD_VISUAL_CONTROLLER_MODE` kan være `sprite`, `mesh` eller `hidden` til diagnostik. Standard er `sprite`.

## Åbne spor

- Topfartsflimmer er ikke dokumenteret som løst af denne rettelse.
- Begge diagnostiske flyveserier udløste paketkvoteadvarsler: 24 med mesh og 18 med sprite. Det er et separat spor og må ikke forveksles med bevis for eller imod flimmer.
- Den endelige visuelle kontrol skal stadig bruge destinationsmaskinelllets tredjepersonskamera.
