# Session22: Destinationsgodkendelse

## Afgørelse

Den nonstokastiske instans har efter den fremlagte visuelle afprøvning af PR #26 med beskeden »Godkendt. Integrer.« godkendt kandidaten og dens integration. Efterfølgende har den nonstokastiske instans givet fuldmagt til at afrunde projektlageret. Session22 er næste ledige versionsidentitet efter Session21 og anvendes for denne publicering.

Den godkendte produktionsstand er fletningsindskrivning `9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06`. PR-head `5c2fcb9c5ae5f5ef6f633e4c61b66d468b407d09` og fletningsindskrivningen har samme træ `e47503d9c4076cda49529fb593dc6dcd8667d0cd`; integrationen ændrede derfor ikke programmellets indhold.

## Omfang

Godkendelsen omfatter den fremlagte kandidat med:

- fremkomstvalgene **Ingen, sjælden, normal, hyppig eller overbefolket**,
- vægten 480 for `overbefolket`, som er en fordobling af `hyppig`,
- ingen automatisk startdrage som standard og bestandloft 0,
- fjernede menufelter for startdrage og bestandloft samt bevaret kompatibilitet for udtrykkelige ældre værdier i `minetest.conf`.

Session18s og Session21s godkendelser bevares som separat historisk proveniens. Nærværende afgørelse tilføjer ikke nye visuelle observationer for hale, vinger, halsbånd, ridning eller kamera.

## Bevisafgrænsning

Godkendelsen er modtaget direkte i samtalens opgavegrundlag. Nye originaler, kontaktark, manifester eller fulde destinationslogge fulgte ikke med beskederne og er ikke rekonstrueret eller påstået. De 57 enhedsafprøvninger, den faktiske integration med Luanti og VoxeLibre og de grønne kørsler i CI er supplerende mekanisk validering, ikke erstatning for den visuelle afgørelse.

Publicering til ContentDB er ikke en del af denne afrunding. Nye produktionsændringer kræver en ny visuel destinationsgodkendelse.

## Publiceringsgrundlag

- Versionsidentitet: `session22-destinationsgodkendt`.
- Målindskrivning: `9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06`.
- Arkiv-SHA-256: `414cc9c09d15ffb1d422b9e6239812231f2c8695db18551ac293fc55bce13e45`.
- Arkivet er hentet fra codeload med den fulde målindskrivning og indeholder menuen og vægten 480.
- Zenity vælger den højeste annoterede sessionsidentitet og kontrollerer både målindskrivning og arkivets kontrolsum før installation.
