#!/bin/sh
set -eu

APP_ID=org.luanti.luanti
REPOSITORY=storefyr/Dragemodifikation-til-Voxelibre
API_BASE=${DRAGEMOD_API_BASE:-https://api.github.com/repos/$REPOSITORY}
ARCHIVE_BASE=${DRAGEMOD_ARCHIVE_BASE:-https://codeload.github.com/$REPOSITORY/tar.gz}
USER_PATH="$HOME/.var/app/$APP_ID/.minetest"
MODS_DIR="$USER_PATH/mods"
DESTINATION="$MODS_DIR/dragemod"
BACKUP_ROOT="$USER_PATH/dragemod-sikkerhedskopier"
WORK=
STAGING=
BACKUP_DIR=
BACKUP_MOVED=0
ERROR_SHOWN=0

show_error() {
	printf 'Fejl: %s\n' "$*" >&2
	ERROR_SHOWN=1
	if command -v zenity >/dev/null 2>&1; then
		zenity --error --title='Dragemod' --text="$*" || true
	fi
}

fail() {
	show_error "$*"
	exit 1
}

cleanup() {
	STATUS=$?
	trap - EXIT
	set +e
	if [ "$STATUS" -ne 0 ] && [ "$BACKUP_MOVED" -eq 1 ] && [ ! -e "$DESTINATION" ] && [ -d "$BACKUP_DIR/dragemod" ]; then
		mv "$BACKUP_DIR/dragemod" "$DESTINATION"
	fi
	if [ -n "$STAGING" ] && [ -d "$STAGING" ]; then
		rm -rf "$STAGING"
	fi
	if [ -n "$WORK" ] && [ -d "$WORK" ]; then
		rm -rf "$WORK"
	fi
	if [ "$STATUS" -ne 0 ] && [ "$ERROR_SHOWN" -eq 0 ]; then
		show_error 'Handlingen blev afbrudt. Den tidligere installation er bevaret.'
	fi
	exit "$STATUS"
}

if [ "${1:-}" = '--help' ] || [ "${1:-}" = '-h' ]; then
	cat <<'__HELP__'
Installér eller opdatér Dragemod manuelt til Luanti Flatpak.

Brug: sh dragemod-zenity.sh

Scriptet finder nyeste annoterede mærkat med navnet sessionN-destinationsgodkendt,
verificerer commit-SHA og arkivets SHA-256 og opdaterer kun mods/dragemod.
Verdener, world.mt og modvalg ændres ikke. Luanti skal være lukket under opdateringen.
På Fedora Silverblue findes en eksisterende toolboxcontainer med Zenity automatisk.
__HELP__
	exit 0
fi

if [ "$#" -ne 0 ]; then
	printf 'Brug: sh %s\n' "$0" >&2
	exit 2
fi

find_toolbox() {
	TOOLBOX_CONTAINER=
	if toolbox run sh -c 'command -v zenity' >/dev/null 2>&1; then
		return 0
	fi
	if ! command -v podman >/dev/null 2>&1; then
		return 1
	fi
	CONTAINERS=$(podman ps -a --format '{{.Names}}' 2>/dev/null) || return 1
	for CONTAINER in $CONTAINERS; do
		if toolbox run --container "$CONTAINER" sh -c 'command -v zenity' >/dev/null 2>&1; then
			TOOLBOX_CONTAINER=$CONTAINER
			return 0
		fi
	done
	return 1
}

if [ "${DRAGEMOD_TOOLBOX_REEXEC:-0}" != '1' ] && ! command -v zenity >/dev/null 2>&1 && command -v toolbox >/dev/null 2>&1; then
	SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
	if ! find_toolbox; then
		show_error 'En eksisterende toolboxcontainer med Zenity kunne ikke findes. Opret en med toolbox create, og installér Zenity med toolbox run sudo dnf install zenity.'
		exit 1
	fi
	if [ -n "$TOOLBOX_CONTAINER" ]; then
		exec toolbox run --container "$TOOLBOX_CONTAINER" env DRAGEMOD_TOOLBOX_REEXEC=1 DRAGEMOD_TOOLBOX_CONTAINER="$TOOLBOX_CONTAINER" sh "$SCRIPT_DIR/$(basename -- "$0")"
	fi
	exec toolbox run env DRAGEMOD_TOOLBOX_REEXEC=1 DRAGEMOD_TOOLBOX_CONTAINER= sh "$SCRIPT_DIR/$(basename -- "$0")"
fi

in_toolbox() {
	[ "${DRAGEMOD_TOOLBOX_REEXEC:-0}" = '1' ] || [ -f /run/.toolboxenv ]
}

TOOLBOX_RUN='toolbox run'
if [ -n "${DRAGEMOD_TOOLBOX_CONTAINER:-}" ]; then
	TOOLBOX_RUN="toolbox run --container $DRAGEMOD_TOOLBOX_CONTAINER"
fi

for TOOL in curl python3 zenity mktemp; do
	if ! command -v "$TOOL" >/dev/null 2>&1; then
		case "$TOOL" in
			curl|python3|zenity) PACKAGE=$TOOL ;;
			mktemp) PACKAGE=coreutils ;;
		esac
		if in_toolbox; then
			show_error "Kommandoen $TOOL mangler i toolbox. Kør: $TOOLBOX_RUN sudo dnf install $PACKAGE"
		elif command -v apt-get >/dev/null 2>&1; then
			show_error "Kommandoen $TOOL mangler. Kør: sudo apt install $PACKAGE"
		else
			show_error "Kommandoen $TOOL mangler. Kør: $TOOLBOX_RUN sudo dnf install $PACKAGE"
		fi
		exit 1
	fi
