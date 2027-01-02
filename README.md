# Dragemodifikation til VoxeLibre

Modifikationen tilføjer tæmbare drager, som kan gå, svømme, flyve og bære en spiller. Dragen bruger en tilpasset udgave af VoxeLibres animerede dragemodel, væsenmotor og ridnings-API.

## Funktioner

- Ingen automatisk startdrage som standard. Drager kan fremkomme naturligt eller placeres med gydeæg.
- Naturlig fremkomst i alle oververdensbiomer med omtrent samme hyppighed som får.
- Vilde drager skifter selv mellem gang og flyvning.
- Gang har en 30° løftet krop, foldede vinger og en særskilt bensvingcyklus, mens flyvning bruger modellens oprindelige vingebasken.
- Halen bruger samme faseforskudte hvileanimation gennem alle 12 haleknogler i hele den terrestriske tilstand, både i hvile og under gang. Amplituden er 2,4° pr. led og fasehastigheden 0,25 cyklus/s uafhængigt af ganghastigheden; den eksisterende grundstilling bevares.
- Foldede vinger bruger kandidat B på første vingled og D på andet vingled. Den numeriske modelkontrol afviser vinge–vinge-kryds i bagregionen og registrerer kontakter mod krop og ben separat.
- Modellens offset skifter mellem gang og flyvning, så benene holdes over jorden uden at ændre flyvestillingen.
- Vingebasken følger hastigheden op til 20 frames/s, så vandret topfart ikke giver unaturligt hurtige vingeslag.
- Svømning bruger modellens oprindelige frames 0–20 og har egen hastighed og vertikal styring.
- Ridning på land har en fremadhastighed på 6 blokke/s uden væsenmotorens ekstra hastighedsdæmpning.
- Tæmning med fire stykker råt oksekød.
- Personligt ejerskab efter tæmning.
- Tæmmede drager uden sadel bærer et rødt halsbånd ved halsknoglen `neck1`, så de kan skelnes fra vilde drager.
- Sadel fra VoxeLibres almindelige genstand `mcl_mobitems:saddle` skifter halsbåndet til guld, så sadlede og usadlede tæmmede drager kan skelnes visuelt.
- Ridning med spillerens bevægelsestaster og mus.
- Rytterankeret følger den synlige models `body`-knogle, så rytteren bevarer kontakten med ryggen under kropsanimationen.
- Førstepersonskameraet følger samme rytteranker, så det ikke klippes ind i dragemodellen.
- Tredjepersonskameraerne bruger et bagudoffset på fem blokke i både bag- og frontvisning, så dragen og rytteren ses på større afstand.
- Flyvning med kontrolleret opstigning, nedstigning og landing.
- Samme konfigurerbare hastighed og acceleration som spillerens hurtige flyvning.
- Dragemodellen har minimumsbelysning 12, så den mørke lilla tekstur ikke bliver sort, og fuld belysning ved konstateret blokklipning.
- Danske tekster og gydeæg i kreativbeholdningen.
- Bytte i form af oksekød, læder, ben og eventuelt sadlen.

> **Valideringsstatus:** Den nonstokastiske instans har i Session18 udtrykkeligt godkendt visuelt alt for dragemodversion `d1898a2443df119bcd000e9b9c3eb29d6f51e891`. Godkendelsen lukker halsbåndet med egen skala 1,25 og effektiv skala 3,75 samt de tidligere registrerede emner om montering på vinge og krop, markeringens destinationssynlighed, rytter-frame 15, halen, C/D-vingerne og det oprindelige billedebevis. Se [Session18s destinationsgodkendelse](docs/session18-destinationsgodkendelse.md) og [halsbåndcheckpointet](docs/session18-halsbaand-skalering.md). Session18-udgivelsen er `session18-destinationsgodkendt` på den godkendte indskrivning ovenfor.
>
> **Destinationsgodkendelse:** Den nonstokastiske instans har i Session21 udtrykkeligt godkendt den visuelle destinationsafprøvning af dragemodversion `277f2ac53fceb4099c0cf5bc51273fc8c42d0889` med den fælles terrestriske hvileanimation. Godkendelsen er afgrænset til denne halekandidat og er ikke en ny samlet godkendelse af alle funktioner. Se [Session21s destinationsgodkendelse](docs/session21-destinationsgodkendelse.md). Session21-udgivelsen er `session21-destinationsgodkendt` på den godkendte indskrivning.
>
> **Aktuel destinationsgodkendelse:** Den nonstokastiske instans har efter den fremlagte visuelle afprøvning af PR #26 med beskeden »Godkendt. Integrer.« godkendt kandidaten og dens integration. Den godkendte produktionsstand er `9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06`, som har samme træ som det godkendte PR-head. Versionsidentiteten `session22-destinationsgodkendt` er næste ledige efter Session21. Godkendelsen omfatter den fremlagte fremkomstmenu med `overbefolket` og de ændrede standardværdier, men tilføjer ikke nye billedbeviser for øvrige funktioner. Se [Session22s destinationsgodkendelse](docs/session22-destinationsgodkendelse.md).

