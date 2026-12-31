# Session15: Checkpoint for vingekandidat C/D

> **Genrejsning i Session16:** Den rapporterede kildecommit `918c004944555f79c9dc1eb3eb6e40b2541d5ad2`, de afledte PNG-filer, manifesterne og originalbeviset under `dragemod-cd-visual-Y7JkOm` var ikke tilgængelige i Session16s sandkasse. Teksten og kontrolsummerne nedenfor er overført fra Session15s afsluttende checkpoint. Visuelle observationer er derfor rapporterede og ikke genverificerede. C/D-konfigurationen er genskabt fra den bevarede B/D-gren og de dokumenterede rotationer samt valideret numerisk på ny. Der er ikke optaget nye billeder eller lavet nye udsnit.

## Proveniens og status

- Oprindelig kildecommit for programmel og målinger: `918c004944555f79c9dc1eb3eb6e40b2541d5ad2` (rapporteret, ikke tilgængelig for genrejsningen).
- Genrejsningens base: `662b5f6ab41a879d0082685c66398efd9271854f`.
- Produktionsmodel: `models/dragemod_drage.b3d`, SHA-256 `23b50e5da87f87c4e5e7c921c784b6f344709c592107ee1c1b12e27debf8c6a6` (genverificeret).
- Gren: `vibe/billedanalysemetodik-79dcfb`; PR16.
- Status: **Jorddelen var visuelt accepteret inden for det afsluttede Session15-budget ifølge den overførte tekst. C/D er ikke udgivelsesaccepteret, fordi rytter-frame 15, destinationsbekræftelsen og genrejsningen af billedebeviset stadig er åbne.**
- `session15-rytter-v2` på `d8fb226457c4bb7d6792dda4ec7a3b37799058ee` er uændret. Der er ikke oprettet et nyt versionsmærke.

## Numerisk grundlag

C bruger første vingleds rotation `(-59,650560, 29,283980, -76,720620)`, og D bruger andet vingleds rotation `(-174,635690, -159,760280, -4,237060)`, spejlet på højre side. Krop, bengangnøgler, `ground_offset = -7.931878`, controller og `rider_offset = 2.800000` er uændrede.

Den permanente kontrol i `tests/model/wing_geometry.py` måler i neutral stilling nul vinge–vinge-treff, nul bagtreff, 38 kropkontaktpar, 144 benkontaktpar og nul hale- eller hals/hovedkontaktpar. E/E gengives samtidig som negativ kontrol med 72 vinge–vinge-treff og to bagtreff. C/D’s synlighedsestimat er 1.888 vingepixler bagfra og 2.170 fra siden i den faste 128×128 z-buffer.

Cyklusmålingen bruger samme 128 gangnøgler i 257 stillinger:

| Kandidat | Vinge–vinge | Bag | Krop | Ben min–max | Ben middel | Hale | Hals/hoved |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| C/D | 0 | 0 | 38 | 124–164 | 139,502 | 0 | 0 |
| E/E | 72 | 2 | 186 | 176–202 | 191,035 | 0 | 0 |

C/D har færre krop- og benkontakter i hver målt stilling. Værdierne findes i [B/D-checkpointets maskinlesbare sammenligning](session15-BD-gangkontakter.json), SHA-256 `89b00d8c66fcae1c793baac5d5f87527498decd26878e0e53fbf105566477f29` (genverificeret).

Formændringen er den største af de målte kandidater: statisk Y er 5,130452–20,478746 mod E/E’s 10,076016–17,041148, og maksimal abs X er 10,322760 mod 7,420529. Den ændrede silhuet er derfor ikke i sig selv en fejl; det observerede fænomen og fraværet af grov gennemtrængning er afgørende.

## Rapporterede visuelle observationer

### Jord: bag, side og gang

- `session15-CD-ground-kontaktark.png` og `session15-CD-ground-rear.png` blev rapporteret uden det tidligere X-formede kryds. Det hvide hårkors er sigtekornet. Vingerne står mere udad end ved B/D og har synlig kontakt med kroppens skulderområde uden løsrevne centrale spidser i det valgte udsnit.
- `session15-CD-ground-side-32.png` og kontaktarkets fase 96 blev rapporteret med synlige benkæder uden ny grov forvredning. Der var ikke tydelig grov vinge–ben-gennemtrængning i de valgte visninger. Numeriske kontaktpar er ikke i sig selv bevis for synlig gennemtrængning.
- Jorddelen blev kun accepteret for neutral stilling og de dokumenterede faser samt den numeriske cykluskontrol. Destinationens produktionsbelysning og bevægelse kræver separat bekræftelse.

