# Session11 afprøvningsstatus

## Fastlåst afprøvningsversion

- `scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh` er opdateret til `MOD_SHA=d9692a4c5457dd7e232851e7d64a4922e95cd1bf`.
- `MOD_ARCHIVE_SHA256` er `0aa25a3a6edc1a5da17943dea6290cc39e7417b0994d5338a98989cd78c121ee`.
- Codeload-arkivet er hentet med commit-SHA og SHA-256-verificeret. Rodmappen svarer til den fulde commitidentifikator.
- Arkivet indeholder `rider_offset = 2.800000`, vingekandidat D og rytterankerets vedhæftning til `body` med −90° modrotation.
- Scriptets formål nævner nu udtrykkeligt rytterkontakt som en del af den manuelle visuelle vurdering.
- Den efterfølgende commit opdaterer kun scriptet, mock-testen og statussen. Spillogikken er uændret fra `d9692a4`.

## Verificerede kontroller

- `sh tests/install_test.sh`: idempotent installation og automatisk start bestået.
- `sh tests/test_af_dragemodifikation_til_voxelibre_paa_fedora_silverblue.sh`: alle mock-afprøvninger bestået med den nye commitidentifikator.
- `timeout 60 sh tests/test_af_dragemod_automatisk.sh`: hjælp, levende output, succes og fejlforløb bestået.
- `lua5.1 tests/run.lua`: 43 afprøvninger bestået.
- `sh tests/model/run.sh`: numerisk modelvalidering og deterministisk `gait.lua` bestået.
- `sh -n` bestod for installations-, afprøvnings- og testscripts. `git diff --check` bestod.
- Push- og pull request-CI for produktionscheckpoint `e2b8c33c18e48164f69d12249b11fd424aefd0ca` er begge grønne.

## Resterende manuel afprøvning

Den faktiske Flatpak-start er ikke kørt i sandkassen. På Fedora Silverblue køres:

```sh
sh scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh
```

Scriptet lukker en kørende Luanti, henter den fastlåste version, ændrer den valgte verden og starter derefter VoxeLibre. Den nonstokastiske instans skal vurdere foldede vinger, rytterens sålkontakt under gang og flyvning, animationsfølge, maksimal opstigning, overgange og genindlogging. De detaljerede bevisgrænser står i `docs/session11-status.md`. Resultatet skal arkiveres som et nyt checkpoint.
