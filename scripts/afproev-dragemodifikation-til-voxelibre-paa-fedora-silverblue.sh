#!/bin/sh
set -eu

APP_ID=org.luanti.luanti
MOD_SHA=9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06
MOD_ARCHIVE_SHA256=414cc9c09d15ffb1d422b9e6239812231f2c8695db18551ac293fc55bce13e45
VOXELIBRE_SHA=4492ce6ff8d856daa4567abe2ea689f4e7a39842
VOXELIBRE_ARCHIVE_SHA256=3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98
BILLEDANALYSE_SHA=bf671d4ca29225b105b9a926feaa64f59e95fab7
BILLEDANALYSE_SHA256=c0d88857ad7b247f956893e2c61f21b82007bd13ba96195e0ad3046be87599a3
USER_PATH="$HOME/.var/app/$APP_ID/.minetest"
WORLDS_DIR="$USER_PATH/worlds"
GAMES_DIR="$USER_PATH/games"
BACKUP_ROOT="$USER_PATH/sikkerhedskopier"
WORK=
BACKUP=
BACKUP_CANDIDATE=

fail() {
	printf 'Fejl: %s\n' "$*" >&2
	exit 1
}

cleanup() {
	STATUS=$?
	trap - EXIT
	if [ -n "$BACKUP_CANDIDATE" ] && [ -d "$BACKUP_CANDIDATE" ]; then
		rm -rf "$BACKUP_CANDIDATE"
	fi
	if [ -n "$WORK" ] && [ -d "$WORK" ]; then
		rm -rf "$WORK"
	fi
	if [ "$STATUS" -ne 0 ]; then
		printf 'Afprøvningen blev afbrudt med status %s.\n' "$STATUS" >&2
		if [ -n "$BACKUP" ]; then
			printf 'Sikkerhedskopien er bevaret: %s\n' "$BACKUP" >&2
		fi
	fi
	exit "$STATUS"
}
trap cleanup EXIT

show_purpose() {
	cat <<__PURPOSE__
Formål: Kontrollér, installer og start én offerbar VoxeLibre-testverden til praktisk afprøvning af dragemodifikationen.
Scriptet lukker selv Luanti og kontrollerer alle downloads med SHA-256. Der laves ingen sikkerhedskopi som standard, fordi testverdenen er offerbar.
Brug: sh $0 [--sikkerhedskopi] [verdensnavn eller fuld verdenssti]
Uden verdensargument vælges den eneste eksisterende verden. Hvis ingen verden findes, oprettes dragemod-verdenen.
Tilvalget --sikkerhedskopi bruges kun for en værdifuld verden, hvis data skal bevares.
Det er ikke en automatisk godkendelse: Drage, halsbånd, halebølge i hvile og under terrestrisk gang, montering, rytterkontakt, rotation, kamera og vinger skal kontrolleres i spillet.
__PURPOSE__
}

BACKUP_ENABLED=0
if [ "${1:-}" = "--sikkerhedskopi" ]; then
	BACKUP_ENABLED=1
	shift
fi
if [ "$#" -gt 1 ]; then
	printf 'Brug: %s [--sikkerhedskopi] [verdensnavn eller fuld verdenssti]\n' "$0" >&2
	exit 2
fi
if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
	show_purpose
	exit 0
fi
case "${1:-}" in
	-*) fail "Ukendt tilvalg: $1" ;;
esac

show_purpose
printf '\n== 1. Forhåndskontrol ==\n'
for command in flatpak curl tar sha256sum mktemp cp sed grep basename head rm mkdir mv python3 cmp diff; do
	command -v "$command" >/dev/null 2>&1 || fail "Kommandoen $command mangler"
done
if ! flatpak info "$APP_ID" >/dev/null 2>&1; then
	fail "Flatpak-programmet $APP_ID er ikke installeret"
fi
printf 'Flatpak og nødvendige kommandoer er tilgængelige.\n'

luanti_running() {
	flatpak ps --columns=application | grep -Fxq "$APP_ID"
}

