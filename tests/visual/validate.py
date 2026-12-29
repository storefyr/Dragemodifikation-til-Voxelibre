#!/usr/bin/env python3
import argparse
import pathlib
import re
import struct
import zlib

PHASES = (0, 16, 32, 48, 64, 80, 96, 112)
FLIGHT_FRAMES = (0, 4, 5, 6, 10, 12, 15, 16, 20)
FLIGHT_FILE_PREFIXES = {
    "side": "flight-side-",
    "front": "flight-front-",
    "threequarter": "flight-threequarter-",
}
MOTION_START_Z = -1.5
MOTION_SPEED = 0.12
MOTION_PHASE_RATE = 0.12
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
MOTION_MARKER_PATTERN = re.compile(
    r"DRAGEMOD_MOTION_FRAME_(\d{2}) spiller=(\S+) controller=(\S+) visual=(\S+) "
    r"time=([0-9.]+) phase=([0-9.]+)"
)
FLIGHT_MARKER_PATTERN = re.compile(
    r"(DRAGEMOD_FLIGHT_(SIDE|FRONT|THREEQUARTER)_FRAME_(\d{2})) "
    r"spiller=(\S+) controller=(\S+) visual=(\S+) "
    r"range=(\d+),(\d+) speed=([0-9.]+)"
)
RIDE_MARKER_PATTERN = re.compile(
    r"DRAGEMOD_RIDE_READY spiller=(\S+) controller=(\S+) visual=(\S+) "
    r"first=(\S+) back=(\S+) front=(\S+) camera=(\S+)"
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


def position_values(position):
    values = tuple(float(value) for value in position.strip("()").split(","))
    require(len(values) == 3, f"Ugyldig position: {position}")
    return values


def validate_motion_positions(log_path):
    text = log_path.read_text(errors="replace")
    observations = {}
    for frame, player, controller, visual, time_value, phase in MOTION_MARKER_PATTERN.findall(text):
        index = int(frame)
        value = (player, controller, visual, float(time_value), float(phase))
        require(
            index not in observations or observations[index] == value,
            f"Bevægelsesframe {index}: modstridende markører",
        )
        observations[index] = value
    require(set(observations) == set(range(9)), "Bevægelsesserien mangler markører")
    previous_time = None
    previous_z = None
    first_time = None
    first_z = None
    for index in range(9):
        player, controller, visual, time_value, phase = observations[index]
        require(player == "(14,81.375,0)", f"Frame {index}: kameraet flyttede sig")
        controller_values = position_values(controller)
        visual_values = position_values(visual)
        require(controller_values[:2] == (0.0, 80.0), f"Frame {index}: forkert controllerposition")
        require(visual_values[:2] == (0.0, 80.0), f"Frame {index}: forkert modelposition")
        controller_z = controller_values[2]
        visual_z = visual_values[2]
        require(abs(controller_z - visual_z) < 0.25, f"Frame {index}: modellen følger ikke controlleren")
        expected_z = MOTION_START_Z + MOTION_SPEED * time_value
        require(abs(controller_z - expected_z) < 0.05, f"Frame {index}: Z og tid er ikke synkroniserede")
        require(0.0 <= phase < 1.0, f"Frame {index}: ugyldig gangfase {phase}")
        expected_phase = (time_value * MOTION_PHASE_RATE) % 1.0
        phase_error = abs(phase - expected_phase)
        phase_error = min(phase_error, 1.0 - phase_error)
        require(phase_error < 0.0005, f"Frame {index}: gangfasen følger ikke tiden")
        if previous_time is not None:
            require(time_value > previous_time, f"Frame {index}: tiden står stille")
            require(controller_z > previous_z, f"Frame {index}: dragen bevæger sig ikke fremad")
        else:
            first_time = time_value
            first_z = controller_z
        previous_time = time_value
        previous_z = controller_z
    require(previous_time - first_time >= 20.0, "Bevægelsesserien er for kort")
    require(previous_z - first_z >= 2.0, "Bevægelsesserien dækker for lidt afstand")
    print(
        f"Bevægelse: 9 markører; tid={first_time:.3f}–{previous_time:.3f} s, "
        f"Z={first_z:.3f}–{previous_z:.3f}, fast kamera"
    )


def validate_flight_positions(log_path):
    text = log_path.read_text(errors="replace")
    observations = {}
    for match in FLIGHT_MARKER_PATTERN.findall(text):
        marker, _, _, player, controller, visual, first, last, speed = match
        value = (player, controller, visual, int(first), int(last), float(speed))
        require(
            marker not in observations or observations[marker] == value,
            f"{marker}: modstridende markører",
        )
        observations[marker] = value
    expected_markers = set()
    for view, (_, _, expected_player) in VIEWS.items():
        for frame in FLIGHT_FRAMES:
            marker = f"DRAGEMOD_FLIGHT_{view.upper()}_FRAME_{frame:02d}"
            expected_markers.add(marker)
            require(marker in observations, f"{view}: manglende flyvemarkør {marker}")
            player, controller, visual, first, last, speed = observations[marker]
            require(player == expected_player, f"{marker}: uventet spillerposition {player}")
            require(
                controller == "(0,80,0)" and visual == "(0,80,0)",
                f"{marker}: uventede modelpositioner {controller} og {visual}",
            )
            require(first == frame and last == frame, f"{marker}: forkert frameområde {first},{last}")
            require(speed == 0.0, f"{marker}: animationen er ikke frosset")
    require(
        set(observations) == expected_markers,
        f"Uventede flyvemarkører: {sorted(set(observations) - expected_markers)}",
    )
    print("Flyvning: 27 markører med præcise frameområder og faste positioner")


def validate_ride_position(log_path, camera_mode, camera_z):
    text = log_path.read_text(errors="replace")
    matches = RIDE_MARKER_PATTERN.findall(text)
    require(matches, "Ridekamera: markøren mangler")
    require(all(match == matches[0] for match in matches), "Ridekamera: modstridende markører")
    player, controller, visual, first, back, front, actual_mode = matches[0]
    require(player != "mangler", "Ridekamera: spillerpositionen mangler")
    require(
        controller == "(0,80,0)" and visual == "(0,80,0)",
        f"Ridekamera: uventede modelpositioner {controller} og {visual}",
    )
    require(actual_mode == camera_mode, f"Ridekamera: forventede {camera_mode}, fik {actual_mode}")
    require(position_values(first) == (0.0, 20.0, 0.0), f"Ridekamera: forkert førstepersonsoffset {first}")
    for label, value in (("bag", back), ("front", front)):
        require(
            position_values(value) == (0.0, 0.0, camera_z),
            f"Ridekamera: forkert {label}offset {value}; forventede Z={camera_z}",
        )
    print(f"Ridekamera: {actual_mode}, førsteperson={first}, bag={back}, front={front}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--motion", action="store_true")
    parser.add_argument("--flight", action="store_true")
    parser.add_argument("--ride", action="store_true")
    parser.add_argument("--camera-mode", choices=("third", "third_front"), default="third")
    parser.add_argument("--camera-z", type=float, default=-5.0)
    parser.add_argument("output", type=pathlib.Path)
    parser.add_argument("server_log", type=pathlib.Path)
    args = parser.parse_args()
    require(
        sum(bool(selected) for selected in (args.motion, args.flight, args.ride)) <= 1,
        "Kun én visuel serie kan vælges",
    )
    expected_files = set()
    if args.ride:
        expected_files = {f"ride-{args.camera_mode}"}
    elif args.flight:
        for file_prefix in FLIGHT_FILE_PREFIXES.values():
            expected_files.update(file_prefix + f"{frame:02d}" for frame in FLIGHT_FRAMES)
    elif args.motion:
        expected_files = {f"motion-{index:02d}" for index in range(9)}
    else:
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
    if args.ride:
        validate_ride_position(args.server_log, args.camera_mode, args.camera_z)
    elif args.flight:
        validate_flight_positions(args.server_log)
    elif args.motion:
        validate_motion_positions(args.server_log)
    else:
        validate_positions(args.server_log)
    print("Visuel validering bestået")


if __name__ == "__main__":
    main()
