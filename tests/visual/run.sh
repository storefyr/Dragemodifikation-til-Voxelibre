#!/bin/sh
set -eu
umask 077

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
WORK=$(mktemp -d /tmp/dragemod-visual-XXXXXX)
SERVER_PID=

cleanup() {
	STATUS=$?
	trap - EXIT
	set +e
	if [ -n "$SERVER_PID" ] && kill -0 "$SERVER_PID" 2>/dev/null; then
		kill -TERM "$SERVER_PID" 2>/dev/null
		wait "$SERVER_PID" 2>/dev/null
	fi
	if [ "${DRAGEMOD_KEEP_TEMP:-0}" = "1" ]; then
		printf 'Midlertidige visuelle testfiler: %s\n' "$WORK"
	else
		rm -rf "$WORK"
	fi
	exit "$STATUS"
}
trap cleanup EXIT HUP INT TERM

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

for COMMAND in curl python3 sha256sum xdotool xvfb-run; do
	if ! command -v "$COMMAND" >/dev/null 2>&1; then
		printf 'Det visuelle værktøj mangler %s\n' "$COMMAND" >&2
		exit 1
	fi
done

CACHE=${DRAGEMOD_CACHE:-$WORK/cache}
OUTPUT=${DRAGEMOD_VISUAL_OUTPUT:-$WORK/screenshots}
MOTION=${DRAGEMOD_VISUAL_MOTION:-0}
IDLE=${DRAGEMOD_VISUAL_IDLE:-0}
SADDLE=${DRAGEMOD_VISUAL_SADDLE:-0}
FLIGHT=${DRAGEMOD_VISUAL_FLIGHT:-0}
YAW=${DRAGEMOD_VISUAL_YAW:-0}
RIDE=${DRAGEMOD_VISUAL_RIDE:-0}
RIDE_FLIGHT=${DRAGEMOD_VISUAL_RIDE_FLIGHT:-0}
CAMERA_MODE=${DRAGEMOD_VISUAL_CAMERA_MODE:-third}
LOOK_HORIZONTAL=${DRAGEMOD_VISUAL_LOOK_HORIZONTAL:-}
LOOK_VERTICAL=${DRAGEMOD_VISUAL_LOOK_VERTICAL:-}
CAMERA_Z=${DRAGEMOD_VISUAL_CAMERA_Z:-}
CAMERA_Y=${DRAGEMOD_VISUAL_CAMERA_Y:-}
FOV_MULTIPLIER=${DRAGEMOD_VISUAL_FOV_MULTIPLIER:-}
EXPECTED_FOV_MULTIPLIER=${DRAGEMOD_VISUAL_EXPECT_FOV_MULTIPLIER:-0}
EXPECTED_CAMERA_Z=${DRAGEMOD_VISUAL_EXPECT_CAMERA_Z:--5}
EXPECTED_CAMERA_Y=${DRAGEMOD_VISUAL_EXPECT_CAMERA_Y:-0}
LIGHT_MODE=${DRAGEMOD_VISUAL_LIGHT_MODE:-full}
CONTROLLER_MODE=${DRAGEMOD_VISUAL_CONTROLLER_MODE:-mesh_empty}
VIEWS=${DRAGEMOD_VISUAL_VIEWS:-side front threequarter}
PHASES=${DRAGEMOD_VISUAL_PHASES-0 16 32 48 64 80 96 112}
WING_PAIR=${DRAGEMOD_VISUAL_WING_PAIR:-}
COLLAR_SCALES=${DRAGEMOD_VISUAL_COLLAR_SCALES:-}
case "$IDLE" in
0|1) ;;
*)
	printf 'DRAGEMOD_VISUAL_IDLE skal være 0 eller 1\n' >&2
	exit 2
	;;
esac
if [ "$IDLE" = "1" ] && { [ "$MOTION" = "1" ] || [ "$FLIGHT" = "1" ] || [ "$YAW" = "1" ] || [ "$RIDE" = "1" ] || [ "$RIDE_FLIGHT" = "1" ] || [ -n "$COLLAR_SCALES" ]; }; then
	printf 'DRAGEMOD_VISUAL_IDLE kan ikke kombineres med andre visuelle serier\n' >&2
	exit 2
