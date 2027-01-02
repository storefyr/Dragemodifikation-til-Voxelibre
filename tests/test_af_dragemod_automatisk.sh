#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d /tmp/dragemod-automatisk-test-XXXXXX)
trap 'rm -rf "$WORK"' EXIT
MOD_SHA=9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06
MOD_ARCHIVE_SHA256=414cc9c09d15ffb1d422b9e6239812231f2c8695db18551ac293fc55bce13e45
HOME_DIR="$WORK/home"
MOCK_BIN="$WORK/bin"
COMMAND_LOG="$WORK/commands.log"
mkdir -p "$HOME_DIR" "$MOCK_BIN"
: > "$COMMAND_LOG"

MOD_ROOT_NAME="Dragemodifikation-til-Voxelibre-$MOD_SHA"
mkdir -p "$WORK/mod-fixture/$MOD_ROOT_NAME"
printf 'return {}\n' > "$WORK/mod-fixture/$MOD_ROOT_NAME/init.lua"
MOD_FIXTURE="$WORK/mod.tar.gz"
tar -czf "$MOD_FIXTURE" -C "$WORK/mod-fixture" "$MOD_ROOT_NAME"

SCRIPT="$WORK/afproev-dragemod-automatisk.sh"
cp "$ROOT/scripts/afproev-dragemod-automatisk.sh" "$SCRIPT"
grep -q "^MOD_SHA=$MOD_SHA$" "$SCRIPT"
grep -q "^MOD_ARCHIVE_SHA256=$MOD_ARCHIVE_SHA256$" "$SCRIPT"
MOD_SUM=$(sha256sum "$MOD_FIXTURE" | awk '{print $1}')
sed -i "s/^MOD_ARCHIVE_SHA256=.*/MOD_ARCHIVE_SHA256=$MOD_SUM/" "$SCRIPT"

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
if [ "${MOCK_CURL_STATUS:-0}" -ne 0 ]; then
	printf 'Simuleret downloadfejl\n' >&2
	exit "${MOCK_CURL_STATUS:-0}"
fi
cp "$MOD_FIXTURE" "$DESTINATION"
__MOCK_CURL__

cat > "$MOCK_BIN/podman" <<'__MOCK_PODMAN__'
#!/bin/sh
set -eu
printf 'podman %s\n' "$*" >> "$COMMAND_LOG"
case "$1" in
	info)
		exit 0
		;;
	run)
		printf 'Mock container startet\n'
		if [ "${MOCK_PODMAN_SLEEP:-0}" -gt 0 ]; then
			sleep "$MOCK_PODMAN_SLEEP"
		fi
		printf 'Mock container afsluttet\n'
		if [ "${MOCK_PODMAN_RUN_STATUS:-0}" -ne 0 ]; then
			printf 'Simuleret containerfejl\n' >&2
		fi
		exit "${MOCK_PODMAN_RUN_STATUS:-0}"
		;;
	*)
		exit 1
		;;
esac
__MOCK_PODMAN__
chmod +x "$MOCK_BIN/curl" "$MOCK_BIN/podman"

run_script() {
	HOME="$HOME_DIR" PATH="$MOCK_BIN:$PATH" COMMAND_LOG="$COMMAND_LOG" MOD_FIXTURE="$MOD_FIXTURE" MOCK_PODMAN_RUN_STATUS="${MOCK_PODMAN_RUN_STATUS:-0}" MOCK_CURL_STATUS="${MOCK_CURL_STATUS:-0}" MOCK_PODMAN_SLEEP="${MOCK_PODMAN_SLEEP:-0}" sh "$SCRIPT" "$@"
}

run_script --help > "$WORK/help.log"
grep -q '^Formål:' "$WORK/help.log"
grep -Fq 'i syntetisatorens sandkasse eller CI' "$WORK/help.log"
grep -Fq 'Scriptet skal ikke køres på den nonstokastiske instans’ maskinel.' "$WORK/help.log"
grep -Fq 'Forudsætninger: Podman, curl, tar, sha256sum' "$WORK/help.log"

