#!/usr/bin/env python3
import argparse
from pathlib import Path

from b3d_model import B3DModel
from selection_geometry import read_gait

TAIL_BONES = tuple(f"tail{index}" for index in range(1, 13))


def quaternion_error(first, second):
    return min(
        sum((a - b) ** 2 for a, b in zip(first, second)),
        sum((a + b) ** 2 for a, b in zip(first, second)),
    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    parser.add_argument("gait", type=Path)
    args = parser.parse_args()
    static, neutral, keys = read_gait(args.gait)
    expected_bones = set(TAIL_BONES)
    if not expected_bones.issubset(neutral):
        raise AssertionError("Neutralstillingen mangler haleknogler")
    model = B3DModel(args.model)
    maximum_error = 0.0
    tip_positions = []
    for index, key in enumerate(keys):
        if not expected_bones.issubset(key):
            raise AssertionError(f"Gangnøgle {index} mangler haleknogler")
        overrides = dict(static)
        overrides.update(key)
        pose = model.pose(overrides, frame=0.0)
        target = model.pose(frame=index * 20.0 / len(keys))
        for bone in TAIL_BONES:
            joint = model.by_name[bone]
            error = quaternion_error(
                pose["locals"][joint].rotation,
                target["locals"][joint].rotation,
            )
            maximum_error = max(maximum_error, error)
        tip_positions.append(model.joint_position(pose, "tail12"))
    if maximum_error > 0.000001:
        raise AssertionError(f"Halens lokale rotationer afviger: {maximum_error}")
    minimum_y = min(position[1] for position in tip_positions)
    maximum_y = max(position[1] for position in tip_positions)
    travel = maximum_y - minimum_y
    if travel <= 1.0:
        raise AssertionError(f"Halespidsen bevæger sig kun {travel:.6f} rå enheder")
    print(
        f"Halevalidering bestået: {len(TAIL_BONES)} knogler, {len(keys)} nøgler; "
        f"maksimal quaternionfejl {maximum_error:.9f}; "
        f"halespidsens Y-bevægelse {travel:.6f} rå enheder"
    )


if __name__ == "__main__":
    main()
