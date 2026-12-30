#!/bin/sh
set -eu

APP_ID=org.luanti.luanti
MOD_SHA=98b0e035cb3922cb4e1e096eccd949bf7554e782
MOD_ARCHIVE_SHA256=7ffce766b098879d9bdd8a86fd43bd737179d576f7f27c085fc698b33f414fb8
VOXELIBRE_SHA=4492ce6ff8d856daa4567abe2ea689f4e7a39842
VOXELIBRE_ARCHIVE_SHA256=3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98
USER_PATH="$HOME/.var/app/$APP_ID/.minetest"
WORLDS_DIR="$USER_PATH/worlds"
GAMES_DIR="$USER_PATH/games"

fail() {
	printf 'Fejl: %s\n' "$*" >&2
	exit 1
}

show_purpose() {
	cat <<__PURPOSE__
Formål: Forbered og start en praktisk afprøvning af dragemodifikationen i VoxeLibre på Fedora Silverblue.
Scriptet lukker en kørende Luanti, henter fastlåste versioner med SHA-256-kontrol, forbereder en verden og starter derefter Luanti.
Det er ikke en automatisk godkendelse: Retning, gang, vinger, rytterkontakt, kameraafstand og overgange skal vurderes visuelt i den startede verden.
Kontrollér især kameraafstand bagfra og front samt dragens retning, gang, rytterkontakt og vingeartefakter under gang og flyvning.
Brug: sh $0 [verdensmappe]
__PURPOSE__
}

if [ "$#" -gt 1 ]; then
	printf 'Brug: %s [verdensmappe]\n' "$0" >&2
	exit 2
fi
if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
	show_purpose
	exit 0
fi

show_purpose

for command in flatpak curl tar sha256sum; do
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
cp "$MOD_ROOT/init.lua" "$MOD_ROOT/movement.lua" "$MOD_ROOT/gait.lua" "$MOD_ROOT/mod.conf" "$MOD_ROOT/README.md" "$MOD_ROOT/LICENSE" "$DESTINATION/"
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

printf 'Dragemod-version: %s\n' "$MOD_SHA"
printf 'Dragemod, kreativ testtilstand og klart vejr er installeret og aktiveret i %s\n' "$WORLD"
printf 'Kontrollér kameraafstand bagfra og front samt dragens retning, gang, rytterkontakt og vingeartefakter under gang og flyvning.\n'
trap - EXIT
rm -rf "$WORK"
flatpak run "$APP_ID" --world "$WORLD" --go
