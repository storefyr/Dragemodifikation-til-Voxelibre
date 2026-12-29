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