printf '\n== 2. Vælg og kontrollér verden ==\n'
WORLD_EXISTED=0
if [ "$#" -eq 1 ]; then
	case "$1" in
		/*) WORLD=$1 ;;
		*) WORLD="$WORLDS_DIR/$1" ;;
	esac
	if [ ! -f "$WORLD/world.mt" ]; then
		fail "Verdenen blev ikke fundet: $WORLD. Kontrollér navnet eller den fulde sti."
	fi
	WORLD_EXISTED=1
else
	WORLD=
	COUNT=0
	for candidate in "$WORLDS_DIR"/*; do
		[ -f "$candidate/world.mt" ] || continue
		WORLD=$candidate
		COUNT=$((COUNT + 1))
	done
	if [ "$COUNT" -gt 1 ]; then
		printf 'Flere verdener fundet. Kør scriptet igen med ét af disse navne:\n' >&2
		for candidate in "$WORLDS_DIR"/*; do
			[ -f "$candidate/world.mt" ] || continue
			printf '  %s\n' "$(basename "$candidate")" >&2
		done
		printf 'Eksempel: sh %s Verdensnavn\n' "$0" >&2
		exit 2
	fi
	if [ "$COUNT" -eq 1 ]; then
		WORLD_EXISTED=1
	else
		WORLD="$WORLDS_DIR/dragemod"
	fi
fi

if [ "$WORLD_EXISTED" -eq 1 ]; then
	GAME_ID=$(sed -n 's/^gameid[[:space:]]*=[[:space:]]*//p' "$WORLD/world.mt" | head -n 1)
	GAME_ID=${GAME_ID:-voxelibre}
else
	GAME_ID=voxelibre
fi
GAME_DIR="$GAMES_DIR/$GAME_ID"
GAME_READY=0
if [ -f "$GAME_DIR/game.conf" ] && grep -q '^title[[:space:]]*=[[:space:]]*VoxeLibre[[:space:]]*$' "$GAME_DIR/game.conf"; then
	GAME_READY=1
elif [ -e "$GAME_DIR" ]; then
	fail "Spilmappen tilhører ikke VoxeLibre: $GAME_DIR"
else
	case "$GAME_ID" in
		voxelibre|VoxeLibre|mineclone2) ;;
		*) fail "Verdenen bruger spillet $GAME_ID. Vælg en VoxeLibre-verden" ;;
	esac
fi

DESTINATION="$WORLD/worldmods/dragemod"
TEST_DESTINATION="$WORLD/worldmods/dragemod_testkreativ"
if [ -e "$DESTINATION" ] && [ ! -f "$DESTINATION/mod.conf" ]; then
	fail "Destinationen er ikke en genkendt dragemod-mappe: $DESTINATION"
fi
if [ -f "$DESTINATION/mod.conf" ] && ! grep -q '^name[[:space:]]*=[[:space:]]*dragemod[[:space:]]*$' "$DESTINATION/mod.conf"; then
	fail "Destinationen tilhører en anden mod: $DESTINATION"
fi
if [ -e "$TEST_DESTINATION" ] && [ ! -f "$TEST_DESTINATION/mod.conf" ]; then
	fail "Destinationen er ikke en genkendt testudvidelsesmappe: $TEST_DESTINATION"
fi
if [ -f "$TEST_DESTINATION/mod.conf" ] && ! grep -q '^name[[:space:]]*=[[:space:]]*dragemod_testkreativ[[:space:]]*$' "$TEST_DESTINATION/mod.conf"; then
	fail "Destinationen tilhører en anden mod: $TEST_DESTINATION"
fi
printf 'Valgt verden: %s\n' "$WORLD"

printf '\n== 3. Luk Luanti ==\n'
if luanti_running; then
	printf 'Luanti kører og lukkes før ændringer af verdenen.\n'
	if ! flatpak kill "$APP_ID"; then
		if luanti_running; then
			fail "Luanti kunne ikke lukkes automatisk"
		fi
	fi
	ATTEMPTS=0
	while luanti_running; do
		if [ "$ATTEMPTS" -ge 10 ]; then
			fail "Luanti kunne ikke lukkes automatisk inden for 10 sekunder. Verdenen er ikke ændret."
		fi
		sleep 1
		ATTEMPTS=$((ATTEMPTS + 1))
	done
	printf 'Luanti er lukket.\n'
