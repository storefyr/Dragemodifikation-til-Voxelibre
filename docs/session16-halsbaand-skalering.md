# Session16: Halsbåndets skalering

> **Tilbagetrukket visuel konklusion:** Session18 har forkastet accepten af egen skala 3 efter nye destinationsobservationer og direkte kandidatmålinger. De historiske målinger bevares uændret nedenfor, men beskrivelsen af den daværende `init.lua` er ikke længere aktuel. Brug [Session18s checkpoint](session18-halsbaand-skalering.md) for den nuværende kandidat.

## Observation og afgrænsning

Den nonstokastiske instans rapporterer en smal stribe af halsringen, som stikker synligt op gennem dragens ryg. Det uploadede billede `Halsbånd gennem drageryg.jpg` er på 27.036 bytes med SHA-256 `4114fdf473499d6a007dd230410109f743abd7fc1394269755fabf67666941f0`. Billedet viser en guld stribe ved overgangen mellem hals og ryg.

Observationen vedrører halsbåndet. Dragemodellens C/D-vinger, rytteranker og monteringskæde er ikke ændret.

## Målt årsag

Luantis model- og vedhæftningskoordinater er 10 gange verdenskoordinaterne. Dragemodellen bruger `visual_size = 3`, mens halsbåndet tidligere brugte `visual_size = 1` på alle akser. Ringen var derfor for lille til at omslutte halsen og kunne ligge indlejret, så kun en kant var synlig.

En måling i `neck1`s lokale koordinatsystem giver følgende grænser i modellens rå enheder:

| Geometri | X | Y | Z |
| --- | --- | --- | --- |
| Halsens dominerende hjørner | −1,014…0,986 | 0,125…2,125 | −1,704…1,095 |
| Ring med skala 1 omregnet til dragens skala | −0,433…0,433 | 0,217…0,383 | −0,650…0,450 |
| Ring med skala 3 | −1,300…1,300 | 0,650…1,150 | −1,950…1,350 |

Med skala 1 ligger ringens ydre grænser inden i halsens tværsnit. Med skala 3 omslutter de ydre grænser halsens X- og Z-udstrækning, mens ringens Y-interval ligger inden i halsens længdeinterval. Dette er den direkte geometriske forskel mellem den indlejrede ring og en omsluttende krave.

## Rettelse

`init.lua` bruger nu `visual_size = {x = 3, y = 3, z = 3}` for `dragemod:drage_halsbaand`. OBJ-geometrien, vedhæftningens offset og rotation, teksturerne og farveskiftet mellem rød og guld er uændrede. Regressionstesten i `tests/run.lua` kontrollerer alle tre skalakser.

## Automatiseret visuel kontrol

Bevis-ID `dragemod-collar-scale3-mNbewm` omfatter fire originaler på 960×720: bagvisning og trekvartvisning i neutral stilling og fase 00. Der er oprettet ét kontaktark med fire kilder og præcis to originalopløste detaljeudsnit. Der er ikke optaget yderligere billeder efter de to detaljeudsnit.

| Afledt fil | SHA-256 |
| --- | --- |
| [Kontaktark](session16-halsbaand-skala3-kontaktark.png) | `d0b2eaeea468def5464828dcb638a6faea4186a80ba66f3745faba9db4aabf76` |
| [Trekvartdetalje](session16-halsbaand-skala3-trekvart.png) | `3ec96c84a95b9bbe5b5effbfb92b67495078f35c3a58a4a25a2d1ffc99e0c3b8` |
| [Bagdetalje](session16-halsbaand-skala3-bag.png) | `8eb039e799f77358a72baaded182f1143e242680240ac14e330116e8b9ef732a` |

Kontaktarkets manifest har SHA-256 `f2f6e65ab17b3b7ec3d704c9672963e1d87869a9df9ce4249158bc885769ea31`. Trekvartmanifestet har SHA-256 `ce48f2eeb9e63f1d604e5c63054b73db2507ecfb0a259abb441289ed077eb294`, og bagmanifestet har SHA-256 `2868623ce0209ae92c980cf55580d36066d05df7f08b18297537fb0679e466a3`.

Det nedskalerede kontaktark og begge originalopløste udsnit blev inspiceret. Trekvartudsnittet viser en krave omkring halsen uden synlig gulddel gennem kroppen eller ryggen. Bagudsnittet viser ikke den rapporterede stribe; det synlige guld ligger ved siderne af hovedet og hals- og skulderområdet.Meget fine detaljer uden for de valgte udsnit er ikke bedømt.

Originalerne og loggen ligger uden for depotet med mappeadgang 700 og filadgang 600. Kun afledte billeder og manifester er kopieret til depotet.

## Verifikation og åben status

- 50 Lua-afprøvninger er bestået med de nye skalakontroller.
- Almindelig VoxeLibre-integration med automatisk klient er bestået.
- Numerisk modelvalidering, billedanalyseafprøvninger, installation, destinationsattrap, automatisk attrap, skalsyntaks og `git diff --check` er bestået.
- Den visuelle test bestod PNG-, markør- og positionsvalidering for begge kameraer og begge faser.
- Destinationsbekræftelse af den rettede ring er stadig åben. Der er ikke udstedt nye manuelle destinationstrin, og der er ikke oprettet et versionsmærke.
