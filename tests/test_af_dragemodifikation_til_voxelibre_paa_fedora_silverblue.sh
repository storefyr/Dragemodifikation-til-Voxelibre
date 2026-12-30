#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d /tmp/dragemod-fedora-test-XXXXXX)
trap 'rm -rf "$WORK"' EXIT
MOD_SHA=98b0e035cb3922cb4e1e096eccd949bf7554e782
VOXELIBRE_SHA=4492ce6ff8d856daa4567abe2ea689f4e7a39842
HOME_DIR="$WORK/home"
MOCK_BIN="$WORK/bin"
COMMAND_LOG="$WORK/commands.log"
mkdir -p "$HOME_DIR" "$MOCK_BIN"
: > "$COMMAND_LOG"

MOD_ROOT_NAME="Dragemodifikation-til-Voxelibre-$MOD_SHA"
mkdir -p "$WORK/mod-fixture/$MOD_ROOT_NAME"
cp "$ROOT/init.lua" "$ROOT/movement.lua" "$ROOT/gait.lua" "$ROOT/mod.conf" "$ROOT/README.md" "$ROOT/LICENSE" "$WORK/mod-fixture/$MOD_ROOT_NAME/"
cp -R "$ROOT/locale" "$ROOT/textures" "$ROOT/models" "$WORK/mod-fixture/$MOD_ROOT_NAME/"
mkdir -p "$WORK/mod-fixture/$MOD_ROOT_NAME/tests/integration/worldmods"
cp -R "$ROOT/tests/integration/worldmods/dragemod_testkreativ" "$WORK/mod-fixture/$MOD_ROOT_NAME/tests/integration/worldmods/"
MOD_FIXTURE="$WORK/mod.tar.gz"
tar -czf "$MOD_FIXTURE" -C "$WORK/mod-fixture" "$MOD_ROOT_NAME"

VOXELIBRE_ROOT_NAME="VoxeLibre-$VOXELIBRE_SHA"
mkdir -p "$WORK/voxelibre-fixture/$VOXELIBRE_ROOT_NAME"
printf 'title = VoxeLibre\n' > "$WORK/voxelibre-fixture/$VOXELIBRE_ROOT_NAME/game.conf"
VOXELIBRE_FIXTURE="$WORK/voxelibre.tar.gz"
tar -czf "$VOXELIBRE_FIXTURE" -C "$WORK/voxelibre-fixture" "$VOXELIBRE_ROOT_NAME"

SCRIPT="$WORK/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh"
cp "$ROOT/scripts/afproev-dragemodifikation-til-voxelibre-paa-fedora-silverblue.sh" "$SCRIPT"
MOD_SUM=$(sha256sum "$MOD_FIXTURE" | awk '{print $1}')
VOXELIBRE_SUM=$(sha256sum "$VOXELIBRE_FIXTURE" | awk '{print $1}')
sed -i "s/^MOD_ARCHIVE_SHA256=.*/MOD_ARCHIVE_SHA256=$MOD_SUM/" "$SCRIPT"
sed -i "s/^VOXELIBRE_ARCHIVE_SHA256=.*/VOXELIBRE_ARCHIVE_SHA256=$VOXELIBRE_SUM/" "$SCRIPT"

cat > "$MOCK_BIN/curl" <<'__MOCK_CURL__'
#!/bin/sh
set -eu
URL=
DESTINATION=
while [ "$#" -gt 0 ]; do
	case "$1" in
		-o)
			DESTINATION=$2
			shift 2
			;;
		-*)
			shift
			;;
		*)
			URL=$1
			shift
			;;
	esac
done
printf 'curl %s\n' "$URL" >> "$COMMAND_LOG"
if [ "${MOCK_CURL_FAIL:-0}" = "1" ]; then
	exit 1
fi
case "$URL" in
	*storefyr*) cp "$MOD_FIXTURE" "$DESTINATION" ;;
	*VoxeLibre*) cp "$VOXELIBRE_FIXTURE" "$DESTINATION" ;;
	*) exit 1 ;;
esac
__MOCK_CURL__

