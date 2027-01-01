#!/usr/bin/env python3
import argparse
import itertools
import math
import random
from dataclasses import dataclass
from pathlib import Path

from b3d_model import (
    B3DModel,
    NEUTRAL,
    WING_CANDIDATES,
    Transform,
    apply_relative_rotation,
    matrix_multiply,
    matrix_transform,
    measure_body,
    mirrored_overrides,
    quat_conjugate,
    quat_matrix_transposed,
    quat_normalize,
)

CHAINS = {
    "hand.left": ("arm.upper.left", "arm.middle.left", "hand.left"),
    "hand.right": ("arm.upper.right", "arm.middle.right", "hand.right"),
    "foot.left": ("leg.upper.left", "leg.middle.left", "foot.left"),
    "foot.right": ("leg.upper.right", "leg.middle.right", "foot.right"),
}
TAIL_BONES = tuple(f"tail{index}" for index in range(1, 13))
TAIL_IDLE_AMPLITUDE = 2.4
TAIL_WALK_AMPLITUDE = 1.0
TAIL_IDLE_FREQUENCY = 0.25
TAIL_PHASE_STEP = 1.0 / len(TAIL_BONES)
RENDER_CHAINS = {**CHAINS, "tail": TAIL_BONES}
PHASE_OFFSETS = {
    "hand.left": 0.0,
    "foot.right": 0.0,
    "hand.right": 0.5,
    "foot.left": 0.5,
}
STANCE_FRACTION = 0.6
STATIC_BONES = (
    "body",
    "neck1",
    "head",
    "wingbone1left",
    "wingbone1right",
    "wingbone2left",
    "wingbone2right",
)


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def subtract(a, b):
    return tuple(x - y for x, y in zip(a, b))


def scale(vector, scalar):
    return tuple(value * scalar for value in vector)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def length(vector):
    return math.sqrt(dot(vector, vector))


def unit(vector):
    return scale(vector, 1.0 / length(vector))


def center(positions):
    return tuple(sum(position[i] for position in positions) / len(positions) for i in range(3))


def rotation_from_to(source, target):
    source = unit(source)
    target = unit(target)
    cosine = dot(source, target)
    if cosine >= 1.0:
        return (0.0, 0.0, 0.0, 1.0)
    if cosine <= -1.0:
        return (1.0, 0.0, 0.0, 0.0)
    axis = cross(source, target)
    return quat_normalize((axis[0], axis[1], axis[2], 1.0 + cosine))


def rotate(quaternion, vector):
    return matrix_transform(quat_matrix_transposed(quaternion), vector)


def basis(matrix):
    return (
        (matrix[0], matrix[1], matrix[2]),
        (matrix[4], matrix[5], matrix[6]),
        (matrix[8], matrix[9], matrix[10]),
    )


def matrix_with_basis(vectors):
    matrix = [0.0] * 16
    matrix[0:3] = vectors[0]
    matrix[4:7] = vectors[1]
    matrix[8:11] = vectors[2]
    matrix[15] = 1.0
    return tuple(matrix)


def static_overrides(wing_candidate="C/D"):
    overrides = dict(NEUTRAL)
    overrides.update(mirrored_overrides(WING_CANDIDATES[wing_candidate]))
    return overrides


def animated_transform(model, joint):
    transform = Transform(joint.rest.translation, joint.rest.rotation, joint.rest.scale)
    for channel in ("position", "scale", "rotation"):
        value = model._channel_value(joint.keys[channel], 0.0, channel == "rotation")
        if value is not None:
            if channel == "position":
                transform.translation = value
            elif channel == "scale":
                transform.scale = value
            else:
                transform.rotation = value
    return transform


def skeleton(model, overrides):
    globals_ = []
    for joint in model.joints:
        transform = animated_transform(model, joint)
        if joint.name in overrides:
            transform = apply_relative_rotation(transform, overrides[joint.name])
        local = transform.matrix()
        globals_.append(
            matrix_multiply(globals_[joint.parent], local)
            if joint.parent is not None else local
        )
    return globals_


Vec3 = tuple[float, float, float]


@dataclass
class Leg:
    name: str
    chain: tuple[str, str, str]
    representatives: list[int]
    sole_indices: list[int]
    local_center: Vec3 = (0.0, 0.0, 0.0)
    rotation: tuple[float, ...] = ()
    neutral_center: Vec3 = (0.0, 0.0, 0.0)
    neutral_sole_y: float = 0.0
    reference: tuple[float, ...] = ()
    parent_global: tuple[float, ...] = ()
    animated: tuple[Transform, ...] = ()


