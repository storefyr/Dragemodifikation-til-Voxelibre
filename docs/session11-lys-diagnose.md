# Session11 lysdiagnose

## Kontrolleret sammenligning

Fire identiske klientforløb er kørt med samme model, kamera, bevægelse og frame:

1. `production`: produktionskodens belysning uden testoverskrivning.
2. `unshaded`: `glow = 0` og `shaded = false`.
3. `glow`: `glow = minetest.LIGHT_MAX` og `shaded = true`.
4. `full`: `glow = minetest.LIGHT_MAX` og `shaded = false`.

Alle fire forløb består med ni komplette PNG-filer og ni bevægelsesmarkører. `docs/session11-lys-sammenligning.jpg` arkiverer samme frame i de fire tilstande som et 732×552-billede.

## Fund

- Production viser dragen som en næsten sort silhuet, men omrids, ben, hale og den røde detalje er stadig til stede.
- `unshaded` alene giver kun en lille forbedring. Den mørke tekstur er derfor ikke kun et problem med retningsbestemt skygge.
- `glow` og `full` viser den faktiske mørk lilla tekstur og det hvide øje tydeligt. Lysniveauet er den største enkeltfaktor i den kontrollerede scene.
- Den kontrollerede scene viser ikke, at hele geometrien er klippet væk. En eventuel yderligere blokklipning på destinationsmaskinellet skal stadig reproduceres separat.

## Testværktøj

- `DRAGEMOD_VISUAL_LIGHT_MODE` kan være `production`, `unshaded`, `glow` eller `full`.
- Standard for den visuelle test er `full`, så geometrien kan inspiceres uden de tidligere sorte silhuetter.
- produktionskoden er ikke ændret af lysdiagnosen.

## Næste hypotese

Den usynlige styreentitet bruger stadig den samme dragonmesh i skala 1, mens den synlige model bruger samme mesh i skala 3. Overlappende meshflader kan forklare en løs halvtransparent pixel. Den lokale Luanti 5.18.1-binær indeholder objektegenskaben `is_visible`; dens virkning på styreentiteten og den vedhæftede synlige model skal testes empirisk.