fi
if [ -z "$VIEWS" ]; then
	printf 'DRAGEMOD_VISUAL_VIEWS skal angive mindst ét kamera\n' >&2
	exit 2
fi
VIEW_COUNT=0
for VIEW in $VIEWS; do
	VIEW_COUNT=$((VIEW_COUNT + 1))
	case "$VIEW" in
	side|front|threequarter|rear) ;;
	*)
		printf 'Ukendt visuelt kamera: %s\n' "$VIEW" >&2
		exit 2
		;;
	esac
done
for PHASE in $PHASES; do
	case "$PHASE" in
	''|*[!0-9]*)
		printf 'Ugyldig visuel gangfase: %s\n' "$PHASE" >&2
		exit 2
		;;
	esac
	if [ "$PHASE" -gt 127 ]; then
		printf 'Visuel gangfase over 127: %s\n' "$PHASE" >&2
		exit 2
	fi
done
case "$WING_PAIR" in
''|[A-E]/[A-E]) ;;
*)
	printf 'DRAGEMOD_VISUAL_WING_PAIR skal have formen A/E\n' >&2
	exit 2
	;;
esac
if [ -n "$COLLAR_SCALES" ]; then
	if [ "$MOTION" = "1" ] || [ "$FLIGHT" = "1" ] || [ "$YAW" = "1" ] || [ "$RIDE" = "1" ] || [ "$RIDE_FLIGHT" = "1" ] || [ "$VIEW_COUNT" -ne 1 ] || [ -n "$PHASES" ]; then
		printf 'Halsbåndsserien kræver præcist ét kamera uden gangfaser eller andre visuelle serier\n' >&2
		exit 2
	fi
	SCALE_COUNT=0
	for SCALE in $COLLAR_SCALES; do
		SCALE_COUNT=$((SCALE_COUNT + 1))
		case "$SCALE" in
		''|*[!0-9.]*|*.*.*)
			printf 'Ugyldig halsbåndsskala: %s\n' "$SCALE" >&2
			exit 2
			;;
		esac
		if ! python3 -c 'import math, sys; value = float(sys.argv[1]); sys.exit(0 if math.isfinite(value) and value > 0 else 1)' "$SCALE" >/dev/null 2>&1; then
			printf 'Ugyldig halsbåndsskala: %s\n' "$SCALE" >&2
			exit 2
		fi
	done
	if [ "$SCALE_COUNT" -gt 4 ]; then
		printf 'Halsbåndsserien tillader højst fire skalaer\n' >&2
		exit 2
	fi
fi
case "$LIGHT_MODE" in
	full|unshaded|glow|production|glow[0-9]|glow1[0-4]|unshaded[0-9]|unshaded1[0-4]) ;;
	*)
		printf 'DRAGEMOD_VISUAL_LIGHT_MODE skal være full, unshaded, glow, et numerisk lysniveau eller production\n' >&2
		exit 2
		;;
esac
case "$CONTROLLER_MODE" in
	mesh|mesh_empty|sprite|hidden) ;;
	*)
		printf 'DRAGEMOD_VISUAL_CONTROLLER_MODE skal være mesh, mesh_empty, sprite eller hidden\n' >&2
		exit 2
		;;
esac
case "$CAMERA_MODE" in
	first|third|third_front) ;;
	*)
		printf 'DRAGEMOD_VISUAL_CAMERA_MODE skal være first, third eller third_front\n' >&2
		exit 2
		;;
esac
if [ -d "$OUTPUT" ] && [ -n "$(find "$OUTPUT" -mindepth 1 -print -quit)" ]; then
	printf 'Outputmappen er ikke tom: %s\n' "$OUTPUT" >&2
	exit 1
fi
mkdir -p "$CACHE" "$OUTPUT" "$WORK/appimage" "$WORK/home/.minetest/games" "$WORK/home/.minetest/screenshots" "$WORK/xdg"
chmod 700 "$WORK/xdg"
ln -s .minetest "$WORK/home/.luanti"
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
chmod +x "$APPIMAGE"
cd "$WORK/appimage"
"$APPIMAGE" --appimage-extract >/dev/null
LUANTI="$WORK/appimage/squashfs-root/AppRun"
cd "$ROOT"
tar -xzf "$ARCHIVE" -C "$WORK/home/.minetest/games"
mv "$WORK/home/.minetest/games/VoxeLibre-$VOXELIBRE_SHA" "$WORK/home/.minetest/games/voxelibre"