else
	printf 'Luanti kører ikke.\n'
fi

WORK=$(mktemp -d /tmp/dragemod-fedora-XXXXXX) || fail "Midlertidig mappe kunne ikke oprettes"

printf '\n== 4. Klargør verden ==\n'
if [ "$WORLD_EXISTED" -eq 0 ]; then
	mkdir -p "$WORLD" || fail "Verdensmappen kunne ikke oprettes: $WORLD"
	cat > "$WORLD/world.mt" <<'__WORLD_MT__'
gameid = voxelibre
creative_mode = true
backend = sqlite3
player_backend = sqlite3
auth_backend = sqlite3
mod_storage_backend = sqlite3
__WORLD_MT__
	printf 'Ny offerbar testverden oprettet: %s\n' "$WORLD"
elif [ "$BACKUP_ENABLED" -eq 1 ]; then
	case "$BACKUP_ROOT" in
		"$WORLD"|"$WORLD"/*) fail "Sikkerhedskopimappen ligger inde i den valgte verden: $BACKUP_ROOT" ;;
	esac
	mkdir -p "$BACKUP_ROOT" || fail "Mappen til sikkerhedskopier kunne ikke oprettes: $BACKUP_ROOT"
	BACKUP_CANDIDATE=$(mktemp -d "$BACKUP_ROOT/dragemod-XXXXXX") || fail "Mappen til sikkerhedskopi kunne ikke oprettes"
	printf 'Sikkerhedskopierer hele verdenen. Det kan tage tid ved en stor verden.\n'
	if ! cp -a "$WORLD/." "$BACKUP_CANDIDATE/"; then
		fail "Sikkerhedskopiering fejlede. Installationen er ikke startet. Kontrollér ledig diskplads og rettigheder."
	fi
	BACKUP=$BACKUP_CANDIDATE
	BACKUP_CANDIDATE=
	printf 'Sikkerhedskopi færdig: %s\n' "$BACKUP"
else
	printf 'Offerbar testverden: Sikkerhedskopi springes over som standard.\n'
fi

download() {
	url=$1
	destination=$2
	expected=$3
	label=$4
	printf 'Henter %s...\n' "$label"
	if ! curl -fsSL "$url" -o "$destination"; then
		fail "Download af $label fejlede. Kontrollér netværksforbindelsen."
	fi
	if ! printf '%s  %s\n' "$expected" "$destination" | sha256sum -c -; then
		fail "SHA-256-kontrollen af $label fejlede. Filen bruges ikke."
	fi
	printf '%s: SHA-256 OK\n' "$label"
}

set_world_setting() {
	key=$1
	value=$2
	if grep -q "^$key[[:space:]]*=" "$WORLD/world.mt"; then
		sed -i "s/^$key[[:space:]]*=.*/$key = $value/" "$WORLD/world.mt"
	else
		printf '\n%s = %s\n' "$key" "$value" >> "$WORLD/world.mt"
	fi
}

printf '\n== 5. Hent og verificér programmel ==\n'
if [ "$GAME_READY" -eq 0 ]; then
	download "https://codeload.github.com/VoxeLibre/VoxeLibre/tar.gz/$VOXELIBRE_SHA" "$WORK/voxelibre.tar.gz" "$VOXELIBRE_ARCHIVE_SHA256" "VoxeLibre"
	mkdir -p "$WORK/voxelibre" "$GAMES_DIR" || fail "Spilmappen kunne ikke oprettes"
	if ! tar -xzf "$WORK/voxelibre.tar.gz" -C "$WORK/voxelibre"; then
		fail "VoxeLibre-arkivet kunne ikke udpakkes"
	fi
	mv "$WORK/voxelibre/VoxeLibre-$VOXELIBRE_SHA" "$GAME_DIR" || fail "VoxeLibre kunne ikke installeres til $GAME_DIR"
	printf 'VoxeLibre er installeret til %s\n' "$GAME_DIR"
else
	printf 'VoxeLibre findes allerede: %s\n' "$GAME_DIR"
fi

