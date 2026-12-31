# Session15: Resurselet billedanalysemetodik

## Formål

Metodikken skal begrænse kontekstvækst, billedtokens, midlertidig lagerplads og risikoen for, at en Mistral Vibe-session når platformens resourceramme. Samtidig skal det observerbare fænomen kunne afgøres uden at forveksle okklusion, nedskalering eller kameravinkel med en modelfejl.

Et grimt eller uglat artefakt kan accepteres, når det observerbare fænomen er korrekt. En visuelt pæn stilling er ikke tilstrækkelig dokumentation for korrekt bevægelse eller vedhæftning.

## Faste resourcerammer

| Del | Fast ramme |
| --- | --- |
| PNG-kilde | Højst 24 MiB, 8.000.000 billedpunkter og 4096 billedpunkter pr. side |
| Understøttet kilde | 8-bit RGB eller RGBA uden interlace; Luantis PNG-skærmbilleder |
| Kontaktark | Fra 1 til 4 udvalgte billeder, 320×240 billedpunkter pr. felt og højst 640×480 billedpunkter samlet |
| Kontaktskalering | Nærmeste nabo, kun nedskalering og aldrig opskalering |
| Detaljeudsnit | Ét billede ad gangen, højst 512×512 billedpunkter og ingen skalering |
| Indlæsning i samtalen | Højst ét kontaktark og to detaljeudsnit pr. observation |
| Loguddrag | Kun relevante markørlinjer og højst 20 linjer omkring en konkret fejl |
| Midlertidige mapper | Entydig `mktemp`-mappe pr. kørsel; kollision med eksisterende uddatamappe afvises |
| Opsætningsforsøg | Højst to pr. checkpoint; derefter stoppes optagelsen, og årsagen dokumenteres |

Kontaktarket er kun et overblik. Et lille mellemrum, en tynd vinge eller en teksturovergang kan forsvinde ved nedskalering. Fravær af et artefakt i kontaktarket er derfor ikke bevis for fravær i originalen.

## Arbejdsgang pr. observation

1. **Fastfrys proveniens.** Registrér fuld commit-SHA, destinationsarkivets SHA-256, VoxeLibre-version, bevægelsestilstand, kameravinkel og ryttertilstand. Filer hentes med fuld commit-SHA i raw-URL'en, aldrig via en bevægelig standardgren.
2. **Begræns med numeriske data først.** Kør den smalleste relevante enheds-, model- eller integrationstest. Udtræk kun markører for animationsbillede, knoglerotation, modelposition, rytteranker og kamera. Kontrollér også vedhæftningens parent, bone, position og rotation samt motorens lokale aksekonvention. En entydig scenegrafmåling kan fjerne en teknisk hypotese uden billedoptagelse, men ikke erstatte den endelige visuelle validering. Vælg højst fire billeder, som kan skelne mellem de resterende forklaringer.
3. **Optag én variabel ad gangen.** Brug fast kamera og samme visningsvinkel i en serie. Luanti og AppImage-tests køres sekventielt. Skærmbilledet tages som PNG med F12, medmindre det visuelle testspor allerede har automatiseret optagelsen.
4. **Kontrollér PNG-kilden med `info`.** Kommandoen validerer PNG-struktur og CRC samt viser dimensioner og SHA-256 uden at indlæse billedet i samtalen.
5. **Lav ét kontaktark.** Indlæs kun det afledte kontaktark og dets manifest. Notér separat observation, tolkning og uafklaret spørgsmål.
6. **Målret højst to detaljeudsnit.** Brug udsnit i original opløsning og ét konkret landemærke pr. udsnit. Flere overbliksbilleder er ikke en erstatning for et målrettet udsnit.
7. **Stop ved rammen.** Hvis to detaljeudsnit ikke afgør observationen, registreres den som uafklaret med den næste numeriske måling. Pixelrammen udvides ikke ad hoc.
8. **Afslut med checkpoint.** Commit kun tekst, programmel og udtrykkeligt godkendte afledte beviser. Originaler, som kræves til bevisførelse, opbevares adskilt med adgangskontrol og indlejres ikke i samtale eller checkpoint.

## Optagelsesvalidering

- Motivet skal være identificerbart, før kontaktark eller detaljeudsnit bruges som bevis. En silhuet, beskæring eller okklusion er en optagelsesfejl, ikke et negativt visuelt bevis.
- Kontrollér grænser i motorens API før kameraændringer. Luantis tredjepersonsforskydning er begrænset til Z = −5…5, og en positiv vertikal vinkel peger nedad.
- Log observatørens position, vinkler og PID for vinduet. Billedsekvensen må ikke starte før en entydig beredskabsmarkør, og klienter startes sekventielt for at undgå pakkekvoter og for tidlig optagelse.
- Adskil rytter og observatør, når tredjepersonskameraet okkluderer kontakten. Kontrollér styreenhedens synlighedstilstand, så spillermodellen ikke skjules for observatøren.
- Kontrollér automatiske analysesvar mod billeddimensioner og synligt indhold. Dimensionsfejl og modsætningsfyldte koordinater forkastes.
- Skærmens vertikale koordinat er ikke entydigt kontaktbevis under rotation. Brug en måling i knoglens lokale koordinatsystem eller en ny visning.
- Registrér kasserede serier og opsætningsforbrug. Efter højst to opsætningsforsøg stoppes optagelsen, og den manglende diskriminering dokumenteres.