WORLD="$WORK/world"
mkdir -p "$WORLD/worldmods/dragemod"
cp "$ROOT/init.lua" "$ROOT/movement.lua" "$ROOT/gait.lua" "$ROOT/spawn.lua" "$ROOT/mod.conf" "$ROOT/settingtypes.txt" "$WORLD/worldmods/dragemod/"
cp -R "$ROOT/locale" "$ROOT/textures" "$ROOT/models" "$WORLD/worldmods/dragemod/"
cp -R "$ROOT/tests/visual/worldmods/dragemod_visualtest" "$WORLD/worldmods/"
cp -R "$ROOT/tests/integration/worldmods/dragemod_testkreativ" "$WORLD/worldmods/"

cat > "$WORLD/world.mt" <<'__WORLD_MT__'
gameid = voxelibre
creative_mode = true
backend = sqlite3
player_backend = sqlite3
auth_backend = sqlite3
mod_storage_backend = sqlite3
load_mod_dragemod = true
load_mod_dragemod_visualtest = true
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

CONFIG="$WORK/minetest.conf"
cat > "$CONFIG" <<__MINETEST_CONF__
bind_address = 127.0.0.1
port = $PORT
server_announce = false
enable_remote_media_server = false
enable_player_register = true
creative_mode = true
default_privs = interact, shout
active_object_send_range_blocks = 64
dragemod:drage = 0,1
dragemod_startdrage = false
__MINETEST_CONF__
if [ "$MOTION" = "1" ]; then
	printf 'dragemod_visual_motion = true\n' >> "$CONFIG"
fi
if [ "$IDLE" = "1" ]; then
	printf 'dragemod_visual_idle = true\n' >> "$CONFIG"
fi
if [ "$SADDLE" = "1" ]; then
	printf 'dragemod_visual_saddle = true\n' >> "$CONFIG"
fi
if [ "$FLIGHT" = "1" ]; then
	printf 'dragemod_visual_flight = true\n' >> "$CONFIG"
fi
if [ "$YAW" = "1" ]; then
	printf 'dragemod_visual_yaw = true\n' >> "$CONFIG"
fi
if [ "$RIDE" = "1" ] || [ "$RIDE_FLIGHT" = "1" ]; then
	printf 'dragemod_visual_ride = true\n' >> "$CONFIG"
	printf 'dragemod_visual_camera_mode = %s\n' "$CAMERA_MODE" >> "$CONFIG"
	if [ -n "$LOOK_HORIZONTAL" ]; then
		printf 'dragemod_visual_look_horizontal = %s\n' "$LOOK_HORIZONTAL" >> "$CONFIG"
	fi
	if [ -n "$LOOK_VERTICAL" ]; then
		printf 'dragemod_visual_look_vertical = %s\n' "$LOOK_VERTICAL" >> "$CONFIG"
	fi
	if [ "$RIDE_FLIGHT" = "1" ]; then
		printf 'dragemod_visual_flight = true\n' >> "$CONFIG"
		printf 'dragemod_visual_ride_flight = true\n' >> "$CONFIG"
	fi
	if [ -n "$CAMERA_Z" ]; then
		printf 'dragemod_visual_camera_z = %s\n' "$CAMERA_Z" >> "$CONFIG"
	fi
	if [ -n "$CAMERA_Y" ]; then
		printf 'dragemod_visual_camera_y = %s\n' "$CAMERA_Y" >> "$CONFIG"
	fi
	if [ -n "$FOV_MULTIPLIER" ]; then
		printf 'dragemod_visual_fov_multiplier = %s\n' "$FOV_MULTIPLIER" >> "$CONFIG"
	fi
fi
printf 'dragemod_visual_light_mode = %s\n' "$LIGHT_MODE" >> "$CONFIG"
printf 'dragemod_visual_controller_mode = %s\n' "$CONTROLLER_MODE" >> "$CONFIG"
printf 'dragemod_visual_views = %s\n' "$VIEWS" >> "$CONFIG"
printf 'dragemod_visual_phases = %s\n' "$PHASES" >> "$CONFIG"
if [ -n "$WING_PAIR" ]; then
	printf 'dragemod_visual_wing_pair = %s\n' "$WING_PAIR" >> "$CONFIG"
