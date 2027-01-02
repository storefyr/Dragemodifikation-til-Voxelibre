#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
	printf 'Brug: %s /sti/til/verden\n' "$0" >&2
	exit 2
fi

SOURCE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORLD=$1
DESTINATION="$WORLD/worldmods/dragemod"

if [ ! -f "$WORLD/world.mt" ]; then
	printf 'Mappen er ikke en Luanti-verden: %s\n' "$WORLD" >&2
	exit 1
fi

if [ -e "$DESTINATION" ] && [ ! -f "$DESTINATION/mod.conf" ]; then
	printf 'Destinationen findes, men er ikke en genkendt dragemod-mappe: %s\n' "$DESTINATION" >&2
	exit 1
fi

if [ -f "$DESTINATION/mod.conf" ] && ! grep -q '^name[[:space:]]*=[[:space:]]*dragemod[[:space:]]*$' "$DESTINATION/mod.conf"; then
	printf 'Destinationen tilhører en anden mod: %s\n' "$DESTINATION" >&2
	exit 1
fi

mkdir -p "$DESTINATION"
cp "$SOURCE/init.lua" "$SOURCE/movement.lua" "$SOURCE/gait.lua" "$SOURCE/mod.conf" "$SOURCE/README.md" "$SOURCE/LICENSE" "$DESTINATION/"
rm -f "$DESTINATION/spawn.lua" "$DESTINATION/settingtypes.txt"
for FILE in spawn.lua settingtypes.txt; do
	if [ -f "$SOURCE/$FILE" ]; then
		cp "$SOURCE/$FILE" "$DESTINATION/"
	fi
done
rm -rf "$DESTINATION/locale" "$DESTINATION/textures" "$DESTINATION/models"
cp -R "$SOURCE/locale" "$SOURCE/textures" "$SOURCE/models" "$DESTINATION/"

if grep -q '^load_mod_dragemod[[:space:]]*=' "$WORLD/world.mt"; then
	sed -i 's/^load_mod_dragemod[[:space:]]*=.*/load_mod_dragemod = true/' "$WORLD/world.mt"
else
	printf '\nload_mod_dragemod = true\n' >> "$WORLD/world.mt"
fi

printf 'Dragemod er installeret og aktiveret i %s\n' "$WORLD"

if [ -n "${LUANTI_BIN:-}" ]; then
	exec "$LUANTI_BIN" --world "$WORLD" --go
fi

printf 'Start verdenen med: luanti --world "%s" --go\n' "$WORLD"
