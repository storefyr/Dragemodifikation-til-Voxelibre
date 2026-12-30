# Genindlogningsstatus for Session13

## Bekræftet destinationsresultat

Den nonstokastiske instans’ præcisering «1 og 2» betyder, at begge delfejl er observeret efter genindlogging:

1. Startdragen findes i dublet eller mangler.
2. Montering eller rytterankeret er forkert.

Kamera og FOV indgår ikke i denne præcisering. De to vingefejl består uafhængigt heraf.

## Ny integrationdækning

`tests/integration/worldmods/dragemod_integrationtest/init.lua` bevarer nu den oprindelige startdrage i stedet for at fjerne den før servergenstart. Første session tildeler dragen testidentiteten `bevaret-startdrage` gennem et almindeligt entitetsfelt, som VoxeLibre medtager i staticdata.

Anden session kontrollerer:

- Præcis én startdrage nær spilleren.
- Samme vedvarende testidentitet, ejer, tæmning, sadel, persistens, synlige model og halsbånd.
- Fravær af fastlåst rytter før montering.
- Montering af netop den genindlæste startdrage.
- Rytteranker på den synlige models `body`-knogle med `gait.rider_offset` og −90° modrotation.
- Spillerens nuleoffset fra ankeret samt uændrede kamera- og FOV-værdier under montering og afstigning.
- At startdragen hverken dubleres eller udskiftes under forløbet.

Den separate drage til tæmnings- og sadeltests fjernes efter brug, så den ikke forveksles med startdragen.

## Faktisk resultat

Kommandoen `DRAGEMOD_CACHE=/tmp/dragemod-session12-cache DRAGEMOD_KEEP_TEMP=1 sh tests/integration/run.sh` bestod begge faktiske Luanti 5.18.1- og VoxeLibre-sessioner med uændret produktion fra `d3b612133d565c6dd1507502ad7ab0297aa2c03c`.

Destinationsfejlen er derfor ikke reproduceret i et friskt testworld. Ingen produktionsrettelse må udledes fra denne beståede test alene.

## Åbne årsagsspor

- Destinationens verden kan indeholde staticdata eller dubletter fra ældre modversioner. Det friske testworld har kun aktuelle data.
- `emerge_area` indlæser mapblocks, men aktiverer dem ikke nødvendigvis. Login-søgningen bruger kun aktive objekter og kan derfor fejlagtigt erstatte en eksisterende, inaktiv startdrage.
- `find_start_dragon` returnerer det første match og tæller eller afviser ikke allerede eksisterende dubletter.
- `_dragemod_initialized` følger med i VoxeLibres staticdata. Ældre entiteter skal kontrolleres for manglende nyere ridefelter før en migrationsrettelse overvejes.

Næste reproduction skal variere disse verdensbetingelser enkeltvis og bevare den beståede friskverdenstest som kontrol.

## Reproduceret erstatningsspawn

En efterfølgende test flyttede spilleren 200 blokke fra startdragen før nedlukning. Med uændret produktion spawnede næste login en ny startdrage ved spilleren, mens den oprinnelige testidentitet ikke blev genbrugt. Det bekræftede, at `emerge_area` ikke er tilstrækkelig til at afgøre, om en inaktiv original findes.

CI afslørede samtidig den nærliggende variant. Pushkørsel `52636975529` fandt to startdrager efter genindlogging, og pull request-kørsel `52636983353` monterede uden fast grund og skiftede til flyveoffset. Begge kørsler fejlede derfor med checkpoint `2ea6b91`.

## Igangværende rettelse

- Login aktiverer nu den gemte mapblock midlertidigt med `forceload_block` og frigiver den efter søgningen. En emerge-fejl eller manglende forceload tilladelse spawn ingen erstatning.
- Startdragen får en vedvarende identitet i modlageret og entitetens staticdata. Kun den matchende identitet må opdatere position eller rydde spawnflag.
- En aktiveret dublet uden matchende identitet fjernes før model og rytteranker oprettes. Dette giver en migration for dubletter fra ældre versioner.
- Integrationstesten kan køres med nær genindlogging og med `DRAGEMOD_TEST_RELOGIN_DISTANCE=200`. Begge forløb er tilføjet til CI og det samlede automationsscript.
- Den genindlæste drage placeres på en kontrolleret platform før montering, og grundafstanden kontrolleres gennem `movement.ground_distance`. Det forhindrer, at testopsætningen utilsigtet aktiverer flyvning.