## Kommandoer

Følgende eksempel bruger fire selvvalgte PNG-filer. Erstat alle stiangivelser med de faktiske stier, og kør trinene ét ad gangen:

```sh
DEPOT=/sti/til/Dragemodifikation-til-Voxelibre
BILLEDE_00=/sti/til/drage-00.png
BILLEDE_01=/sti/til/drage-01.png
BILLEDE_02=/sti/til/drage-02.png
BILLEDE_03=/sti/til/drage-03.png
cd "$DEPOT"
arbejdsmappe=$(mktemp -d /tmp/dragemod-session15-XXXXXX)

python3 scripts/billedanalyse.py info \
  "$BILLEDE_00" "$BILLEDE_01" "$BILLEDE_02" "$BILLEDE_03"

python3 scripts/billedanalyse.py kontaktark \
  --uddata "$arbejdsmappe/overblik" \
  "$BILLEDE_00" "$BILLEDE_01" "$BILLEDE_02" "$BILLEDE_03"
```

Uddata er `overblik/kontaktark.png` og `overblik/manifest.json` under den entydige arbejdsmappe. Felterne læses fra venstre mod højre og derefter næste række. Manifestet angiver kildefil, SHA-256, originaldimensioner, feltnummer og placering, men ingen absolutte kildestier.

Et detaljeudsnit laves med koordinater i den originale PNG:

```sh
python3 scripts/billedanalyse.py udsnit "$BILLEDE_00" \
  --uddata "$arbejdsmappe/detalje-01" \
  --x 400 --y 120 --bredde 512 --hoejde 512
```

Koordinaterne i eksemplet skal erstattes med målte, gyldige koordinater. Uddata er `detalje-01/udsnit.png` og `detalje-01/manifest.json`. Udelades `--uddata`, opretter kommandoen selv en entydig midlertidig mappe og viser stien.

JPEG og andre formater afvises uden konvertering. Ny billedafkodning eller nye programpakker må ikke tilføjes alene for at omgå denne grænse.

## Fra kontaktark til originalkoordinater

Manifestets `placering` angiver billedets synlige rektangel i kontaktarket med `x`, `y`, `bredde` og `hoejde`. For et punkt inden for rektanglet omregnes koordinaterne sådan:

```text
kilde_x = gulv((ark_x - placering.x) × kilde_bredde / placering.bredde)
kilde_y = gulv((ark_y - placering.y) × kilde_hoejde / placering.hoejde)
```

Det valgte detaljeudsnit skal have 8–16 billedpunkter margin omkring landemærket i originalkoordinater. Udsnittet skal ligge helt inden for originalbilledet og inden for 512×512-rammen.

## Snit til de åbne drageobservationer

### Flyvende vingekontakt

- Brug samme bag- eller trekvartvisning i hele serien og vælg neutral stilling samt vingeslagets yderstillinger.
  - Første detaljeudsnit skal vise inderste vinges rod og ryggens midtlinje på samme side.
  - Andet detaljeudsnit skal vise modsat vingerod eller samme rod i den modsatte yderstilling.
- Skeln mellem synligt mellemrum, reel gennemtrængning, gennemsigtig tekstur og okklusion. Et vingemodelleringsartefakt må ikke ændres alene på formodning fra et kontaktark.
- Det acceptkrævede fænomen er vedvarende kontakt uden både ryggennemtrængning og løsrevne inderste vingespidser gennem hele slagcyklussen.

### Rytterens lodrette følgeskab

- Kontrollér først, at kæden er spiller → rytteranker → synlig models `body`-knogle, og at spillerens lokale forskydning er nul. Et fast anker på styreentiteten kan ikke arve bodyknoglens animation.
- Mål den faktiske transformerede ankerposition over hele animationsserien. Sammenlign kandidater med projektion og modellens skalering frem for at kopiere en konstant eller kun måle neutral stilling. En test, som gentager produktionskonstanten, er ikke uafhængigt geometrisk bevis.
- Brug samme semantiske landemærke gennem hele serien. Verdens højeste Y må ikke skifte til et andet punkt under rotation. Transformér kontaktgeometri til knoglens lokale rum og sammenlign hele flader, som dokumenteret i [Session15s sædemåling](session15-rytter-saedemaaling.md).
- Mål kandidater mod hele dragens geometri, ikke kun sædeknoglen. Sammenlign kollisioner pr. stilling, så færre kollisioner samlet ikke skjuler en lokal forværring. Spillerens kappe og dragens hale skal medtages, som dokumenteret i [Session15s kandidatstatus](session15-rytter-kandidat-status.md).
- Brug derefter sidevisning med fast kamera og billeder ved dragens lodrette yderstillinger. Det første udsnit skal vise både rytterens bækken eller fødder og dragens ryg eller hals. Det andet skal vise samme landemærker i modsat yderstilling.
- Kameraafstand og rytterkontakt er separate krav. En forbedret tredjepersonskameraafstand ophæver ikke en manglende lodret følgebevægelse.
- Den målte rytterankerrettelse og den historiske kandidatsammenligning er dokumenteret i [Session15s rytterankerstatus](session15-rytteranker-status.md). Den korrigerede lokale flademåling er dokumenteret i [Session15s sædemåling](session15-rytter-saedemaaling.md), og de lokale sandkasseoptagelser er dokumenteret i [Session15s visuelle rytterstatus](session15-rytter-visuel-status.md). Destinationskontakt forbliver et selvstændigt valideringskrav.