download "https://codeload.github.com/storefyr/Dragemodifikation-til-Voxelibre/tar.gz/$MOD_SHA" "$WORK/dragemod.tar.gz" "$MOD_ARCHIVE_SHA256" "dragemodifikationen"
mkdir -p "$WORK/dragemod" || fail "Midlertidig modmappe kunne ikke oprettes"
if ! tar -xzf "$WORK/dragemod.tar.gz" -C "$WORK/dragemod"; then
	fail "Dragemodifikationens arkiv kunne ikke udpakkes"
fi
MOD_ROOT="$WORK/dragemod/Dragemodifikation-til-Voxelibre-$MOD_SHA"
[ -f "$MOD_ROOT/init.lua" ] || fail "Dragemodifikationens arkiv er ugyldigt"
TEST_MOD_ROOT="$MOD_ROOT/tests/integration/worldmods/dragemod_testkreativ"
[ -f "$TEST_MOD_ROOT/init.lua" ] || fail "Testudvidelsen mangler i dragemodifikationens arkiv"
download "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/$BILLEDANALYSE_SHA/scripts/billedanalyse.py" "$WORK/billedanalyse.py" "$BILLEDANALYSE_SHA256" "billedanalyse"

printf '\n== 6. Installér og start ==\n'
mkdir -p "$DESTINATION" || fail "Dragemod-mappen kunne ikke oprettes"
if ! cp "$MOD_ROOT/init.lua" "$MOD_ROOT/movement.lua" "$MOD_ROOT/gait.lua" "$MOD_ROOT/mod.conf" "$MOD_ROOT/README.md" "$MOD_ROOT/LICENSE" "$DESTINATION/"; then
	fail "Dragemodifikationens filer kunne ikke kopieres"
fi
rm -f "$DESTINATION/spawn.lua" "$DESTINATION/settingtypes.txt" || fail "Tidligere indstillingsfiler kunne ikke fjernes"
for FILE in spawn.lua settingtypes.txt; do
	if [ -f "$MOD_ROOT/$FILE" ]; then
		if ! cp "$MOD_ROOT/$FILE" "$DESTINATION/"; then
			fail "Dragemodifikationens fil $FILE kunne ikke kopieres"
		fi
	fi
done
rm -rf "$DESTINATION/locale" "$DESTINATION/textures" "$DESTINATION/models" || fail "Tidligere moddata kunne ikke fjernes"
if ! cp -R "$MOD_ROOT/locale" "$MOD_ROOT/textures" "$MOD_ROOT/models" "$DESTINATION/"; then
	fail "Dragemodifikationens data kunne ikke kopieres"
fi
mkdir -p "$TEST_DESTINATION" || fail "Testudvidelsens mappe kunne ikke oprettes"
if ! cp "$TEST_MOD_ROOT/init.lua" "$TEST_MOD_ROOT/mod.conf" "$TEST_DESTINATION/"; then
	fail "Testudvidelsen kunne ikke kopieres"
fi
for FILE in init.lua movement.lua gait.lua mod.conf README.md LICENSE; do
	cmp -s "$MOD_ROOT/$FILE" "$DESTINATION/$FILE" || fail "Den installerede fil $FILE afviger fra det verificerede arkiv"
done
for FILE in spawn.lua settingtypes.txt; do
	if [ -f "$MOD_ROOT/$FILE" ]; then
		cmp -s "$MOD_ROOT/$FILE" "$DESTINATION/$FILE" || fail "Den installerede fil $FILE afviger fra det verificerede arkiv"
	elif [ -e "$DESTINATION/$FILE" ]; then
		fail "Den installerede fil $FILE findes ikke i det verificerede arkiv"
	fi
done
for DIRECTORY in locale textures models; do
	diff -r "$MOD_ROOT/$DIRECTORY" "$DESTINATION/$DIRECTORY" >/dev/null || fail "Den installerede mappe $DIRECTORY afviger fra det verificerede arkiv"
done
cmp -s "$TEST_MOD_ROOT/init.lua" "$TEST_DESTINATION/init.lua" || fail "Den installerede testudvidelse afviger fra det verificerede arkiv"
cmp -s "$TEST_MOD_ROOT/mod.conf" "$TEST_DESTINATION/mod.conf" || fail "Testudvidelsens mod.conf afviger fra det verificerede arkiv"
printf 'Installerede programfiler og moddata matcher det verificerede arkiv.\n'