## Automatiseret installation

Luk først en kørende udgave af verdenen, og kør derefter:

```sh
sh scripts/install.sh /sti/til/verden
```

Installationsskriptet kopierer mod-filerne, herunder `locale/`, `models/` og `textures/`, til `worldmods/dragemod` og aktiverer modifikationen i `world.mt`. Det kan køres flere gange uden at oprette dublerede indstillinger. Dragemodellen og dens tekstur følger med modifikationen, mens lydene og alle øvrige afhængigheder følger med VoxeLibre.

Installation og start kan også kombineres:

```sh
LUANTI_BIN=/sti/til/luanti sh scripts/install.sh /sti/til/verden
```

## Installation og manuel opdatering med Zenity

På både Debian Stable og Fedora Silverblue med Luanti installeret fra Flathub bruges [scripts/dragemod-zenity.sh](scripts/dragemod-zenity.sh). Scriptet kan downloades alene uden at klone depotet. Luk Luanti, og kør:

```sh
sh dragemod-zenity.sh
```

Første kørsel viser **Installér**. Senere kørsler kontrollerer manuelt nyeste godkendte version og viser **Opdatér**, hvis en ny version findes. Samme kommando bruges derfor til begge handlinger. Der oprettes ingen timer eller automatisk baggrundsopdatering.

Scriptet finder annoterede mærkater med navnet `sessionN-destinationsgodkendt`, vælger det højeste sessionsnummer og kontrollerer mærkatets fulde commit-SHA samt arkivets SHA-256. Arkivet hentes fra codeload med den fulde commit-SHA. Kun den delte mappe `~/.var/app/org.luanti.luanti/.minetest/mods/dragemod` udskiftes. Verdener, `world.mt` og valgte mods ændres ikke, så børnene kan selv aktivere Dragemod for deres verdener i Luanti. Den tidligere version bevares under `~/.var/app/org.luanti.luanti/.minetest/dragemod-sikkerhedskopier`.

På Debian kaldes Zenity direkte. På Fedora Silverblue bruges standardcontaineren, hvis den findes med Zenity; ellers vælges automatisk en eksisterende toolboxcontainer med Zenity via Podman. Flatpak kaldes via `flatpak-spawn --host`. De nødvendige kommandoer er `curl`, `python3`, `zenity`, `mktemp` og `flatpak`. Hvis en kommando mangler, viser scriptet den konkrete pakkekommando for Debian eller den valgte Fedora toolboxcontainer før installationen standser uden ændringer.

Nye godkendte versioner skal publiceres som annoterede mærkater med navnet `sessionN-destinationsgodkendt`. Mærkatbeskeden skal indeholde den fulde commit-SHA og præcis én linje med formen `Arkiv-SHA-256: <64 hex-tegn>` for codeload-arkivet på samme commit. En ny produktionsversion kræver fortsat særskilt visuel destinationsgodkendelse.

## Fedora Silverblue med Flatpak