### Terrestrisk forvredning

- Kontrollér først knoglerotationer og gangnøgler numerisk. Brug derefter sidevisning i neutral stilling og ved størst bensving.
- Kontaktarket skal vise hele kroppen og benene. Højst ét detaljeudsnit bruges til hofte eller skulder, og højst ét til modsvarende kontralateralt landemærke.
- Sammenlign venstre og højre side, fodkontakt og pludselige vinkelspring. En afvigende stil er ikke i sig selv en fejl, hvis det krævede bevægelsesfenomen er korrekt.

## Checkpoint og ny session

Checkpointet skal være kort nok til at erstatte genafspilning af samtalen:

```yaml
session: 15
commit: "fuld commit-SHA"
destinationsarkiv_sha256: "64 hex-tegn eller uafklaret"
observation_id: "aerial-vingekontakt"
vedhaeftning: "parent/bone/position/rotation eller uafklaret"
status: "åben, delvist afklaret eller lukket"
observation: "Kun det synlige fænomen"
tolkning: "Adskilt fra observationen"
uafklaret: "Den manglende diskriminering"
bevis: "Manifest-SHA-256 og adgangskontrolleret bevis-ID"
forbrugt_billedramme: "1 kontaktark og 0–2 detaljeudsnit"
naeste_enkelthandling: "Én numerisk kontrol eller ét målrettet udsnit"
```

En ny session læser checkpointet og højst ét afledt kontaktark, før nye originaler eller logger åbnes. Et checkpoint gælder kun den commit og de valideringsresultater, det navngiver.

## Afvigelser og stopregler

- Midlertidige omgåelser markeres `MIDLERTIDIG` i artefakt og checkpoint og fjernes hurtigst muligt.
- En ikke-reproduceret destinationsfejl forbliver åben. Lokale billeder kan ikke modbevise en destinationsspecifik observation uden samme model, indstillinger og visning.
- Ved tegn på sessionens resourceloft stoppes billedindlæsning før yderligere fejlsøgning. Checkpoint og beskrivende git-indskrivning færdiggøres først.
- Syntetiske værktøjstests beviser ikke dragens visuelle opførsel. Destinationsobservationer kræver egne, sporbare billeder.
- En optagelse med uidentificerbart motiv eller overskredet opsætningsramme stoppes og registreres som en afvigelse. Flere detaljeudsnit må ikke bruges til at omgå stopreglen.

## Udgangsstatus

Metodikkens udgangspunkt er `main` commit `e9a0264a0283f8bf586860ba180a8734e2966e09`. Pull request 14 og 15 er læst som proveniens og ikke ændret. Den efterfølgende rytterankerrettelse og metodikforfining er dokumenteret i [Session15s rytterankerstatus](session15-rytteranker-status.md).

Ingen destinationsbilleder er indlæst. De lokale sandkasseoptagelser viser rytteren i gang samt flyvebilleder 0, 5 og 15. Den lokale flademåling viste oprindeligt en konstant positiv modelafstand på 0,050406 blokke for benene i flyvebilleder 5 og 15. Kandidatsøgningen fandt derefter en strengt forbedret kandidat, og det [andet visuelle checkpoint](session15-rytter-kandidat2-status.md) accepterede den afgrænsede synlige kontakt efter fjernelse af navneskilt og sigtekorn. Kandidaten er overført til produktionen; se [Session15s sædemåling](session15-rytter-saedemaaling.md), [kandidatstatus](session15-rytter-kandidat-status.md) og [visuelle rytterstatus](session15-rytter-visuel-status.md). De inderste vingespiders kontakt, rytterens destinationskontakt, halekollisionerne og de terrestriske stillinger forbliver åbne. Værktøjets ni syntetiske afprøvninger kontrollerer billedbehandling, grænser og sporbarhed, ikke dragemodellens opførsel.

## Værktøjsverifikation

```sh
python3 -m py_compile scripts/billedanalyse.py tests/test_billedanalyse.py
python3 tests/test_billedanalyse.py
```

Afprøvningerne dækker PNG-filtrene 0–4, opdelte IDAT-datablokke, RGB og RGBA, originale detaljebilledpunkter, nærmeste-nabo-nedskalering, kontaktarkets dimensioner, koordinatplacering, SHA-256-manifester, CRC-fejl, ugyldige formater, uddatakollisioner og entydige midlertidige mapper.
