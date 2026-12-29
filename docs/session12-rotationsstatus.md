# Session12 rotationscontroller og genoptagelse

## Fastlagt udgangspunkt

- Session12 fortsætter pull request #14 på grenen `vibe/drage-gangstilling-9a9f8c`.
- Det arkiverede udgangspunkt er `4a3607510482dcc2a50604d75e75e4bce7487ced`.
- Den foregående sessions sidste meshforsøg og yawværktøj blev ikke arkiveret før termineringen og findes derfor ikke i dette checkpoint. De skal reproduceres, før deres resultater kan bruges som verifikation.

## Overført diagnose

- Kontrollerede drejninger på 0°, 90°, 180° og 270° blev rapporteret med uændret verdensorientering for spritecontrolleren og korrekt drejning for en meshcontroller.
- Årsagen til nordlåsningen er dermed isoleret til styreentitetens spritevisual og ikke til bevægelseslogikken.
- En usynlig mesh med skala 1 og en lille, gyldig trekant 50 blokke under controllerens oprindelse blev rapporteret som den første kandidat, der bevarede både vedhæftede modellers skala og rotation.
- Den samme fejlkilde kan påvirke tredjepersonskameraets retning, den oplevede gang og vingeartefakter gennem vedhæftningskæden. Kamera, gang og vingedata ændres ikke, før controllerrettelsen er kontrolleret separat.

## Realiseringsrækkefølge

1. Genindfør yawoptagelser og en diagnostisk `mesh_empty`-controller uden at ændre produktion.
2. Lad den visuelle test fejle ved klientens meshindlæsningsfejl, så ugyldige kandidatbilleder ikke kan bestå de tekniske kontroller.
3. Sammenlign sprite og kandidatmesh ved faste drejninger og i flyveserien.
4. Flyt først derefter den validerede kandidat til produktion og opdatér enheds-, integrations- og installationskontroller.
5. Fastlås destinationsafprøvningen til den nye version og arkivér de manuelle observationer som et nyt checkpoint.

## Bevisgrænse

De overførte meldinger om korrekt rotation og 27 lokale flyvebilleder er endnu ikke reproduceret i Session12. Nordlåsning, kameraafstand, trippende gang, løsrevet pixel og vingennemtrængning meldes ikke som rettet, før både de automatiserede kontroller og destinationsmaskinellets observationer foreligger.

## Reproduceret yawresultat

- Spritecontrolleren rapporterede controller-yaw 0, 1,570796, 3,141593 og 4,712389 radianer. Den synlige models lokale yaw forblev 0, hvilket ikke alene er et verdensorienteringsbevis.
- Spritebillederne afveg 1,220 %, 2,469 % og 3,352 % RMSE fra 0° ved henholdsvis 90°, 180° og 270°. Den automatiske grænse på 2 % afviste 90°-billedet, og den visuelle gennemgang bekræftede praktisk talt uændret verdensorientering.
- Kandidatmesh `mesh_empty` bestod samme kontrol med 7,929 %, 9,087 % og 9,311 % RMSE fra 0°. Den synlige model drejede, beholdt skala og farver og viste ingen sorte silhuetter eller tydelig ekstra controllergeometri.
- Direkte sammenligning af sprite og kandidatmesh gav 2,950 % RMSE ved 0° og 8,330–9,256 % ved de tre drejede stillinger. Forskellen ved 0° kommer fra separate klientkørsler og bruges ikke som pixelidentisk bevis.
- Kandidaten er `models/dragemod_usynlig.obj`: én matematisk gyldig trekant med sider på 0,002 blokke, placeret 50 blokke under controllerens oprindelse. Controllerens skala er 1, så vedhæftede modeller nedskaleres ikke.
- Den visuelle validator dekoder nu PNG-filerne med Python-standardbiblioteket og afviser en yawserie, hvis forskellen fra 0° er højst 2 % RMSE. Klientloggen afvises også ved `Could not load mesh`.

## Billedbevis

- [Spritecontroller ved 0°, 90°, 180° og 270°](session12-yaw-sprite.jpg)
- [Minimal meshcontroller ved 0°, 90°, 180° og 270°](session12-yaw-mesh.jpg)

Begge kontaktark er nedskaleret til 968×548 JPEG. Rækkefølgen er 0°, 90°, 180° og 270° i læserækkefølge.

## Første kørsels afgrænsning

- Den første sprite-kørsel nåede ikke klientvinduet inden for 120 sekunder og gav intet rotationsresultat. Loggen viste langsom forbindelse uden mesh- eller Luafejl.
- Vindues-, markør- og screenshotfrister samt den ydre timeout er forlænget. Den efterfølgende sprite-kørsel og mesh-kørslen gennemførte alle fire optagelser.

## Næste kontrol

- Kandidatmesh og sprite skal gennemgå samme 27 frames i flyveserien, især frame 04–06 fra side, front og trekvart.
- Produktion ændres først efter denne kontrol. Kameraafstand, gang, løsrevet pixel og vingennemtrængning kræver stadig destinationsmaskinellets efterprøvning.