def build_leg(model, name, neutral_pose):
    chain = CHAINS[name]
    joint_id = model.by_name[name]
    dominated = [
        index for index, vertex in enumerate(model.vertices)
        if vertex.weights and max(vertex.weights, key=lambda item: item[1])[0] == joint_id
    ]
    groups = {}
    for index in dominated:
        key = tuple(round(value, 5) for value in neutral_pose["positions"][index])
        groups.setdefault(key, []).append(index)
    bottom = sorted(groups, key=lambda position: position[1])[:4]
    if len(bottom) != 4:
        raise ValueError(f"{name}: fire unikke sålhjørner blev ikke fundet")
    representatives = [groups[position][0] for position in bottom]
    sole_indices = [index for position in bottom for index in groups[position]]
    positions = [neutral_pose["positions"][index] for index in representatives]
    neutral_center = center(positions)
    normal = None
    for triple in itertools.permutations(range(4), 3):
        first, second, third = [positions[index] for index in triple]
        candidate = cross(subtract(second, first), subtract(third, first))
        if length(candidate) > 1e-8:
            normal = unit(candidate)
            break
    if normal is None:
        raise ValueError(f"{name}: sålens normal kunne ikke beregnes")
    if normal[1] < 0:
        normal = scale(normal, -1.0)
    correction = rotation_from_to(normal, (0.0, 1.0, 0.0))
    if length(subtract(rotate(correction, normal), (0.0, 1.0, 0.0))) > length(
        subtract(rotate(quat_conjugate(correction), normal), (0.0, 1.0, 0.0))
    ):
        correction = quat_conjugate(correction)
    corrected_basis = [rotate(correction, vector) for vector in basis(neutral_pose["globals"][joint_id])]
    rotation = matrix_with_basis(corrected_basis)
    local_positions = [
        matrix_transform(model.bind_inverses[joint_id], model.vertices[index].position)
        for index in representatives
    ]
    reference = tuple(
        math.radians(value)
        for bone in chain
        for value in NEUTRAL[bone]
    )
    first_joint = model.joints[model.by_name[chain[0]]]
    parent_global = neutral_pose["globals"][first_joint.parent]
    animated = tuple(
        animated_transform(model, model.joints[model.by_name[bone]]) for bone in chain
    )
    return Leg(
        name=name,
        chain=chain,
        representatives=representatives,
        sole_indices=sole_indices,
        local_center=center(local_positions),
        rotation=rotation,
        neutral_center=neutral_center,
        neutral_sole_y=min(position[1] for position in positions),
        reference=reference,
        parent_global=parent_global,
        animated=animated,
    )


def build_legs(model, wing_candidate="C/D"):
    pose = model.pose(static_overrides(wing_candidate))
    return {name: build_leg(model, name, pose) for name in CHAINS}


def phase_motion(phase, stride, lift):
    phase = phase % 1.0
    if phase < STANCE_FRACTION:
        return stride * (0.5 - phase / STANCE_FRACTION), 0.0, True
    swing = (phase - STANCE_FRACTION) / (1.0 - STANCE_FRACTION)
    return (
        -stride * 0.5 + stride * swing,
        lift * math.sin(math.pi * swing),
        False,
    )


def target_for(leg, phase, stride, lift, ground_y):
    dz, dy, stance = phase_motion(phase, stride, lift)
    desired = (
        leg.neutral_center[0],
        ground_y + dy,
        leg.neutral_center[2] + dz,
    )
    rotated_center = matrix_transform(leg.rotation, leg.local_center)
    translation = subtract(desired, rotated_center)
    target = list(leg.rotation)
    target[12:15] = translation
    return tuple(target), desired, stance


def angles_override(leg, angles):
    return {
        bone: tuple(math.degrees(value) for value in angles[index * 3:index * 3 + 3])
        for index, bone in enumerate(leg.chain)
    }


def tail_angles_override(angles):
    return {
        bone: tuple(math.degrees(value) for value in angles[index * 3:index * 3 + 3])
        for index, bone in enumerate(TAIL_BONES)
    }


