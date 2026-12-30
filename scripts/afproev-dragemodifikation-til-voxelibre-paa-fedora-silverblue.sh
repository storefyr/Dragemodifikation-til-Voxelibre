#!/bin/sh
set -eu

APP_ID=org.luanti.luanti
MOD_VERSION=session15-rytter-v1
MOD_SHA=f5b7ab65274aa72c47f79c0b9124bd001d19905d
MOD_ARCHIVE_SHA256=a30d6832070f85edfa2a2ce30df8066f20671801909e96381e0511417c577bd3
VOXELIBRE_SHA=4492ce6ff8d856daa4567abe2ea689f4e7a39842
VOXELIBRE_ARCHIVE_SHA256=3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98
BILLEDANALYSE_SHA=$MOD_SHA
BILLEDANALYSE_SHA256=c0d88857ad7b247f956893e2c61f21b82007bd13ba96195e0ad3046be87599a3
USER_PATH="$HOME/.var/app/$APP_ID/.minetest"
WORLDS_DIR="$USER_PATH/worlds"
GAMES_DIR="$USER_PATH/games"

fail() {
	printf 'Fejl: %s\n' "$*" >&2
	exit 1
}

if [ "$#" -gt 1 ]; then
	printf 'Brug: %s [verdensmappe]\n' "$0" >&2
	exit 2
fi

for command in flatpak curl tar sha256sum python3; do
	command -v "$command" >/dev/null 2>&1 || fail "Kommandoen $command mangler"
done

flatpak info "$APP_ID" >/dev/null 2>&1 || fail "Flatpak-programmet $APP_ID er ikke installeret"

luanti_running() {
	flatpak ps --columns=application | grep -Fxq "$APP_ID"
}

if luanti_running; then
	printf 'Luanti kører og lukkes automatisk før installationen\n'
	if ! flatpak kill "$APP_ID"; then
		if luanti_running; then
			fail "Luanti kunne ikke lukkes automatisk"
		fi
	fi
	ATTEMPTS=0
	while luanti_running; do
		if [ "$ATTEMPTS" -ge 10 ]; then
			fail "Luanti kunne ikke lukkes automatisk inden for 10 sekunder"
		fi
		sleep 1
		ATTEMPTS=$((ATTEMPTS + 1))
	done
fi

WORK=$(mktemp -d /tmp/dragemod-fedora-XXXXXX)
trap 'rm -rf "$WORK"' EXIT

download() {
	url=$1
	destination=$2
	expected=$3
	curl -fsSL "$url" -o "$destination"
	printf '%s  %s\n' "$expected" "$destination" | sha256sum -c -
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

if [ "$#" -eq 1 ]; then
	case "$1" in
		/*) WORLD=$1 ;;
		*) WORLD="$WORLDS_DIR/$1" ;;
	esac
	[ -f "$WORLD/world.mt" ] || fail "Verdenen blev ikke fundet: $WORLD"
else
	WORLD=
	COUNT=0
	for candidate in "$WORLDS_DIR"/*; do
		[ -f "$candidate/world.mt" ] || continue
		WORLD=$candidate
		COUNT=$((COUNT + 1))
	done
	if [ "$COUNT" -gt 1 ]; then
		printf 'Flere verdener fundet. Angiv en verdensmappe som argument:\n' >&2
		for candidate in "$WORLDS_DIR"/*; do
			[ -f "$candidate/world.mt" ] || continue
			basename "$candidate" >&2
		done
		exit 2
	fi
	if [ "$COUNT" -eq 0 ]; then
		WORLD="$WORLDS_DIR/dragemod"
		mkdir -p "$WORLD"
		cat > "$WORLD/world.mt" <<'__WORLD_MT__'
gameid = voxelibre
creative_mode = true
backend = sqlite3
player_backend = sqlite3
auth_backend = sqlite3
mod_storage_backend = sqlite3
__WORLD_MT__
	fi
fi

GAME_ID=$(sed -n 's/^gameid[[:space:]]*=[[:space:]]*//p' "$WORLD/world.mt" | head -n 1)
GAME_ID=${GAME_ID:-voxelibre}
GAME_DIR="$GAMES_DIR/$GAME_ID"
GAME_READY=0
if [ -f "$GAME_DIR/game.conf" ] && grep -q '^title[[:space:]]*=[[:space:]]*VoxeLibre[[:space:]]*$' "$GAME_DIR/game.conf"; then
	GAME_READY=1
elif [ -e "$GAME_DIR" ]; then
	fail "Spilmappen tilhører ikke VoxeLibre: $GAME_DIR"
fi

if [ "$GAME_READY" -eq 0 ]; then
	case "$GAME_ID" in
		voxelibre|VoxeLibre|mineclone2) ;;
		*) fail "Verdenen bruger spillet $GAME_ID. Vælg en VoxeLibre-verden" ;;
	esac
	download "https://codeload.github.com/VoxeLibre/VoxeLibre/tar.gz/$VOXELIBRE_SHA" "$WORK/voxelibre.tar.gz" "$VOXELIBRE_ARCHIVE_SHA256"
	mkdir -p "$WORK/voxelibre" "$GAMES_DIR"
	tar -xzf "$WORK/voxelibre.tar.gz" -C "$WORK/voxelibre"
	mv "$WORK/voxelibre/VoxeLibre-$VOXELIBRE_SHA" "$GAME_DIR"
	printf 'VoxeLibre er installeret til %s\n' "$GAME_DIR"
