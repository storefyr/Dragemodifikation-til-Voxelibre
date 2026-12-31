#!/bin/sh
set -eu

REPO=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SERVER_DIR=$PWD
PATH="$HOME/.local/bin:$HOME/bin:/usr/local/bin:/usr/bin:/bin${PATH:+:$PATH}"
export PATH
PREFLIGHT_ONLY=0

show_purpose() {
	cat <<__PURPOSE__
Brug: scripts/vibe_app_server_preflight.sh [--preflight-only] [app-server-argumenter]
Kør PR-grundlejekontrol før Vibes bundled app-server startes.
Launch command skal pege på dette script og køre fra den bundled app-servermappe.
--preflight-only kører kun start og verifikation uden at starte app-serveren.
App-server-argumenter videresendes uændret. --multiplex skal ikke tilføjes.
__PURPOSE__
}

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
	show_purpose
	exit 0
fi
if [ "${1:-}" = "--preflight-only" ]; then
	PREFLIGHT_ONLY=1
	shift
fi

STATE_DIR=${XDG_STATE_HOME:-"$HOME/.local/state"}/vibe-preflight
mkdir -p "$STATE_DIR"
chmod 700 "$STATE_DIR"
umask 077
STAMP=$(date -u +%Y%m%dT%H%M%S)
SESSION_ID="$STAMP-$$"
BRANCH="vibe/app-server-$STAMP-$$"
LOG="$STATE_DIR/$SESSION_ID.log"
: > "$LOG"

fail() {
	printf '%s\n' "$*" >> "$LOG"
	printf 'Vibe-preflight mislykkedes: %s\nSe %s\n' "$*" "$LOG" >&2
	exit 1
}

for COMMAND in python3 git gh; do
	command -v "$COMMAND" >/dev/null 2>&1 || fail "Kommandoen $COMMAND mangler"
done
gh auth status >> "$LOG" 2>&1 || fail "gh er ikke godkendt mod GitHub"
[ -f "$REPO/scripts/pr_grundleje_kontrol.py" ] || fail "PR-grundlejekontrollen mangler i $REPO"
cd "$REPO" || fail "Kunne ikke skifte til $REPO"

if ! python3 "$REPO/scripts/pr_grundleje_kontrol.py" --start "$SESSION_ID" --branch "$BRANCH" >> "$LOG" 2>&1; then
	fail "PR-grundlejekontrollens start blev afvist"
fi
if ! python3 "$REPO/scripts/pr_grundleje_kontrol.py" --verify-start "$SESSION_ID" >> "$LOG" 2>&1; then
	fail "PR-grundlejekontrollens verifikation blev afvist"
fi

printf 'SESSION_ID=%s\nBRANCH=%s\nLOG=%s\n' "$SESSION_ID" "$BRANCH" "$LOG" >> "$LOG"
if [ "$PREFLIGHT_ONLY" -eq 1 ]; then
	printf 'Preflight bestået.\nSESSION_ID=%s\nBRANCH=%s\nLOG=%s\n' "$SESSION_ID" "$BRANCH" "$LOG"
	exit 0
fi

cd "$SERVER_DIR" || fail "Kunne ikke vende tilbage til $SERVER_DIR"
[ -x ./vibe-app-server ] || fail "vibe-app-server mangler i $SERVER_DIR"
exec ./vibe-app-server "$@" || fail "vibe-app-server kunne ikke startes"
