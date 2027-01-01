# Resilient genoptagelse efter sessionsterminering

## Integreret grundlag uden aktiv PR

Checkpointformat 2 lader `aktuel_pr` være åben, merget eller `null`. En merget `aktuel_pr` er ikke en aktiv opgave-PR: Online kontrollen henter dens tilstand og head og kræver, at head er forfader til `HEAD`. Integreret `main` er derfor gyldig uden aktuel PR og uden post-merge SHA-redigering. Feltet `base_pr` er fjernet.

Når en ny opgave-PR registreres, flyttes den senest mergede `aktuel_pr` til `krævede_pr`, og det nye PR-nummer sættes som `aktuel_pr` før online CI. Efter merge genkender kontrollen den mergede PR direkte, så hovedgrenen ikke efterlades med en forældet aktiv base.

## Historisk fejlårsag

`main` ved `e9a0264a0283f8bf586860ba180a8734e2966e09` er kun det fælles udgangspunkt, ikke et fuldstændigt genoptagelsesgrundlag. `session15-rytter-v1` på `f5b7ab65274aa72c47f79c0b9124bd001d19905d` udelod åbne rettelser fra PR #14 og #15. Session17 gentog fejlformen med halsbåndsheads `bba1bc07e43e335b97172ed9ced5fe489e929a4d` og `56e8fed8a98f1d2ed3420be622e7a7a06ba8bd0c`, som også byggede på `main` uden det integrerede arbejde.

PR #16 integrerer PR #14 og #15 og fortsætter med C/D, montering, sadel og Session16-checkpoints. Dets registrerede genoptagelseshead er `81e6f09eb13ebb8ef004ac142be71ca97105844f`. Mergecommit `2e194c8` bevarer både Session17- og PR16-historikken, men har præcist samme resultattræ som PR16-head. De afvigende Session17-halsbåndsfiler er derfor ikke en del af det aktuelle resultat.

## Obligatorisk kontrol før nye ændringer

Kør fra depotroden:

```sh
python3 scripts/pr_grundleje_kontrol.py
```

Kontrollen henter `main` og de registrerede PR-grene, spørger GitHub om alle åbne PR'er og standser ved:

- manglende forfader fra en registreret PR
- en registreret PR, hvis head er flyttet siden checkpointet
- en åben PR, som ikke findes i checkpointet og ikke er den aktuelle PR
- en HEAD, som præcist svarer til en tilbagetrukket head

En fejl må ikke omgås ved blot at redigere SHA-værdierne. Den nye eller flyttede PR skal først vurderes og integreres udtrykkeligt. Derefter opdateres `docs/projekt-checkpoint.json`, og test samt kontrol køres igen.

Offline kontrollen bruger kun checkpointets registrerede poster og kræver hverken `gh` eller netværk:

```sh
python3 scripts/pr_grundleje_kontrol.py --offline
```

CI kører både offline og online kontrol. Offline kontrollen opdager fjernede registrerede forfædre, mens online kontrollen med `GH_TOKEN` også opdager nye og flyttede åbne PR'er. Jobbet `test` skal være påkrævet som statuscheck før integration.

## Sessionstart og orkestreringslås

Lag 1 begynder med en entydig sessionsidentifikation og en ny `vibe/`-gren:

```sh
python3 scripts/pr_grundleje_kontrol.py --start SESSION_ID --branch vibe/opgave-suffix
python3 scripts/pr_grundleje_kontrol.py --verify-start SESSION_ID
```

`--start` kræver en ren arbejdsmappe og en bestået online kontrol, før grenen oprettes. Attestationen skrives som `.git/dragemod-session-SESSION_ID.json` med filadgang 600. Den registrerer checkpoint-hash, base-HEAD, gren og øjebliksbilledet af åbne PR'er.