Til praktisk afprøvning af dragemodifikationen på en Fedora Silverblue-maskine bruges det selvstændige script [scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh](scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh). **Scriptet afprøves på en offerbar testverden.** Det forbereder verdenen, installerer og aktiverer modifikationen og starter Luanti, så dragerne kan afprøves direkte på maskinen. De automatiske kontroller udføres ikke på maskinellet, men af syntetisatoren i sandkassen eller CI. Funktionen ligger uden for selve modifikationen, og scriptet kan downloades alene uden at klone depotet. Det henter Session22-stand `9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06` med arkivkontrolsum `414cc9c09d15ffb1d422b9e6239812231f2c8695db18551ac293fc55bce13e45`. [Session22s destinationsgodkendelse](docs/session22-destinationsgodkendelse.md) beskriver den aktuelle godkendelse. Til C/D er [Session16s destinationsvejledning](docs/session16-destination-validering.md) og [Session18s destinationsvejledning](docs/session18-destination-validering.md) historiske, og [Session21s destinationsvejledning](docs/session21-destination-validering.md) er historisk for halekandidaten `277f2ac53fceb4099c0cf5bc51273fc8c42d0889`. Den ældre Session15-vejledning tester v2 og må ikke bruges til C/D. Den generiske form nedenfor viser kun det lokale scriptkald:

```sh
sh afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh
```

Scriptets formål og begrænsning kan læses uden installation med `sh afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh --help`. Scriptet forbereder den praktiske afprøvning, men erstatter ikke den visuelle vurdering af gang, vinger og overgange i den startede verden.

Scriptet finder én eksisterende verden eller opretter `dragemod`, sætter verdenen og spillerne i kreativtilstand og holder vejret klart, installerer VoxeLibre hvis det mangler, henter og SHA-256-verificerer dragemodifikationen, aktiverer den og starter `org.luanti.luanti`. En kørende Luanti lukkes automatisk før installationen. Scriptet venter op til 10 sekunder og standser uden at ændre verdenen, hvis programmet stadig kører. En separat testudvidelse retter også eksisterende spilleres gemte overlevelsestilstand ved indlogging og deaktiverer den naturlige vejrcyklus.

Fordi testverdenen er offerbar, laves **ingen sikkerhedskopi som standard**. Ved flere verdener angives den ønskede verdensmappe:

```sh
sh afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh Verdensmappe
```

Kun for en værdifuld verden, hvis data skal bevares, tilvælges en fuld sikkerhedskopi før installationen:

```sh
sh afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh --sikkerhedskopi Verdensmappe
```

Kopi er ikke nødvendig for genindloggingstesten på en offerbar testverden. Automatisk startdrage er deaktiveret som standard, så afprøvningen bruger drager, som allerede findes eller placeres med gydeæg.

De nødvendige værktøjer `flatpak`, `curl`, `tar` og `sha256sum` følger med en standard Fedora-installation.

### Syntetisatorens automatiserede kontroller

Det selvstændige script [scripts/afproev-dragemod-automatisk.sh](scripts/afproev-dragemod-automatisk.sh) henter Session22-stand `9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06` med arkivkontrolsum `414cc9c09d15ffb1d422b9e6239812231f2c8695db18551ac293fc55bce13e45` og kører enheds-, model-, installations-, integrations- og visuelle tests i en isoleret Podman-container. Scriptet er til syntetisatorens sandkasse eller CI og skal ikke køres på den nonstokastiske instans’ maskinel. Det kræver `podman`, `curl`, `tar`, `sha256sum`, GNU `tail`, netværk og ledig diskplads. Syntetisatoren kører fra depotets rod:

```sh
sh scripts/afproev-dragemod-automatisk.sh
```

Scriptets fulde formål og forudsætninger vises med `sh scripts/afproev-dragemod-automatisk.sh --help`. Resultatmappen oprettes under `$HOME/dragemod-resultat-XXXXXX` og indeholder output samt statiske og kontinuerlige billeder. Output vises løbende i terminalen og gemmes samtidig. Billederne er supplerende materiale for syntetisatorer og erstatter ikke den manuelle spillesession. Den nonstokastiske instans foretager udelukkende den visuelle godkendelse i Voxelibre med scriptet fra afsnittet ovenfor; fulde logfiler skal kun gennemgås af syntetisatoren efter en automatisk fejl.

Modifikationen er kontrolleret mod VoxeLibre-commit `4492ce6ff8d856daa4567abe2ea689f4e7a39842`.

## Brug

Som standard oprettes ingen automatisk startdrage ved indlogning. Nye drager skal fremkomme naturligt eller placeres med gydeæg. Startdrager fra ældre versioner bevares, men der oprettes ikke nye som standard.

