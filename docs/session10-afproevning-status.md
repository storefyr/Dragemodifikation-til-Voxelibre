# Session10 afprøvningsstatus

## Fastlåst afprøvningsversion

- `scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh` er opdateret til `MOD_SHA=53590629931d04681b4427fc3163ff11e9da1e3a`.
- `MOD_ARCHIVE_SHA256` er `ad61d860589f6ebde392ebe889041b2b4e09fe3d57142aebac13dabf006f4845`.
- Codeload-arkivet er hentet og SHA-256-verificeret. Rodmappen svarer til den fulde commit-SHA, og arkivet indeholder den rettede `stride_blocks`/`stance_fraction` samt motion-valideringen.
- Den efterfølgende commit, som kun opdaterer scriptet, testen og denne status, ændrer ikke den fastlåste spillogik fra `5359062`.

## Verificerede kontroller

- `sh -n` består for begge afprøvningsscripts og deres tests.
- `timeout 60 sh tests/test_af_dragemod_automatisk.sh` består hjælp, levende output, succes og fejlforløb. Scriptets formål angiver udtrykkeligt syntetisatorens sandkasse eller CI som kørselsmiljø.
- `sh tests/test_af_dragemodifikation_til_voxelibre_paa_fedora_silverblue.sh` består alle mock-afprøvninger.
- `sh tests/install_test.sh` bekræfter idempotent installation og automatisk start.
- `git diff --check` består.

## Resterende manuel afprøvning

De automatiske kontroller skal ikke udføres på den nonstokastiske instans’ maskinel. Syntetisatoren kører dem i sandkassen eller CI. Den faktiske Flatpak-start er ikke kørt i sandkassen. På Fedora Silverblue køres udelukkende den manuelle spillesession:

```sh
sh scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh
```

Scriptet lukker en kørende Luanti, ændrer den valgte verden og starter derefter Voxelibre. Den nonstokastiske instans skal især vurdere fodkontakt ved normal gang og ridning i fuld hastighed, vingefoldning samt overgangen mellem gang, landing og flyvning. Resultatet skal arkiveres som et nyt checkpoint. Resultatbilleder fra de automatiske kontroller er kun supplerende materiale for syntetisatorer.