def generate_tail_keys(static, key_count):
    keys = []
    for index in range(key_count):
        phase = index / key_count
        angles = []
        for bone_index, bone in enumerate(TAIL_BONES):
            base = static[bone]
            wave = math.radians(TAIL_WALK_AMPLITUDE) * math.sin(
                2 * math.pi * (phase - bone_index * TAIL_PHASE_STEP)
            )
            angles.extend((
                math.radians(base[0]) + wave,
                math.radians(base[1]),
                math.radians(base[2]),
            ))
        keys.append(tuple(angles))
    return keys


def evaluate_leg(model, static, leg, angles, target, desired):
    parent = leg.parent_global
    for index, bone in enumerate(leg.chain):
        angles_degrees = tuple(math.degrees(value) for value in angles[index * 3:index * 3 + 3])
        transform = apply_relative_rotation(leg.animated[index], angles_degrees)
        parent = matrix_multiply(parent, transform.matrix())
    foot = parent
    joint_id = model.by_name[leg.name]
    skin = matrix_multiply(foot, model.bind_inverses[joint_id])
    positions = [
        matrix_transform(skin, model.vertices[index].position)
        for index in leg.representatives
    ]
    actual_center = center(positions)
    position_error = subtract(actual_center, desired)
    direction_error = subtract(basis(foot)[2], basis(target)[2])
    flat_error = [position[1] - desired[1] for position in positions]
    spread = max(position[1] for position in positions) - min(position[1] for position in positions)
    residual = (
        list(position_error)
        + [value * 2.0 for value in flat_error]
        + [value * 0.2 for value in direction_error]
        + [value * 0.01 for value in subtract(angles, leg.reference)]
    )
    metrics = {
        "position": length(position_error),
        "orientation": length(direction_error),
        "spread": spread,
        "center": actual_center,
    }
    return residual, metrics


def solve_linear(matrix, vector):
    size = len(vector)
    rows = [list(matrix[row]) + [vector[row]] for row in range(size)]
    for column in range(size):
        pivot = max(range(column, size), key=lambda row: abs(rows[row][column]))
        if abs(rows[pivot][column]) < 1e-14:
            raise ValueError("Singulært IK-system")
        rows[column], rows[pivot] = rows[pivot], rows[column]
        divisor = rows[column][column]
        rows[column] = [value / divisor for value in rows[column]]
        for row in range(size):
            if row == column:
                continue
            factor = rows[row][column]
            rows[row] = [
                rows[row][index] - factor * rows[column][index]
                for index in range(size + 1)
            ]
    return [rows[row][-1] for row in range(size)]


def residual_norm(residual):
    return math.sqrt(dot(residual, residual))


def optimize_leg(model, static, leg, target, desired, initial):
    angles = tuple(initial)
    damping = 0.001
    metrics = {}
    for iteration in range(80):
        residual, metrics = evaluate_leg(model, static, leg, angles, target, desired)
        if metrics["position"] < 0.0002 and metrics["orientation"] < 0.0002 and metrics["spread"] < 0.0002:
            return angles, metrics, iteration
        columns = []
        epsilon = 0.00001
        for index in range(9):
            plus = list(angles)
            minus = list(angles)
            plus[index] += epsilon
            minus[index] -= epsilon
            plus_residual, _ = evaluate_leg(model, static, leg, plus, target, desired)
            minus_residual, _ = evaluate_leg(model, static, leg, minus, target, desired)
            columns.append([
                (plus_residual[row] - minus_residual[row]) / (2.0 * epsilon)
                for row in range(len(residual))
            ])
        normal = [[0.0] * 9 for _ in range(9)]
        gradient = [0.0] * 9
        for row in range(9):
            for column in range(9):
                normal[row][column] = sum(
                    columns[row][index] * columns[column][index]
                    for index in range(len(residual))
                )
            gradient[row] = -sum(
                columns[row][index] * residual[index] for index in range(len(residual))
            )
        for index in range(9):
            normal[index][index] += damping * max(1.0, normal[index][index])
        try:
            delta = solve_linear(normal, gradient)
        except ValueError:
            damping *= 10.0
            continue
        largest = max(abs(value) for value in delta)
        if largest > 0.35:
            delta = [value * 0.35 / largest for value in delta]
        candidate = tuple(angles[index] + delta[index] for index in range(9))
        candidate_residual, candidate_metrics = evaluate_leg(
            model, static, leg, candidate, target, desired
        )
        if residual_norm(candidate_residual) < residual_norm(residual):
            angles = candidate
            metrics = candidate_metrics
            damping = max(1e-9, damping / 3.0)
        else:
            damping *= 10.0
        if damping > 1e12:
            break
    residual, metrics = evaluate_leg(model, static, leg, angles, target, desired)
    return angles, metrics, 80