done

flatpak_host() {
	if in_toolbox; then
		flatpak-spawn --host flatpak "$@"
	else
		flatpak "$@"
	fi
}

if ! command -v flatpak >/dev/null 2>&1 && ! in_toolbox; then
	fail 'Flatpak mangler. Installér Flatpak og Luanti fra Flathub, og kør scriptet igen.'
fi
if in_toolbox && ! command -v flatpak-spawn >/dev/null 2>&1; then
	fail 'flatpak-spawn mangler i toolbox.'
fi
if ! flatpak_host info "$APP_ID" >/dev/null 2>&1; then
	fail "Luanti Flatpak ($APP_ID) er ikke installeret. Installér Luanti fra Flathub, og kør scriptet igen."
fi

luanti_running() {
	flatpak_host ps --columns=application | grep -Fxq "$APP_ID"
}

fetch() {
	if ! curl -fsSL --connect-timeout 15 --max-time 120 -H 'Accept: application/vnd.github+json' -H 'User-Agent: dragemod-zenity' "$1" -o "$2"; then
		fail "Hentning fejlede: $3. Den installerede version er ikke ændret."
	fi
}

if [ -L "$DESTINATION" ]; then
	fail "Destinationen må ikke være et symbolsk link: $DESTINATION"
fi
if [ -e "$DESTINATION" ] && [ ! -d "$DESTINATION" ]; then
	fail "Destinationen er ikke en mappe: $DESTINATION"
fi
if [ -d "$DESTINATION" ]; then
	if [ ! -f "$DESTINATION/mod.conf" ] || ! grep -q '^name[[:space:]]*=[[:space:]]*dragemod[[:space:]]*$' "$DESTINATION/mod.conf"; then
		fail "Destinationen tilhører ikke Dragemod: $DESTINATION"
	fi
fi

trap cleanup EXIT
trap 'exit 1' HUP INT TERM
WORK=$(mktemp -d /tmp/dragemod-zenity-XXXXXX) || fail 'Midlertidig mappe kunne ikke oprettes.'

fetch "$API_BASE/git/matching-refs/tags/session?per_page=100" "$WORK/refs.json" 'versionsmærkater'
if ! python3 - "$WORK/refs.json" "$WORK/tag-info" <<'PY'
import json
import pathlib
import re
import sys

try:
    refs = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
    candidates = []
    for ref in refs:
        match = re.fullmatch(r"refs/tags/session([0-9]+)-destinationsgodkendt", ref.get("ref", ""))
        obj = ref.get("object", {})
        sha = obj.get("sha", "")
        if match and obj.get("type") == "tag" and re.fullmatch(r"[0-9a-f]{40}", sha):
            candidates.append((int(match.group(1)), ref["ref"].split("/")[-1], sha))
    if not candidates:
        raise ValueError("Ingen annoterede destinationsgodkendte mærkater blev fundet")
    number, tag, sha = max(candidates)
    pathlib.Path(sys.argv[2]).write_text(f"{tag}\n{sha}\n", encoding="utf-8")
except Exception as error:
    print(f"Versionskontrol: {error}", file=sys.stderr)
    sys.exit(1)
PY
then
	fail 'Nyeste godkendte version kunne ikke fastslås. Den installerede version er ikke ændret.'
fi
TAG=$(sed -n '1p' "$WORK/tag-info")
TAG_OBJECT=$(sed -n '2p' "$WORK/tag-info")

fetch "$API_BASE/git/tags/$TAG_OBJECT" "$WORK/tag.json" 'versionsmærkat'
if ! python3 - "$WORK/tag.json" "$TAG" "$TAG_OBJECT" "$WORK/release-info" <<'PY'
import json
import pathlib
import re
import sys

