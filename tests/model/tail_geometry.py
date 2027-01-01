#!/usr/bin/env python3
import argparse
from pathlib import Path

from b3d_model import B3DModel
from selection_geometry import (
    TAIL_BONES,
    apply_tail_wave,
    read_gait,
    read_tail_parameters,
)


def measure_wave(model, static, neutral, tail):
    tip_positions = []
    maximum_deviation = 0.0
    for sample in range(257):
        phase = sample / 256
        overrides = dict(static)
        for bone, angles in neutral.items():
            if bone not in TAIL_BONES:
                overrides[bone] = angles
        apply_tail_wave(
            overrides, static, neutral, phase, tail["amplitude"], tail["phase_step"]
        )
        for bone in TAIL_BONES:
            base = static[bone] if bone in static else neutral[bone]
            maximum_deviation = max(
                maximum_deviation, abs(overrides[bone][0] - base[0])
            )
        pose = model.pose(overrides, frame=0.0)
        tip_positions.append(model.joint_position(pose, "tail12"))
    minimum_y = min(position[1] for position in tip_positions)
    maximum_y = max(position[1] for position in tip_positions)
    return maximum_y - minimum_y, maximum_deviation


def validate_keys(static, neutral, keys, tail):
    for index, key in enumerate(keys):
        expected = {}
        apply_tail_wave(
            expected,
            static,
            neutral,
            index / len(keys),
            tail["amplitude"],
            tail["phase_step"],
        )
        for bone in TAIL_BONES:
            for axis in range(3):
                if abs(key[bone][axis] - expected[bone][axis]) > 0.0001:
                    raise AssertionError(
                        f"Halenøgle {index} afviger for {bone} akse {axis}"
                    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    parser.add_argument("gait", type=Path)
    args = parser.parse_args()
    static, neutral, keys = read_gait(args.gait)
    tail = read_tail_parameters(args.gait)
    expected_bones = set(TAIL_BONES)
    if not expected_bones.issubset(neutral):
        raise AssertionError("Neutralstillingen mangler haleknogler")
    model = B3DModel(args.model)
    if not expected_bones.issubset(model.by_name):
        raise AssertionError("Modellen mangler haleknogler")
    if tail["amplitude"] != 2.4:
        raise AssertionError("Halens fastlåste amplitude er ændret")
    if tail["frequency"] <= 0 or tail["phase_step"] <= 0:
        raise AssertionError("Halens faseparametre skal være positive")
    validate_keys(static, neutral, keys, tail)
    travel, deviation = measure_wave(model, static, neutral, tail)
    if deviation > 2.4001:
        raise AssertionError("Halens ledudsving overskrider den fastlåste grænse")
    if travel <= 0.5:
        raise AssertionError(f"Den terrestre hale bevæger sig kun {travel:.6f} rå enheder")
    print(
        f"Halevalidering bestået: {len(TAIL_BONES)} knogler, {len(keys)} nøgler; "
        f"terrestrisk Y-bevægelse {travel:.6f} rå enheder; "
        f"maksimalt ledudsving {deviation:.6f}°"
    )


if __name__ == "__main__":
    main()
