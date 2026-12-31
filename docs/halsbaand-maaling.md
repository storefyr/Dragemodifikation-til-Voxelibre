# Halsbåndets måling og visuelle validering

## Proveniens

Målingen af `neck1` bruger VoxeLibre-commit `4492ce6ff8d856daa4567abe2ea689f4e7a39842` og filen [mobs_mc_dragon.b3d](https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/4492ce6ff8d856daa4567abe2ea689f4e7a39842/mods/ENTITIES/mobs_mc/models/mobs_mc_dragon.b3d) med SHA-256 `5bbe6097d1e825bb9b37af3d3703a048540254ea52bf14c7af46fd91316b3a51`.

Skaleringsreglen er kontrolleret mod Luanti-commit `d4692a50d06084b2ad422a8c6b050693563225af` i [API-dokumentationen](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/doc/lua_api.md), [GenericCAO::updateAttachments](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/src/client/content_cao.cpp) og [AnimatedMeshSceneNode::addJoints](https://raw.githubusercontent.com/luanti-org/luanti/d4692a50d06084b2ad422a8c6b050693563225af/irr/src/AnimatedMeshSceneNode.cpp).

## Målte halsgrænser

De 48 meshhjørner med vægt 1,0 til `neck1` er transformeret til knoglens lokale koordinatsystem. Afrundede grænser i modelenheder:

| Akse | Minimum | Maximum | Bemærkning |
| --- | ---: | ---: | --- |
| X | -1,0136 | 0,9864 | Halsens hovedtværsnit |
| Y | 0,1251 | 2,1251 | `neck2` ligger omtrent ved Y = 2,0731 |
| Z | -1,7036 | 1,0951 | Minimum inkluderer rygudvæksten |

Halsens hovedtværsnit uden rygudvæksten har Z-grænserne omtrent -0,9049 og 1,0951. Den nuværende indre ring omslutter hele det målte område med en klaring på højst 0,05 modelenheder. Den ydre ringvæg er mellem 0,23 og 0,28 modelenheder. `tests/halsbaand_geometry_test.py` kontrollerer disse grænser.

## Effektiv skalering

Luanti angiver 10 modelenheder pr. blokenhed. Rodleddet i en animeret model har meshknuden som forælder, og en entitet vedhæftet til `neck1` sættes under det pågældende led. Den synlige dragemodels `visual_size` på 3 nedarves derfor.

```text
effektiv halsbåndsskalering = dragemodellens visual_size × halsbåndets visual_size
```

Dragemodellens værdi er 3. Halsbåndets egen værdi skal være 1, hvilket giver effektiv skalering 3 og samme grundskalering som halsen. Halsbåndets egen værdi 3 giver effektiv skalering 9 og er forkert. En aflæsning af halsbåndets egen værdi alene er ikke tilstrækkelig.

## Billedmetodik

Et destinationsbillede er kun bevis for den præcise testtilstand, når mindst følgende data er registreret sammen med originalbilledet:

- modifikationens fulde commit-SHA og eventuelle lokale ændringer
- SHA-256 for OBJ og tekstur
- dragemodellens og halsbåndets `visual_size` samt den beregnede effektive skalering
- kameraposition, kameraretning, animationsframe og knogleoverstyringer
- VoxeLibre- og Luanti-version

Sammenligninger skal bruge samme commit og samme kameraopstilling. Automatiske billedbeskrivelser er ikke bevis, når de modsiger det synlige billede. Store originaler opbevares adskilt fra samtalen; samtalen modtager kun en nedskaleret eller beskåret kopi og korte måleresultater.

Det ældre guldfarvede billede kan ikke knyttes til depotets aktuelle tilstand: Både `main` ved `e9a0264` og den tidligere installationspind `c77645270f359afb976056cacd4f8bf355cd2d18` bruger den røde tekstur med SHA-256 `4ff6ab670a58c14270e034e2090d9a432caa263a14e0a25785386b0c12f880b5`. Billedet bruges derfor ikke som bevis for den aktuelle meshes skalering.

Installationsscriptet er efterfølgende fastlåst til commit `bba1bc07e43e335b97172ed9ced5fe489e929a4d` med arkiv-SHA-256 `62685dbecb09a113f1f900d583bacc8e137a351d26d335038be83e6709dc9a1d`.