| Handling | Resultat |
| --- | --- |
| Højreklik med råt oksekød | Fodrer og tæmmer en vild drage efter fire fodringer |
| Højreklik som ejer med en sadel | Lægger sadlen på dragen |
| Højreklik som ejer med tom hånd | Stiger op eller ned, når sadlen er monteret |
| Bevæg fremad/tilbage | Går, svømmer eller flyver fremad/tilbage |
| Mus | Styrer dragen |
| Hop | Hopper under gang samt stiger under svømning og flyvning |
| Snig | Synker under svømning og flyvning |
| Specialtast (`aux1`, normalt E) | Skifter mellem flyvning og landing; tryk igen for at afbryde landing |

Et rødt halsbånd betyder, at dragen er tæmmet uden sadel. Et guldfarvet halsbånd betyder, at dragen er tæmmet og har sadel. Ældre startdrager kan have sadel og derfor et guldfarvet halsbånd.

Et gydeæg placerer normalt en tæmmet drage med placereren som ejer. VoxeLibres standardregel med at holde snig nede under placering fremkalder i stedet en vild drage. Naturligt fremkomne drager skal tæmmes.

Den naturlige fremkomst kan ændres i Luanti under **Indstillinger → Mods → Dragemod**. Indstillingen kan også sættes i `minetest.conf`:

```ini
dragemod_fremkomst = normal
```

Genstart verdenen efter ændring af fremkomst. Fremkomstværdierne har denne betydning:

| Værdi | `chance` | Betydning |
| --- | ---: | --- |
| `ingen` | 0 | Ingen naturlig fremkomst registreres |
| `sjaelden` | 60 | Halv vægt i forhold til normal |
| `normal` | 120 | Standardvægt |
| `hyppig` | 240 | Dobbelt vægt i forhold til normal |
| `overbefolket` | 480 | Dobbelt vægt i forhold til hyppig |

Menuteksten viser **Ingen, sjælden, normal, hyppig eller overbefolket**. Protokolværdien for sjælden skrives `sjaelden`, fordi Luantis enum-parser ikke accepterer `æ` i selve værdierne. Den tidligere værdi `fra` virker fortsat som `ingen` for ældre konfigurationer.

`chance` er en relativ vægt blandt de væsner, som er egnede på fremkomststedet, ikke en fast procent eller en garanti for et bestemt antal drager. Højere værdi giver dragen en større andel af valgene. `ingen` påvirker kun den naturlige fremkomst, og manuelle gydeæg virker uændret.

Automatisk startdrage og artspecifikt bestandloft er deaktiveret som standard. `dragemod_startdrage` og `dragemod_bestandloft` vises ikke længere i Mods-menuen. Nye verdener bruger `false` svarende til 0 for startdrage og `0` for loft, så VoxeLibres `soft_cap` ikke sættes. Ældre udtrykkelige værdier i `minetest.conf` bevares som kompatibilitet. Loftet fjerner aldrig eksisterende drager, og VoxeLibres generelle væsenkapaciteter gælder fortsat.

De ældre felter `interval = 30` og `aoc = 3` bevares i definitionen for kompatibilitet, men læses ikke af fremkomstalgoritmen i den fastlåste VoxeLibre-version. VoxeLibres gamle override `dragemod:drage = 120,3` kan stadig overskrive `chance` og `aoc`; den nye menu er den foretrukne indgang, og `aoc`-værdien har ingen praktisk effekt. Ved `dragemod_fremkomst = ingen` registreres den naturlige fremkomst slet ikke.

## Automatiserede kontroller

Med Lua 5.1 eller en kompatibel Luanti-Lua-kørsel:

```sh
luac -p init.lua movement.lua gait.lua tests/run.lua tests/integration/worldmods/dragemod_integrationtest/init.lua
lua tests/run.lua
python3 tests/test_billedanalyse.py
python3 tests/test_pr_grundleje_kontrol.py
python3 tests/test_dragemod_zenity.py
python3 scripts/pr_grundleje_kontrol.py --offline
sh tests/model/run.sh
sh tests/install_test.sh
sh tests/integration/run.sh
```

