# Destinationsobservationer efter fokuseret afprøvning

## Udleveret version

- Scriptcommit: `26acb61ffa8ea2abdbc29bf56af9b4b0250d85f3`.
- Fastlåst spillogik: `a4a1e19eb3dd4c553a81438e3f4bab5b2e75510c`.
- Den efterfølgende destinationslog bekræfter `Dragemod-version: a4a1e19eb3dd4c553a81438e3f4bab5b2e75510c` og verdenen `/var/home/cric/.var/app/org.luanti.luanti/.minetest/worlds/dragemod`. Den tilsigtede version og mappe er derfor bekræftet. Installerede filer skal stadig kontrolleres, hvis yderligere observationer modsiger den indlæste kode.

## Nye observationer

### Fælles

- Tredjepersonskameraerne opleves stadig som alt for nær rytteren og skal meget længere væk.
- Alle drager er fastlåst i orientering mod nord.

### Aerial

- Den inderste lille del af vingerne stikker fortsat op gennem ryggen, når vingerne er i bund i vingebasket.
- Den sorte halvtransparente pixel nær venstre vinges forkant ved skulderen er fortsat synlig. Det efterfølgende billede er analyseret og arkiveret som `docs/session11-sort-vingepixel.jpg`. Den 800×650 store beskæring viser en grå diamantformet plet med lys himmel mellem pletten og den mørke vingekant samt spillets sigtekors over pletten. Billedet dokumenterer det synlige fænomen, men ikke dets tekniske årsag. En efterfølgende observation oplyser, at pixelen følger vingens bevægelser. Det retter undersøgelsen mod vingeafhængig geometri eller animation, men beviser ikke i sig selv en dubleret model eller z-fighting.

### Terrestriel

- Gangarten opleves fortsat som trippende med meget små og hastige skridt uden tilstrækkelig dragekarakter.

## Vurdering før rettelse

- Observationerne afviger fra de automatiserede resultater for kameraoffset `(0,0,-5)`, spritecontrolleren, vingekandidat E og `stride_blocks = 0.600000`.
- En mulig årsag er, at den valgte verden ikke indlæser de fastlåste filer. En anden mulighed er, at destinationsmaskinellets gengivelse afviger fra testscenen.
- Den eksisterende visuelle scene nulstiller controllerens yaw til 0 og bruger faste eksterne kameraer. Den kan derfor ikke afvise nordlåsning eller destinationspecifik kameraafstand.
- Ingen af de nævnte mekanismer er årsagsisoleret endnu. Rytteroffset 2,8, vingekandidat E, minimumsbelysning 12 og flyvehastigheden må ikke ændres på formodning.

## Nødvendige næste kontroller

1. Verificér scriptets versionslinje, verdensmappen og de installerede værdier i `init.lua` og `gait.lua`.
2. Reproducér orientering med kontrolleret yaw på 0°, 90°, 180° og 270° i en rigtig klient uden den visuelle scenes yaw-nulstilling.
3. Mål den faktiske kameramekanisme på destinationsmaskinellet. Luantis server-side Z-offset er begrænset til −5, så yderligere afstand kræver en anden dokumenteret mekanisme end en større værdi i samme felt.
4. Mål faktisk hastighed og gangfase på destinationsmaskinellet, før skridtlængden ændres igen.
5. Kontrollér den kørende controller som `sprite` eller `mesh` og sammenlign aerialartefakterne i samme scene.
