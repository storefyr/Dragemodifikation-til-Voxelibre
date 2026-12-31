#!/usr/bin/env python3
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MESH = ROOT / "models" / "dragemod_halsbaand.obj"
TOLERANCE = 0.0002
NECK_BOUNDS = {
    "x": (-1.0136, 0.9864),
    "y": (0.1251, 2.1251),
    "z": (-1.7036, 1.0951),
}

vertices = []
faces = []
for line in MESH.read_text(encoding="utf-8").splitlines():
    fields = line.split()
    if not fields:
        continue
    if fields[0] == "v":
        vertices.append(tuple(float(value) for value in fields[1:4]))
    elif fields[0] == "f":
        faces.append(tuple(int(value) for value in fields[1:]))

assert len(vertices) == 16, f"Forventede 16 hjørner, fik {len(vertices)}"
assert len(faces) == 16, f"Forventede 16 quadflader, fik {len(faces)}"
assert all(len(face) == 4 for face in faces), "Halsbåndet skal bestå af quadflader"
assert all(1 <= index <= len(vertices) for face in faces for index in face), "Ugyldigt fladeindeks"


def bounds(indices):
    selected = [vertices[index] for index in indices]
    return {
        axis: (
            min(vertex[axis_index] for vertex in selected),
            max(vertex[axis_index] for vertex in selected),
        )
        for axis_index, axis in enumerate(("x", "y", "z"))
    }


def close(actual, expected, label):
    assert abs(actual - expected) <= TOLERANCE, (
        f"{label}: forventede {expected}, fik {actual}"
    )


outer_bottom = bounds(range(0, 4))
inner_bottom = bounds(range(4, 8))
outer_top = bounds(range(8, 12))
inner_top = bounds(range(12, 16))
inner = bounds(list(range(4, 8)) + list(range(12, 16)))
outer = bounds(list(range(0, 4)) + list(range(8, 12)))

for axis in ("x", "z"):
    for index in (0, 1):
        close(outer_bottom[axis][index], outer_top[axis][index], f"Ydre {axis}-grænse")
        close(inner_bottom[axis][index], inner_top[axis][index], f"Indre {axis}-grænse")
close(outer_bottom["y"][0], outer_bottom["y"][1], "Ydre bund")
close(outer_top["y"][0], outer_top["y"][1], "Ydre top")
close(inner_bottom["y"][0], outer_bottom["y"][0], "Indre og ydre bund")
close(inner_top["y"][0], outer_top["y"][0], "Indre og ydre top")

clearances = []
outer_margins = []
for axis in ("x", "z"):
    neck_min, neck_max = NECK_BOUNDS[axis]
    inner_min, inner_max = inner[axis]
    outer_min, outer_max = outer[axis]
    clearances.extend((neck_min - inner_min, inner_max - neck_max))
    outer_margins.extend((inner_min - outer_min, outer_max - inner_max))
    assert inner_min <= neck_min + TOLERANCE, f"Indre {axis}-grænse klipper halsens minimum"
    assert inner_max >= neck_max - TOLERANCE, f"Indre {axis}-grænse klipper halsens maximum"
    assert outer_min < inner_min and outer_max > inner_max, f"Manglende ringtykkelse langs {axis}"

assert inner["y"][0] >= NECK_BOUNDS["y"][0] - TOLERANCE, "Halsbåndet ligger under neck1"
assert inner["y"][1] <= NECK_BOUNDS["y"][1] + TOLERANCE, "Halsbåndet ligger over neck1"
assert min(clearances) >= -TOLERANCE, "Den indre ring klipper den målte hals"
assert max(clearances) <= 0.05 + TOLERANCE, "Den indre ring er ikke tætsiddende"
assert min(outer_margins) > 0.1, "Ringens ydre væg er for tynd"
assert max(outer_margins) <= 0.35 + TOLERANCE, "Ringens ydre ramme er for stor"

print(
    "Halsbåndsgeometri bestået: "
    f"indre klaring {min(clearances):.4f}–{max(clearances):.4f}, "
    f"ydre margen {min(outer_margins):.4f}–{max(outer_margins):.4f} modelenheder"
)
