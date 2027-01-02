#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
WORK=$(mktemp -d /tmp/dragemod-integration-XXXXXX)
SERVER_PID=
CLIENT_PID=
LOG=
OUTPUT=
CLIENT_LOG=
CLIENT_OUTPUT=

show_phase_logs() {
	for FILE in "$OUTPUT" "$LOG" "$CLIENT_OUTPUT" "$CLIENT_LOG"; do
		if [ -n "$FILE" ] && [ -f "$FILE" ]; then
			printf '\n--- Fejllog: %s ---\n' "${FILE##*/}"
			tail -n 200 "$FILE"
		fi
	done
}

cleanup() {
	STATUS=$?
	trap - EXIT
	set +e
	if [ -n "$CLIENT_PID" ] && kill -0 "$CLIENT_PID" 2>/dev/null; then
		kill -TERM -- "-$CLIENT_PID" 2>/dev/null
		kill -TERM "$CLIENT_PID" 2>/dev/null
		wait "$CLIENT_PID" 2>/dev/null
	fi
	if [ -n "$SERVER_PID" ] && kill -0 "$SERVER_PID" 2>/dev/null; then
		kill -TERM "$SERVER_PID" 2>/dev/null
		wait "$SERVER_PID" 2>/dev/null
	fi
	if [ "$STATUS" -ne 0 ]; then
		show_phase_logs
		printf 'Midlertidige testfiler bevaret efter fejl: %s\n' "$WORK"
	elif [ "${DRAGEMOD_KEEP_TEMP:-0}" = "1" ]; then
		printf 'Midlertidige testfiler: %s\n' "$WORK"
	else
		rm -rf "$WORK"
	fi
	exit "$STATUS"
}
trap cleanup EXIT

LUANTI_RELEASE='5.18.1-3%402026-12-22_1797965708'
VOXELIBRE_SHA=4492ce6ff8d856daa4567abe2ea689f4e7a39842
VOXELIBRE_ARCHIVE_SHA256=3ed8ba7e8e961506de03b32cf5d8064819fe1da5cac145040596caecb9fbae98

case "$(uname -m)" in
	x86_64)
		LUANTI_ASSET=Luanti-5.18.1-3-anylinux-x86_64.AppImage
		LUANTI_SHA256=fe03cd804578c6b4de348b88e6241df5e130909929c527f40fc1e652a8d85553
		;;
	aarch64|arm64)
		LUANTI_ASSET=Luanti-5.18.1-3-anylinux-aarch64.AppImage
		LUANTI_SHA256=a9400f457091c05cb064b855d6959a9efe816233d95a9688a1878511591dec4c
		;;
	*)
		printf 'Uunderstøttet arkitektur: %s\n' "$(uname -m)" >&2
		exit 1
		;;
esac

CLIENT_MODE=${DRAGEMOD_TEST_CLIENT:-auto}
if [ "$CLIENT_MODE" = "auto" ]; then
	if command -v xvfb-run >/dev/null 2>&1; then
		CLIENT_MODE=1
	else
		CLIENT_MODE=0
	fi
fi
if [ "$CLIENT_MODE" != "0" ] && [ "$CLIENT_MODE" != "1" ]; then
	printf 'DRAGEMOD_TEST_CLIENT skal være 0, 1 eller auto\n' >&2
	exit 2
fi
if [ "$CLIENT_MODE" = "1" ] && ! command -v xvfb-run >/dev/null 2>&1; then
	printf 'Klienttesten kræver xvfb-run og xauth\n' >&2
	exit 1
fi

RELOGIN_DISTANCE=${DRAGEMOD_TEST_RELOGIN_DISTANCE:-0}
case "$RELOGIN_DISTANCE" in
	''|*[!0-9]*)
		printf 'DRAGEMOD_TEST_RELOGIN_DISTANCE skal være et ikke-negativt heltal\n' >&2
		exit 2
		;;
esac
UPGRADE_FROM=${DRAGEMOD_TEST_UPGRADE_FROM:-}
if [ -n "$UPGRADE_FROM" ]; then
	if ! printf '%s' "$UPGRADE_FROM" | grep -Eq '^[0-9a-f]{40}$'; then
		printf 'DRAGEMOD_TEST_UPGRADE_FROM skal være en fuld commit-SHA\n' >&2
		exit 2
	fi
fi

FREQUENCY=${DRAGEMOD_TEST_FREQUENCY:-normal}
case "$FREQUENCY" in
	ingen|fra) DEFAULT_CHANCE=0 ;;
	sjaelden) DEFAULT_CHANCE=60 ;;
	normal) DEFAULT_CHANCE=120 ;;
	hyppig) DEFAULT_CHANCE=240 ;;
	overbefolket) DEFAULT_CHANCE=480 ;;
	*)
		printf 'DRAGEMOD_TEST_FREQUENCY skal være ingen, sjaelden, normal, hyppig eller overbefolket\n' >&2
		exit 2
		;;
