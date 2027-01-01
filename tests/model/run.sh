#!/bin/sh
set -eu

export PYTHONDONTWRITEBYTECODE=1

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
WORK=$(mktemp -d /tmp/dragemod-model-XXXXXX)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM

VOXELIBRE_SHA=4492ce6ff8d856daa4567abe2ea689f4e7a39842
MODEL_SHA256=5bbe6097d1e825bb9b37af3d3703a048540254ea52bf14c7af46fd91316b3a51
PRODUCTION_MODEL_SHA256=23b50e5da87f87c4e5e7c921c784b6f344709c592107ee1c1b12e27debf8c6a6
MODEL="$WORK/mobs_mc_dragon.b3d"
URL="https://raw.githubusercontent.com/VoxeLibre/VoxeLibre/$VOXELIBRE_SHA/mods/ENTITIES/mobs_mc/models/mobs_mc_dragon.b3d"

curl -fsSL "$URL" -o "$MODEL"
printf '%s  %s\n' "$MODEL_SHA256" "$MODEL" | sha256sum -c -
python3 "$ROOT/tests/model/b3d_model.py" "$MODEL"
printf '%s  %s\n' "$PRODUCTION_MODEL_SHA256" "$ROOT/models/dragemod_drage.b3d" | sha256sum -c -
python3 "$ROOT/tests/model/wing_geometry.py" "$ROOT/models/dragemod_drage.b3d"
python3 "$ROOT/tests/model/selection_geometry.py" "$ROOT/models/dragemod_drage.b3d" "$ROOT/gait.lua" "$ROOT/init.lua"
python3 "$ROOT/tests/model/collar_geometry.py" "$ROOT/models/dragemod_drage.b3d" "$ROOT/models/dragemod_halsbaand.obj" "$ROOT/init.lua"
WING_CANDIDATE=${DRAGEMOD_WING_CANDIDATE:-C/D}
python3 "$ROOT/tests/model/generate_gait.py" "$MODEL" \
	--stride 2.0 --lift 0.5 --ground-extra 0.1 --rider-offset 2.8 --passes 2 \
	--wing-candidate "$WING_CANDIDATE" --samples 257 --keys 128 --check "$ROOT/gait.lua"
python3 "$ROOT/tests/model/tail_geometry.py" "$ROOT/models/dragemod_drage.b3d" "$ROOT/gait.lua"