fi
if [ -n "$COLLAR_SCALES" ]; then
	printf 'dragemod_visual_collar_scales = %s\n' "$COLLAR_SCALES" >> "$CONFIG"
fi

PASSWORD_FILE="$WORK/client-password"
python3 - <<PY > "$PASSWORD_FILE"
import secrets
print(secrets.token_hex(24))
PY
chmod 600 "$PASSWORD_FILE"
CLIENT_CONFIG="$WORK/client.conf"
cat > "$CLIENT_CONFIG" <<'__CLIENT_CONF__'
enable_sound = false
screen_w = 960
screen_h = 720
fullscreen = false
pause_on_lost_focus = false
__CLIENT_CONF__

cat > "$WORK/client.sh" <<'__VISUAL_CLIENT__'
#!/bin/sh
set -eu

HOME="$VISUAL_HOME"
XDG_RUNTIME_DIR="$WORK/xdg"
LIBGL_ALWAYS_SOFTWARE=1
export HOME XDG_RUNTIME_DIR LIBGL_ALWAYS_SOFTWARE
SERVER_OUTPUT="$WORK/server-output.log"
CLIENT_OUTPUT="$WORK/client-output.log"
"$LUANTI" --address 127.0.0.1 --port "$PORT" --name visual --password-file "$PASSWORD_FILE" --gameid voxelibre --go --config "$CLIENT_CONFIG" --logfile "$WORK/client.log" > "$CLIENT_OUTPUT" 2>&1 &
CLIENT_PID=$!
cleanup_client() {
	STATUS=$?
	trap - EXIT
	set +e
	if kill -0 "$CLIENT_PID" 2>/dev/null; then
		kill -TERM "$CLIENT_PID" 2>/dev/null
		wait "$CLIENT_PID" 2>/dev/null
	fi
	exit "$STATUS"
}
trap cleanup_client EXIT HUP INT TERM

WINDOW=
for _ in $(seq 1 240); do
	if grep -q 'DRAGEMOD_VISUAL_READY' "$SERVER_OUTPUT" 2>/dev/null; then
		WINDOW=$(xdotool search --onlyvisible --class luanti 2>/dev/null | head -1 || true)
		if [ -n "$WINDOW" ]; then
			break
		fi
	fi
	if ! kill -0 "$CLIENT_PID" 2>/dev/null; then
		break
	fi
	sleep 1
done
if [ -z "$WINDOW" ]; then
	printf 'Klientvinduet blev ikke klar\n' >&2
	cat "$CLIENT_OUTPUT" >&2
	cat "$SERVER_OUTPUT" >&2
	exit 1
fi
xdotool windowfocus --sync "$WINDOW"
xdotool windowraise "$WINDOW"
printf 'Klientvindue: %s\n' "$WINDOW"
xdotool getwindowgeometry "$WINDOW"

wait_for_marker() {
	MARKER=$1
	for _ in $(seq 1 160); do
		if grep -q "$MARKER" "$SERVER_OUTPUT" 2>/dev/null; then
			sleep 1
			return
		fi
		sleep 0.25
	done
	printf 'Markøren %s nåede ikke serverloggen\n' "$MARKER" >&2
	cat "$CLIENT_OUTPUT" >&2
	cat "$SERVER_OUTPUT" >&2
	exit 1
}

png_complete() {
	python3 -c 'import pathlib, sys; sys.exit(pathlib.Path(sys.argv[1]).read_bytes()[-12:] != bytes.fromhex("0000000049454e44ae426082"))' "$1"
}

capture() {
	NAME=$1
	MARKER_FILE="$WORK/capture-$NAME"
	touch "$MARKER_FILE"
	xdotool key F12
	SCREENSHOT=
	for _ in $(seq 1 80); do
		SCREENSHOT=$(find "$VISUAL_HOME/.minetest/screenshots" -type f -name '*.png' -newer "$MARKER_FILE" 2>/dev/null | head -1 || true)
		if [ -n "$SCREENSHOT" ] && png_complete "$SCREENSHOT"; then
			break
		fi
		SCREENSHOT=
		sleep 0.25
	done
	if [ -z "$SCREENSHOT" ]; then
		printf 'Screenshot %s blev ikke færdigskrevet\n' "$NAME" >&2
		cat "$CLIENT_OUTPUT" >&2
		exit 1
	fi
	cp "$SCREENSHOT" "$OUTPUT/$NAME.png"
	if ! png_complete "$OUTPUT/$NAME.png"; then
		printf 'Screenshot %s blev kopieret ufuldstændigt\n' "$NAME" >&2
		exit 1
	fi
	printf 'Screenshot: %s\n' "$OUTPUT/$NAME.png"
}

