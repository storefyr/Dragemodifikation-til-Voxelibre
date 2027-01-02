#!/bin/sh
set -eu

MOD_SHA=9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06
MOD_ARCHIVE_SHA256=414cc9c09d15ffb1d422b9e6239812231f2c8695db18551ac293fc55bce13e45
IMAGE=docker.io/library/ubuntu:24.04
RESULT_DIR=
LOG=
REPORTED=0
PODMAN_PID=
TAIL_PID=

fail() {
	printf 'Fejl: %s\n' "$*" >&2
	exit 1
}

show_purpose() {
	cat <<__PURPOSE__
Formål: Udfør automatiserede kontroller af dragemodifikationen i syntetisatorens sandkasse eller CI.
Scriptet henter den fastlåste version med SHA-256-kontrol og kører enheds-, model-, installations-, integrations- og visuelle tests i en isoleret Podman-container.
Scriptet skal ikke køres på den nonstokastiske instans’ maskinel. Den manuelle visuelle godkendelse foretages i en separat Voxelibre-spillesession.
Resultatbilleder er supplerende materiale for syntetisatorer og erstatter ikke spillesessionen. Scriptet godkender ikke dragens udseende eller bevægelser.
Output vises løbende i terminalen og gemmes samtidig i resultatmappen.
Forudsætninger: Podman, curl, tar, sha256sum, GNU tail, netværk og ledig diskplads.
Brug: sh $0
__PURPOSE__
}

if [ "$#" -gt 1 ]; then
	printf 'Brug: sh %s\n' "$0" >&2
	exit 2
fi
if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
	show_purpose
	exit 0
fi
if [ "$#" -ne 0 ]; then
	printf 'Brug: sh %s\n' "$0" >&2
	exit 2
fi

show_purpose

for COMMAND in podman curl tar sha256sum tail; do
	command -v "$COMMAND" >/dev/null 2>&1 || fail "Kommandoen $COMMAND mangler"
done
podman info >/dev/null 2>&1 || fail "Podman kunne ikke startes. Kontrollér Podman-tjenesten og brugerens rettigheder"

RESULT_DIR=$(mktemp -d "$HOME/dragemod-resultat-XXXXXX")
WORK=$(mktemp -d /tmp/dragemod-automatisk-XXXXXX)
cleanup() {
	STATUS=$?
	trap - EXIT
	set +e
	if [ -n "$PODMAN_PID" ] && kill -0 "$PODMAN_PID" 2>/dev/null; then
		kill -TERM "$PODMAN_PID" 2>/dev/null
		wait "$PODMAN_PID" 2>/dev/null
	fi
	if [ -n "$TAIL_PID" ] && kill -0 "$TAIL_PID" 2>/dev/null; then
		kill -TERM "$TAIL_PID" 2>/dev/null
		wait "$TAIL_PID" 2>/dev/null
	fi
	rm -rf "$WORK"
	if [ "$STATUS" -ne 0 ] && [ "$REPORTED" -eq 0 ]; then
		printf 'AUTOMATISKE KONTROLLER: FEJLET (status %s)\n' "$STATUS" >&2
		printf 'VISUEL GODKENDELSE: BLOKERET AF AUTOMATISK FEJL\n' >&2
		if [ -n "$RESULT_DIR" ]; then
			printf 'Resultatmappe: %s\n' "$RESULT_DIR" >&2
		fi
		if [ -n "$LOG" ] && [ -f "$LOG" ]; then
			printf 'Fejluddrag:\n' >&2
			tail -80 "$LOG" >&2
		fi
	fi
	exit "$STATUS"
}
trap cleanup EXIT
LOG="$RESULT_DIR/output.log"
printf 'Resultatmappe: %s\n' "$RESULT_DIR"

printf 'Henter og verificerer dragemodifikationen ...\n'
ARCHIVE="$WORK/dragemod.tar.gz"
curl -fsSL "https://codeload.github.com/storefyr/Dragemodifikation-til-Voxelibre/tar.gz/$MOD_SHA" -o "$ARCHIVE"
printf '%s  %s\n' "$MOD_ARCHIVE_SHA256" "$ARCHIVE" | sha256sum -c -
mkdir -p "$WORK/mod"
tar -xzf "$ARCHIVE" -C "$WORK/mod"
MOD_ROOT="$WORK/mod/Dragemodifikation-til-Voxelibre-$MOD_SHA"
[ -f "$MOD_ROOT/init.lua" ] || fail "Dragemodifikationens arkiv er ugyldigt"
mkdir -p "$WORK/cache"
printf 'Arkivet er verificeret. Starter Podman; output vises løbende.\n'
printf 'Første kørsel henter Ubuntu og testværktøjer, hvilket kan tage flere minutter.\n'

