import argparse
import math
import re
from pathlib import Path

from b3d_model import B3DModel


def parse_angles(block):
    pattern = re.compile(
        r'\["([^"]+)"\] = \{ x = (-?\d+\.\d+), y = (-?\d+\.\d+), z = (-?\d+\.\d+) \}'
    )
    return {
        match.group(1): tuple(float(match.group(index)) for index in range(2, 5))
        for match in pattern.finditer(block)
    }


def read_section(text, name):
    match = re.search(rf'\n\t{name} = \{{\n(.*?)\n\t\}},', text, re.DOTALL)
    if not match:
        raise AssertionError(f"Gangafsnittet {name} mangler")
    return match.group(1)


def read_gait(path):
    text = path.read_text(encoding="utf-8")
    static = parse_angles(read_section(text, "static"))
    neutral = parse_angles(read_section(text, "neutral"))
    keys_text = read_section(text, "keys")
    keys = [
        parse_angles(block)
        for block in re.findall(r'\t\t\{\n(.*?)\n\t\t\},', keys_text, re.DOTALL)
    ]
    if len(keys) != 128:
        raise AssertionError(f"Forventede 128 gangnøgler, fik {len(keys)}")
    for key in keys:
        if set(key) != set(neutral):
            raise AssertionError("Gangnøgle og neutralstilling har forskellige knogler")
    return static, neutral, keys


def measure(model, static, neutral, keys):
    minimum = [float("inf")] * 3
    maximum = [float("-inf")] * 3

    def include(positions):
        for position in positions:
            for axis in range(3):
                minimum[axis] = min(minimum[axis], position[axis])
                maximum[axis] = max(maximum[axis], position[axis])

    key_count = len(keys)
    for sample in range(257):
        phase = sample / 256 * key_count
        first_index = math.floor(phase) % key_count
        second_index = (first_index + 1) % key_count
        fraction = phase - math.floor(phase)
        overrides = dict(static)
        for bone, neutral_angles in neutral.items():
            first = keys[first_index][bone]
            second = keys[second_index][bone]
            overrides[bone] = tuple(
                neutral_angles[axis]
                + (first[axis] + (second[axis] - first[axis]) * fraction - neutral_angles[axis])
                for axis in range(3)
            )
        include(model.pose(overrides, frame=0.0)["positions"])
    for frame in range(21):
        include(model.pose(frame=float(frame))["positions"])
    margin = 0.1
    return (
        [math.floor((value * 0.3 - margin) * 1000) / 1000 for value in minimum]
        + [math.ceil((value * 0.3 + margin) * 1000) / 1000 for value in maximum]
    )


def read_selectionbox(path):
    text = path.read_text(encoding="utf-8")
    visual = text.split("minetest.register_entity(VISUAL_NAME, {", 1)[1].split(
        "minetest.register_entity(COLLAR_NAME", 1
    )[0]
    if not re.search(r'\bpointable = true\b', visual):
        raise AssertionError("Den synlige dragemodel er ikke pegbar")
    match = re.search(r'selectionbox = \{([^}]+)\}', visual, re.DOTALL)
    if not match:
        raise AssertionError("Den synlige dragemodels selectionbox mangler")
    if not re.search(r'\brotate = true\b', match.group(1)):
        raise AssertionError("Selectionboxen roterer ikke med modellen")
    values = [float(value) for value in re.findall(r'-?\d+\.\d+', match.group(1))]
    if len(values) != 6:
        raise AssertionError(f"Forventede seks selectionbox-koordinater, fik {len(values)}")
    return values


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    parser.add_argument("gait", type=Path)
    parser.add_argument("init", type=Path)
    args = parser.parse_args()
    static, neutral, keys = read_gait(args.gait)
    expected = measure(B3DModel(args.model), static, neutral, keys)
    actual = read_selectionbox(args.init)
    for index, (actual_value, expected_value) in enumerate(zip(actual, expected), 1):
        if abs(actual_value - expected_value) > 0.00001:
            raise AssertionError(
                f"Selectionbox-koordinat {index}: forventede {expected_value}, fik {actual_value}"
            )
    print(f"Selectionbox bestået for 257 gangstillinger og 21 flyvebilleder: {actual}")


if __name__ == "__main__":
    main()