esac
EXPECTED_CHANCE=${DRAGEMOD_TEST_EXPECTED_CHANCE:-$DEFAULT_CHANCE}
POPULATION_CAP=${DRAGEMOD_TEST_POPULATION_CAP:-0}
case "$EXPECTED_CHANCE" in
	''|*[!0-9]*)
		printf 'DRAGEMOD_TEST_EXPECTED_CHANCE skal være et ikke-negativt heltal\n' >&2
		exit 2
		;;
esac
case "$POPULATION_CAP" in
	''|*[!0-9]*)
		printf 'DRAGEMOD_TEST_POPULATION_CAP skal være et heltal fra 0 til 1000\n' >&2
		exit 2
		;;
esac
if [ "$POPULATION_CAP" -gt 1000 ]; then
	printf 'DRAGEMOD_TEST_POPULATION_CAP skal være et heltal fra 0 til 1000\n' >&2
	exit 2
fi
LEGACY_SPAWN_OVERRIDE=
if [ -n "$UPGRADE_FROM" ]; then
	FREQUENCY=ingen
	LEGACY_SPAWN_OVERRIDE='dragemod:drage = 0,1'
	EXPECTED_CHANCE=0
fi

CACHE=${DRAGEMOD_CACHE:-$WORK}
mkdir -p "$CACHE"
APPIMAGE="$CACHE/$LUANTI_ASSET"
ARCHIVE="$CACHE/voxelibre-$VOXELIBRE_SHA.tar.gz"
if [ ! -f "$APPIMAGE" ]; then
	curl -fsSL "https://github.com/pkgforge-dev/Luanti-AppImage/releases/download/$LUANTI_RELEASE/$LUANTI_ASSET" -o "$APPIMAGE"
fi
printf '%s  %s\n' "$LUANTI_SHA256" "$APPIMAGE" | sha256sum -c -
if [ ! -f "$ARCHIVE" ]; then
	curl -fsSL "https://codeload.github.com/VoxeLibre/VoxeLibre/tar.gz/$VOXELIBRE_SHA" -o "$ARCHIVE"
fi
printf '%s  %s\n' "$VOXELIBRE_ARCHIVE_SHA256" "$ARCHIVE" | sha256sum -c -

mkdir -p "$WORK/appimage" "$WORK/home/.minetest/games" "$WORK/home" "$WORK/xdg"
chmod 700 "$WORK/xdg"
ln -s .minetest "$WORK/home/.luanti"
chmod +x "$APPIMAGE"
cd "$WORK/appimage"
"$APPIMAGE" --appimage-extract >/dev/null
LUANTI="$WORK/appimage/squashfs-root/AppRun"
cd "$ROOT"
tar -xzf "$ARCHIVE" -C "$WORK/home/.minetest/games"
mv "$WORK/home/.minetest/games/VoxeLibre-$VOXELIBRE_SHA" "$WORK/home/.minetest/games/voxelibre"

WORLD="$WORK/world"
copy_current_production() {
	rm -rf "$WORLD/worldmods/dragemod"
	mkdir -p "$WORLD/worldmods/dragemod"
	cp "$ROOT/init.lua" "$ROOT/movement.lua" "$ROOT/gait.lua" "$ROOT/spawn.lua" "$ROOT/mod.conf" "$ROOT/settingtypes.txt" "$WORLD/worldmods/dragemod/"
	cp -R "$ROOT/locale" "$ROOT/textures" "$ROOT/models" "$WORLD/worldmods/dragemod/"
}
copy_current_production
if [ -n "$UPGRADE_FROM" ]; then
	rm -rf "$WORLD/worldmods/dragemod"
	mkdir -p "$WORLD/worldmods/dragemod"
	if git -C "$ROOT" cat-file -e "${UPGRADE_FROM}^{commit}" 2>/dev/null; then
		git -C "$ROOT" archive --format=tar --output="$WORK/upgrade.tar" "$UPGRADE_FROM" -- init.lua movement.lua gait.lua mod.conf locale textures models
		tar -xf "$WORK/upgrade.tar" -C "$WORLD/worldmods/dragemod"
		for FILE in spawn.lua settingtypes.txt; do
			if git -C "$ROOT" cat-file -e "${UPGRADE_FROM}:${FILE}" 2>/dev/null; then
				git -C "$ROOT" show "${UPGRADE_FROM}:${FILE}" > "$WORLD/worldmods/dragemod/$FILE"
			fi
		done
	else
		for FILE in init.lua movement.lua gait.lua mod.conf locale/dragemod.dk.tr locale/template.txt models/dragemod_halsbaand.obj models/dragemod_usynlig.obj textures/dragemod_halsbaand.png textures/dragemod_usynlig.png; do
			mkdir -p "$WORLD/worldmods/dragemod/$(dirname "$FILE")"
			curl -fsSL "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/$UPGRADE_FROM/$FILE" -o "$WORLD/worldmods/dragemod/$FILE"
		done
		for FILE in spawn.lua settingtypes.txt; do
			HTTP_STATUS=$(curl -sS -o "$WORLD/worldmods/dragemod/$FILE" -w '%{http_code}' "https://raw.githubusercontent.com/storefyr/Dragemodifikation-til-Voxelibre/$UPGRADE_FROM/$FILE")
			if [ "$HTTP_STATUS" = '404' ]; then
				rm -f "$WORLD/worldmods/dragemod/$FILE"
			elif [ "$HTTP_STATUS" != '200' ]; then
				printf 'Kunne ikke hente %s fra %s: HTTP %s\n' "$FILE" "$UPGRADE_FROM" "$HTTP_STATUS" >&2
				exit 1
			fi
		done
	fi
	printf 'Første session bruger opgraderingsgrundlag %s\n' "$UPGRADE_FROM"
