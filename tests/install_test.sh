#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d /tmp/dragemod-install-test-XXXXXX)
trap 'rm -rf "$WORK"' EXIT
WORLD="$WORK/world"
mkdir -p "$WORLD"
printf 'gameid = voxelibre\ncreative_mode = true\nload_mod_dragemod = false\n' > "$WORLD/world.mt"
unset LUANTI_BIN

sh "$ROOT/scripts/install.sh" "$WORLD" >/dev/null
sh "$ROOT/scripts/install.sh" "$WORLD" >/dev/null

test -f "$WORLD/worldmods/dragemod/init.lua"
test -f "$WORLD/worldmods/dragemod/movement.lua"
test -f "$WORLD/worldmods/dragemod/gait.lua"
test -f "$WORLD/worldmods/dragemod/textures/dragemod_usynlig.png"
test -f "$WORLD/worldmods/dragemod/textures/dragemod_halsbaand.png"
test -f "$WORLD/worldmods/dragemod/textures/dragemod_sadel.png"
test -f "$WORLD/worldmods/dragemod/models/dragemod_halsbaand.obj"
test -f "$WORLD/worldmods/dragemod/models/dragemod_usynlig.obj"
test -f "$WORLD/worldmods/dragemod/locale/dragemod.dk.tr"
test -f "$WORLD/worldmods/dragemod/CREDITS.md"
test -f "$WORLD/worldmods/dragemod/screenshot.png"
test -f "$WORLD/worldmods/dragemod/licenses/mobs_mc-LICENSE-media.md"
test -f "$WORLD/worldmods/dragemod/licenses/VoxeLibre-LEGAL.md"
test -f "$WORLD/worldmods/dragemod/licenses/mcl_mobs-MIT.txt"
test ! -e "$WORLD/worldmods/dragemod/.git"
test "$(grep -c '^load_mod_dragemod[[:space:]]*=' "$WORLD/world.mt")" -eq 1
grep -q '^load_mod_dragemod = true$' "$WORLD/world.mt"
grep -q '^creative_mode = true$' "$WORLD/world.mt"

cat > "$WORK/luanti" <<'__FAKE_LUANTI__'
#!/bin/sh
printf '%s\n' "$@" > "$LUANTI_ARGS_FILE"
__FAKE_LUANTI__
chmod +x "$WORK/luanti"
LUANTI_BIN="$WORK/luanti" LUANTI_ARGS_FILE="$WORK/args" sh "$ROOT/scripts/install.sh" "$WORLD" >/dev/null
grep -q '^--world$' "$WORK/args"
grep -q '^--go$' "$WORK/args"
grep -q "^$WORLD$" "$WORK/args"

printf 'Installationsscriptet er idempotent og kan starte Luanti automatisk\n'