set +e
podman run --rm \
	--volume "$MOD_ROOT:/src:ro,Z" \
	--volume "$WORK/cache:/cache:Z" \
	--volume "$RESULT_DIR:/result:Z" \
	--workdir /src \
	"$IMAGE" \
	sh -c '
		set -eu
		export DEBIAN_FRONTEND=noninteractive
		apt-get update
		apt-get install --yes lua5.1 curl python3 ca-certificates xvfb xauth xdotool
		export DRAGEMOD_CACHE=/cache
		export PYTHONDONTWRITEBYTECODE=1
		mkdir -p /cache /result/static /result/idle /result/motion /result/yaw /result/flight /result/ride-third /result/ride-front /result/ride-first /result/ride-flight
		printf "\n=== Enhedstests ===\n"
		lua5.1 tests/run.lua
		printf "\n=== Numerisk model ===\n"
		sh tests/model/run.sh
		printf "\n=== Installation ===\n"
		sh tests/install_test.sh
		sh tests/test_af_dragemodifikation_til_voxelibre_paa_fedora_silverblue.sh
		printf "\n=== Billedanalyse ===\n"
		python3 tests/test_billedanalyse.py
		printf "\n=== Integration ===\n"
		sh tests/integration/run.sh
		DRAGEMOD_TEST_FREQUENCY=overbefolket DRAGEMOD_TEST_RELOGIN_DISTANCE=200 sh tests/integration/run.sh
		DRAGEMOD_TEST_UPGRADE_FROM=d3b612133d565c6dd1507502ad7ab0297aa2c03c DRAGEMOD_TEST_RELOGIN_DISTANCE=200 sh tests/integration/run.sh
		printf "\n=== Statiske visuelle kontroller ===\n"
		DRAGEMOD_VISUAL_OUTPUT=/result/static sh tests/visual/run.sh
		printf "\n=== Visuelle hvilekontroller ===\n"
		DRAGEMOD_VISUAL_IDLE=1 DRAGEMOD_VISUAL_VIEWS=side DRAGEMOD_VISUAL_PHASES="0 32 64 96" DRAGEMOD_VISUAL_OUTPUT=/result/idle sh tests/visual/run.sh
		printf "\n=== Kontinuerlige visuelle kontroller ===\n"
		DRAGEMOD_VISUAL_MOTION=1 DRAGEMOD_VISUAL_OUTPUT=/result/motion sh tests/visual/run.sh
		printf "\n=== Visuelle rotationskontroller ===\n"
		DRAGEMOD_VISUAL_YAW=1 DRAGEMOD_VISUAL_OUTPUT=/result/yaw sh tests/visual/run.sh
		printf "\n=== Visuelle flyvekontroller ===\n"
		DRAGEMOD_VISUAL_FLIGHT=1 DRAGEMOD_VISUAL_OUTPUT=/result/flight sh tests/visual/run.sh
		printf "\n=== Visuelle ridekontroller ===\n"
		DRAGEMOD_VISUAL_RIDE=1 DRAGEMOD_VISUAL_CAMERA_MODE=third DRAGEMOD_VISUAL_OUTPUT=/result/ride-third sh tests/visual/run.sh
		DRAGEMOD_VISUAL_RIDE=1 DRAGEMOD_VISUAL_CAMERA_MODE=third_front DRAGEMOD_VISUAL_OUTPUT=/result/ride-front sh tests/visual/run.sh
		DRAGEMOD_VISUAL_RIDE=1 DRAGEMOD_VISUAL_CAMERA_MODE=first DRAGEMOD_VISUAL_OUTPUT=/result/ride-first sh tests/visual/run.sh
		printf "\n=== Monterede visuelle flyvekontroller ===\n"
		DRAGEMOD_VISUAL_RIDE_FLIGHT=1 DRAGEMOD_VISUAL_CAMERA_MODE=third DRAGEMOD_VISUAL_OUTPUT=/result/ride-flight sh tests/visual/run.sh
	' > "$LOG" 2>&1 &
PODMAN_PID=$!
tail -f -s 0.1 --pid="$PODMAN_PID" "$LOG" &
TAIL_PID=$!
wait "$PODMAN_PID"
STATUS=$?
wait "$TAIL_PID"
PODMAN_PID=
TAIL_PID=
set -e

if [ "$STATUS" -eq 0 ]; then
	printf 'AUTOMATISKE KONTROLLER: BESTÅET\n'
	grep -E 'afprøvninger bestået|Numerisk.*bestået|integrationstest.*bestået|Visuel validering bestået|Bevægelse:' "$LOG" | tail -20 || true
	printf 'VISUEL GODKENDELSE: AFVENTER DEN NONSTOKASTISKE INSTANS\n'
else
	printf 'AUTOMATISKE KONTROLLER: FEJLET (status %s)\n' "$STATUS" >&2
	printf 'Fejluddrag:\n' >&2
	tail -80 "$LOG" >&2
	printf 'VISUEL GODKENDELSE: BLOKERET AF AUTOMATISK FEJL\n' >&2
fi
printf 'Supplerende billeder til syntetisatoranalyse: %s\n' "$RESULT_DIR"
printf 'Fuld output: %s\n' "$LOG"
REPORTED=1
exit "$STATUS"
