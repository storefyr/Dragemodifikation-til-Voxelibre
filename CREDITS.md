# Licens og kredit

## Projektets licens

Projektets egen kode og egne ændringer udgives under GNU General Public License version 3 eller, efter eget valg, en senere version. Den fulde GPLv3-tekst findes i `LICENSE`. Licensvalget følger VoxeLibres udtrykkelige GPLv3-eller-sener licenstilsagn i `licenses/VoxeLibre-LEGAL.md`.

## Dragemodel og tekstur

De afledte filer bygger på VoxeLibre-commit `4492ce6ff8d856daa4567abe2ea689f4e7a39842`, hvis arkiv har SHA-256 `3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98`.

- `models/dragemod_drage.b3d` er afledt af `mods/ENTITIES/mobs_mc/models/mobs_mc_dragon.b3d`. Ifølge `mobs_mc/LICENSE-media.md` er modellerne lavet af 22i og licenseret under GPLv3. Projektets ændringer omfatter justerede vingemembraner og dæmpede vingeudsving. Den afledte model bevarer GPLv3-or-later.
- `textures/dragemod_drage.png` er afledt af `textures/mobs_mc_dragon.png`. Kildens medielicens beskriver mob- og genstandsteksturer som baseret på Pixel Perfection af XSSheep med CC BY-SA 4.0, medmindre andet er angivet, og angiver samtidig MIT for teksturer, som ikke er nævnt særskilt. Begge licensnotitser bevares derfor, og pakken registrerer både CC-BY-SA-4.0 og MIT. Projektets ændringer fjerner blandt andet en mørk teksturpixel ved vingen.

De originale licens- og kredittekster er bevaret i `licenses/mobs_mc-LICENSE-media.md` og `licenses/VoxeLibre-LEGAL.md`. Kun efterfølgende mellemrum er normaliseret og sammenlignet maskinelt med kildens indhold. Kilderne er [VoxeLibre på GitHub](https://github.com/VoxeLibre/VoxeLibre), [22is Blender-modeller](https://github.com/22i/minecraft-voxel-blender-models) og [Pixel Perfection af XSSheep](https://www.planetminecraft.com/texture_pack/131pixel-perfection/).

## Øvrige filer og afhængigheder

De øvrige egne model- og teksturfiler, herunder halsbånd, sadelmarkering og usynlige hjælpefiler, udgives under projektets GPLv3-eller-sener licens.

`mcl_mobs` er en ekstern VoxeLibre-afhængighed og medfølger ikke i dette arkiv. Dets API er krediteret TenPlus1 under MIT; licensteksten er bevaret i `licenses/mcl_mobs-MIT.txt`.

## ContentDB-skærmbillede

`screenshot.png` kommer fra Session21s validerede visuelle gangserie i fase 32 og viser den faktiske drage i Luanti. Billedet er 960×720 pixels og har SHA-256 `6fa9c1d598a7846f94739ab0dd64efcf10bca171266da78d5687ceb8643b1f4f`. Det bruges som publiceringskandidat og erstatter ikke den fornyede visuelle godkendelse af de ændrede kildestreng.

## AI-bidrag

Vibe Code by Mistral AI, herunder modellen `mistral-5-0-flash`, har bidraget til væsentlige dele af kode og dokumentation. Den nonstokastiske instans har styret arbejdet og foretaget de registrerede visuelle godkendelser. ContentDB-metadata angiver derfor `ai_disclosure = GENERATED`.
