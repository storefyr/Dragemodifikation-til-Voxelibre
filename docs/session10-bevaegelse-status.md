# Session10 bevægelsesstatus

## Konkrete fund efter de statiske billeder

- Udgangspunktet er det rene checkpoint `bd4ba23` på `vibe/drage-gangstilling-9a9f8c`; pull request #14 er stadig et åbent udkast.
- De statiske faser kunne ikke afgøre kontinuerlig fodglidning. En gennemgang af koblingen mellem generator og afspilning har derfor erstattet den åbne visuelle formodning med en konkret numerisk fejl.
- `phase_motion` lader en sål i standfasen bevæge sig fra `+0,5 × skridt` til `-0,5 × skridt`, mens fasen går fra 0 til 0,6. Den relative hastighed er derfor `-skridt / 0,6` pr. hel cyklus.
- Med `visual_size = 3` og 10 rå enheder pr. blok er skridtet 0,3 blokke. Ved fuld gangstyrke kræver nul verdenshastighed for en sål i standfasen `frekvens = hastighed × 0,6 / 0,3 = 2 × hastighed`. Ved delvis blending skal den mindre effektive skridtlængde også medregnes.
- Den tilsvarende kropsafstand pr. hel cyklus er `0,3 / 0,6 = 0,5` blokke, ikke de nuværende 0,3 blokke.
- `update_ground_pose` bruger nu `min(2.5, hastighed / 0.3)`. Ved 2,4 blokke/s kræves 4,8 cyklusser/s, men afspilningen loftes ved 2,5. Knogleoverstyringerne opdateres desuden kun hver 0,08 s, hvilket yderligere udglatter og forsinker fasen.

## Skridtstudie

Generatoren er kørt uændret med skridt 1,0, 1,5, 2,0, 2,5 og 3,0 rå enheder. Kun 1,0 består de eksisterende grænser. Allerede 1,5 giver sålcenterfejl 0,025906 og sålhældning 0,012082; større skridt øger fejlene yderligere. Skridtlængden skal derfor bevares, mens fasekoblingen rettes.

## Gennemført rettelse

1. Generatoren udsender nu `stride_blocks = 0.3` og `stance_fraction = 0.6` fra samme konstant som fasefunktionen.
2. Afspilningen bruger `frekvens = hastighed × stance_fraction / (stride_blocks × walk_strength)` uden et uafhængigt frekvensloft. Nul styrke springes over.
3. Fasen beregnes for hvert `on_step`. Knoglepakkerne begrænses dynamisk til et interval på 0,04–0,08 s efter `0,25 / frekvens`, fordi opdatering for hvert step udløste Luantis paketkvote. Statiske visuelle faser tvinges stadig én præcis opdatering frem.
4. Enheds- og integrationstests kontrollerer naturlig acceleration, interpoleret neutralblending og faste faser ved 0,6, 1,2, 2,4 og 6 blokke/s.

## Blendingstudie

Den numeriske model målte den faktiske standfase efter neutralblending. Ved styrke 1 var skridtene 0,989458–0,989589 rå enheder, ved 0,5 var de 0,502382–0,506677, og ved 0,25 var de 0,252555–0,254949. Den effektive skridtlængde følger derfor styrken lineært inden for cirka 2 %, hvilket understøtter divisionen med `walk_strength`.

## Verificerede kontroller

- Alle 42 enhedstests består.
- `sh tests/model/run.sh` består med uændrede sålmål og deterministisk `gait.lua`.
- Den faktiske VoxeLibre-integrationstest består efter den dynamiske opdateringsgrænse, inklusive fasekontrol ved 6 blokke/s.
- Den statiske visuelle test består igen med alle 27 komplette billeder og korrekte positioner.

## Kontinuerlig langsom gengivelse

- `DRAGEMOD_VISUAL_MOTION=1 DRAGEMOD_KEEP_TEMP=1 sh tests/visual/run.sh` vælger et separat testforløb med ni billeder og fast sidekamera. Produktionskoden er ikke ændret til langsom gengivelse.
- Testtilpasningen lader hastighetsaflæsningen returnere 2,4 blokke/s og skalerer `dtime` med 0,05. Den faktiske kropshastighed bliver 0,12 blokke/s, og gangfasen fremskrides 0,24 cyklusser/s, så forholdet mellem krop og sål bevares.
- Alle ni PNG-filer består integritetskontrollen. Telemetrien dækker tid 1,012–24,971 s og Z −1,379–1,497; controller og synlig model følges, og spillerens kamera er konstant.
- Validatoren kontrollerer `Z = -1,5 + 0,12 × tid` og `phase = 0,24 × tid` med tolerance 0,0005 for fasen. Alle ni markører består.
- `docs/session10-motion-kontakt.jpg` er et 1104×627 JPEG-ark på 78.368 bytes. Felterne er beskåret med `720x360+120+150` og nedskaleret til 360×180.
- Kontaktarket viser skiftende bensving over flere cyklusser uden tydelig jordpenetration. Det er stadig ni diskrete stikprøver, så det beviser ikke nul glidning i hvert billede; den numeriske fasekobling og telemetrien er de primære beviser for rettelsen.