fi
cp -R "$ROOT/tests/integration/worldmods/dragemod_integrationtest" "$WORLD/worldmods/"
cp -R "$ROOT/tests/integration/worldmods/dragemod_testkreativ" "$WORLD/worldmods/"

cat > "$WORLD/world.mt" <<'__WORLD_MT__'
gameid = voxelibre
creative_mode = true
backend = sqlite3
player_backend = sqlite3
auth_backend = sqlite3
mod_storage_backend = sqlite3
load_mod_dragemod = true
load_mod_dragemod_integrationtest = true
load_mod_dragemod_testkreativ = true
__WORLD_MT__

cat > "$WORLD/map_meta.txt" <<'__MAP_META__'
seed = 3073589164373077028
[end_of_params]
__MAP_META__

PORT=$(python3 - <<'PY'
import socket
sock = socket.socket()
sock.bind(('127.0.0.1', 0))
print(sock.getsockname()[1])
sock.close()
PY
)

EXPECTED_MESH=dragemod_drage.b3d
EXPECTED_TEXTURE=dragemod_drage.png
if [ -n "$UPGRADE_FROM" ]; then
	EXPECTED_MESH=
	EXPECTED_TEXTURE=
fi
CONFIG="$WORK/minetest.conf"
cat > "$CONFIG" <<__MINETEST_CONF__
bind_address = 127.0.0.1
port = $PORT
server_announce = false
enable_remote_media_server = false
enable_player_register = true
creative_mode = true
default_privs = interact, shout
mobs_spawn = false
$LEGACY_SPAWN_OVERRIDE
dragemod_fremkomst = $FREQUENCY
dragemod_bestandloft = $POPULATION_CAP
dragemod_startdrage = true
dragemod_test_expected_chance = $EXPECTED_CHANCE
dragemod_test_expected_cap = $POPULATION_CAP
dragemod_test_client = $CLIENT_MODE
dragemod_test_relogin_distance = $RELOGIN_DISTANCE
dragemod_test_expected_mesh = $EXPECTED_MESH
dragemod_test_expected_texture = $EXPECTED_TEXTURE
__MINETEST_CONF__

PASSWORD_FILE="$WORK/client-password"
python3 - <<PY > "$PASSWORD_FILE"
import secrets
print(secrets.token_hex(24))
PY
chmod 600 "$PASSWORD_FILE"
CLIENT_CONFIG="$WORK/client.conf"
cat > "$CLIENT_CONFIG" <<'__CLIENT_CONF__'
enable_sound = false
screen_w = 640
screen_h = 480
fullscreen = false
__CLIENT_CONF__