### Monteret flyvning og rytter

- `session15-CD-ride-kontaktark.png` dækkede frame 00, 05, 10 og 15.
- `session15-CD-ride-05.png` blev rapporteret med rytteren mod ryggen uden tydeligt svæv eller grov gennemtrængning i det valgte udsnit.
- `session15-CD-ride-15.png` var stadig næsten helt dækket af en vinge. Rytterkontakt kunne ikke afgøres og forbliver uafklaret. C/D ændrer ikke flyveanimationen eller rytterankeret.

## Billedbudget og bevisopbevaring

Session15 rapporterede **to opsætninger og 15 original-PNG-filer**:

1. Jord: bag og side i neutral stilling samt fase 32 og 96, seks PNG-filer. Ét kontaktark på fire kilder og to originalopløste detaljer.
2. Monteret flyvning: ni frosne frames. Ét kontaktark på fire kilder og to originalopløste detaljer.

Originaler og logge skulle ligge uden for depotet under bevis-ID `dragemod-cd-visual-Y7JkOm` med mappeadgang 700 og filadgang 600. Hverken bevismappen eller de afledte filer var tilgængelige i Session16, så adgangskontrol og kontrolsummer kunne ikke genkontrolleres. Session16 har brugt nul nye originalbilleder og nul nye udsnit.

Følgende kontrolsummer er overført fra Session15 og **ikke verificeret mod filer**:

| Afledt billede | Rapporteret SHA-256 | Rapporteret manifest SHA-256 |
| --- | --- | --- |
| `session15-CD-ground-kontaktark.png` | `5264ccd938bb6dbdf47ac600633c90d245f4b4007756914996789a4818157854` | `e6880819d85763e0e334cfb15d65a1d8bae81f1c306898fe88e6f172a7526aa9` |
| `session15-CD-ground-rear.png` | `1638b4e5a5a3071d141b5b322f1dc8a4cceaaa52c92d564c969e381f9264ba84` | `a5fbd72dd85190c542233d426c5bf15f4be7ee667d48e0eb45f8f3ebdc4c4fe9` |
| `session15-CD-ground-side-32.png` | `b197718ab6fcddfb92edcb2d9b1ff0b9af4fafec1e2843e097a46a41546fb999` | `db952b33e1b3917e0548e7524341c02553c0cb89fe0eed988acc1e12b11fa5bd` |
| `session15-CD-ride-kontaktark.png` | `4e38c0c30cba6010ef0e4daf1f6aff3811e85ce93b0c667ef5a6c7dbf05b70f6` | `60e79bc3e130af7b64821402698bc9c2e2de745d8bca4b6142a7fd88ec2734d2` |
| `session15-CD-ride-05.png` | `e49e24aa638329385280e1f4796c755525e4fd7633c3664d88f13a58dfdea702` | `9fa44716483d0241ee502257ed30ab2e7204ef974233af6a7fcf72e6a9acf9ce` |
| `session15-CD-ride-15.png` | `5822d2748cbef7cdb03b5cf42295d5f377ed7ecf98ee2542572714e6b5788394` | `66ae3dd3eec6b9a3bbdc5475fe1e952021e0004be12b827666c63e72ccab351f` |

## Verifikation og næste trin

Session15 rapporterede bestået 48 Lua-afprøvninger, numerisk B3D- og vingegeometrivalidering, deterministisk ganggenerering, ni billedanalyseafprøvninger, installation, begge scriptattrapper samt almindelig integration, fjern genindlogging med afstand 200 og opgradering med afstand 200. Disse historiske resultater er ikke genkørt i Session16.

Genrejsningen i Session16 har bestået numerisk B3D- og vingegeometrivalidering, deterministisk gengivelse af `gait.lua`, skalsyntaks, Pythonsyntaks, installation, begge scriptattrapper, ni billedanalyseafprøvninger og `git diff --check`. Lua og VoxeLibre-integration kunne ikke køres lokalt, da Lua, Podman og de visuelle værktøjer mangler i sandkassen; CI skal dække dem.

Næste trin er push og CI for genrejsningen samt en destinationskørsel med nye sporbare afledte billeder og genmåling af de gamle haleobservationer. Ingen destinationslukning eller nyt versionsmærke må registreres før disse krav er vurderet.
