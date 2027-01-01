# Session18: Destinationsgodkendelse

## Afgørelse

Den nonstokastiske instans har i Session18 udtrykkeligt godkendt visuelt alt for dragemodversion `d1898a2443df119bcd000e9b9c3eb29d6f51e891`.

Godkendelsen omfatter den fastlåste produktionskode med halsbåndets egen skala 1,25, dragemodellens skala 3 og den registrerede effektive halsbåndsskalering 3,75. De efterfølgende indskrivninger frem til `ae259ad63485fb0cb630a8a7739c98d0301ad548` ændrer ingen filer under `init.lua`, `movement.lua`, `gait.lua`, `models/`, `textures/`, `locale/` eller `mod.conf`; den visuelle godkendelse er derfor ikke udvidet til en ændret produktionstilstand.

## Lukkede visuelle restpunkter

Den samlede godkendelse lukker de tidligere registrerede visuelle emner for netop denne version:

- halsbåndets pasform og synlighed i trekvart og bagvisning,
- montering på både vinge og krop samt afstigning,
- markeringens destinationssynlighed og forskellen mellem rød og guld,
- rytterkontakt og kamera, inklusive den tidligere uafklarede frame 15,
- C/D-vingerne, terrestriske stillinger, halen og det aerielle vingekompromis,
- det oprindelige billedebevis og den tilhørende visuelle regression.

Lukningen er en udtrykkelig samlet afgørelse fra den nonstokastiske instans. Nye separate observationer for hvert delpunkt er ikke tilføjet eller underforstået.

## Bevisafgrænsning

Godkendelsen er modtaget direkte i Session18s opgavegrundlag. Nye originaler, kontaktark, manifester eller fulde destinationslogge fulgte ikke med beskeden. Tidligere billeder og målinger bevares som proveniens, men fremstilles ikke som nye destinationsbeviser. Ældre checkpoints og deres daværende åbne statusser er historiske og erstattes for denne version af nærværende afgørelse.

Den separate destinationsaccept af preflight for Vibe app-serveren er ikke en visuel dragetilstand og er ikke omfattet af godkendelsen.

## Registreret preflightaccept

Den separate destinationsaccept af preflight er bestået og registreres her som orkestreringsbevis, ikke som en visuel dragetilstand.

- På `ae259ad63485fb0cb630a8a7739c98d0301ad548` bestod lokal Code-session `20261231T224212-170540`, fuld genstart med nye servere `20261231T224930-171428` og `20261231T224937-172064` samt ny session efter genstart `20270101T091332-175754`. Hver app-serverstart oprettede og verificerede attestation med filadgang 600. De gamle serverprocesser var stoppet før genstart, og arbejdsmappen var ren.
- Efter merge af PR #17 bekræftede main `978f52463b486b7c237b6a254f9a98f45b8a4937` preflight for sessioner `20270101T091734-176600` og `20270101T091742-177225`. Begge attester blev oprettet og verificeret med filadgang 600. Den aktuelle gren var `vibe/app-server-20270101T091742-177225`, HEAD var uændret, og arbejdsmappen var ren.
- Wrapperens blob-identifikator var identisk på den testede head og main: `d09c2b9c0e04fb90bbe82080f54f52182ac88ee9`. Ændringen i `635c9136e8017db8ec5cd7d447331cd7857027a4` berørte standardkommandoens hovedsti, ikke wrapperens `--start`- og `--verify-start`-forløb. Genstartbeviset fra `ae259ad63485fb0cb630a8a7739c98d0301ad548` bevares derfor som mekanisk proveniens, mens main har egne nye attester.
- [CI for main 53049773404](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/53049773404) bestod. Logoriginaler og attester forbliver på destinationsmaskinellen; kun sessions-ID'er, heads og valideringsresultater registreres i depotet.