## Aktuel verifikation og bevisgrænse

- `lua5.1 tests/run.lua`: 47 afprøvninger bestået, inklusive forceload, emerge-fejl og dubletmigration.
- Nær integration: begge faktiske klient sessioner bestået uden erstatningsspawn i session to.
- Fjern integration: den rettede kode bestod først, fejlede derefter én kørsel med erstatningsspawn og bestod tre efterfølgende diagnosekørsler. De tre diagnosekørsler loggede originalens aktivering med ID `1` før montering.
- De midlertidige diagnoselinjer er fjernet. Den enkeltstående fejl er ikke forklaret, og rettelsen er derfor ikke meldt som endeligt valideret.
- Der er endnu ikke pushet et checkpoint med denne igangværende rettelse. Destinationsobservationerne er ikke gentaget.

## Opfølgning på periodisk CI-fejl

Checkpoint `338eb090b318f86e7dc1c0e3612a240ccf24b1f0` bestod pull request-kørsel `52640080565`, men pushkørsel `52640074003` fejlede i fjernsagen med en erstatningsspawn. Det bekræftede, at én grøn kørsel ikke er tilstrækkelig for dette tidskritiske forløb.

- Integrationstesten registrerer nu antallet af erstatninger ved login, men udsætter fejlassertionen, til originalen er forsøgt genfundet og monteret. En fejl skelner derfor mellem manglende original og en dublet efter vellykket montering.
- Den faste søgning efter 0,1 sekund er erstattet af højst 20 målinger med 0,1 sekunds mellemrum. Forceload beholdes under hele måleperioden og frigives derefter.
- To efterfølgende fjernkørsler og én nærkørsel bestod med polling. Der er stadig ikke destinationens bekræftelse, og CI skal genkøres på det nye checkpoint.

## Spærring mod erstatning med bevaret identitet

Checkpoint `db295a3a7676c6f8b0c326ba336ebdc856e14776` fejlede stadig i pushkørsel `52641257620`: en erstatning fremkom ved `70.50 8.01 306.50`, og originalen blev ikke fundet nær testens registrerede position. Derfor er yderligere ventetid ikke tilstrækkelig som rettelse.

Dette checkpoint indfører to fokuserede ændringer:

- Hvis modlageret stadig indeholder startdragens entydige identitet, men søgningen ikke finder et aktivt objekt, afsluttes loginbehandlingen uden at rydde lageret og uden at frembringe en erstatning. Et senere login eller spillerens tilbagevenden til den gemte position kan aktivere originalen. Kun bekræftet fjernelse, som rydder identiteten, eller ældre lager uden identitet kan give en ny startdrage.
- Integrationstesten bygger en platform under originalen, sætter dens hastighed og acceleration til nul og tilsidesætter `do_custom` midlertidigt før den registrerede position gemmes. Funktionsfeltet medtages ikke i staticdata, så normal produktionsadfærd gælder igen efter genstart. Testen måler dermed aktivering og identitet uden at lade væsenmotorens tilfældige gang ændre målpositionen.

Verifikation før checkpoint:

- `luac5.1 -p init.lua tests/run.lua tests/integration/worldmods/dragemod_integrationtest/init.lua`: bestået.
- `lua5.1 tests/run.lua`: 47 afprøvninger bestået, 0 fejlede. Emerge-testen kontrollerer nu nul erstatningsspawns, bevaret identitet `7` og to forceload-forsøg.
- Nær faktisk integration: bestået, `/tmp/dragemod-integration-Q0Lt1q`.
- Fjern faktisk integration med afstand 200: bestået, `/tmp/dragemod-integration-eQEtfB`.
- [Pushkørsel 52642976336](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52642976336): bestået for checkpoint `885b227757cb8aad22abdf41288ecb2df7f45dd5`.
- [Pull request-kørsel 52642986188](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52642986188): bestået for samme checkpoint.
- Destinationens to genindlogningsfejl er stadig ikke bekræftet rettet. Den grønne CI dokumenterer kun de automatiserede nær- og fjernsager.

