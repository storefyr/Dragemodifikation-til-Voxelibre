#!/usr/bin/env python3
import argparse
import math
import pathlib
import re
import struct
import zlib

PHASES = (0, 16, 32, 48, 64, 80, 96, 112)
YAW_ANGLES = (0, 90, 180, 270)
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
GROUND_VIEWS = {
    **VIEWS,
    "rear": ("rear-", "DRAGEMOD_VISUAL_REAR_", "(0,81.375,-14)"),
}
MARKER_PATTERN = re.compile(
    r"(DRAGEMOD_VISUAL_(?:(?:FRONT|THREEQUARTER|REAR)_)?(?:NEUTRAL|PHASE_\d+)) "
    r"spiller=(\S+) controller=(\S+) visual=(\S+)"
)
COLLAR_MARKER_PATTERN = re.compile(
    r"DRAGEMOD_VISUAL_COLLAR_(\d+) spiller=(\S+) controller=(\S+) visual=(\S+) "
    r"egen=([0-9.]+) parent=([0-9.]+) effektiv=([0-9.]+)"
)
MOTION_MARKER_PATTERN = re.compile(
    r"DRAGEMOD_MOTION_FRAME_(\d{2}) spiller=(\S+) controller=(\S+) visual=(\S+) "
    r"time=([0-9.]+) phase=([0-9.]+)"
)
FLIGHT_MARKER_PATTERN = re.compile(
    r"(DRAGEMOD_FLIGHT_(SIDE|FRONT|THREEQUARTER|RIDE)_FRAME_(\d{2})) "
    r"spiller=(\S+) controller=(\S+) visual=(\S+) "
    r"range=(\d+),(\d+) speed=([0-9.]+)"
)
YAW_MARKER_PATTERN = re.compile(
    r"DRAGEMOD_VISUAL_YAW_(\d{3}) spiller=(\S+) controller=(\S+) visual=(\S+) "
    r"controller_yaw=([0-9.-]+) visual_yaw=([0-9.-]+)"
)
RIDE_MARKER_PATTERN = re.compile(
    r"DRAGEMOD_RIDE_READY spiller=(\S+) controller=(\S+) visual=(\S+) "
    r"first=(\S+) back=(\S+) front=(\S+) camera=(\S+) "
    r"fov=([0-9.]+) fov_multiplier=(true|false) fov_transition=([0-9.]+)"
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


def decode_png(path):
    data = path.read_bytes()
    offset = 8
    compressed = bytearray()
    width = None
    height = None
    bit_depth = None
    color_type = None
    interlace = None
    while offset < len(data):
        length = struct.unpack(">I", data[offset : offset + 4])[0]
        kind = data[offset + 4 : offset + 8]
        payload = data[offset + 8 : offset + 8 + length]
        if kind == b"IHDR":
            width, height, bit_depth, color_type, _, _, interlace = struct.unpack(
                ">IIBBBBB", payload
            )
        elif kind == b"IDAT":
            compressed.extend(payload)
        offset += 12 + length
        if kind == b"IEND":
            break
    require(
        bit_depth == 8 and color_type in (2, 6) and interlace == 0,
        f"{path.stem}: yawsammenligning kræver 8-bit RGB eller RGBA uden interlace",
    )
    channels = 3 if color_type == 2 else 4
    raw = zlib.decompress(bytes(compressed))
    stride = width * channels
    require(
        len(raw) == height * (stride + 1),
        f"{path.stem}: uventet dekompresseret PNG-størrelse",
    )
    pixels = bytearray()
    previous = bytearray(stride)
    cursor = 0
    for _ in range(height):
        filter_type = raw[cursor]
        cursor += 1
        row = bytearray(raw[cursor : cursor + stride])
        cursor += stride
        for index in range(stride):
            left = row[index - channels] if index >= channels else 0
            above = previous[index]
            upper_left = previous[index - channels] if index >= channels else 0
            if filter_type == 0:
                predictor = 0
            elif filter_type == 1:
                predictor = left
            elif filter_type == 2:
                predictor = above
            elif filter_type == 3:
                predictor = (left + above) // 2
            elif filter_type == 4:
                estimate = left + above - upper_left
                left_distance = abs(estimate - left)
                above_distance = abs(estimate - above)
                upper_left_distance = abs(estimate - upper_left)
                if left_distance <= above_distance and left_distance <= upper_left_distance:
                    predictor = left
                elif above_distance <= upper_left_distance:
                    predictor = above
                else:
                    predictor = upper_left
            else:
                raise ValueError(f"{path.stem}: ukendt PNG-filter {filter_type}")
            row[index] = (row[index] + predictor) & 0xFF
        pixels.extend(row)
        previous = row
    return width, height, channels, pixels


def png_rmse_percent(first_path, second_path):
    first_width, first_height, first_channels, first = decode_png(first_path)
    second_width, second_height, second_channels, second = decode_png(second_path)
    require(
        (first_width, first_height, first_channels)
        == (second_width, second_height, second_channels),
        "Yawbillederne har forskellige formater",
    )
    squared_difference = 0
    for offset in range(0, len(first), first_channels):
        for channel in range(3):
            difference = first[offset + channel] - second[offset + channel]
            squared_difference += difference * difference
    sample_count = first_width * first_height * 3
    return 100.0 * math.sqrt(squared_difference / sample_count) / 255.0


def expected_markers(view, phases=PHASES):
    _, prefix, _ = GROUND_VIEWS[view]
    return {prefix + "NEUTRAL"} | {prefix + f"PHASE_{phase}" for phase in phases}


def validate_positions(log_path, views=None, phases=None):
    views = VIEWS if views is None else views
    phases = PHASES if phases is None else phases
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
    for view in views:
        expected_player = GROUND_VIEWS[view][2]
        expected = expected_markers(view, phases)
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
            f"{view}: {len(expected)} markører; spiller={player}, "
            f"controller={controller}, visual={visual}"
        )
    require(
        set(observations) == all_expected,
        f"Uventede positionsmarkører: {sorted(set(observations) - all_expected)}",
    )