Modelkontrollen verificerer vingekandidat C/D's højde, bredde og længde mod kroppen, den teoretiske rytterreference på 3,433373 og det empiriske kontaktmål på 2,8. En separat geometrikontrol låser produktionsmodellens SHA-256 og kontrollerer alle 928 flader, vinge–vinge-treff i bagregionen `abs(x) < 0.25` og `z < -6.0`, kontakter mod krop, ben, hale og hals/hoved samt komparativ synlighed i en ortografisk 128×128 z-buffer. E/E bruges som negativ kontrol med 72 vinge–vinge-treff og to bagtreff; C/D skal have nul af begge. Generatoren afviser samtidig en utilsigtet tilbagevenden til en anden vingekandidat og kontrollerer, at `gait.lua` kan genskabes deterministisk. Vingekandidat kan vælges til diagnostik med `DRAGEMOD_WING_CANDIDATE`.

`tests/model/selection_geometry.py` genberegner den synlige models selectionbox fra 257 stillinger i både gang og hvile samt 21 flyvebilleder med 0,1 bloks margin. Den synlige model er pegbar og videresender højreklik til styreentiteten, så tæmning, sadel, montering og afstigning også virker på vinger, hals og hale. Integrationstesten kontrollerer raycast mod et vingepunkt og efterfølgende montering og afstigning gennem den synlige model. `tests/model/collar_geometry.py` genmåler de 48 fuldt vægtede `neck1`-hjørner og kontrollerer halsbånds-OBJ’ets kontrolsum samt egen og effektiv skalering.

Enhedsafprøvningerne bruger efterlignede VoxeLibre-funktioner. Installationsafprøvningen kontrollerer gentagen installation og automatisk start. Integrationstesten henter en selvinddækkende anylinux-udgave af Luanti 5.18.1 og en fastlåst udgave af VoxeLibre, verificerer deres SHA-256-sum og starter en faktisk server på en ledig port på `127.0.0.1`. Serverannoncering er deaktiveret, og testen lukker selv serveren efter kontrol af opstart, gydeæg, model, let og landing.

Når `xvfb-run` er tilgængelig, starter testen også en automatisk klient med en tilfældig midlertidig adgangskode. En rigtig spillerentitet kontrollerer dragens synlige model, ejerskab og sadel samt gennemfører tæmning, sadelmontering, ridning og afstigning via spillets højreklikfunktion. Klient og server stoppes automatisk. `DRAGEMOD_TEST_CLIENT=0` vælger kun servertesten, mens `DRAGEMOD_TEST_CLIENT=1` kræver klientdelen.

Integrationstesten opretter altid verdenen med `creative_mode = true` og kontrollerer også spillerens faktiske kreativtilstand. To sessioner kører i samme verden, så genindlogging af en ældre startdrage, rettelse af en gemt overlevelsestilstand og genoprettelse af klart vejr efter regn kontrolleres. Ganghastighed efter motorens dæmpning, flyvehastighed, opstigning, bremsning og modellens fulde belysning ved blokklipning kontrolleres også. Integrationstesten kontrollerer desuden hvilehalens bevægelse, at alle 12 haleled bruger samme hvileanimation og fasehastighed i både hvile og gang, samt oprydning ved flyvning og jordstillingens kropsvinkel og dynamiske offset, diagonale bensving, foldede vinger, flyveanimationens hastighedsloft på 20 frames/s, svømmeframes og vandbevægelse med og uden rytter samt oprydning af knogleoverstyringer ved overgangen til flyvning. Halsbåndets oprettelse efter tæmning, vedhæftning til `neck1`, teksturskift mellem rød og guld efter sadelmontering, lyssynkronisering og oprydning ved dragens død kontrolleres i både enheds- og integrationstestene. Rytterankerets vedhæftning til `body`, kontaktmål og modrotation samt offset for førsteperson og tredjeperson kontrolleres under både gang og flyvning. Enhedstesten kontrollerer desuden genvedhæftning af et ældre anker og fravær af gentagne spilleropdateringer. Klientloggen afvises ved mesh-indlæsningsfejl. Testen kræver Linux på x86_64 eller aarch64 samt `curl`, `python3`, `sha256sum` og `timeout`. Klientdelen kræver desuden `xvfb` og `xauth`. Midlertidige filer kan bevares til fejlsøgning med `DRAGEMOD_KEEP_TEMP=1 sh tests/integration/run.sh`. En valgfri `DRAGEMOD_CACHE=/sti/til/cache` genbruger downloadede arkiver, som stadig SHA-256-verificeres ved hver kørsel.