run_script > "$WORK/success.log" 2>&1
grep -Fq 'AUTOMATISKE KONTROLLER: BESTÅET' "$WORK/success.log"
grep -Fq 'VISUEL GODKENDELSE: AFVENTER DEN NONSTOKASTISKE INSTANS' "$WORK/success.log"
grep -Fq 'Supplerende billeder til syntetisatoranalyse:' "$WORK/success.log"
grep -Fq 'Starter Podman; output vises løbende.' "$WORK/success.log"
grep -Fq 'podman run --rm' "$COMMAND_LOG"
grep -Fq ':/src:ro,Z' "$COMMAND_LOG"
grep -Fq ':/result:Z' "$COMMAND_LOG"
grep -Fq 'docker.io/library/ubuntu:24.04' "$COMMAND_LOG"
grep -Fq 'apt-get install --yes lua5.1 curl python3 ca-certificates xvfb xauth xdotool' "$COMMAND_LOG"
grep -Fq 'sh tests/integration/run.sh' "$COMMAND_LOG"
grep -Fq 'python3 tests/test_billedanalyse.py' "$COMMAND_LOG"
grep -Fq "codeload.github.com/storefyr/Dragemodifikation-til-Voxelibre/tar.gz/$MOD_SHA" "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_TEST_FREQUENCY=overbefolket DRAGEMOD_TEST_RELOGIN_DISTANCE=200 sh tests/integration/run.sh' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_TEST_UPGRADE_FROM=d3b612133d565c6dd1507502ad7ab0297aa2c03c DRAGEMOD_TEST_RELOGIN_DISTANCE=200 sh tests/integration/run.sh' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_VISUAL_MOTION=1' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_VISUAL_IDLE=1' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_VISUAL_PHASES="0 32 64 96"' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_VISUAL_YAW=1' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_VISUAL_FLIGHT=1' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_VISUAL_RIDE_FLIGHT=1' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_VISUAL_CAMERA_MODE=third_front' "$COMMAND_LOG"
grep -Fq 'DRAGEMOD_VISUAL_CAMERA_MODE=first' "$COMMAND_LOG"
RESULT_DIR=$(sed -n 's/^Resultatmappe: //p' "$WORK/success.log" | tail -1)
test -n "$RESULT_DIR"
test -d "$RESULT_DIR"

export MOCK_PODMAN_SLEEP=2
run_script > "$WORK/live.log" 2>&1 &
LIVE_PID=$!
FOUND=0
for _ in $(seq 1 40); do
	if grep -q 'Mock container startet' "$WORK/live.log" 2>/dev/null; then
		FOUND=1
		break
	fi
	if ! kill -0 "$LIVE_PID" 2>/dev/null; then
		break
	fi
	sleep 0.1
done
test "$FOUND" -eq 1
kill -0 "$LIVE_PID" 2>/dev/null
wait "$LIVE_PID"
unset MOCK_PODMAN_SLEEP
grep -q 'Mock container afsluttet' "$WORK/live.log"

export MOCK_PODMAN_RUN_STATUS=42
set +e
run_script > "$WORK/failure.log" 2>&1
STATUS=$?
set -e
unset MOCK_PODMAN_RUN_STATUS
test "$STATUS" -eq 42
grep -Fq 'AUTOMATISKE KONTROLLER: FEJLET (status 42)' "$WORK/failure.log"
grep -Fq 'Simuleret containerfejl' "$WORK/failure.log"
grep -Fq 'VISUEL GODKENDELSE: BLOKERET AF AUTOMATISK FEJL' "$WORK/failure.log"

export MOCK_CURL_STATUS=23
set +e
run_script > "$WORK/download-failure.log" 2>&1
STATUS=$?
set -e
unset MOCK_CURL_STATUS
test "$STATUS" -eq 23
grep -Fq 'AUTOMATISKE KONTROLLER: FEJLET (status 23)' "$WORK/download-failure.log"
grep -Fq 'Simuleret downloadfejl' "$WORK/download-failure.log"
grep -Fq 'VISUEL GODKENDELSE: BLOKERET AF AUTOMATISK FEJL' "$WORK/download-failure.log"

printf 'Test af syntetisatorens automatiske kontrol bestod hjælp, levende output, succes og fejlforløb\n'