def validate_idle(output, log_path, views, phases):
    text = log_path.read_text(errors="replace")
    require("hvile_styrke=0.000" in text, "Hvileserien mangler logget gangstyrke 0")
    require(len(phases) >= 2, "Hvileserien kræver mindst to faser")
    for view, (file_prefix, _, _) in views.items():
        first = output / f"{file_prefix}phase-{phases[0]:02d}.png"
        differences = [
            png_rmse_percent(first, output / f"{file_prefix}phase-{phase:02d}.png")
            for phase in phases[1:]
        ]
        maximum = max(differences)
        require(maximum > 0.5, f"{view}: hvilehalen er visuelt frossen")
        print(f"{view}: største hvilebilledforskel {maximum:.4f}% RMSE")


def position_values(position):
    values = tuple(float(value) for value in position.strip("()").split(","))
    require(len(values) == 3, f"Ugyldig position: {position}")
    return values


def validate_yaw(output, log_path):
    text = log_path.read_text(errors="replace")
    observations = {}
    for angle, player, controller, visual, controller_yaw, visual_yaw in YAW_MARKER_PATTERN.findall(text):
        degrees = int(angle)
        value = (player, controller, visual, float(controller_yaw), float(visual_yaw))
        require(
            degrees not in observations or observations[degrees] == value,
            f"Yaw {degrees}: modstridende markører",
        )
        observations[degrees] = value
    require(set(observations) == set(YAW_ANGLES), "Yawserien mangler eller har uventede vinkler")
    for degrees in YAW_ANGLES:
        player, controller, visual, controller_yaw, visual_yaw = observations[degrees]
        require(player == "(14,81.375,0)", f"Yaw {degrees}: kameraet flyttede sig")
        require(
            controller == "(0,80,0)" and visual == "(0,80,0)",
            f"Yaw {degrees}: uventede modelpositioner {controller} og {visual}",
        )
        yaw_error = abs(
            (controller_yaw - math.radians(degrees) + math.pi) % (2 * math.pi) - math.pi
        )
        require(
            yaw_error < 0.0001,
            f"Yaw {degrees}: controlleren rapporterer {controller_yaw}",
        )
        print(
            f"Yaw {degrees:03d}: controller={controller_yaw:.6f}, "
            f"lokal model-yaw={visual_yaw:.6f}"
        )
    baseline = output / "yaw-000.png"
    for degrees in YAW_ANGLES[1:]:
        difference = png_rmse_percent(baseline, output / f"yaw-{degrees:03d}.png")
        require(
            difference > 2.0,
            f"Yaw {degrees}: kun {difference:.3f} % RMSE fra 0°; verdensorienteringen kan være låst",
        )
        print(f"Yaw {degrees:03d}: {difference:.3f} % RMSE fra 0°")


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