run_phase() {
	PHASE=$1
	LOG="$WORK/luanti-$PHASE.log"
	OUTPUT="$WORK/luanti-$PHASE-output.log"
	CLIENT_LOG="$WORK/client-$PHASE.log"
	CLIENT_OUTPUT="$WORK/client-$PHASE-output.log"
	STATUS=0
	printf '%s\n' "--- Integrationssession $PHASE ---"

	if [ "$CLIENT_MODE" = "0" ]; then
		set +e
		HOME="$WORK/home" timeout 120 "$LUANTI" --server --world "$WORLD" --config "$CONFIG" --gameid voxelibre --logfile "$LOG" > "$OUTPUT" 2>&1
		STATUS=$?
		set -e
	else
		HOME="$WORK/home" "$LUANTI" --server --world "$WORLD" --config "$CONFIG" --gameid voxelibre --logfile "$LOG" > "$OUTPUT" 2>&1 &
		SERVER_PID=$!
		READY=0
		for _ in $(seq 1 90); do
			if grep -q 'DRAGEMOD_INTEGRATION_SERVER_OK' "$OUTPUT" 2>/dev/null; then
				READY=1
				break
			fi
			if ! kill -0 "$SERVER_PID" 2>/dev/null; then
				break
			fi
			sleep 1
		done
		if [ "$READY" -ne 1 ]; then
			printf 'Serveren blev ikke klar til klienttesten\n' >&2
			exit 1
		fi

		HOME="$WORK/home" XDG_RUNTIME_DIR="$WORK/xdg" LIBGL_ALWAYS_SOFTWARE=1 setsid timeout 150 xvfb-run -a -s '-screen 0 640x480x24' "$LUANTI" --address 127.0.0.1 --port "$PORT" --name dragemodtest --password-file "$PASSWORD_FILE" --gameid voxelibre --go --config "$CLIENT_CONFIG" --logfile "$CLIENT_LOG" > "$CLIENT_OUTPUT" 2>&1 &
		CLIENT_PID=$!
		CLIENT_STOPPED=0
		for _ in $(seq 1 150); do
			if ! kill -0 "$SERVER_PID" 2>/dev/null; then
				break
			fi
			if ! kill -0 "$CLIENT_PID" 2>/dev/null; then
				CLIENT_STOPPED=1
				break
			fi
			sleep 1
		done
		if kill -0 "$SERVER_PID" 2>/dev/null; then
			for _ in $(seq 1 15); do
				if ! kill -0 "$SERVER_PID" 2>/dev/null; then
					break
				fi
				sleep 1
			done
		fi
		if kill -0 "$SERVER_PID" 2>/dev/null; then
			if [ "$CLIENT_STOPPED" = "1" ]; then
				printf 'Klienten afsluttede, men serveren nåede ikke afslutning inden fristen\n' >&2
			else
				printf 'Klienttesten nåede ikke afslutning inden tidsgrænsen\n' >&2
			fi
			exit 1
		fi
		set +e
		wait "$SERVER_PID"
		STATUS=$?
		set -e
		SERVER_PID=
		if kill -0 "$CLIENT_PID" 2>/dev/null; then
			kill -TERM -- "-$CLIENT_PID" 2>/dev/null || true
			kill -TERM "$CLIENT_PID" 2>/dev/null || true
		fi
		set +e
		wait "$CLIENT_PID"
		set -e
		CLIENT_PID=
	fi

	cat "$OUTPUT"
	if [ ! -s "$OUTPUT" ] && [ -f "$LOG" ]; then
		cat "$LOG"
	fi
	if [ -f "$CLIENT_OUTPUT" ]; then
		cat "$CLIENT_OUTPUT"
	fi
	if [ -f "$CLIENT_LOG" ] && grep -q 'Could not load mesh' "$CLIENT_LOG"; then
		printf 'Klienten kunne ikke indlæse en mesh\n' >&2
		return 1
	fi
	if [ -f "$CLIENT_LOG" ] && grep -q 'Tried to change animation of mesh dragemod_usynlig.obj' "$CLIENT_LOG"; then
		printf 'Styreentiteten forsøgte at animere den animationsløse mesh\n' >&2
		return 1
	fi
	if [ "$STATUS" -ne 0 ]; then
		printf 'Luanti afsluttede med status %s\n' "$STATUS" >&2
		return "$STATUS"
	fi
	if ! grep -q 'DRAGEMOD_INTEGRATION_OK:' "$OUTPUT" && ! grep -q 'DRAGEMOD_INTEGRATION_OK:' "$LOG"; then
		printf 'Integrationstesten bekræftede ikke succes i session %s\n' "$PHASE" >&2
		return 1
	fi
}

run_phase 1
if [ -n "$UPGRADE_FROM" ]; then
	copy_current_production
	sed -i 's/^dragemod_test_expected_mesh[[:space:]]*=.*/dragemod_test_expected_mesh = dragemod_drage.b3d/' "$CONFIG"
	sed -i 's/^dragemod_test_expected_texture[[:space:]]*=.*/dragemod_test_expected_texture = dragemod_drage.png/' "$CONFIG"
fi
run_phase 2
if [ "$CLIENT_MODE" = "1" ]; then
	printf 'VoxeLibre-integrationstest af gang, svømning, flyvning og halsbånd med automatisk klient bestået\n'
else
	printf 'VoxeLibre-integrationstest af gang, svømning, flyvning og halsbånd med to serversessioner bestået\n'
fi