try:
    data = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
    if data.get("tag") != sys.argv[2] or data.get("sha") != sys.argv[3]:
        raise ValueError("Mærkatets identitet er uoverensstemmende")
    obj = data.get("object", {})
    commit = obj.get("sha", "")
    if obj.get("type") != "commit" or not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise ValueError("Mærkatet peger ikke på en fuld commit-SHA")
    message = data.get("message", "")
    sums = re.findall(r"Arkiv-SHA-256:\s*([0-9a-f]{64})", message)
    if commit not in message or len(sums) != 1:
        raise ValueError("Mærkatet mangler entydig commit-SHA eller Arkiv-SHA-256")
    pathlib.Path(sys.argv[4]).write_text(f"{commit}\n{sums[0]}\n", encoding="utf-8")
except Exception as error:
    print(f"Versionskontrol: {error}", file=sys.stderr)
    sys.exit(1)
PY
then
	fail "Mærkatet $TAG har ugyldige versionsdata. Den installerede version er ikke ændret."
fi
COMMIT=$(sed -n '1p' "$WORK/release-info")
ARCHIVE_SHA=$(sed -n '2p' "$WORK/release-info")
INSTALLED_COMMIT=
INSTALLED_TAG=
if [ -f "$DESTINATION/.dragemod-version" ]; then
	INSTALLED_COMMIT=$(sed -n 's/^commit=//p' "$DESTINATION/.dragemod-version" | head -n 1)
	INSTALLED_TAG=$(sed -n 's/^tag=//p' "$DESTINATION/.dragemod-version" | head -n 1)
	if [ -n "$INSTALLED_COMMIT" ] && ! printf '%s\n' "$INSTALLED_COMMIT" | grep -Eq '^[0-9a-f]{40}$'; then
		fail "Versionsmetadata i $DESTINATION er ugyldige."
	fi
fi

if [ "$INSTALLED_COMMIT" = "$COMMIT" ]; then
	zenity --info --title='Dragemod' --text="Dragemod er allerede opdateret til $TAG." || true
	exit 0
fi

LATEST_SESSION=$(printf '%s\n' "$TAG" | sed -n 's/^session\([0-9][0-9]*\)-destinationsgodkendt$/\1/p')
INSTALLED_SESSION=$(printf '%s\n' "$INSTALLED_TAG" | sed -n 's/^session\([0-9][0-9]*\)-destinationsgodkendt$/\1/p')
if [ -n "$LATEST_SESSION" ] && [ -n "$INSTALLED_SESSION" ] && [ "$INSTALLED_SESSION" -gt "$LATEST_SESSION" ]; then
	zenity --info --title='Dragemod' --text="Den installerede version $INSTALLED_TAG er nyere end depotets nyeste godkendte version $TAG. Ingen nedgradering udføres." || true
	exit 0
fi

if luanti_running; then
	fail 'Luk Luanti, og kør scriptet igen. Der er ikke ændret noget.'
fi

if [ -d "$DESTINATION" ]; then
	ACTION='Opdatér'
	CURRENT=${INSTALLED_TAG:-ukendt version}
	TEXT="Opdatér Dragemod fra $CURRENT til $TAG?\n\nDen nuværende version bevares som sikkerhedskopi.\nVerdener og modvalg ændres ikke."
else
	ACTION='Installér'
	TEXT="Installér Dragemod $TAG?\n\nPlacering: $DESTINATION\n\nVerdener og modvalg ændres ikke. Børnene vælger selv Dragemod for deres verdener i Luanti."
fi
if ! zenity --question --title='Dragemod' --text="$TEXT" --ok-label="$ACTION" --cancel-label='Annuller'; then
	exit 0
fi

fetch "$ARCHIVE_BASE/$COMMIT" "$WORK/dragemod.tar.gz" 'dragemodarkiv'
if ! python3 - "$WORK/dragemod.tar.gz" "$ARCHIVE_SHA" "$COMMIT" "$WORK/udpak" <<'PY'
import hashlib
import pathlib
import sys
import tarfile

try:
    archive_path = pathlib.Path(sys.argv[1])
    digest = hashlib.sha256()
    with archive_path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    if digest.hexdigest() != sys.argv[2]:
        raise ValueError("SHA-256 svarer ikke til mærkatets Arkiv-SHA-256")
    root = f"Dragemodifikation-til-Voxelibre-{sys.argv[3]}"
    target = pathlib.Path(sys.argv[4])
    target.mkdir()
    with tarfile.open(archive_path, "r:gz") as archive:
        members = archive.getmembers()
        seen = set()
        for member in members:
            path = pathlib.PurePosixPath(member.name)
            if not path.parts or path.is_absolute() or ".." in path.parts or path.parts[0] != root:
                raise ValueError(f"Ugyldig arkivsti: {member.name}")
            if not (member.isfile() or member.isdir()):
                raise ValueError(f"Ugyldig filtype i arkivet: {member.name}")
            normalized = str(path)
            if normalized in seen:
                raise ValueError(f"Dubleret arkivsti: {member.name}")
            seen.add(normalized)
        archive.extractall(target)