def validate_ride_flight_positions(log_path):
    text = log_path.read_text(errors="replace")
    observations = {}
    for match in FLIGHT_MARKER_PATTERN.findall(text):
        marker, view, _, player, controller, visual, first, last, speed = match
        if view != "RIDE":
            continue
        value = (player, controller, visual, int(first), int(last), float(speed))
        require(
            marker not in observations or observations[marker] == value,
            f"{marker}: modstridende markører",
        )
        observations[marker] = value
    expected_markers = set()
    for frame in FLIGHT_FRAMES:
        marker = f"DRAGEMOD_FLIGHT_RIDE_FRAME_{frame:02d}"
        expected_markers.add(marker)
        require(marker in observations, f"Manglende monteret flyvemarkør {marker}")
        player, controller, visual, first, last, speed = observations[marker]
        require(player != "mangler", f"{marker}: spillerpositionen mangler")
        require(
            controller == "(0,80,0)" and visual == "(0,80,0)",
            f"{marker}: uventede modelpositioner {controller} og {visual}",
        )
        require(first == frame and last == frame, f"{marker}: forkert frameområde {first},{last}")
        require(speed == 0.0, f"{marker}: animationen er ikke frosset")
    require(
        set(observations) == expected_markers,
        f"Uventede monterede flyvemarkører: {sorted(set(observations) - expected_markers)}",
    )
    print("Monteret flyvning: 9 markører med frosne frames og faste modelpositioner")


def validate_ride_position(log_path, camera_mode, camera_z, camera_y, fov_multiplier):
    text = log_path.read_text(errors="replace")
    matches = RIDE_MARKER_PATTERN.findall(text)
    require(matches, "Ridekamera: markøren mangler")
    require(all(match == matches[0] for match in matches), "Ridekamera: modstridende markører")
    player, controller, visual, first, back, front, actual_mode, actual_fov, actual_multiplier, actual_transition = matches[0]
    require(player != "mangler", "Ridekamera: spillerpositionen mangler")
    require(
        controller == "(0,80,0)" and visual == "(0,80,0)",
        f"Ridekamera: uventede modelpositioner {controller} og {visual}",
    )
    require(actual_mode == camera_mode, f"Ridekamera: forventede {camera_mode}, fik {actual_mode}")
    require(position_values(first) == (0.0, 20.0, 0.0), f"Ridekamera: forkert førstepersonsoffset {first}")
    for label, value in (("bag", back), ("front", front)):
        require(
            position_values(value) == (0.0, camera_y, camera_z),
            f"Ridekamera: forkert {label}offset {value}; forventede Y={camera_y}, Z={camera_z}",
        )
    require(
        abs(float(actual_fov) - fov_multiplier) < 0.0001,
        f"Ridekamera: forkert FOV {actual_fov}; forventede {fov_multiplier}",
    )
    require(
        (actual_multiplier == "true") == (fov_multiplier != 0),
        f"Ridekamera: forkert FOV-type {actual_multiplier}",
    )
    require(float(actual_transition) == 0.0, "Ridekamera: FOV-overgangen er ikke øjeblikkelig")
    print(
        f"Ridekamera: {actual_mode}, førsteperson={first}, bag={back}, front={front}, "
        f"FOV={actual_fov}, multiplikator={actual_multiplier}"
    )


def parse_views(value):
    if value is None:
        return VIEWS
    names = [name for name in re.split(r"[,\s]+", value.strip()) if name]
    require(names, "Mindst ét visuelt kamera skal vælges")
    require(len(names) == len(set(names)), "Visuelle kameraer må ikke gentages")
    unknown = set(names) - set(GROUND_VIEWS)
    require(not unknown, f"Ukendte visuelle kameraer: {sorted(unknown)}")
    return {name: GROUND_VIEWS[name] for name in names}


def parse_phases(value):
    if value is None:
        return PHASES
    words = [word for word in re.split(r"[,\s]+", value.strip()) if word]
    phases = tuple(int(word) for word in words)
    require(len(phases) == len(set(phases)), "Gangfaser må ikke gentages")
    require(all(0 <= phase <= 127 for phase in phases), "Gangfaser skal ligge mellem 0 og 127")
    return phases


def parse_collar_scales(value):
    words = [word for word in re.split(r"[,\s]+", value.strip()) if word]
    require(1 <= len(words) <= 4, "Halsbåndsserien kræver fra én til fire skalaer")
    try:
        scales = tuple(float(word) for word in words)
    except ValueError:
        raise ValueError("Halsbåndsserien indeholder en ugyldig skala") from None
    require(
        all(math.isfinite(scale) and scale > 0 for scale in scales),
        "Halsbåndsskalaer skal være endelige og positive",
    )
    require(len(scales) == len(set(scales)), "Halsbåndsskalaer må ikke gentages")
    return tuple(words)