cat > "$MOCK_BIN/flatpak" <<'__MOCK_FLATPAK__'
#!/bin/sh
set -eu
printf 'flatpak %s\n' "$*" >> "$COMMAND_LOG"
case "$1" in
	info)
		exit 0
		;;
	ps)
		if [ "${FLATPAK_RUNNING:-0}" = "1" ] && [ ! -f "$COMMAND_LOG.luanti-stopped" ]; then
			printf 'org.luanti.luanti\n'
		fi
		exit 0
		;;
	kill)
		if [ "${FLATPAK_STAYS_RUNNING:-0}" != "1" ]; then
			: > "$COMMAND_LOG.luanti-stopped"
		fi
		exit 0
		;;
	run)
		exit 0
		;;
	*)
		exit 1
		;;
esac
__MOCK_FLATPAK__
cat > "$MOCK_BIN/sleep" <<'__MOCK_SLEEP__'
#!/bin/sh
exit 0
__MOCK_SLEEP__
chmod +x "$MOCK_BIN/curl" "$MOCK_BIN/flatpak" "$MOCK_BIN/sleep"

run_script() {
	HOME="$HOME_DIR" PATH="$MOCK_BIN:$PATH" COMMAND_LOG="$COMMAND_LOG" MOD_FIXTURE="$MOD_FIXTURE" VOXELIBRE_FIXTURE="$VOXELIBRE_FIXTURE" sh "$SCRIPT" "$@"
}

cd "$WORK"
run_script --help > "$WORK/hjaelp.log"
grep -q '^Formål:' "$WORK/hjaelp.log"
grep -Fq 'Det er ikke en automatisk godkendelse:' "$WORK/hjaelp.log"
grep -Fq "Brug: sh $SCRIPT [--sikkerhedskopi] [verdensnavn eller fuld verdenssti]" "$WORK/hjaelp.log"
grep -Fq 'offerbar' "$WORK/hjaelp.log"
run_script > "$WORK/foerste-koersel.log"
grep -q '^Formål:' "$WORK/foerste-koersel.log"
grep -Fq "Dragemod-version: $MOD_SHA" "$WORK/foerste-koersel.log"
grep -Fq 'Kontrollér startdrage, montering, rytterkontakt' "$WORK/foerste-koersel.log"
USER_PATH="$HOME_DIR/.var/app/org.luanti.luanti/.minetest"
WORLD="$USER_PATH/worlds/dragemod"
test ! -d "$USER_PATH/sikkerhedskopier"
test -f "$WORLD/world.mt"
test -f "$WORLD/worldmods/dragemod/init.lua"
test -f "$WORLD/worldmods/dragemod/gait.lua"
test -f "$WORLD/worldmods/dragemod/textures/dragemod_usynlig.png"
test -f "$WORLD/worldmods/dragemod/textures/dragemod_halsbaand.png"
test -f "$WORLD/worldmods/dragemod/models/dragemod_halsbaand.obj"
test -f "$WORLD/worldmods/dragemod/models/dragemod_usynlig.obj"
test -f "$WORLD/worldmods/dragemod_testkreativ/init.lua"
test -f "$WORLD/worldmods/dragemod_testkreativ/mod.conf"
test -f "$USER_PATH/games/voxelibre/game.conf"
grep -q '^load_mod_dragemod = true$' "$WORLD/world.mt"
grep -q '^load_mod_dragemod_testkreativ = true$' "$WORLD/world.mt"
grep -q '^creative_mode = true$' "$WORLD/world.mt"
grep -q 'mcl_gamemode.set_gamemode(joined_player, "creative")' "$WORLD/worldmods/dragemod_testkreativ/init.lua"
grep -q 'minetest.settings:set_bool("mcl_doWeatherCycle", false)' "$WORLD/worldmods/dragemod_testkreativ/init.lua"
grep -q 'mcl_weather.change_weather("none"' "$WORLD/worldmods/dragemod_testkreativ/init.lua"
grep -q '^depends = mcl_gamemode, mcl_weather$' "$WORLD/worldmods/dragemod_testkreativ/mod.conf"
grep -Fq "flatpak run org.luanti.luanti --world $WORLD --go" "$COMMAND_LOG"

