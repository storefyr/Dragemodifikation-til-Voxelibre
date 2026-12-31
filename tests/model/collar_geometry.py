#!/usr/bin/env python3
import argparse
import hashlib
import math
import re
from pathlib import Path

from b3d_model import B3DModel, NEUTRAL, matrix_inverse, matrix_transform

EXPECTED_NECK_BOUNDS = (
    (-1.013624, 0.986376),
    (0.125078, 2.125078),
    (-1.703567, 1.095151),
)
EXPECTED_OBJ_SHA256 = "448685db5cb6a7f5b07c94613c10c71ab9d0a9dd8fdbe518ab433dc5a7dfb725"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def measure_neck(model):
    pose = model.pose(NEUTRAL)
    joint_id = model.by_name["neck1"]
    inverse = matrix_inverse(pose["globals"][joint_id])
    points = []
    for vertex, position in zip(model.vertices, pose["positions"]):
        if any(other_id == joint_id and weight == 1.0 for other_id, weight in vertex.weights):
            points.append(matrix_transform(inverse, position))
    require(len(points) == 48, f"neck1: forventede 48 fulde vægte, fik {len(points)}")
    return tuple(
        (min(point[axis] for point in points), max(point[axis] for point in points))
        for axis in range(3)
    )


def read_obj(path):
    data = path.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    require(digest == EXPECTED_OBJ_SHA256, f"Halsbånds-OBJ: uventet SHA-256 {digest}")
    text = data.decode("ascii")
    vertices = [
        tuple(float(value) for value in line.split()[1:4])
        for line in text.splitlines()
        if line.startswith("v ")
    ]
    faces = [line for line in text.splitlines() if line.startswith("f ")]
    require(len(vertices) == 16, f"Halsbånds-OBJ: forventede 16 hjørner, fik {len(vertices)}")
    require(len(faces) == 16, f"Halsbånds-OBJ: forventede 16 flader, fik {len(faces)}")
    return len(vertices), len(faces)


def read_visual_size(source, entity):
    block_match = re.search(
        rf"minetest\.register_entity\({entity}, \{{(.*?)^\}}\)",
        source,
        re.MULTILINE | re.DOTALL,
    )
    require(block_match is not None, f"{entity}: entitetsdefinitionen mangler")
    size_match = re.search(
        r"visual_size = \{x = ([0-9.]+), y = ([0-9.]+)(?:, z = ([0-9.]+))?\}",
        block_match.group(1),
    )
    require(size_match is not None, f"{entity}: visual_size mangler")
    x, y, z = size_match.groups()
    return float(x), float(y), float(z if z is not None else x)


def require_size(actual, expected, label):
    require(
        all(math.isclose(value, target, abs_tol=0.000001) for value, target in zip(actual, expected)),
        f"{label}: forventede {expected}, fik {actual}",
    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    parser.add_argument("obj", type=Path)
    parser.add_argument("init", type=Path)
    args = parser.parse_args()

    bounds = measure_neck(B3DModel(args.model))
    for actual, expected in zip(bounds, EXPECTED_NECK_BOUNDS):
        require_size(actual, expected, "neck1-grænser")
    vertex_count, face_count = read_obj(args.obj)
    source = args.init.read_text(encoding="utf-8")
    dragon_size = read_visual_size(source, "VISUAL_NAME")
    collar_size = read_visual_size(source, "COLLAR_NAME")
    require_size(dragon_size, (3.0, 3.0, 3.0), "Dragemodellens skalering")
    require_size(collar_size, (1.25, 1.25, 1.25), "Halsbåndets egen skalering")
    effective = tuple(dragon * collar for dragon, collar in zip(dragon_size, collar_size))
    require_size(effective, (3.75, 3.75, 3.75), "Halsbåndets effektive skalering")

    formatted = " ".join(
        f"{axis}[{bound[0]:.6f},{bound[1]:.6f}]"
        for axis, bound in zip("XYZ", bounds)
    )
    print(f"neck1: 48 fulde vægte; {formatted}")
    print(f"Halsbånds-OBJ: {vertex_count} hjørner, {face_count} flader; SHA-256 bestået")
    print("Skalering: drage 3 × halsbånd 1,25 = effektiv 3,75 på alle akser")
    print("Halsbåndsgeometri og skalering bestået")


if __name__ == "__main__":
    main()