Den visuelle gangtest kræver desuden `xdotool` og `xvfb-run` og startes med `DRAGEMOD_KEEP_TEMP=1 sh tests/visual/run.sh`. Testen optager neutralstillingen og otte gangfaser fra side, front og trekvart, i alt 27 PNG-filer. `tests/visual/validate.py` kontrollerer derefter automatisk filintegritet og konstante positioner. Billederne og kørselsloggene ligger i en entydig midlertidig mappe; `DRAGEMOD_VISUAL_OUTPUT` kan vælge en anden outputmappe, og `DRAGEMOD_CACHE` genbruger verificerede downloadarkiver. `DRAGEMOD_VISUAL_SADDLE=1` vælger sadelstillingen med guld halsbånd i stedet for standardens røde halsbånd, og validatoren kontrollerer den faktiske tekstur i begge tilstande. `DRAGEMOD_VISUAL_COLLAR_SCALES='1 1.25 1.375 1.5'` vælger en halsbåndsserie med højst fire kandidater i én klient. Serien kræver præcist ét kamera gennem `DRAGEMOD_VISUAL_VIEWS` og ingen gangfaser gennem `DRAGEMOD_VISUAL_PHASES=''`. Validatoren kontrollerer filintegritet, faste positioner samt egen, nedarvet og beregnet effektiv skalering. Testrammen bruger `umask 077` for midlertidige originaler og logge.

Med `DRAGEMOD_VISUAL_IDLE=1 DRAGEMOD_VISUAL_VIEWS=side DRAGEMOD_VISUAL_PHASES='0 32 64 96' DRAGEMOD_KEEP_TEMP=1 sh tests/visual/run.sh` optages en isoleret sideserie med gangstyrke 0. Da den terrestriske hale altid bruger hvileanimationen, kan serien sammenlignes direkte med gangserien. Loggen registrerer `hvile_styrke=0.000` for hver stilling, og validatoren kræver en målbar billedforskel på over 0,5 % RMSE.

Med `DRAGEMOD_VISUAL_MOTION=1 DRAGEMOD_KEEP_TEMP=1 sh tests/visual/run.sh` optages i stedet ni billeder i langsom gengivelse med fast kamera. Validatoren kontrollerer filintegritet samt sammenhængen mellem tid, kropsposition og gangfase. Den langsomme gengivelse ligger udelukkende i testtilpasningen og ændrer ikke modifikationens normale hastighed.

Med `DRAGEMOD_VISUAL_YAW=1 sh tests/visual/run.sh` optages fire faste stillinger ved 0°, 90°, 180° og 270°. Validatoren kontrollerer controllerens yaw, faste positioner, PNG-integritet og en billedforskel på over 2 % RMSE fra 0° ved hver drejet stilling. Standardcontrolleren `mesh_empty` svarer til produktion, mens `DRAGEMOD_VISUAL_CONTROLLER_MODE=sprite` kan genskabe den tidligere rotationsfejl. Klientens meshindlæsningsfejl afviser hele serien.

Med `DRAGEMOD_VISUAL_RIDE=1 sh tests/visual/run.sh` monteres klientens spiller på dragen og optages i tredjeperson bagfra. `DRAGEMOD_VISUAL_CAMERA_MODE=third_front` vælger frontvisning. Validatoren kontrollerer billedintegritet, kameratilstand samt alle tre øjenoffsets og forventer `(0,0,-5)` for både tredjeperson bagfra og front. `DRAGEMOD_VISUAL_CAMERA_Z` kan vælge et afvigende offset til diagnostik, mens `DRAGEMOD_VISUAL_EXPECT_CAMERA_Z` angiver den forventede værdi. `DRAGEMOD_VISUAL_CAMERA_MODE=first` vælger førsteperson, og `DRAGEMOD_VISUAL_FOV_MULTIPLIER` sætter en diagnostisk FOV-multiplikator, som validatoren kontrollerer gennem spillerens faktiske returværdi. `DRAGEMOD_VISUAL_EXPECT_FOV_MULTIPLIER` angiver den forventede værdi og har standard 0. FOV-diagnostikken bruges ikke i produktion.

