# Session15: Checkpoint for vingekandidat B/D

## Proveniens og status

- Kildecommit for programmel og numeriske målinger: `bacbe0a60f139f1251ab59d48b3887e0ce151a26`.
- Produktionsmodel: `models/dragemod_drage.b3d`, SHA-256 `23b50e5da87f87c4e5e7c921c784b6f344709c592107ee1c1b12e27debf8c6a6`.
- Gren: `vibe/billedanalysemetodik-79dcfb`; PR16.
- Status: **B/D er delvist visuelt forbedret, men opfylder ikke kravet om ikke at flytte problemet til benene. Ingen kandidat er udgivelsesaccepteret i dette checkpoint.**
- `session15-rytter-v2` på `d8fb226457c4bb7d6792dda4ec7a3b37799058ee` og begge scriptpins er uændrede. Der er ikke oprettet et nyt versionsmærke.

## Numerisk resultat over hele gangcyklussen

Målingen bruger samme 128 deterministiske gangnøgler i 257 stillinger for alle kandidater. Kontaktpar tælles med trekanttolerance `1e-7`; bagregionen er `abs(x) < 0.25` og `z < -6.0`. Alle kandidater har nul hale- og hals/hovedkontaktpar. Kontaktpar er geometriske målinger og ikke i sig selv bevis for synlig gennemtrængning.

| Kandidat | Vinge–vinge | Bag | Krop | Ben min–max | Ben middel | Sammenligning med E/E |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| E/E | 72 | 2 | 186 | 176–202 | 191,035 | Udgangspunkt |
| B/D | 0 | 0 | 78 | 208–284 | 261,759 | Flere benkontakter i alle 257 stillinger |
| C/A | 0 | 0 | 38 | 208–268 | 226,833 | Flere benkontakter i alle 257 stillinger |
| C/D | 0 | 0 | 38 | 124–164 | 139,502 | Færre krop- og benkontakter i alle 257 stillinger |

B/D og C/A opfylder derfor ikke den numeriske afgrænsning. C/D er det eneste dokumenterede alternativ, som både fjerner bagkrydset og reducerer krop- og benkontakter gennem hele cyklussen. C/D har samtidig den største ændring i vingehøjde og -bredde og er ikke visuelt accepteret. De fulde summerede værdier findes i [gangkontaktmanifestet](session15-BD-gangkontakter.json), SHA-256 `89b00d8c66fcae1c793baac5d5f87527498decd26878e0e53fbf105566477f29`.

Den permanente kontrol i `tests/model/wing_geometry.py` gengiver E/E’s 72 vinge–vinge-treff og to bagtreff som negativ kontrol. B/D har nul af begge i neutral stilling. `gait.lua` ændrer kun kandidatnavnet og fire vingrotationer; krop, bengangnøgler, `ground_offset = -7.931878` og `rider_offset = 2.800000` er uændrede.

## Visuelle observationer

### Jord: bag, side og gang

- [Kontaktark med fire kilder](session15-BD-ground-kontaktark.png): native bagudsnit viser ikke det tidligere X-formede vingekryds. Det hvide hårkors er spillets sigtekorn, ikke modelgeometri.
- [Native bagdetalje](session15-BD-ground-rear.png): to adskilte vingekonturer uden det dokumenterede centrale X.
- [Native sidedetalje i fase 32](session15-BD-ground-side-32.png) og kontaktarkets fase 96 viser ingen ny grov benforvredning. Vingen dækker imidlertid bagbenets kontaktområde, så præcis vinge–ben-gennemtrængning kan ikke afgøres visuelt. Det stemmer overens med den numeriske forværring og må ikke rapporteres som accepteret.

### Monteret flyvning og rytter

- [Kontaktark med frame 00, 05, 10 og 15](session15-BD-ride-kontaktark.png).
- [Native frame 05](session15-BD-ride-05.png): rytteren sidder mod ryggen uden tydeligt svæv eller grov gennemtrængning i det valgte udsnit.
- [Native frame 15](session15-BD-ride-15.png): en vinge dækker næsten hele udsnittet. Rytterkontakt kan stadig ikke skilles fra okklusion og forbliver uafklaret. Flyveanimationen og rytterankeret er ikke ændret af B/D.

## Billedbudget og bevisopbevaring

Checkpointet har brugt **to opsætninger og 15 original-PNG-filer**:

1. Jord: bag og side i neutral stilling samt fase 32 og 96, seks PNG-filer. Én observationsramme med ét kontaktark på fire kilder og to native detaljer.
2. Monteret flyvning: ni frosne frames. Én observationsramme med ét kontaktark på fire kilder og to native detaljer.

Der må ikke optages flere billeder eller laves flere udsnit i dette checkpoint. Originaler og logge ligger uden for depotet under bevis-ID `dragemod-bd-visual-Ah549G`; kontrol viste mappeadgang 700 og filadgang 600 uden afvigelser. Kun afledte billeder og manifester er kopieret til depotet.

| Afledt billede | SHA-256 | Manifest SHA-256 |
| --- | --- | --- |
| [Jord-kontaktark](session15-BD-ground-kontaktark.png) | `43724b71ad3e192cfdd13a3fef13180b5cf5f96cba59d1f1ab57599bc53f1e7f` | `5e3d93b82bd205c26dde687f312440a397c7436446b704c6d0e1e46a40933b42` |
| [Jord bag](session15-BD-ground-rear.png) | `862665dfbe607406670a0e98c974ec1cc10b06bb45e937042ebf2b926c7744fe` | `d6971916336ff5582b2daa88eeaf5e0f72f5318e7e91d1306d16c1461ffc616c` |
| [Jord side fase 32](session15-BD-ground-side-32.png) | `7498c5b42f8c2076f6dc311e73886f747c366130260950f6dfb874addd339ce2` | `893db717314548744d518d7c95c9a18e90f014a98c69e1d1c0c571815f451a0f` |
| [Rytterkontaktark](session15-BD-ride-kontaktark.png) | `776d59d5b59ada86a57e31e2afc5d426ea4ce7aa0db5bf476b5ae58293c402f1` | `0335f3f0cc3998e7dc9fa27c2b3549a7a8bdc77a8653add99b6a68549c836593` |
| [Rytter frame 05](session15-BD-ride-05.png) | `c806a9f83e37faf21c8e1ae9a31711555bfd55f5548284dd7947db6d4fecaa9d` | `dd7bf38d6aa18e7e914cb7f11afca153e7e5cd807994636deb99dd8ca173b2cf` |
| [Rytter frame 15](session15-BD-ride-15.png) | `9f1ed545175edb54c017d06fda0c87a1298ef8a039033c1ca7122bbb00dc3862` | `134de140417ff35936e06f416b58a908063c5af04c51e7791882192062a5f240` |

## Verifikation og næste beslutning

Bestået på kildecommit: 48 Lua-afprøvninger, numerisk B3D- og vingegeometrivalidering, deterministisk ganggenerering, ni billedanalyseafprøvninger, installation, begge scriptattrapper samt almindelig integration, fjern genindlogging med afstand 200 og opgradering med afstand 200. Begge visuelle serier bestod PNG- og markørvalidering.

Næste beslutning tilhører orkestratoren: afprøv C/D i et nyt visuelt checkpoint, tilbagefør produktionen til E/E, eller bevar B/D som uaccepteret kladde med den dokumenterede benforværring. C/A er numerisk forkastet. Destinationbekræftelse og genmåling af de gamle haleobservationer forbliver åbne uanset valget.