def solve_leg(model, static, leg, target, desired, initial):
    original_reference = leg.reference
    leg.reference = tuple(initial)
    try:
        rng = random.Random(f"{leg.name}:{desired}")
        best = None
        for attempt in range(16):
            if attempt == 0:
                start = tuple(initial)
            else:
                radius = min(1.2, attempt * 0.08)
                start = tuple(value + rng.uniform(-radius, radius) for value in initial)
            angles, metrics, iterations = optimize_leg(model, static, leg, target, desired, start)
            score = metrics["position"] + metrics["orientation"] + metrics["spread"]
            score += 0.0001 * length(subtract(angles, initial))
            if best is None or score < best[0]:
                best = (score, angles, metrics, iterations)
            if metrics["position"] < 0.0005 and metrics["orientation"] < 0.01 and metrics["spread"] < 0.0005:
                return angles, metrics, iterations
        score, angles, metrics, iterations = best
        if metrics["position"] > 0.005 or metrics["orientation"] > 0.02 or metrics["spread"] > 0.005:
            raise ValueError(f"{leg.name}: IK konvergerede ikke: {metrics}")
        return angles, metrics, iterations
    finally:
        leg.reference = original_reference


def interpolate_keys(keys, sample, samples, key_count):
    position = sample * key_count / (samples - 1)
    left = int(math.floor(position)) % key_count
    right = (left + 1) % key_count
    time = position - math.floor(position)
    return tuple(
        first + (second - first) * time
        for first, second in zip(keys[left], keys[right])
    )


def cycle_score(records):
    angles = [record[0] for record in records]
    differences = [
        abs(math.degrees(second - first))
        for index, current in enumerate(angles)
        for first, second in zip(current, angles[(index + 1) % len(angles)])
    ]
    return max(differences), sum(differences) / len(differences)