capture_view() {
	VIEW=$1
	NAME_PREFIX=$2
	case "$VIEW" in
	side)
		MARKER_PREFIX='DRAGEMOD_VISUAL_'
		;;
	front)
		MARKER_PREFIX='DRAGEMOD_VISUAL_FRONT_'
		;;
	threequarter)
		MARKER_PREFIX='DRAGEMOD_VISUAL_THREEQUARTER_'
		;;
	rear)
		MARKER_PREFIX='DRAGEMOD_VISUAL_REAR_'
		;;
	esac
	wait_for_marker "${MARKER_PREFIX}NEUTRAL"
	capture "${NAME_PREFIX}neutral"
	for PHASE in $PHASES; do
		wait_for_marker "${MARKER_PREFIX}PHASE_$PHASE"
		capture "${NAME_PREFIX}phase-$(printf '%02d' "$PHASE")"
	done
}

capture_flight_view() {
	VIEW=$1
	case "$VIEW" in
	side)
		MARKER_PREFIX='DRAGEMOD_FLIGHT_SIDE_FRAME_'
		NAME_PREFIX='flight-side-'
		;;
	front)
		MARKER_PREFIX='DRAGEMOD_FLIGHT_FRONT_FRAME_'
		NAME_PREFIX='flight-front-'
		;;
	threequarter)
		MARKER_PREFIX='DRAGEMOD_FLIGHT_THREEQUARTER_FRAME_'
		NAME_PREFIX='flight-threequarter-'
		;;
	esac
	for FRAME in 00 04 05 06 10 12 15 16 20; do
		wait_for_marker "${MARKER_PREFIX}${FRAME}"
		capture "${NAME_PREFIX}${FRAME}"
	done
}

if [ -n "$COLLAR_SCALES" ]; then
	INDEX=1
	for SCALE in $COLLAR_SCALES; do
		wait_for_marker "DRAGEMOD_VISUAL_COLLAR_$INDEX"
		capture "collar-$INDEX-$SCALE"
		INDEX=$((INDEX + 1))
	done
elif [ "$YAW" = "1" ]; then
	for ANGLE in 000 090 180 270; do
		wait_for_marker "DRAGEMOD_VISUAL_YAW_$ANGLE"
		capture "yaw-$ANGLE"
	done
elif [ "$RIDE_FLIGHT" = "1" ]; then
	for FRAME in 00 04 05 06 10 12 15 16 20; do
		wait_for_marker "DRAGEMOD_FLIGHT_RIDE_FRAME_${FRAME}"
		capture "ride-flight-${FRAME}"
	done
elif [ "$RIDE" = "1" ]; then
	wait_for_marker 'DRAGEMOD_RIDE_READY'
	capture "ride-$CAMERA_MODE"
elif [ "$FLIGHT" = "1" ]; then
	capture_flight_view side
	capture_flight_view front
	capture_flight_view threequarter
elif [ "$MOTION" = "1" ]; then
	for FRAME in 00 01 02 03 04 05 06 07 08; do
		wait_for_marker "DRAGEMOD_MOTION_FRAME_$FRAME"
		capture "motion-$FRAME"
	done
else
	for VIEW in $VIEWS; do
		case "$VIEW" in
		side) NAME_PREFIX='' ;;
		front) NAME_PREFIX='front-' ;;
		threequarter) NAME_PREFIX='threequarter-' ;;
		rear) NAME_PREFIX='rear-' ;;
		esac
		capture_view "$VIEW" "$NAME_PREFIX"
	done
fi
printf 'Visuelle screenshots gemt i %s\n' "$OUTPUT"
__VISUAL_CLIENT__
chmod +x "$WORK/client.sh"