sed -i 's/^creative_mode = true$/creative_mode = false/' "$WORLD/world.mt"
run_script > "$WORK/anden-koersel.log"
BACKUP_ROOT="$USER_PATH/sikkerhedskopier"
test ! -d "$BACKUP_ROOT"
grep -Fq 'Offerbar testverden: Sikkerhedskopi springes over som standard.' "$WORK/anden-koersel.log"
test "$(grep -c '^load_mod_dragemod[[:space:]]*=' "$WORLD/world.mt")" -eq 1
test "$(grep -c '^load_mod_dragemod_testkreativ[[:space:]]*=' "$WORLD/world.mt")" -eq 1
test "$(grep -c '^creative_mode[[:space:]]*=' "$WORLD/world.mt")" -eq 1
grep -q '^creative_mode = true$' "$WORLD/world.mt"
test "$(grep -c 'codeload.github.com/VoxeLibre' "$COMMAND_LOG")" -eq 1
test "$(grep -c 'codeload.github.com/storefyr' "$COMMAND_LOG")" -eq 2

sed -i 's/^creative_mode = true$/creative_mode = false/' "$WORLD/world.mt"
run_script --sikkerhedskopi "$WORLD" > "$WORK/sikkerhedskopi.log"
test "$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 1
BACKUP=$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | head -n 1)
test -f "$BACKUP/world.mt"
grep -q '^creative_mode = false$' "$BACKUP/world.mt"
grep -Fq "Sikkerhedskopi færdig: $BACKUP" "$WORK/sikkerhedskopi.log"
grep -q '^creative_mode = true$' "$WORLD/world.mt"

mkdir -p "$USER_PATH/worlds/anden"
cp "$WORLD/world.mt" "$USER_PATH/worlds/anden/world.mt"
set +e
run_script > "$WORK/flere-verdener.log" 2>&1
STATUS=$?
set -e
test "$STATUS" -eq 2
grep -q 'Flere verdener fundet' "$WORK/flere-verdener.log"
test "$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 1

set +e
run_script findes-ikke > "$WORK/manglende-verden.log" 2>&1
STATUS=$?
set -e
test "$STATUS" -eq 1
grep -q 'Verdenen blev ikke fundet' "$WORK/manglende-verden.log"
test "$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 1

export FLATPAK_RUNNING=1
run_script "$WORLD" > "$WORK/automatisk-lukning.log" 2>&1
unset FLATPAK_RUNNING
grep -q 'Luanti kører og lukkes før ændringer af verdenen' "$WORK/automatisk-lukning.log"
grep -q '^flatpak kill org.luanti.luanti$' "$COMMAND_LOG"
grep -Fq "flatpak run org.luanti.luanti --world $WORLD --go" "$COMMAND_LOG"

rm -f "$COMMAND_LOG.luanti-stopped"
sed -i 's/^creative_mode = true$/creative_mode = false/' "$WORLD/world.mt"
BACKUP_COUNT_BEFORE=$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | wc -l)
export FLATPAK_RUNNING=1
export FLATPAK_STAYS_RUNNING=1
set +e
run_script "$WORLD" > "$WORK/lukningstidsgrænse.log" 2>&1
STATUS=$?
set -e
unset FLATPAK_RUNNING FLATPAK_STAYS_RUNNING
test "$STATUS" -eq 1
grep -q 'Luanti kunne ikke lukkes automatisk inden for 10 sekunder' "$WORK/lukningstidsgrænse.log"
grep -q '^creative_mode = false$' "$WORLD/world.mt"
test "$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq "$BACKUP_COUNT_BEFORE"

export MOCK_CURL_FAIL=1
set +e
run_script --sikkerhedskopi "$WORLD" > "$WORK/downloadfejl.log" 2>&1
STATUS=$?
set -e
unset MOCK_CURL_FAIL
test "$STATUS" -eq 1
grep -q 'Download af dragemodifikationen fejlede' "$WORK/downloadfejl.log"
grep -q 'Sikkerhedskopien er bevaret:' "$WORK/downloadfejl.log"

printf 'Test af dragemodifikation til VoxeLibre på Fedora Silverblue bestod alle mock-afprøvninger\n'