except Exception as error:
    print(f"Arkivkontrol: {error}", file=sys.stderr)
    sys.exit(1)
PY
then
	fail 'Arkivet kunne ikke verificeres. Den installerede version er ikke ændret.'
fi

MOD_ROOT="$WORK/udpak/Dragemodifikation-til-Voxelibre-$COMMIT"
if [ ! -f "$MOD_ROOT/mod.conf" ] || ! grep -q '^name[[:space:]]*=[[:space:]]*dragemod[[:space:]]*$' "$MOD_ROOT/mod.conf"; then
	fail 'Arkivet indeholder ikke en genkendt Dragemod.'
fi
for FILE in init.lua movement.lua gait.lua mod.conf README.md LICENSE; do
	if [ ! -f "$MOD_ROOT/$FILE" ]; then
		fail "Arkivet mangler den krævede fil $FILE."
	fi
done
for DIRECTORY in locale models textures; do
	if [ ! -d "$MOD_ROOT/$DIRECTORY" ]; then
		fail "Arkivet mangler mappen $DIRECTORY."
	fi
done

MIN_VERSION=$(sed -n 's/^min_minetest_version[[:space:]]*=[[:space:]]*//p' "$MOD_ROOT/mod.conf" | head -n 1)
if [ -n "$MIN_VERSION" ]; then
	INSTALLED_VERSION=$(flatpak_host info --show-version "$APP_ID")
	if ! python3 - "$MIN_VERSION" "$INSTALLED_VERSION" <<'PY'
import re
import sys

def version(value):
    match = re.match(r"^\s*(\d+)(?:\.(\d+))?(?:\.(\d+))?", value)
    if not match:
        raise ValueError(value)
    return tuple(int(part or 0) for part in match.groups())

try:
    required = version(sys.argv[1])
    installed = version(sys.argv[2])
    if installed < required:
        print(f"Luanti {sys.argv[2]} er ældre end krævede {sys.argv[1]}", file=sys.stderr)
        sys.exit(1)
except ValueError:
    print("Ukendt Luanti-versionsformat", file=sys.stderr)
    sys.exit(1)
PY
	then
		fail "Dragemod $TAG kræver Luanti $MIN_VERSION eller nyere. Opdatér Luanti fra Flathub før installation."
	fi
fi

if luanti_running; then
	fail 'Luanti blev startet under download. Luk Luanti, og kør scriptet igen. Den tidligere installation er bevaret.'
fi

mkdir -p "$MODS_DIR"
STAGING=$(mktemp -d "$MODS_DIR/.dragemod-ny-XXXXXX")
for FILE in init.lua movement.lua gait.lua mod.conf README.md LICENSE; do
	cp "$MOD_ROOT/$FILE" "$STAGING/"
done
for DIRECTORY in locale models textures; do
	cp -R "$MOD_ROOT/$DIRECTORY" "$STAGING/"
done
for OPTIONAL in spawn.lua settingtypes.txt CREDITS.md screenshot.png licenses; do
	if [ -e "$MOD_ROOT/$OPTIONAL" ]; then
		cp -R "$MOD_ROOT/$OPTIONAL" "$STAGING/"
	fi
done
printf 'tag=%s\ncommit=%s\narchive_sha256=%s\n' "$TAG" "$COMMIT" "$ARCHIVE_SHA" > "$STAGING/.dragemod-version"

if [ -d "$DESTINATION" ]; then
	mkdir -p "$BACKUP_ROOT"
	BACKUP_DIR=$(mktemp -d "$BACKUP_ROOT/dragemod-XXXXXX")
	BACKUP_MOVED=1
	mv "$DESTINATION" "$BACKUP_DIR/dragemod"
fi
if ! mv "$STAGING" "$DESTINATION"; then
	fail 'Den nye version kunne ikke flyttes på plads. Den tidligere installation gendannes.'
fi
STAGING=
BACKUP_MOVED=0

printf 'Dragemod %s er installeret med commit %s.\n' "$TAG" "$COMMIT"
if [ -n "$BACKUP_DIR" ]; then
	printf 'Tidligere version: %s\n' "$BACKUP_DIR/dragemod"
	zenity --info --title='Dragemod' --text="Dragemod er opdateret til $TAG.\n\nVerdener og modvalg er ikke ændret.\n\nTidligere version: $BACKUP_DIR/dragemod" || true
else
	zenity --info --title='Dragemod' --text="Dragemod $TAG er installeret.\n\nStart Luanti, og vælg Dragemod under modifikationer for den ønskede verden." || true
fi