HOME="$WORK/home" "$LUANTI" --server --world "$WORLD" --config "$CONFIG" --gameid voxelibre --logfile "$WORK/server.log" > "$WORK/server-output.log" 2>&1 &
SERVER_PID=$!
READY=0
for _ in $(seq 1 90); do
	if grep -q 'DRAGEMOD_VISUAL_SERVER_READY' "$WORK/server-output.log" 2>/dev/null; then
		READY=1
		break
	fi
	if ! kill -0 "$SERVER_PID" 2>/dev/null; then
		break
	fi
	sleep 1
done
if [ "$READY" -ne 1 ]; then
	printf 'Den visuelle server blev ikke klar\n' >&2
	cat "$WORK/server-output.log" >&2
	exit 1
fi

export WORK VISUAL_HOME="$WORK/home" LUANTI PORT PASSWORD_FILE CLIENT_CONFIG OUTPUT MOTION FLIGHT YAW RIDE RIDE_FLIGHT CAMERA_MODE VIEWS PHASES COLLAR_SCALES
set +e
timeout 480 xvfb-run -a -s '-screen 0 960x720x24 -nolisten tcp' "$WORK/client.sh"
CLIENT_STATUS=$?
set -e
if grep -q 'Could not load mesh' "$WORK/client.log" 2>/dev/null; then
	printf 'Klienten kunne ikke indlæse en mesh; de visuelle billeder afvises\n' >&2
	grep -n -C 2 'Could not load mesh' "$WORK/client.log" >&2 || true
	exit 1
fi
if grep -q 'Tried to change animation of mesh dragemod_usynlig.obj' "$WORK/client.log" 2>/dev/null; then
	printf 'Styreentiteten forsøgte at animere den animationsløse mesh; billederne afvises\n' >&2
	exit 1
fi
if [ "$CLIENT_STATUS" -ne 0 ]; then
	exit "$CLIENT_STATUS"
fi
if [ "$SADDLE" = "1" ]; then
	SADDLE_MARKER='DRAGEMOD_VISUAL_SADDLE enabled=true texture=dragemod_sadel.png'
else
	SADDLE_MARKER='DRAGEMOD_VISUAL_SADDLE enabled=false texture=dragemod_halsbaand.png'
fi
if ! grep -q "$SADDLE_MARKER" "$WORK/server-output.log"; then
	printf 'Halsbåndets faktiske tekstur svarede ikke til sadelstillingen\n' >&2
	grep 'DRAGEMOD_VISUAL_SADDLE' "$WORK/server-output.log" >&2 || true
	exit 1
fi
if [ -n "$COLLAR_SCALES" ]; then
	python3 "$ROOT/tests/visual/validate.py" --collar-scales "$COLLAR_SCALES" --views "$VIEWS" --phases "$PHASES" "$OUTPUT" "$WORK/server-output.log"
elif [ "$YAW" = "1" ]; then
	python3 "$ROOT/tests/visual/validate.py" --yaw "$OUTPUT" "$WORK/server-output.log"
elif [ "$RIDE_FLIGHT" = "1" ]; then
	python3 "$ROOT/tests/visual/validate.py" --ride-flight "$OUTPUT" "$WORK/server-output.log"
elif [ "$RIDE" = "1" ]; then
	python3 "$ROOT/tests/visual/validate.py" --ride --camera-mode "$CAMERA_MODE" --camera-z "$EXPECTED_CAMERA_Z" --camera-y "$EXPECTED_CAMERA_Y" --fov-multiplier "$EXPECTED_FOV_MULTIPLIER" "$OUTPUT" "$WORK/server-output.log"
elif [ "$FLIGHT" = "1" ]; then
	python3 "$ROOT/tests/visual/validate.py" --flight "$OUTPUT" "$WORK/server-output.log"
elif [ "$MOTION" = "1" ]; then
	python3 "$ROOT/tests/visual/validate.py" --motion "$OUTPUT" "$WORK/server-output.log"
elif [ "$IDLE" = "1" ]; then
	python3 "$ROOT/tests/visual/validate.py" --idle --views "$VIEWS" --phases "$PHASES" "$OUTPUT" "$WORK/server-output.log"
else
	python3 "$ROOT/tests/visual/validate.py" --views "$VIEWS" --phases "$PHASES" "$OUTPUT" "$WORK/server-output.log"
fi