set_world_setting creative_mode true
set_world_setting load_mod_dragemod true
set_world_setting load_mod_dragemod_testkreativ true

printf '\nInstallationen er færdig.\n'
printf 'Dragemod-version: %s\n' "$MOD_SHA"
printf 'Dragemod-arkiv SHA-256: %s\n' "$MOD_ARCHIVE_SHA256"
printf 'Verden: %s\n' "$WORLD"
if [ -n "$BACKUP" ]; then
	printf 'Sikkerhedskopi: %s\n' "$BACKUP"
else
	printf 'Sikkerhedskopi: ikke oprettet (offerbar testverden).\n'
fi
cat <<'__destination_instructions__'
Validering i Luanti:
1. Placér en drage med gydeæg. Den er tæmmet og tilhører spilleren. Montér en sadel med højreklik, og kontrollér at halsbåndet er guldfarvet. Lad dragen stå stille, og følg hvilehalen gennem en hel rolig cyklus. Den skal bevæge sig svagt gennem hele halekæden uden store udsving.
2. Højreklik med tom hånd for at stige op, og brug C for tredjepersonskamera. Gå fremad på fladt land, og se dragen fra siden, så hele halen kan ses.
3. Følg halen under gang. Den skal bruge samme rolige hvileanimation som før montering, med samme amplitude og fasehastighed gennem hele halekæden. Halespidsen skal bevæge sig op og ned uden at skifte til en hurtigere ganganimation eller svinge voldsomt.
4. Tag det første skærmbillede med F12 fra siden, når halespidsen er hævet, og det andet skærmbillede med F12 fra samme position, når halespidsen er sænket.
5. Stig af med højreklik og tom hånd. Lad dragen stå stille, og tag det tredje skærmbillede med F12 fra siden i hvile. Brug højst ét yderligere skærmbillede for halsbånd, montering, rytterkontakt, vinger eller flyveovergang.
6. Afslut Luanti efter højst fire skærmbilleder. Kontaktark og manifest oprettes derefter automatisk.
Notér versionlinjerne, observationerne af hvile- og ganghalen samt eventuelle øvrige observationer. Originalerne kopieres ikke.
__destination_instructions__
printf 'Luanti startes nu med dragemod-version %s...\n' "$MOD_SHA"
CAPTURE_MARKER="$WORK/skærmbillede-start"
touch "$CAPTURE_MARKER"
if ! flatpak run "$APP_ID" --world "$WORLD" --go; then
	fail "Luanti kunne ikke startes"
fi
python3 - "$WORK" "$USER_PATH" <<'__destination_python__'
from pathlib import Path
import os
import subprocess
import sys
import tempfile

work = Path(sys.argv[1])
user_path = Path(sys.argv[2])
marker = work / "skærmbillede-start"
screen_dir = user_path / "screenshots"
screens = sorted(
    (path for path in screen_dir.glob("*.png") if path.stat().st_mtime_ns > marker.stat().st_mtime_ns),
    key=lambda path: path.stat().st_mtime_ns,
)
if not screens:
    print("Ingen nye skærmbilleder blev fundet. Kontaktark er ikke oprettet.")
    raise SystemExit(0)
selected = screens[-4:]
if len(screens) > len(selected):
    print(f"Kun de seneste {len(selected)} af {len(screens)} nye skærmbilleder bruges.")
output = Path(tempfile.mkdtemp(prefix="dragemod-validering-", dir=user_path))
os.chmod(output, 0o700)
subprocess.run(
    [
        sys.executable,
        str(work / "billedanalyse.py"),
        "kontaktark",
        "--uddata",
        str(output / "kontaktark"),
        *(str(path) for path in selected),
    ],
    check=True,
)
os.chmod(screen_dir, 0o700)
for path in screens:
    path.chmod(0o600)
for path in [output] + list(output.rglob("*")):
    path.chmod(0o700 if path.is_dir() else 0o600)
print(f"Kontaktark: {output / 'kontaktark' / 'kontaktark.png'}")
print(f"Manifest: {output / 'kontaktark' / 'manifest.json'}")
for path in selected:
    print(f"Original: {path}")
__destination_python__