def generate(
    model, stride, lift, ground_extra, rider_offset, wing_candidate="C/D",
    samples=257, key_count=128, passes=2,
):
    if (samples - 1) % key_count != 0:
        raise ValueError("Antallet af intervaller skal være deleligt med nøgleantallet")
    static = static_overrides(wing_candidate)
    body = measure_body(model, model.pose(static))
    legs = build_legs(model, wing_candidate)
    ground_y = max(leg.neutral_sole_y for leg in legs.values()) + ground_extra
    solved = {}
    for name, leg in legs.items():
        best = None
        initial = leg.reference
        for pass_index in range(passes):
            records = []
            angles = initial
            for sample in range(samples):
                phase = (sample / (samples - 1) + PHASE_OFFSETS[name]) % 1.0
                target, desired, _ = target_for(leg, phase, stride, lift, ground_y)
                angles, metrics, iterations = solve_leg(
                    model, static, leg, target, desired, angles
                )
                if sample < samples - 1:
                    records.append((angles, metrics))
                if sample % 16 == 0 and pass_index == passes - 1:
                    print(f"{name} stilling {sample}/{samples - 1}: {metrics}")
            score = cycle_score(records)
            print(f"{name} cyklus {pass_index + 1}: maks {score[0]:.3f}°, middel {score[1]:.3f}°")
            if best is None or score < best[0]:
                best = (score, records)
            initial = angles
        records = best[1]
        records.append(records[0])
        solved[name] = records
    step = (samples - 1) // key_count
    keys = {
        name: [records[index * step][0] for index in range(key_count)]
        for name, records in solved.items()
    }
    keys["tail"] = generate_tail_keys(static, key_count)
    maximum_center_error = 0.0
    maximum_spread = 0.0
    minimum_mesh_y = None
    minimum_bone = None
    for sample in range(samples):
        phase = sample / (samples - 1)
        overrides = dict(static)
        for name, leg in legs.items():
            angles = interpolate_keys(keys[name], sample, samples, key_count)
            overrides.update(angles_override(leg, angles))
        tail_angles = interpolate_keys(keys["tail"], sample, samples, key_count)
        overrides.update(tail_angles_override(tail_angles))
        pose = model.pose(overrides)
        mesh_minimum = min(position[1] for position in pose["positions"])
        if minimum_mesh_y is None or mesh_minimum < minimum_mesh_y:
            minimum_mesh_y = mesh_minimum
            vertex_index = min(
                range(len(model.vertices)), key=lambda index: pose["positions"][index][1]
            )
            weights = model.vertices[vertex_index].weights
            dominant = max(weights, key=lambda item: item[1])[0]
            minimum_bone = model.joints[dominant].name
        for name, leg in legs.items():
            leg_phase = (phase + PHASE_OFFSETS[name]) % 1.0
            _, desired, _ = target_for(leg, leg_phase, stride, lift, ground_y)
            positions = [pose["positions"][index] for index in leg.representatives]
            error = length(subtract(center(positions), desired))
            spread = max(position[1] for position in positions) - min(position[1] for position in positions)
            maximum_center_error = max(maximum_center_error, error)
            maximum_spread = max(maximum_spread, spread)
    maximum_jump = 0.0
    for name, leg_keys in keys.items():
        for index, angles in enumerate(leg_keys):
            following = leg_keys[(index + 1) % key_count]
            for first, second in zip(angles, following):
                maximum_jump = max(maximum_jump, abs(math.degrees(second - first)))
    ground_offset = -3.0 * minimum_mesh_y
    failures = []
    if maximum_center_error > 0.02:
        failures.append(f"Sålcenterfejl {maximum_center_error:.6f} overstiger 0,02")
    if maximum_spread > 0.0075:
        failures.append(f"Sålhældning {maximum_spread:.6f} overstiger 0,0075")
    if maximum_jump > 15.0:
        failures.append(f"Vinkelspring {maximum_jump:.3f}° overstiger 15°")
    allowed_minimum_bones = {bone for chain in CHAINS.values() for bone in chain}
    if minimum_bone not in allowed_minimum_bones:
        failures.append(f"Meshens laveste punkt tilhører {minimum_bone}, ikke et ben")
    sole_clearance_blocks = (ground_y - minimum_mesh_y) * 0.3
    if sole_clearance_blocks > 0.075:
        failures.append(f"Sålafstand {sole_clearance_blocks:.6f} blokke overstiger 0,075")
    expected_wing = mirrored_overrides(WING_CANDIDATES[wing_candidate])
    if any(static[bone] != angles for bone, angles in expected_wing.items()):
        failures.append(f"Gangdata bruger ikke vingekandidat {wing_candidate}")
    if rider_offset <= 0 or rider_offset > body["rider_reference_offset"]:
        failures.append("Rytteroffset skal være positivt og må ikke overstige den teoretiske reference")
    report = {
        "samples": samples,
        "key_count": key_count,
        "stride": stride,
        "lift": lift,
        "ground_y": ground_y,
        "ground_offset": ground_offset,
        "wing_candidate": wing_candidate,
        "rider_offset": rider_offset,
        "rider_reference_offset": body["rider_reference_offset"],
        "sole_clearance_blocks": sole_clearance_blocks,
        "maximum_center_error": maximum_center_error,
        "maximum_spread": maximum_spread,
        "maximum_jump": maximum_jump,
        "minimum_mesh_y": minimum_mesh_y,
        "minimum_bone": minimum_bone,
        "failures": failures,
    }
    return static, keys, report