## Genoptagelse efter sessionsterminering

Nye sessioner skal starte med `python3 scripts/pr_grundleje_kontrol.py --start SESSION_ID --branch vibe/opgave-suffix`. Orkestreringen må først åbne skriveværktøjerne efter en bestået `--verify-start SESSION_ID`. For Vibe AppImage bruges `scripts/vibe_app_server_preflight.sh` som ekstern sessionstarter; [docs/genoptagelse.md](docs/genoptagelse.md) beskriver testtilstanden og Debug-aktiveringen. Kontrollen standser ved manglende PR-forfædre, flyttede registrerede PR-heads, uregistrerede åbne PR'er, tilbagetrukne heads og ændringer efter attesteringen. `docs/projekt-checkpoint.json` fastlægger udgangspunktet og de uafhængige offline og online CI-kontroller. En checkpointredigering må ikke bruges til at omgå en versionsfejl.

## Resurselet billedanalyse

[Session15s billedanalysemetodik](docs/session15-billedanalysemetodik.md) fastlægger en fast ramme på ét kontaktark og højst to detaljeudsnit i original opløsning pr. observation. `scripts/billedanalyse.py` bruger kun Python-standardbiblioteket, kontrollerer PNG-struktur og SHA-256 og opretter entydige uddatamapper med et sporbart manifest. Originaler skal forblive uden for samtalen; kun afledte billeder indlæses. Kontaktark bruger højst fire kilder i 320×240-felter, mens detaljeudsnit bevares uden skalering inden for 512×512 billedpunkter.

Destinationsscriptet begrænser den automatiske efterbehandling til de seneste fire nye skærmbilleder. Originalerne forbliver i Luantis skærmbilledmappe med filadgang 600, mens mappen og de afledte bevismapper får mappeadgang 700 og de afledte filer filadgang 600. Kontaktark og manifest oprettes først efter Luantis afslutning.

## Grafik og licens

Dragemodellen (`models/dragemod_drage.b3d`) og dens tekstur (`textures/dragemod_drage.png`) er tilpassede udgaver af VoxeLibres `mobs_mc`-dragemodel. Inderste membranhjørner er flyttet udad og vingens rotationsudsving er dæmpet, så membranen ikke krydser ryggen under nedadgående vingeslag. De halvtransparente tekler er gjort fuldt transparente for at fjerne den løsrevne mørke pixel nær venstre skulders vingeforkant. Lydene belastes stadig direkte fra VoxeLibres `mobs_mc`-mod. Den synlige model følger som en vedhæftet entitetsmodel i skala 3. Væsenmotorens styreentitet bruger `models/dragemod_usynlig.obj`, én lille gyldig trekant 50 blokke under oprindelsen i skala 1, så vedhæftede modeller arver rotation uden overlappende drageflader eller nedskalering. Controllerens trekant og det usynlige rytteranker bruger den gennemsigtige 1×1 tekstur `textures/dragemod_usynlig.png`. Styreentiteten har ingen aktive animationsdata; frameområder og hastighed anvendes kun på den synlige model. Rytterankeret er vedhæftet den synlige models `body`-knogle med et genereret kontaktmål og en modrotation på −90°, så spillerens såler følger ryggens animation. Førstepersonskameraet bruger samme vedhæftningskæde, mens tredjeperson bagfra og front får et fælles offset på `(0,0,-5)`. Ridning ændrer ikke spillerens FOV. Depotet indeholder desuden `models/dragemod_halsbaand.obj`, en hul ringmesh med 16 hjørner og 16 quadflader, samt de 1×1 teksturer `textures/dragemod_halsbaand.png` og `textures/dragemod_sadel.png`. Halsbåndet er rødt uden sadel og guldfarvet med sadel. Dets `visual_size` er 1,25 på alle akser i den godkendte version. Med dragemodellens nedarvede skala 3 giver det en registreret effektiv skalering på 3,75; den lokale visuelle accept og destinationsgodkendelsen er dokumenteret i [Session18s destinationsgodkendelse](docs/session18-destinationsgodkendelse.md). Det er en selvstændig entitet vedhæftet den synlige models `neck1`-knogle og arver modellens belysning ved blokklipning.

Koden udgives under GPLv3 som angivet i `LICENSE`.
