# Session15: Halekollisioner og ankerafvejning

## Status

De resterende kollisioner mellem spillerens `Elyra_Left`/`Elyra_Right` og dragens `tail1` er åbne. Produktionskandidaten `(−0,5, −1,25, −3,6)` er ikke ændret under denne numeriske afgrænsning. Den har fortsat den accepterede afgrænsede visuelle kontakt, men er ikke kollisionsfri.

## Fuldstændige geometriske resultater

De bevarede råresultater indeholder 53 entydige XYZ-kandidater uden modstridende gentagne målinger. Syv kandidater har ingen `Elyra`/`tail1`-knoglepar, men alle syv har nye knoglepar og kollision under gang.

| Måling | Aktuel produktion | Bedste sædeafstand uden halepar |
| --- | ---: | ---: |
| XYZ | `(−0,5, −1,25, −3,6)` | `(0, 1, −3,45)` |
| Sædeafstand | 0,011153858 blokke | 0,011063187 blokke |
| Stillinger med halepar | 21 | 0 |
| Kolliderede fladepar samlet | 766 | 1.406 |
| Nye knoglepar | 0 | 56 |
| Kollision under gang | 0 | 32 fladepar |

Nulhalekandidaten flytter hovedkollisionen fra halen til `Elyra_Left`/`Elyra_Right` mod `body`. Den opfylder derfor ikke de strenge kriterier. De øvrige seks nulhalekandidater har 44–56 nye knoglepar og 18–64 kolliderede fladepar under gang.

Dette er ikke bevis for, at ingen ankerforskydning kan fjerne halekollisionen. Det dokumenterer, at ingen af de 53 fuldstændigt evaluerede kandidater opfylder alle strenge kriterier og samtidig fjerner haleparret.

## Afbrudt gittersøgning

Et nyt gitter planlagde 108 kandidater med X = −1,0…1,0, Y = 0,25…1,0 og Z = −3,8…−3,45. Kørslen stoppede ved kommandoens 240 sekunds tidsgrænse efter 36 fuldstændige kandidatlinjer. Der blev ikke oprettet en samlet resultatfil, og de oprindelige råresultater blev ikke overskrevet.

- Seks delvise kandidater havde 21 kollisionsstillinger.
- To af disse havde nul nye par, men sædeafstande på 0,071872174 og 0,071153858 blokke.
- Loglinjerne indeholder ikke knoglepar pr. kandidat og kan derfor ikke bruges til at klassificere halekollisionerne.
- De 72 ikke-evaluerede kandidater er uafklarede. Kørslen må ikke gengives som et negativt bevis eller genstartes uændret uden en genoptagelig og billigere metode.

Loggens SHA-256 er `91392be256c1979a9c7ab4181655d25a3134ca61f5458201895ef4cf5ae37433`, og gitterets SHA-256 er `9a5ad5a186833582cd4755540ae9ac002e899c44efb23a81a9fb8c68f8fb8110`. Bevis-ID er `dragemod-hale-grid-OCGcsC` med mappeadgang 700 og filadgang 600.

## Beslutning og næste handling

1. **Anbefalet og valgt:** Behold den nuværende strenge forbedring og brug det samlede [destinationsvalideringsforløb](session15-destination-validering.md). Halekollisionen forbliver registreret som åben.
2. **Nyt arbejdsspor:** Undersøg `Elyra`-knoglernes stilling eller om kappen skal skjules under ridning. Dette ændrer spillerens visuelle udtryk og kræver separate numeriske og visuelle valideringer.
3. **Fortsat ankersøgning:** Kræver først en genoptagelig målemetode med tidlig frasortering. Den afbrudte fuldgeometri-søgning skal ikke gentages uændret.

Maskinelle detaljer og kildens kontrollsummer findes i [halemanifestet](session15-halekollision.json). Den visuelle accept og produktionspinden findes i [det andet ryttercheckpoint](session15-rytter-kandidat2-status.md).
