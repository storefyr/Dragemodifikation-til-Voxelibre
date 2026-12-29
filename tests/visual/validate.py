#!/usr/bin/env python3
import argparse
import pathlib
import re
import struct
import zlib

PHASES = (0, 4, 8, 12, 16, 20, 24, 28)
VIEWS = {
    "side": ("", "DRAGEMOD_VISUAL_", "(14,81.375,0)"),
    "front": ("front-", "DRAGEMOD_VISUAL_FRONT_", "(0,81.375,14)"),
    "threequarter": (
        "threequarter-",
        "DRAGEMOD_VISUAL_THREEQUARTER_",
        "(10,81.375,10)",
    ),
}
MARKER_PATTERN = re.compile(
    r"(DRAGEMOD_VISUAL_(?:(?:FRONT|THREEQUARTER)_)?(?:NEUTRAL|PHASE_\d+)) "
    r"spiller=(\S+) controller=(\S+) visual=(\S+)"
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate_png(path):
    data = path.read_bytes()
    require(data[:8] == b"\x89PNG\r\n\x1a\n", f"{path.stem}: ugyldig PNG-signatur")
    offset = 8
    kind = None
    width = None
    height = None
    while offset < len(data):
        require(offset + 12 <= len(data), f"{path.stem}: afkortet PNG-chunk")
        length = struct.unpack(">I", data[offset : offset + 4])[0]
        kind = data[offset + 4 : offset + 8]
        end = offset + 12 + length
        require(end <= len(data), f"{path.stem}: afkortet {kind!r}-chunk")
        payload = data[offset + 8 : offset + 8 + length]
        expected_crc = struct.unpack(">I", data[offset + 8 + length : end])[0]
        actual_crc = zlib.crc32(kind + payload) & 0xFFFFFFFF
        require(actual_crc == expected_crc, f"{path.stem}: CRC-fejl i {kind!r}")
        if kind == b"IHDR":
            require(length == 13, f"{path.stem}: ugyldig IHDR-længde")
            width, height = struct.unpack(">II", payload[:8])
        offset = end
        if kind == b"IEND":
            require(length == 0, f"{path.stem}: IEND har indhold")
            break
    require(kind == b"IEND" and offset == len(data), f"{path.stem}: manglende afsluttende IEND")
    require((width, height) == (960, 720), f"{path.stem}: uventet størrelse {width}x{height}")


def expected_markers(view):
    _, prefix, _ = VIEWS[view]
    return {prefix + "NEUTRAL"} | {prefix + f"PHASE_{phase}" for phase in PHASES}


def validate_positions(log_path):
    text = log_path.read_text(errors="replace")
    observations = {}
    for marker, player, controller, visual in MARKER_PATTERN.findall(text):
        value = (player, controller, visual)
        require(
            marker not in observations or observations[marker] == value,
            f"{marker}: modstridende positioner",
        )
        observations[marker] = value
    all_expected = set()
    for view, (_, _, expected_player) in VIEWS.items():
        expected = expected_markers(view)
        all_expected.update(expected)
        missing = expected - set(observations)
        require(not missing, f"{view}: manglende markører {sorted(missing)}")
        values = {observations[marker] for marker in expected}
        require(len(values) == 1, f"{view}: varierede positioner {values}")
        player, controller, visual = next(iter(values))
        require(player == expected_player, f"{view}: uventet spillerposition {player}")
        require(
            controller == "(0,80,0)" and visual == "(0,80,0)",
            f"{view}: uventede modelpositioner {controller} og {visual}",
        )
        print(
            f"{view}: 9 markører; spiller={player}, "
            f"controller={controller}, visual={visual}"
        )
    require(
        set(observations) == all_expected,
        f"Uventede positionsmarkører: {sorted(set(observations) - all_expected)}",
    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=pathlib.Path)
    parser.add_argument("server_log", type=pathlib.Path)
    args = parser.parse_args()
    expected_files = set()
    for view, (file_prefix, _, _) in VIEWS.items():
        expected_files.add(file_prefix + "neutral")
        expected_files.update(file_prefix + f"phase-{phase:02d}" for phase in PHASES)
    actual_files = {path.stem for path in args.output.glob("*.png")}
    require(
        actual_files == expected_files,
        f"PNG-filafvigelse: {sorted(actual_files ^ expected_files)}",
    )
    for name in sorted(expected_files):
        validate_png(args.output / f"{name}.png")
    print(f"PNG: {len(expected_files)} komplette 960x720-filer med gyldige CRC og IEND")
    validate_positions(args.server_log)
    print("Visuel validering bestået")


if __name__ == "__main__":
    main()
