#!/bin/sh
set -eu

REPO=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d /tmp/dragemod-fremkomst-test-XXXXXX)
trap 'rm -rf "$WORK"' EXIT
COMMIT=e9593e910e2fc40d92bf511a581094ca6dc767ca
ROOT_NAME="Dragemodifikation-til-Voxelibre-$COMMIT"
FIXTURE_ROOT="$WORK/fixture/$ROOT_NAME"
mkdir -p "$FIXTURE_ROOT/scripts"
cp "$REPO/init.lua" "$REPO/movement.lua" "$REPO/gait.lua" "$REPO/spawn.lua" "$REPO/mod.conf" "$REPO/README.md" "$REPO/LICENSE" "$REPO/settingtypes.txt" "$FIXTURE_ROOT/"
cp "$REPO/scripts/install.sh" "$FIXTURE_ROOT/scripts/"
cp -R "$REPO/locale" "$REPO/models" "$REPO/textures" "$FIXTURE_ROOT/"
FIXTURE_ARCHIVE="$WORK/dragemod.tar.gz"
tar -czf "$FIXTURE_ARCHIVE" -C "$WORK/fixture" "$ROOT_NAME"
ARCHIVE_SHA=$(sha256sum "$FIXTURE_ARCHIVE" | awk '{print $1}')

HOME_DIR="$WORK/home"
MOCK_BIN="$WORK/bin"
COMMAND_LOG="$WORK/commands.log"
APP_DIR="$HOME_DIR/.var/app/org.luanti.luanti/.minetest"
mkdir -p "$APP_DIR/mods/dragemod" "$APP_DIR/worlds" "$MOCK_BIN"
: > "$COMMAND_LOG"
printf 'name = dragemod\noriginal = true\n' > "$APP_DIR/mods/dragemod/mod.conf"
printf 'original = true\n' > "$APP_DIR/minetest.conf"
cp -R "$APP_DIR/mods/dragemod" "$WORK/original"

cat > "$MOCK_BIN/curl" <<'__MOCK_CURL__'
#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$COMMAND_LOG"
output=
while [ "$#" -gt 0 ]; do
	case "$1" in
		-o) output=$2; shift 2 ;;
		*) shift ;;
	esac
done
[ -n "$output" ]
cp "$FIXTURE_ARCHIVE" "$output"
__MOCK_CURL__
chmod +x "$MOCK_BIN/curl"

cat > "$MOCK_BIN/flatpak" <<'__MOCK_FLATPAK__'
#!/bin/sh
set -eu
APP_DIR="$HOME/.var/app/org.luanti.luanti/.minetest"
[ "$1" = 'run' ]
[ "$2" = 'org.luanti.luanti' ]
[ "$3" = '--config' ]
[ -f "$4" ]
grep -q '^dragemod_fremkomst = ingen$' "$4"
grep -q '^dragemod_bestandloft = 0$' "$4"
grep -q '^dragemod_startdrage = false$' "$4"
[ -f "$APP_DIR/mods/dragemod/spawn.lua" ]
[ -f "$APP_DIR/mods/dragemod/settingtypes.txt" ]
grep -q '^dragemod_fremkomst .*enum normal ingen,sjaelden,normal,hyppig,overbefolket$' "$APP_DIR/mods/dragemod/settingtypes.txt"
grep -q 'overbefolket = 480' "$APP_DIR/mods/dragemod/spawn.lua"
! grep -q '^dragemod_startdrage' "$APP_DIR/mods/dragemod/settingtypes.txt"
! grep -q '^dragemod_bestandloft' "$APP_DIR/mods/dragemod/settingtypes.txt"
grep -q '^load_mod_dragemod = true$' "$APP_DIR"/worlds/dragemod-pr26-test-*/world.mt
printf 'Mock Luanti kontrollerede fremkomstindstillingerne og testverdenen.\n'
__MOCK_FLATPAK__
chmod +x "$MOCK_BIN/flatpak"

HOME="$HOME_DIR" PATH="$MOCK_BIN:/usr/bin:/bin" FIXTURE_ARCHIVE="$FIXTURE_ARCHIVE" COMMAND_LOG="$COMMAND_LOG" DRAGEMOD_TEST_COMMIT="$COMMIT" DRAGEMOD_TEST_ARCHIVE_SHA256="$ARCHIVE_SHA" sh "$REPO/scripts/afproev-fremkomstindstillinger.sh"

cmp "$WORK/original/mod.conf" "$APP_DIR/mods/dragemod/mod.conf"
test ! -e "$APP_DIR/mods/dragemod/spawn.lua"
grep -q '^original = true$' "$APP_DIR/minetest.conf"
test -z "$(find "$APP_DIR/worlds" -mindepth 1 -print -quit)"
test -z "$(find "$APP_DIR" -maxdepth 1 -type d -name 'dragemod-pr26-test-*' -print -quit)"
grep -q "codeload.github.com/storefyr/Dragemodifikation-til-Voxelibre/tar.gz/$COMMIT" "$COMMAND_LOG"
printf 'Test af fremkomstindstillinger og automatisk gendannelse bestod\n'
