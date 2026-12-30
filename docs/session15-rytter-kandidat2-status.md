# Session15: Andet visuelt ryttercheckpoint

## Status

Den afgrænsede visuelle observation er accepteret for kandidaten `(X=−0,5, Y=−1,25, Z=−3,6)`. Rytteren fremstår siddende og sammenhængende over dragens ryg i flyvebillederne 5 og 15 uden tydeligt luftmellemrum, gennemtrængning, navneskilt eller sigtekorn. Produktionsforskydningen er ændret til denne tupel i den aktuelle revision.

Accepten er ikke et bevis for kollisionsfrihed. Små billedpunktsforskelle kan ikke afgøres visuelt, og de numerisk dokumenterede kollisioner mellem `Elyra_Left`/`Elyra_Right` og `tail1` forbliver åbne som dokumenteret i [halestatus og ankerafvejning](session15-halekollision-status.md). Vingeobservationerne, de terrestriske stillinger og valideringen på destinationsmaskinellen er separate åbne arbejdsområder.

## Proveniens

- Det visuelle udgangspunkt var PR16 commit `def33b0a871cc0266e8e8722f95113ba74fabccb`.
- Den midlertidige modkopi ændrede kun `RIDE_ANCHOR_OFFSET` fra `(0, 0, −3,6)` til `(−0,5, −1,25, −3,6)`.
- Den oprindelige produktionscommit for kodeændringen er `e53c3d5a7215452fcda37f5ff7c20e0f819aeef3`. Den aktuelle destinationsrelease er tagget `session15-rytter-v1` på commit `f5b7ab65274aa72c47f79c0b9124bd001d19905d` med arkiv-SHA-256 `a30d6832070f85edfa2a2ce30df8066f20671801909e96381e0511417c577bd3`. Installationsfilerne matcher arbejdstræet.
- VoxeLibre commit er `4492ce6ff8d856daa4567abe2ea689f4e7a39842` med arkiv-SHA-256 `3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98`.
- Luanti AppImage er `Luanti-5.18.1-3-anylinux-x86_64.AppImage` med SHA-256 `fe03cd804578c6b4de348b88e6241df5e130909929c527f40fc1e652a8d85553`.
- Bevis-ID er `dragemod-visuel2-fgg0sF/evidence`. Originaler og logge har filadgang 600 og mappeadgang 700. Adgangskoder er ikke kopieret.

## Optagelse og overlejringskontrol

Første opsætningsforsøg gennemførte alle fire optagelser. Rytter og observatør startede sekventielt, og serveren lyttede kun på `127.0.0.1`. Beredskabsfristerne var 240 sekunder. Observatøren stod på `(−25, 81.375, 0)` med horisontal vinkel `−1,571`, vertikal vinkel `−0,160` og diagnostisk FOV-multiplikator 1,5. Vindues-PID svarede til observatørens klient-PID. Der var ingen fejl ved indlæsning af net.

Før hver optagelse blev følgende anvendt og logget for både rytter og observatør:

- Navneskiltet var det ikke-tomme mellemrum `" "`, og tekstens alpha var 0.
- Klientindstillingen `show_nametag_backgrounds = false` deaktiverede baggrunden.
- `mcl_playerplus.crosshair.set_hidden` skjulte VoxeLibres selvstændige sigtekorn.
- `hud_get_all()` viste sigtekornsteksturen `blank.png` i alle fire stillinger.

Ankermarkørerne viste position `(−0,5, −1,25, −3,5999999046326)`, rotation `(−90, 0, 0)` og spillerens nuleoffset. Animationsområderne var `0,0` under gang samt `0,0`, `5,5` og `15,15` under flyvning, alle med hastighed 0.

## Afledte beviser og resurseramme

Der er brugt ét opsætningsforsøg ud af to tilladte og hele billedrammen på ét kontaktark plus to detaljer. Der må ikke oprettes yderligere udsnit i dette checkpoint.

- [Kontaktark](session15-kandidat2-kontaktark.png) med [manifest](session15-kandidat2-kontaktark-manifest.json), resultat-SHA-256 `0ffe67d75a7a89636ab0b2d541a084a1854d1602ae0672ac5fcc10546e873ce5`.
- [Flyvebillede 5](session15-kandidat2-frame05.png) med [manifest](session15-kandidat2-frame05-manifest.json), resultat-SHA-256 `c4418863deafb5e5ee889722d26b7cb844a1c9ad298e9498ff5d7ba4215b54d6`.
- [Flyvebillede 15](session15-kandidat2-frame15.png) med [manifest](session15-kandidat2-frame15-manifest.json), resultat-SHA-256 `de6dc76f614ad8c836b3bf54dde1f0ed2b02da33771d63fb6c47af26666524f2`.

Begge detaljer bruger originalkoordinat `(288, 192)` og størrelse 384×384 uden skalering. Manifestene kæder hvert afledt billede til originalens SHA-256. Originalernes kontrollsummer er verificeret mod `SHA256SUM` i bevismappen.

## Observation, tolkning og uafklaret spørgsmål

**Observation:** Drage og rytter kan skelnes i alle fire kontaktarkfelter. Ingen af de afledte billeder viser navneskilt eller sigtekorn. Detaljerne viser en sammenhængende siddende stilling uden tydeligt mellemrum eller gennemtrængning.

**Tolkning:** Den synlige okklusion fra det første kandidatcheckpoint er fjernet, og den afgrænsede visuelle kontakt kan accepteres. De numeriske flademålinger har større følsomhed end billederne og afgør derfor stadig kollisionsspørgsmålet.

**Uafklaret:** Billederne udelukker ikke mikrokollisioner eller skjulte kontaktflader. Destinationsmaskinellets faktiske tredjepersonskamera og rytterkontakt er ikke valideret.

## Næste handling

Enhedsafprøvningerne kontrollerer kandidatens fulde XYZ-tupel. Destinationsrelease `session15-rytter-v1` er fastlåst til commit `f5b7ab65274aa72c47f79c0b9124bd001d19905d` efter verifikation af arkivets SHA-256 og installationsfiler. Derefter resterer destinationsvalidering samt separate serier for halekollisioner, vinger og terrestriske stillinger.
