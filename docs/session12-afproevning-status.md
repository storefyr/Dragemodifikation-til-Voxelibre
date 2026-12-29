# Session12 afprøvningsstatus

> Historisk status for spillogik `8a2a432083a6b3a5b288239683eb8fd3c75ccfa4`. FOV ændringen er efterfølgende forkastet og tilbagerullet. [Destinationsresultatet](session12-destinationsresultat.md) og [kamera-status](session12-kamera-status.md) er gældende for den aktuelle vurdering.

## Fastlåst udlevering

- Spillogik: `8a2a432083a6b3a5b288239683eb8fd3c75ccfa4`
- [Spillogikarkiv med commit-SHA](https://codeload.github.com/storefyr/Dragemodifikation-til-Voxelibre/tar.gz/8a2a432083a6b3a5b288239683eb8fd3c75ccfa4)
- Arkiv-SHA-256: `72a2f4501e3b7fa586a43fe6a43bbb8821a02141ccac03db86f57cef22e8ef24`
- Scriptcommit: `723f782a1e980d3f2586a090a4c6d94e9c04d016`
- [Manuelt afprøvningsscript med commit-SHA](https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/723f782a1e980d3f2586a090a4c6d94e9c04d016/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh)
- Script-SHA-256: `cfccf820abbdc2c07e6b78a42ec0fcbd257e6675de349b12373f5dd4d9cf467d`
- [Komplet manuel vejledning](session12-fokuseret-afproevning.md)

Codeload-arkivet er hentet med commit-SHA og SHA-256-verificeret. `init.lua`, `movement.lua`, `gait.lua`, `mod.conf`, `README.md`, `LICENSE`, `locale/`, `models/`, `textures/` og det kreative testmod er byte-identiske med commit. Det rå script er hentet med commit-SHA, sammenlignet byte for byte med scriptet i commit og SHA-256-verificeret.

## Udførte kontroller

- 44 enhedstests bestået, inklusive rotationsmesh, animationsstyring, montering, genmontering, FOV-aktivering og genoprettelse af brugerdefineret og standard-FOV.
- Numerisk B3D- og gangvalidering bestået. Største sålcenterfejl er 0,011429, sålspredning 0,005949, vinkelspring 7,354° og sålafstand 0,073506 blokke. `gait.lua` er deterministisk genskabt.
- Installation, Fedora-scriptmock og automationsscriptmock bestået med spillogik `8a2a432083a6b3a5b288239683eb8fd3c75ccfa4` og den tilhørende arkivnøgle.
- To faktiske Luanti 5.18.1- og VoxeLibre-integrationssessioner bestået. Klientloggen er kontrolleret for meshindlæsningsfejl og animationsadvarsler. FOV 1,50 og genoprettelse af den tidligere værdi 1,20 er kontrolleret med reelle API-kald.
- Sprite-yaw afviste 90° med 1,220 % RMSE. Produktionsmesh bestod 90°, 180° og 270° med 7,868 %, 8,963 % og 9,046 % RMSE fra 0°.
- Produktion bestod 27 flyveframes og visuelle kontroller bagfra, front og i førsteperson med faktisk FOV 1,50. Sprite og produktionsmesh viste ingen tydelige aerialartefakter i den lokale flyveserie.
- Lua- og skalsyntaks, Python-kompilering og `git diff --check` bestået.

## Bevisgrænser

- De visuelle serier er kørt direkte i syntetisatorens sandkasse. Den samlede Podman-omslutning er kontrolleret med mocks, men ikke eksekveret som ét samlet forløb.
- Den faktiske Flatpak-start og destinationsmaskinellets grafiske resultat er ikke eksekveret i sandkassen.
- FOV ændrer det observerede overblik, ikke den fysiske kameraposition. Komfort i førsteperson og under bevægelse kræver destinationskontrol.
- Trippende gang, løsrevet vingepixel, vingennemtrængning og topfartsflimmer er ikke dokumenteret løst. De skal måles og observeres efter den manuelle vejledning uden ændring af gangdata, vingegeometri eller flyvehastighed på formodning.