## Faktisk opgradering af en ældre verden

Den tidligere integration oprettede startdragen med den nye identitet allerede i første session. Den dækkede derfor ikke destinationens vigtigste udgangspunkt: en eksisterende verden fra `d3b612133d565c6dd1507502ad7ab0297aa2c03c` uden identitetsfelterne.

`DRAGEMOD_TEST_UPGRADE_FROM` kan nu angive en fuld commit-SHA. Første session installerer denne version, og anden session geninstallerer den aktuelle produktion i samme verden og med samme spillerdata. Hvis commit findes i den lokale Git-historik, bruges `git archive`. Ellers hentes de ti kendte modfiler fra `raw.githubusercontent.com` med commit-SHA i hver URL. Alle ti rawfiler er kontrolleret med SHA-256 mod Git-objekterne for `d3b6121`.

Integrationen kræver efter opgraderingen:

- Samme vedvarende testidentitet `bevaret-startdrage` som før nedlukning.
- En ikke-tom `_start_dragon_id` på den migrerede original.
- Præcis én startdrage og ingen erstatningsfrembringelse.
- Præcis ét `dragemod:drage_rytter`-anker på den synlige models `body`-knogle efter montering.
- Korrekt ankerhøjde, −90° modrotation, spillerens nuleoffset samt uændrede kamera- og FOV-værdier.

Resultater:

- Nær opgradering bestod begge faktiske sessioner: `/tmp/dragemod-integration-bApYNw`.
- Nær aktuel produktion bestod efter harnessrettelsen og med de skærpede krav: `/tmp/dragemod-integration-C2TkKx`.
- Fjern opgradering med afstand 200 bestod begge faktiske sessioner efter de skærpede identitets- og ankerkrav: `/tmp/dragemod-integration-obLISK`.
- CI og automationsscriptet har fået det fjerne opgraderingsforløb som et tredje integrationsforløb. [Pushkørsel 52645863393](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52645863393) og [PR-kørsel 52645876285](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52645876285) bestod begge alle tre forløb for checkpoint `84cabda06bbe6e8403a2a71764bb7a69f2406bd6`.
- Checkpoint `4a743ec` bestod [pushkørsel 52644445337](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52644445337), men [PR-kørsel 52644451512](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52644451512) fejlede, efter at begge sessioner havde logget `DRAGEMOD_INTEGRATION_OK`. Klienten afsluttede et øjeblik før serverprocessen, og scriptet klassificerede dette fejlagtigt som timeout. Integrationsscriptet venter nu op til 15 sekunder på serverens endelige resultat efter klientafslutning, før fristen afgøres. Denne harnessrettelse ændrer ikke produktionen.
- 47 enhedstests, numerisk model- og gangvalidering, installationskontroller, scriptmocks samt Lua-, skal- og Python-syntaks bestod før checkpoint.

Destinationens egen verden og dens faktiske montering skal stadig kontrolleres. De beståede opgraderingstests er ikke en destinationsgodkendelse.

## Tilbagetrukket destinationskandidat

Kandidaten `84cabda06bbe6e8403a2a71764bb7a69f2406bd6` må ikke bruges til ny destinationsafprøvning. [Pushkørsel 52646649727](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52646649727) fejlede efterfølgende i fjern opgradering, fordi originalen fra den ældre version blev erstattet og derefter fjernet ved aktivering.

- Spillogik og testgrundlag: `84cabda06bbe6e8403a2a71764bb7a69f2406bd6`.
- Arkiv-SHA-256: `0f7aecce9b1a19948cdef847695b1988ade868185971749732f9fba230d3e7d7`.
- Arkivet er hentet fra codeload med den fulde commit-SHA. Det udpakkede indhold er sammenlignet med arbejdstræet uden afvigelser.
- Fedora-afprøvningsscriptet og det samlede automationsscript er opdateret til denne version og arkivnøgle. Begge scriptmocks bestod med versionsnummeret `84cabda06bbe6e8403a2a71764bb7a69f2406bd6`.
- Den separate manuelle genindlogningsvejledning får scriptcommit og scriptnøgle i et efterfølgende checkpoint, så downloadblokken ikke peger på en ældre lokal kopi.

