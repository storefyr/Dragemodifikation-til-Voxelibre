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
