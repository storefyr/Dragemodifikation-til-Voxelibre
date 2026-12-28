# Dragemodifikation til VoxeLibre

Modifikationen tilføjer tæmbare drager, som kan gå, flyve og bære en spiller. Dragen bruger VoxeLibres egen animerede dragemodel, væsenmotor og ridnings-API.

## Funktioner

- Naturlig, sjælden fremkomst i bjergbiomer.
- Vilde drager skifter selv mellem gang og flyvning.
- Tæmning med fire stykker råt oksekød.
- Personligt ejerskab efter tæmning.
- Sadel fra VoxeLibres almindelige genstand `mcl_mobitems:saddle`.
- Ridning med spillerens bevægelsestaster og mus.
- Flyvning med kontrolleret opstigning, nedstigning og landing.
- Danske tekster og gydeæg i kreativbeholdningen.
- Bytte i form af oksekød, læder, ben og eventuelt sadlen.

## Installation

1. Kopiér depotets indhold til en mappe ved navn `dragemod` i VoxeLibres `mods`-mappe.
2. Aktivér `dragemod` for verdenen.
3. Genstart verdenen.

Alle øvrige afhængigheder og grafikfiler følger med VoxeLibre. Modifikationen er kontrolleret mod VoxeLibre-commit `4492ce6ff8d856daa4567abe2ea689f4e7a39842`.

## Brug

| Handling | Resultat |
| --- | --- |
| Højreklik med råt oksekød | Fodrer og tæmmer en vild drage efter fire fodringer |
| Højreklik som ejer med en sadel | Lægger sadlen på dragen |
| Højreklik som ejer med tom hånd | Stiger op eller ned, når sadlen er monteret |
| Bevæg fremad/tilbage | Går eller flyver fremad/tilbage |
| Mus | Styrer dragen |
| Hop | Hopper under gang og stiger under flyvning |
| Snig | Synker under flyvning |
| Specialtast (`aux1`, normalt E) | Skifter mellem flyvning og landing; tryk igen for at afbryde landing |

Et gydeæg placerer normalt en tæmmet drage med placereren som ejer. VoxeLibres standardregel med at holde snig nede under placering fremkalder i stedet en vild drage. Naturligt fremkomne drager skal tæmmes.

Den naturlige fremkomsthyppighed kan justeres med VoxeLibres almindelige væsenindstilling i `minetest.conf`:

```ini
dragemod:drage = 1800,1
```

Første værdi er chancen, hvor en højere værdi giver sjældnere fremkomst. Anden værdi er det maksimale antal drager i det aktive fremkomstområde. Værdien `0` som chance deaktiverer naturlig fremkomst ifølge VoxeLibres væsenmotor.

## Kontroller

Med Lua 5.1 eller en kompatibel Luanti-Lua-kørsel:

```sh
luac -p init.lua movement.lua tests/run.lua
lua tests/run.lua
```

Afprøvningerne bruger efterlignede VoxeLibre-funktioner og kræver ikke en kørende spilserver.

## Grafik og licens

Dragemodellen, teksturen og lydene belastes direkte fra VoxeLibres `mobs_mc`-mod og kopieres ikke til dette depot. Den eneste medfølgende grafikfil er en gennemsigtig 1×1 PNG, som skjuler væsenmotorens styreentitet, mens den synlige model følger som en vedhæftet entitetsmodel.

Koden udgives under GPLv3 som angivet i `LICENSE`.
