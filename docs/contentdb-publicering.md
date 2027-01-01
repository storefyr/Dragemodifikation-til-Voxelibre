# ContentDB-publicering

## Status og sikkerhedsprincip

Den aktuelle gren forbereder den første ContentDB-pakke og en stående udgivelsesarbejdsgang. Der er ikke oprettet en ContentDB-pakke, og arbejdsgangen har ikke publiceret noget.

Et push af et `contentdb-v*`-mærkat kører kun CI, arkivkontrol og en requestforhåndsvisning. Selve publiceringen kræver et manuelt workflow med `publish = true`. GitHub-miljøet `contentdb-production` kan desuden kræve én eller flere anmeldere. Adgangsnøglen må aldrig skrives i samtaler, issues, logs eller depotfiler.

De engelske kildestreng og de nye publiceringsfiler er produktionsændringer efter Session21-godkendelsen. De kræver gennemgang og fornyet visuel destinationsgodkendelse før den første offentlige release.

## Engangsopsætning på ContentDB

1. Bekræft e-mailadressen på ContentDB-kontoen.
2. Opret pakken som **MOD** med det tekniske navn `dragemod`. Brug titel, kort beskrivelse, lang beskrivelse, licenser og AI-oplysning fra `.cdb.json`.
3. Tilføj [GitHub-depotet](https://github.com/storefyr/Dragemodifikation-til-Voxelibre) som VCS Repository.
4. Kontrollér det medfølgende `screenshot.png` på pakkesiden. ContentDB kan importere root-billedet automatisk ved pakkeoprettelse; ellers uploades det manuelt. Billedet er 960×720 og viser faktisk gameplay, men skal stadig dækkes af den fornyede visuelle godkendelse. Browserbilleder af ContentDB er ikke gyldige pakkebilleder.
5. Angiv VoxeLibre og MineClone2 som understøttede spil, og kontrollér at de hårde afhængigheder løses gennem spillet.
6. Send pakken til godkendelse og besvar eventuelle spørgsmål i godkendelsestråden.
7. Opret en ContentDB API-nøgle med adgang til netop denne pakke og releaserettighed. Tilføj den som GitHub-hemmeligheden `CONTENTDB_API_TOKEN` og ContentDB-brugernavnet som GitHub-variablen `CONTENTDB_AUTHOR`. Nøgleværdien skal angives direkte i GitHubs sekretformular.
8. Opret GitHub-miljøet `contentdb-production`. Tilføj hemmelighed og variabel dér eller på depotniveau, og vælg eventuelt krævede anmeldere.

## Første prøvekørsel

1. Gennemgå og integrér publiceringsforberedelsen efter test og visuel godkendelse.
2. Opret et annotert mærkat `contentdb-v1.0.0` på den gennemgåede commit, og overfør mærkatet.
3. Åbn den startede **ContentDB**-arbejdsgang. Den skal bestå CI og oprette artefaktet `contentdb-release` med `dragemod.zip`, `archive.json` og `request.json`.
4. Kontrollér arkivlisten, commit-SHA, SHA-256 og requestens releasenavn. Der må ikke være mapperne `docs/`, `tests/`, `scripts/` eller `.github/` i zip-filen.
5. Kør arbejdsgangen manuelt med `publish = false` for en ny prøve uden publicering. Publiceringsjobbet skal være sprunget over.

## Publicering af en gennemgået release

1. Åbn **Actions → ContentDB → Run workflow**.
2. Vælg `publish = true`, releasenavnet som `1.0.0` og den gennemgåede tag eller fulde commit-SHA som `ref`.
3. Gennemgå det nye artefakt og giv eventuelt den krævede miljøgodkendelse. Den manuelle start og `publish = true` er altid påkrævet.
4. Scriptet sender den viste request til ContentDB, venter på importen og downloader derefter zip-filen. Det kontrollerer commit, SHA-256, påkrævede filer og fravær af udviklingsfiler.
5. Kontrollér at importen lykkes, pakkens ContentDB-side og installationen i Luantis indholdsbrowser. En timeout meddeler opgave-URL'en og må ikke fortolkes som en bestået publicering.

Ved fejl rettes årsagen på en ny gren. Der oprettes en ny gennemgået revision og et nyt mærkat; historiske mærkater slettes ikke. Sletning af en ContentDB-release kræver en særskilt udtrykkelig beslutning.
