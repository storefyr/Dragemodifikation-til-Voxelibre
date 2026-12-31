# Session11 minimumsbelysning

## Målemetode

Samme frame 04 er målt efter beskæring til 480×360 og nedskalering. Tabellens P10 er den 10. percentil for relativ luminans, og `mørkt` er andelen af pixels under 0,25. Hele beskæringen inklusive baggrund indgår, så tallene er sammenlignelige målinger og ikke en absolut måling af kun dragen. Separate klientkørsler kan variere lidt.

| Tilstand | P10 | Mørkt |
| --- | ---: | ---: |
| Production før rettelse | 0,000 | 0,125 |
| Glød 4 | 0,075 | 0,124 |
| Glød 8 | 0,189 | 0,124 |
| Glød 8 uden skygge | 0,198 | 0,122 |
| Glød 12 | 0,288 | 0,090 |
| Glød 12 uden skygge | 0,275 | 0,094 |
| Fuld belysning | 0,301 | 0,091 |
| Produktion efter rettelse | 0,265 | 0,096 |

`docs/session11-glow12-sammenligning.jpg` viser production, glød 4, glød 8, glød 8 uden skygge, glød 12 og fuld belysning.

## Valgt rettelse

- Den synlige model bruger nu `MINIMUM_MODEL_GLOW = 12` uden for konstateret blokklipning.
- Skygge bevares uden for blokklipning, fordi fravær af skygge kun gav en marginal forskel.
- Konstateret blokklipning bruger fortsat `minetest.LIGHT_MAX` og deaktiveret skygge.
- Halsbåndet arver fortsat modellens aktuelle belysning.
- Unittest og integrationstest kontrollerer både minimum 12 og fuld belysning samt skyggetilstandene.

## Verifikation og grænser

- 43 enhedstests og den faktiske VoxeLibre-integration med klient består.
- Produktionsforløbet med minimum 12 består ni komplette bevægelsesbilleder og alle positionsmarkører.
- Testværktøjet understøtter nu numeriske `glow0`–`glow14` og `unshaded0`–`unshaded14` ud over de navngivne tilstande.
- Målingerne dokumenterer forbedret synlighed, men udelukker ikke en separat geometrisk blokklipning på destinationsmaskinellet. Den resterende manuelle kontrol skal derfor skelne mørk tekstur fra dele, der faktisk skjules af blokke eller kameraets nærplan.