fi

download "https://codeload.github.com/storefyr/Dragemodifikation-til-Voxelibre/tar.gz/$MOD_SHA" "$WORK/dragemod.tar.gz" "$MOD_ARCHIVE_SHA256"
mkdir -p "$WORK/dragemod"
tar -xzf "$WORK/dragemod.tar.gz" -C "$WORK/dragemod"
MOD_ROOT="$WORK/dragemod/Dragemodifikation-til-Voxelibre-$MOD_SHA"
[ -f "$MOD_ROOT/init.lua" ] || fail "Dragemodifikationens arkiv er ugyldigt"

DESTINATION="$WORLD/worldmods/dragemod"
if [ -e "$DESTINATION" ] && [ ! -f "$DESTINATION/mod.conf" ]; then
	fail "Destinationen er ikke en genkendt dragemod-mappe: $DESTINATION"
fi
if [ -f "$DESTINATION/mod.conf" ] && ! grep -q '^name[[:space:]]*=[[:space:]]*dragemod[[:space:]]*$' "$DESTINATION/mod.conf"; then
	fail "Destinationen tilhører en anden mod: $DESTINATION"
fi
mkdir -p "$DESTINATION"
cp "$MOD_ROOT/init.lua" "$MOD_ROOT/movement.lua" "$MOD_ROOT/mod.conf" "$MOD_ROOT/README.md" "$MOD_ROOT/LICENSE" "$DESTINATION/"
rm -rf "$DESTINATION/locale" "$DESTINATION/textures" "$DESTINATION/models"
cp -R "$MOD_ROOT/locale" "$MOD_ROOT/textures" "$MOD_ROOT/models" "$DESTINATION/"

TEST_MOD_ROOT="$MOD_ROOT/tests/integration/worldmods/dragemod_testkreativ"
[ -f "$TEST_MOD_ROOT/init.lua" ] || fail "Testudvidelsen mangler i dragemodifikationens arkiv"
TEST_DESTINATION="$WORLD/worldmods/dragemod_testkreativ"
if [ -e "$TEST_DESTINATION" ] && [ ! -f "$TEST_DESTINATION/mod.conf" ]; then
	fail "Destinationen er ikke en genkendt testudvidelsesmappe: $TEST_DESTINATION"
fi
if [ -f "$TEST_DESTINATION/mod.conf" ] && ! grep -q '^name[[:space:]]*=[[:space:]]*dragemod_testkreativ[[:space:]]*$' "$TEST_DESTINATION/mod.conf"; then
	fail "Destinationen tilhører en anden mod: $TEST_DESTINATION"
fi
mkdir -p "$TEST_DESTINATION"
cp "$TEST_MOD_ROOT/init.lua" "$TEST_MOD_ROOT/mod.conf" "$TEST_DESTINATION/"

set_world_setting creative_mode true
set_world_setting load_mod_dragemod true
set_world_setting load_mod_dragemod_testkreativ true

download "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/$BILLEDANALYSE_SHA/scripts/billedanalyse.py" "$WORK/billedanalyse.py" "$BILLEDANALYSE_SHA256"

printf 'Dragemodversion %s (%s) er installeret og aktiveret\n' "$MOD_VERSION" "$MOD_SHA"
printf 'Dragemod, kreativ testtilstand og klart vejr er installeret og aktiveret i %s\n' "$WORLD"
cat <<'__destination_instructions__'
Validering i Luanti:
1. Find den tæmmede og sadlede startdrage nær startpositionen, og højreklik med tom hånd for at montere.
2. Brug C for tredjepersonskamera. Tag første F12-skærmbillede under gang.
3. Gå og drej, og tag andet F12-skærmbillede af den terrestriske stilling.
4. Brug E for flyvning, mellemrum for at stige og venstre Shift for at synke. Tag tredje og fjerde F12-skærmbillede ved forskellige højder.
5. Tag højst fire skærmbilleder, og afslut Luanti. Kontaktark og manifest oprettes derefter automatisk.
Kontrollér rytterkontakt, kameraafstand, vinger og terrestriske stillinger. Originalerne kopieres ikke.
__destination_instructions__
CAPTURE_MARKER="$WORK/skærmbillede-start"
touch "$CAPTURE_MARKER"
flatpak run "$APP_ID" --world "$WORLD" --go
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
for path in selected:
    path.chmod(0o600)
for path in [output] + list(output.rglob("*")):
    path.chmod(0o700 if path.is_dir() else 0o600)
print(f"Kontaktark: {output / 'kontaktark' / 'kontaktark.png'}")
print(f"Manifest: {output / 'kontaktark' / 'manifest.json'}")
for path in selected:
    print(f"Original: {path}")
__destination_python__