def validate_collar_scales(log_path, scales, views):
    require(len(views) == 1, "Halsbåndsserien kræver præcist ét kamera")
    view_name, view = next(iter(views.items()))
    expected_player = view[2]
    text = log_path.read_text(errors="replace")
    observations = {}
    for match in COLLAR_MARKER_PATTERN.findall(text):
        index, player, controller, visual, own, parent, effective = match
        index = int(index)
        value = (player, controller, visual, float(own), float(parent), float(effective))
        require(
            index not in observations or observations[index] == value,
            f"Halsbåndsskala {index}: modstridende markører",
        )
        observations[index] = value
    require(
        set(observations) == set(range(1, len(scales) + 1)),
        "Halsbåndsserien mangler eller har uventede markører",
    )
    for index, scale_text in enumerate(scales, 1):
        player, controller, visual, own, parent, effective = observations[index]
        expected = float(scale_text)
        require(player == expected_player, f"Halsbånd {scale_text}: kameraet flyttede sig")
        require(
            controller == "(0,80,0)" and visual == "(0,80,0)",
            f"Halsbånd {scale_text}: uventede modelpositioner",
        )
        require(abs(own - expected) < 0.0005, f"Halsbånd {scale_text}: forkert egen skala {own}")
        require(abs(parent - 3.0) < 0.0005, f"Halsbånd {scale_text}: forkert parentskala {parent}")
        require(
            abs(effective - expected * parent) < 0.001,
            f"Halsbånd {scale_text}: forkert effektiv skala {effective}",
        )
        print(
            f"Halsbånd {scale_text}: egen={own:.3f}, parent={parent:.3f}, "
            f"effektiv={effective:.3f}, fast {view_name}-kamera"
        )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--motion", action="store_true")
    parser.add_argument("--idle", action="store_true")
    parser.add_argument("--flight", action="store_true")
    parser.add_argument("--yaw", action="store_true")
    parser.add_argument("--ride", action="store_true")
    parser.add_argument("--ride-flight", action="store_true")
    parser.add_argument("--collar-scales")
    parser.add_argument("--camera-mode", choices=("first", "third", "third_front"), default="third")
    parser.add_argument("--camera-z", type=float, default=-5.0)
    parser.add_argument("--camera-y", type=float, default=0.0)
    parser.add_argument("--fov-multiplier", type=float, default=0.0)
    parser.add_argument("--views")
    parser.add_argument("--phases")
    parser.add_argument("output", type=pathlib.Path)
    parser.add_argument("server_log", type=pathlib.Path)
    args = parser.parse_args()
    require(
        sum(
            bool(selected)
            for selected in (
                args.motion,
                args.idle,
                args.flight,
                args.yaw,
                args.ride,
                args.ride_flight,
                args.collar_scales,
            )
        )
        <= 1,
        "Kun én visuel serie kan vælges",
    )
    ground_views = parse_views(args.views)
    ground_phases = parse_phases(args.phases)
    collar_scales = (
        parse_collar_scales(args.collar_scales) if args.collar_scales is not None else None
    )
    expected_files = set()
    if collar_scales is not None:
        expected_files = {
            f"collar-{index}-{scale}" for index, scale in enumerate(collar_scales, 1)
        }
    elif args.yaw:
        expected_files = {f"yaw-{angle:03d}" for angle in YAW_ANGLES}
    elif args.ride_flight:
        expected_files = {f"ride-flight-{frame:02d}" for frame in FLIGHT_FRAMES}
    elif args.ride:
        expected_files = {f"ride-{args.camera_mode}"}
    elif args.flight:
        for file_prefix in FLIGHT_FILE_PREFIXES.values():
            expected_files.update(file_prefix + f"{frame:02d}" for frame in FLIGHT_FRAMES)
    elif args.motion:
        expected_files = {f"motion-{index:02d}" for index in range(9)}
    else:
        for file_prefix, _, _ in ground_views.values():
            expected_files.add(file_prefix + "neutral")
            expected_files.update(file_prefix + f"phase-{phase:02d}" for phase in ground_phases)
    actual_files = {path.stem for path in args.output.glob("*.png")}
    require(
        actual_files == expected_files,
        f"PNG-filafvigelse: {sorted(actual_files ^ expected_files)}",
    )
    for name in sorted(expected_files):
        validate_png(args.output / f"{name}.png")
    print(f"PNG: {len(expected_files)} komplette 960x720-filer med gyldige CRC og IEND")
    if collar_scales is not None:
        validate_collar_scales(args.server_log, collar_scales, ground_views)
    elif args.yaw:
        validate_yaw(args.output, args.server_log)
    elif args.ride_flight:
        validate_ride_flight_positions(args.server_log)
    elif args.ride:
        validate_ride_position(args.server_log, args.camera_mode, args.camera_z, args.camera_y, args.fov_multiplier)
    elif args.flight:
        validate_flight_positions(args.server_log)
    elif args.motion:
        validate_motion_positions(args.server_log)
    elif args.idle:
        validate_positions(args.server_log, ground_views, ground_phases)
        validate_idle(args.output, args.server_log, ground_views, ground_phases)
    else:
        validate_positions(args.server_log, ground_views, ground_phases)
    print("Visuel validering bestået")


if __name__ == "__main__":
    main()