## Spærring for ældre position uden identitet

Fejlen i `84cabda` viste, at identitetsspærringen alene var utilstrækkelig for destinationens ældre verden:

1. Første session brugte `d3b6121` og efterlod positionsdata, men ingen `_start_dragon_id`.
2. Anden session loggede spilleren ind 200 blokke væk. Den gamle søgning fandt ingen aktiv original, og tilbagefaldet ryddede lageret og fremstillede en erstatning.
3. Når spilleren vendte tilbage, blev originalen aktiveret. Erstatningens identitet var allerede gemt, så originalen blev klassificeret som dublet og fjernet. Testen fejlede med `Startdragen med synlig model fremkom ikke nær spilleren`.

Login spærrer nu også erstatning, når `start_dragon_position` stadig findes, selv om `start_dragon_id` er tom. Kun bekræftet fjernelse, som rydder positionsdata og spawnflag, eller ældre lager helt uden positionsdata kan give en erstatning. Originalen kan dermed aktiveres senere og migreres uden først at blive udskiftet.

Verifikation af den nye spærring:

- `lua5.1 tests/run.lua`: 48 afprøvninger bestået, 0 fejlede. Den nye test kontrollerer nul erstatninger og bevaret position og tom identitet.
- Fjern opgradering fra `d3b6121` bestod tre sekventielle faktiske klientforløb efter rettelsen. Første bevarede verden: `/tmp/dragemod-integration-4jO1bf`. Logfiler: `/tmp/dragemod-session13-legacy-spaerring-sfJfdk.log`, `/tmp/dragemod-session13-legacy-spaerring-2-6PynOZ.log` og `/tmp/dragemod-session13-legacy-spaerring-3-su9TvL.log`.
- Nær opgradering bestod også efter rettelsen: `/tmp/dragemod-integration-p3bP5s` og `/tmp/dragemod-session13-legacy-naer-NdnV5R.log`.
- [Pushkørsel 52648338400](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52648338400) og [PR-kørsel 52648344631](https://github.com/storefyr/Dragemodifikation-til-Voxelibre/actions/runs/52648344631) bestod begge alle tre integrationsforløb for `98b0e035cb3922cb4e1e096eccd949bf7554e782`.

## Destinationsvalideret kandidat

- Spillogik og testgrundlag: `98b0e035cb3922cb4e1e096eccd949bf7554e782`.
- Arkiv-SHA-256: `7ffce766b098879d9bdd8a86fd43bd737179d576f7f27c085fc698b33f414fb8`.
- Arkivets udpakkede indhold matcher arbejdstræet uden afvigelser.
- Fedora-afprøvningsscriptet og automationsscriptet opdateres til denne kandidat i det aktuelle checkpoint. Den manuelle vejledning genudstedes med det nye scriptcommit og første afsnit uden tilbagetrækning.
- Destinationen har efterfølgende valideret både kameraafstand og genindlogging. Det frigjorte rytterforhold efter genindlogging er bekræftet som forventet adfærd. Se [destinationsvalideringen](session13-destinationsvalidering.md). De to vingeartefakter er ikke omfattet af accepten.

## Instruks til efterfølgende stokastiske instanser

- `afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh` afprøves på en **offerbar testverden**, som kan slettes og genskabes uden tab af værdifuldt arbejde.
- Standardforløbet laver **ingen sikkerhedskopi**. Der skal ikke laves manuelle kopier eller en separat omslutningsblok før scriptet.
- Tilvalget `--sikkerhedskopi` bruges kun for en værdifuld verden, hvis data skal bevares. Det er ikke nødvendigt for genindloggingstesten på en offerbar testverden.
- Scriptet kontrollerer selv forudsætninger og verdenssti, lukker Luanti, henter fastlåste arkiver med SHA-256-kontrol, installerer og starter verdenen. Fejl skal meldes med scriptets trin og præcise fejltekst.
