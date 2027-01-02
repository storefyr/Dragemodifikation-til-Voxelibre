#!/bin/sh
(
set -eu

COMMIT=${DRAGEMOD_TEST_COMMIT:-9387ab2efba1c2a41d00a43cc9fbafeebf1f5d06}
ARCHIVE_SHA=${DRAGEMOD_TEST_ARCHIVE_SHA256:-414cc9c09d15ffb1d422b9e6239812231f2c8695db18551ac293fc55bce13e45}
APP_DIR="$HOME/.var/app/org.luanti.luanti/.minetest"
DESTINATION="$APP_DIR/mods/dragemod"
WORK=
WORLD=
ORIGINAL=
HAD_ORIGINAL=0
INSTALLED=0

cleanup() {
	STATUS=$?
	trap - EXIT
	set +e
	RESTORE_OK=1
	if [ "$INSTALLED" -eq 1 ]; then
		rm -rf "$DESTINATION" || RESTORE_OK=0
		if [ "$HAD_ORIGINAL" -eq 1 ] && [ "$RESTORE_OK" -eq 1 ]; then
			cp -R "$ORIGINAL" "$DESTINATION" || RESTORE_OK=0
		fi
	fi
	if [ "$RESTORE_OK" -eq 1 ]; then
		if [ -n "$WORLD" ]; then
			rm -rf "$WORLD"
		fi
		if [ -n "$WORK" ]; then
			rm -rf "$WORK"
			printf 'Testverden og midlertidige filer er fjernet.\n'
		fi
		if [ "$HAD_ORIGINAL" -eq 1 ]; then
			printf 'Den tidligere Dragemod er genetableret.\n'
		fi
	else
		printf 'Genetablering fejlede. Bevarede filer: %s\n' "$WORK" >&2
		if [ "$STATUS" -eq 0 ]; then
			STATUS=1
		fi
	fi
	exit "$STATUS"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

if [ -L "$DESTINATION" ] || { [ -e "$DESTINATION" ] && [ ! -d "$DESTINATION" ]; }; then
	printf 'Destinationen er ikke en almindelig Dragemod-mappe: %s\n' "$DESTINATION" >&2
	exit 1
fi

mkdir -p "$APP_DIR/mods" "$APP_DIR/worlds"
WORK=$(mktemp -d "$APP_DIR/dragemod-pr26-test-XXXXXX")
curl -fsSL "https://codeload.github.com/storefyr/Dragemodifikation-til-Voxelibre/tar.gz/$COMMIT" -o "$WORK/dragemod.tar.gz"
printf '%s  %s\n' "$ARCHIVE_SHA" "$WORK/dragemod.tar.gz" | sha256sum -c -
tar -xzf "$WORK/dragemod.tar.gz" -C "$WORK"
MOD_ROOT="$WORK/Dragemodifikation-til-Voxelibre-$COMMIT"
STAGE_WORLD="$WORK/stage-world"
mkdir -p "$STAGE_WORLD"
printf 'gameid = voxelibre\ncreative_mode = true\n' > "$STAGE_WORLD/world.mt"
sh "$MOD_ROOT/scripts/install.sh" "$STAGE_WORLD" >/dev/null
STAGING="$STAGE_WORLD/worldmods/dragemod"

WORLD=$(mktemp -d "$APP_DIR/worlds/dragemod-pr26-test-XXXXXX")
printf 'gameid = voxelibre\ncreative_mode = true\nload_mod_dragemod = true\n' > "$WORLD/world.mt"
printf 'seed = 3073589164373077028\n[end_of_params]\n' > "$WORLD/map_meta.txt"
printf 'creative_mode = true\ndragemod_fremkomst = ingen\ndragemod_bestandloft = 0\ndragemod_startdrage = false\n' > "$WORK/minetest.conf"

if [ -d "$DESTINATION" ]; then
	ORIGINAL="$WORK/original"
	cp -R "$DESTINATION" "$ORIGINAL"
	HAD_ORIGINAL=1
fi
INSTALLED=1
rm -rf "$DESTINATION"
cp -R "$STAGING" "$DESTINATION"

printf 'Åbn testverdenen %s i Luanti.\n' "${WORLD##*/}"
printf 'Kontrollér Indstillinger → Mods → Dragemod → Naturlig dragefremkomst.\n'
printf 'Der oprettes ingen startdrage, og bestandloft er sat til 0.\n'
printf 'Sikkerhedskopi under testen: %s\n' "$WORK"
printf 'Den tidligere Dragemod genetableres, når Luanti lukkes.\n'
flatpak run org.luanti.luanti --config "$WORK/minetest.conf"
)