def render_lua(static, keys, report):
    lines = [
        "return {",
        f"\tstride_blocks = {report['stride'] * 0.3:.6f},",
        f"\tstance_fraction = {STANCE_FRACTION:.6f},",
        f"\tground_offset = {report['ground_offset']:.6f},",
        f"\twing_candidate = \"{report['wing_candidate']}\",",
        f"\trider_offset = {report['rider_offset']:.6f},",
        f"\trider_reference_offset = {report['rider_reference_offset']:.6f},",
        f"\ttail_idle_amplitude = {TAIL_IDLE_AMPLITUDE:.6f},",
        f"\ttail_walk_amplitude = {TAIL_WALK_AMPLITUDE:.6f},",
        f"\ttail_idle_frequency = {TAIL_IDLE_FREQUENCY:.6f},",
        f"\ttail_phase_step = {TAIL_PHASE_STEP:.6f},",
        "\tstatic = {",
    ]
    for bone in STATIC_BONES:
        angles = static[bone]
        lines.append(
            f"\t\t[\"{bone}\"] = {{ x = {angles[0]:.6f}, y = {angles[1]:.6f}, z = {angles[2]:.6f} }},"
        )
    lines.append("\t},")
    lines.append("\tneutral = {")
    for chain in RENDER_CHAINS.values():
        for bone in chain:
            angles = NEUTRAL[bone]
            lines.append(
                f"\t\t[\"{bone}\"] = {{ x = {angles[0]:.6f}, y = {angles[1]:.6f}, z = {angles[2]:.6f} }},"
            )
    lines.append("\t},")
    lines.append("\tkeys = {")
    key_count = report["key_count"]
    for index in range(key_count):
        lines.append("\t\t{")
        for name, chain in RENDER_CHAINS.items():
            angles = keys[name][index]
            for bone_index, bone in enumerate(chain):
                values = tuple(math.degrees(value) for value in angles[bone_index * 3:bone_index * 3 + 3])
                lines.append(
                    f"\t\t\t[\"{bone}\"] = {{ x = {values[0]:.6f}, y = {values[1]:.6f}, z = {values[2]:.6f} }},"
                )
        lines.append("\t\t},")
    lines.append("\t},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def print_report(report):
    print(f"Gangdata: {report['samples']} stillinger, {report['key_count']} nøgler; vinge {report['wing_candidate']}")
    print(f"Skridtlængde: {report['stride']:.6f} rå enheder; svingløft: {report['lift']:.6f}")
    print(f"Planlagt sålhøjde: {report['ground_y']:.6f}; meshminimum: {report['minimum_mesh_y']:.6f} ({report['minimum_bone']})")
    print(f"Attach-offset: {report['ground_offset']:.6f}; sålafstand: {report['sole_clearance_blocks']:.6f} blokke")
    print(f"Rytteroffset: {report['rider_offset']:.6f}; teoretisk reference: {report['rider_reference_offset']:.6f}")
    print(f"Største sålcenterfejl: {report['maximum_center_error']:.6f}")
    print(f"Største sålhældning: {report['maximum_spread']:.6f}")
    print(f"Største vinkelspring: {report['maximum_jump']:.3f}°")
    if report["failures"]:
        for failure in report["failures"]:
            print(f"FEJL: {failure}")
    else:
        print("Numerisk gangvalidering bestået")


def probe(model, stride, lift, ground_extra, wing_candidate):
    static = static_overrides(wing_candidate)
    legs = build_legs(model, wing_candidate)
    ground_y = max(leg.neutral_sole_y for leg in legs.values()) + ground_extra
    print(f"Fælles rå sålhøjde: {ground_y:.6f}; skridt: {stride:.3f}; løft: {lift:.3f}")
    for name, leg in legs.items():
        target, desired, _ = target_for(leg, PHASE_OFFSETS[name], stride, lift, ground_y)
        angles, metrics, iterations = solve_leg(
            model, static, leg, target, desired, leg.reference
        )
        degrees = tuple(round(math.degrees(value), 4) for value in angles)
        print(f"{name}: iterationer={iterations}, mål={metrics}, grader={degrees}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model")
    parser.add_argument("--probe", action="store_true")
    parser.add_argument("--stride", type=float, default=2.0)
    parser.add_argument("--lift", type=float, default=0.5)
    parser.add_argument("--ground-extra", type=float, default=0.1)
    parser.add_argument("--rider-offset", type=float, default=2.8)
    parser.add_argument("--wing-candidate", choices=sorted(WING_CANDIDATES), default="C/D")
    parser.add_argument("--samples", type=int, default=257)
    parser.add_argument("--keys", type=int, default=128)
    parser.add_argument("--passes", type=int, default=2)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--check", type=Path)
    args = parser.parse_args()
    model = B3DModel(args.model)
    if args.probe:
        probe(model, args.stride, args.lift, args.ground_extra, args.wing_candidate)
        return
    if not args.output and not args.check:
        parser.error("Angiv --output eller --check")
    static, keys, report = generate(
        model,
        args.stride,
        args.lift,
        args.ground_extra,
        args.rider_offset,
        args.wing_candidate,
        args.samples,
        args.keys,
        args.passes,
    )
    print_report(report)
    if report["failures"]:
        raise SystemExit(1)
    content = render_lua(static, keys, report)
    if args.check:
        expected = args.check.read_text()
        if content != expected:
            print(f"FEJL: {args.check} svarer ikke til den deterministiske generering")
            raise SystemExit(1)
        print(f"Reproducerbare gangdata bekræftet: {args.check}")
        return
    args.output.write_text(content)
    print(f"Gangdata skrevet til {args.output}")


if __name__ == "__main__":
    main()
