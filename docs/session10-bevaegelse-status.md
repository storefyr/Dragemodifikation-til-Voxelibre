# Session10 bevægelsesstatus

## Konkrete fund efter de statiske billeder

- Udgangspunktet er det rene checkpoint `bd4ba23` på `vibe/drage-gangstilling-9a9f8c`; pull request #14 er stadig et åbent udkast.
- De statiske faser kunne ikke afgøre kontinuerlig fodglidning. En gennemgang af koblingen mellem generator og afspilning har derfor erstattet den åbne visuelle formodning med en konkret numerisk fejl.
- `phase_motion` lader en sål i standfasen bevæge sig fra `+0,5 × skridt` til `-0,5 × skridt`, mens fasen går fra 0 til 0,6. Den relative hastighed er derfor `-skridt / 0,6` pr. hel cyklus.
- Med `visual_size = 3` og 10 rå enheder pr. blok er skridtet 0,3 blokke. Nul verdenshastighed for en sål i standfasen kræver `frekvens = hastighed × 0,6 / 0,3 = 2 × hastighed`.
- Den tilsvarende kropsafstand pr. hel cyklus er `0,3 / 0,6 = 0,5` blokke, ikke de nuværende 0,3 blokke.
- `update_ground_pose` bruger nu `min(2.5, hastighed / 0.3)`. Ved 2,4 blokke/s kræves 4,8 cyklusser/s, men afspilningen loftes ved 2,5. Knogleoverstyringerne opdateres desuden kun hver 0,08 s, hvilket yderligere udglatter og forsinker fasen.

## Skridtstudie

Generatoren er kørt uændret med skridt 1,0, 1,5, 2,0, 2,5 og 3,0 rå enheder. Kun 1,0 består de eksisterende grænser. Allerede 1,5 giver sålcenterfejl 0,025906 og sålhældning 0,012082; større skridt øger fejlene yderligere. Skridtlængden skal derfor bevares, mens fasekoblingen rettes.

## Planlagt rettelse

1. Generér `stride_blocks = 0.3` og `stance_fraction = 0.6` direkte fra generatorens faktiske fasefunktion.
2. Brug `frekvens = hastighed × stance_fraction / stride_blocks` uden et uafhængigt frekvensloft.
3. Opdatér knogleoverstyringerne for hvert `on_step`, så den faste 0,08 s-forsinkelse ikke ændrer den beregnede fase.
4. Udvid enheds- og integrationstests med faste forventninger ved 0,6, 2,4 og 6 blokke/s samt kontrol af den interpolerede neutralblending.
5. Kør numeriske og faktiske Luanti-kontroller, arkivér resultatet og vurder derefter en kort kontinuerlig visuel sekvens.