Orkestreringen skal holde alle skriveværktøjer låst og først åbne dem efter en bestået `--verify-start`. Verificeringen afviser snavset arbejdsmappe samt ændret HEAD, gren, checkpoint eller PR-snapshot. Depotet kan levere attestationen og verificeringen, men kan ikke selv håndhæve orkestreringens eksterne værktøjslås.

Lag 2 er den uafhængige online CI-kontrol. Den køres med `GH_TOKEN` og må ikke erstattes af sessionens lokale attestation.

## Vibe AppImage-aktivering

`scripts/vibe_app_server_preflight.sh` er den eksterne sessionstarter for Vibe AppImage. Den kræver `python3`, `git` og en godkendt `gh`. Wrapperen medtager selv `$HOME/.local/bin` og `$HOME/bin` i `PATH`.

Hvis `gh` kun findes i Toolbx, kan en værtswrapper i `$HOME/.local/bin/gh` videresende kald med absolutte stier, så der ikke opstår rekursion:

```sh
#!/bin/sh
exec /usr/bin/toolbox run --container fedora-toolbox-44 /usr/bin/gh "$@"
```

Containernavnet skal svare til den installation, hvor `gh` er godkendt. Før aktivering kontrolleres wrapperen med:

```sh
/var/home/cric/Dragemodifikation-til-Voxelibre/scripts/vibe_app_server_preflight.sh --preflight-only
```

Testtilstanden opretter en reel sessiongren og attestation, men starter ikke app-serveren. Forventet output begynder med `Preflight bestået` og viser sessions-ID, gren og logsti. Ved fejl forbliver Vibe lukket, og den viste log skal læses.

Angiv derefter dette script med absolut sti som **App-server launch command** under Debug:

```text
/var/home/cric/Dragemodifikation-til-Voxelibre/scripts/vibe_app_server_preflight.sh
```

Tilføj ikke `--multiplex`. Wrapperen finder servermappen via `VIBE_APP_SERVER_DIR`, `APPDIR` eller den nyeste `/tmp/.mount_vibe.*`-montering og kontrollerer binaryen før preflight. Den kører derefter preflight med output til `~/.local/state/vibe-preflight` og erstatter sig selv med `./vibe-app-server` fra den fundne mappe. JSON-RPC på stdout, app-serverens argumenter og den oprindelige stdin bevares. Alle preflight-kommandoer læser fra `/dev/null`, så de ikke kan forbruge protokolinput. Den fundne `SERVER_DIR` skrives til loggen.

Luk Vibe helt, kontrollér at den gamle `vibe-app-server` er stoppet, og start AppImage igen. En eksisterende server må ikke genbruges under aktiveringen. Hver efterfølgende app-serverstart opretter et nyt sessions-ID, en ny `vibe/app-server-…`-gren og en ny attestation.

## Checkpointvedligeholdelse

Hver arbejdsgang skal afsluttes med:

1. En beskrivende git-indskrivning med ændring, verifikation og næste trin.
2. Registrering af en ny åben PR i `docs/projekt-checkpoint.json` ved at flytte senest mergede `aktuel_pr` til `krævede_pr` og sætte det nye nummer som `aktuel_pr`. Tilbagetrukne heads opdateres ved udtrykkelig afgørelse. Efter merge kræves ingen checkpointredigering.
3. `python3 tests/test_pr_grundleje_kontrol.py` og `python3 scripts/pr_grundleje_kontrol.py` før overførsel.
4. Bevarelse af tidligere commits som proveniens. Tilbagetrækning ændrer ikke historikken og sletter ingen grene eller mærker.

Feltet `aktuel_pr` undtager kun en åben PR fra reglen om uregistrerede åbne PR'er, og kun når dens head allerede er en forfader. En merget `aktuel_pr` behandles som integreret base, mens en lukket ikke-merget PR afvises. `null` repræsenterer integreret main uden senest registreret PR. `base_pr` findes ikke længere. `tilbagetrukne_heads` kontrolleres kun mod præcis HEAD, så en senere mergecommit kan bevare gammel historik uden at genaktivere den tilbagetrukne tilstand.
