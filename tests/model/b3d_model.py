#!/usr/bin/env python3
import argparse
import json
import math
import struct
from dataclasses import dataclass, field
from pathlib import Path

Vec3 = tuple[float, float, float]
Quat = tuple[float, float, float, float]
Matrix = tuple[float, ...]


def vec_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def vec_scale(a, scalar):
    return (a[0] * scalar, a[1] * scalar, a[2] * scalar)


def vec_lerp(a, b, time):
    return (
        a[0] + (b[0] - a[0]) * time,
        a[1] + (b[1] - a[1]) * time,
        a[2] + (b[2] - a[2]) * time,
    )


def quat_normalize(q):
    length = math.sqrt(sum(value * value for value in q))
    return tuple(value / length for value in q)


def quat_conjugate(q):
    return (-q[0], -q[1], -q[2], q[3])


def quat_from_euler(euler):
    x, y, z = euler
    sr = math.sin(x * 0.5)
    cr = math.cos(x * 0.5)
    sp = math.sin(y * 0.5)
    cp = math.cos(y * 0.5)
    sy = math.sin(z * 0.5)
    cy = math.cos(z * 0.5)
    cpcy = cp * cy
    spcy = sp * cy
    cpsy = cp * sy
    spsy = sp * sy
    return quat_normalize((
        sr * cpcy - cr * spsy,
        cr * spcy + sr * cpsy,
        cr * cpsy - sr * spcy,
        cr * cpcy + sr * spsy,
    ))


def quat_multiply(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (
        bw * ax + bx * aw + by * az - bz * ay,
        bw * ay + by * aw + bz * ax - bx * az,
        bw * az + bz * aw + bx * ay - by * ax,
        bw * aw - bx * ax - by * ay - bz * az,
    )


def quat_dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def quat_slerp(a, b, time):
    dot = quat_dot(a, b)
    if dot < 0:
        a = tuple(-value for value in a)
        dot = -dot
    if dot <= 0.999:
        theta = math.acos(max(-1.0, min(1.0, dot)))
        inverse_sine = 1.0 / math.sin(theta)
        first = math.sin(theta * (1.0 - time)) * inverse_sine
        second = math.sin(theta * time) * inverse_sine
        return tuple(a[i] * first + b[i] * second for i in range(4))
    return quat_normalize(tuple(a[i] * (1.0 - time) + b[i] * time for i in range(4)))


def quat_to_euler(q):
    x, y, z, w = q
    sqw = w * w
    sqx = x * x
    sqy = y * y
    sqz = z * z
    test = 2.0 * (y * w - x * z)
    if abs(test - 1.0) <= 0.000001:
        return (0.0, math.pi / 2.0, -2.0 * math.atan2(x, w))
    if abs(test + 1.0) <= 0.000001:
        return (0.0, -math.pi / 2.0, 2.0 * math.atan2(x, w))
    return (
        math.atan2(2.0 * (y * z + x * w), -sqx - sqy + sqz + sqw),
        math.asin(max(-1.0, min(1.0, test))),
        math.atan2(2.0 * (x * y + z * w), sqx - sqy - sqz + sqw),
    )


def quat_matrix_transposed(q):
    x, y, z, w = quat_normalize(q)
    matrix = [0.0] * 16
    matrix[0] = 1.0 - 2.0 * y * y - 2.0 * z * z
    matrix[4] = 2.0 * x * y + 2.0 * z * w
    matrix[8] = 2.0 * x * z - 2.0 * y * w
    matrix[1] = 2.0 * x * y - 2.0 * z * w
    matrix[5] = 1.0 - 2.0 * x * x - 2.0 * z * z
    matrix[9] = 2.0 * z * y + 2.0 * x * w
    matrix[2] = 2.0 * x * z + 2.0 * y * w
    matrix[6] = 2.0 * z * y - 2.0 * x * w
    matrix[10] = 1.0 - 2.0 * x * x - 2.0 * y * y
    matrix[15] = 1.0
    return tuple(matrix)


@dataclass
class Transform:
    translation: Vec3 = (0.0, 0.0, 0.0)
    rotation: Quat = (0.0, 0.0, 0.0, 1.0)
    scale: Vec3 = (1.0, 1.0, 1.0)

    def matrix(self):
        matrix = list(quat_matrix_transposed(self.rotation))
        for row, scale in enumerate(self.scale):
            index = 4 * row
            for column in range(3):
                matrix[index + column] *= scale
        matrix[12], matrix[13], matrix[14] = self.translation
        return tuple(matrix)


def matrix_multiply(a, b):
    result = [0.0] * 16
    for row in range(4):
        for column in range(4):
            result[row * 4 + column] = sum(
                a[k * 4 + column] * b[row * 4 + k] for k in range(4)
            )
    return tuple(result)


def matrix_transform(matrix, vector):
    x, y, z = vector
    return (
        x * matrix[0] + y * matrix[4] + z * matrix[8] + matrix[12],
        x * matrix[1] + y * matrix[5] + z * matrix[9] + matrix[13],
        x * matrix[2] + y * matrix[6] + z * matrix[10] + matrix[14],
    )


def matrix_inverse(matrix):
    rows = [
        [matrix[row * 4 + column] for column in range(4)]
        + [1.0 if row == column else 0.0 for column in range(4)]
        for row in range(4)
    ]
    for column in range(4):
        pivot = max(range(column, 4), key=lambda row: abs(rows[row][column]))
        if abs(rows[pivot][column]) < 1e-15:
            raise ValueError("Singulær matrix")
        rows[column], rows[pivot] = rows[pivot], rows[column]
        divisor = rows[column][column]
        rows[column] = [value / divisor for value in rows[column]]
        for row in range(4):
            if row == column:
                continue
            factor = rows[row][column]
            rows[row] = [
                rows[row][index] - factor * rows[column][index]
                for index in range(8)
            ]
    return tuple(rows[row][4 + column] for row in range(4) for column in range(4))


def apply_relative_rotation(transform, euler_degrees):
    animated_euler = quat_to_euler(quat_conjugate(transform.rotation))
    animated_rotation = quat_from_euler(animated_euler)
    override_rotation = quat_from_euler(tuple(math.radians(value) for value in euler_degrees))
    combined = quat_multiply(override_rotation, animated_rotation)
    combined_euler = quat_to_euler(combined)
    rotation = quat_conjugate(quat_from_euler(combined_euler))
    return Transform(transform.translation, rotation, transform.scale)


@dataclass
class Joint:
    name: str
    parent: int | None
    rest: Transform
    bind_global: Matrix
    weight_entries: list[tuple[int, float]] = field(default_factory=list)
    keys: dict[str, list[tuple[float, object]]] = field(
        default_factory=lambda: {"position": [], "scale": [], "rotation": []}
    )


@dataclass
class Vertex:
    position: Vec3
    weights: list[tuple[int, float]] = field(default_factory=list)


class B3DModel:
    def __init__(self, path):
        self.data = Path(path).read_bytes()
        self.joints = []
        self.vertices = []
        self.vertices_start = 0
        self._parse()
        self._finalize_weights()
        self.bind_inverses = [matrix_inverse(joint.bind_global) for joint in self.joints]
        self.by_name = {joint.name: index for index, joint in enumerate(self.joints)}

    def _header(self, position):
        name = self.data[position:position + 4].decode("ascii")
        size = struct.unpack_from("<i", self.data, position + 4)[0]
        content = position + 8
        end = content + size
        if size < 0 or end > len(self.data):
            raise ValueError(f"Ugyldig chunk {name} ved byte {position}")
        return name, content, end

    def _string(self, position):
        end = self.data.index(0, position)
        return self.data[position:end].decode("utf-8"), end + 1

    def _floats(self, position, count):
        return struct.unpack_from("<" + "f" * count, self.data, position), position + 4 * count

    def _parse(self):
        name, content, end = self._header(0)
        if name != "BB3D":
            raise ValueError("Filen er ikke BB3D")
        version = struct.unpack_from("<i", self.data, content)[0]
        if version != 1:
            raise ValueError(f"Uunderstøttet B3D-version {version}")
        position = content + 4
        while position < end:
            chunk_name, chunk_content, chunk_end = self._header(position)
            if chunk_name == "NODE":
                self._parse_node(chunk_content, chunk_end, None)
            position = chunk_end

    def _parse_node(self, position, end, parent):
        name, position = self._string(position)
        values, position = self._floats(position, 10)
        translation = tuple(values[0:3])
        scale = tuple(values[3:6])
        rotation = (values[7], values[8], values[9], values[6])
        rest = Transform(translation, rotation, scale)
        local_matrix = rest.matrix()
        bind_global = (
            matrix_multiply(self.joints[parent].bind_global, local_matrix)
            if parent is not None else local_matrix
        )
        index = len(self.joints)
        joint = Joint(name, parent, rest, bind_global)
        self.joints.append(joint)
        while position < end:
            chunk_name, content, chunk_end = self._header(position)
            if chunk_name == "NODE":
                self._parse_node(content, chunk_end, index)
            elif chunk_name == "MESH":
                self._parse_mesh(content, chunk_end, index)
            elif chunk_name == "BONE":
                self._parse_bone(content, chunk_end, index)
            elif chunk_name == "KEYS":
                self._parse_keys(content, chunk_end, index)
            position = chunk_end

    def _parse_mesh(self, position, end, joint_index):
        self.vertices_start = len(self.vertices)
        position += 4
        joint = self.joints[joint_index]
        while position < end:
            chunk_name, content, chunk_end = self._header(position)
            if chunk_name == "VRTS":
                flags, sets, set_size = struct.unpack_from("<iii", self.data, content)
                cursor = content + 12
                floats_per_vertex = 3 + sets * set_size
                if flags & 1:
                    floats_per_vertex += 3
                if flags & 2:
                    floats_per_vertex += 4
                while cursor < chunk_end:
                    values, cursor = self._floats(cursor, floats_per_vertex)
                    position3 = tuple(values[0:3])
                    self.vertices.append(Vertex(matrix_transform(joint.bind_global, position3)))
            position = chunk_end

    def _parse_bone(self, position, end, joint_index):
        while position < end:
            vertex_id, strength = struct.unpack_from("<If", self.data, position)
            position += 8
            if strength > 0:
                self.joints[joint_index].weight_entries.append((self.vertices_start + vertex_id, strength))

    def _parse_keys(self, position, end, joint_index):
        flags = struct.unpack_from("<i", self.data, position)[0]
        position += 4
        joint = self.joints[joint_index]
        while position < end:
            frame = struct.unpack_from("<i", self.data, position)[0]
            position += 4
            frame = max(1, frame) - 1
            if flags & 1:
                values, position = self._floats(position, 3)
                joint.keys["position"].append((frame, tuple(values)))
            if flags & 2:
                values, position = self._floats(position, 3)
                joint.keys["scale"].append((frame, tuple(values)))
            if flags & 4:
                values, position = self._floats(position, 4)
                joint.keys["rotation"].append((frame, (values[1], values[2], values[3], values[0])))

    def _finalize_weights(self):
        for joint_index, joint in enumerate(self.joints):
            for vertex_id, strength in joint.weight_entries:
                weights = self.vertices[vertex_id].weights
                while len(weights) < 4:
                    weights.append((0, 0.0))
                minimum = min(range(4), key=lambda index: weights[index][1])
                if weights[minimum][1] > strength:
                    continue
                weights[minimum] = (joint_index, strength)
        for vertex in self.vertices:
            total = sum(weight for _, weight in vertex.weights)
            if abs(total) <= 1e-12:
                vertex.weights = []
                continue
            if abs(total - 1.0) > 1e-6:
                vertex.weights = [
                    (joint_id, weight / total) for joint_id, weight in vertex.weights
                ]
            vertex.weights = [
                (joint_id, weight) for joint_id, weight in vertex.weights
                if abs(weight) > 1e-6
            ]

    def _channel_value(self, frames, frame, rotation=False):
        if not frames:
            return None
        times = [item[0] for item in frames]
        import bisect
        next_index = bisect.bisect_left(times, frame)
        if next_index == 0:
            return frames[0][1]
        if next_index == len(frames):
            return frames[-1][1]
        previous_time, previous = frames[next_index - 1]
        next_time, following = frames[next_index]
        time = (frame - previous_time) / (next_time - previous_time)
        if rotation:
            return quat_slerp(previous, following, time)
        return vec_lerp(previous, following, time)

    def pose(self, overrides=None, frame=0.0):
        overrides = overrides or {}
        globals_ = []
        locals_ = []
        for index, joint in enumerate(self.joints):
            transform = Transform(joint.rest.translation, joint.rest.rotation, joint.rest.scale)
            for channel in ("position", "scale", "rotation"):
                value = self._channel_value(joint.keys[channel], frame, channel == "rotation")
                if value is not None:
                    if channel == "position":
                        transform.translation = value
                    elif channel == "scale":
                        transform.scale = value
                    else:
                        transform.rotation = value
            if joint.name in overrides:
                transform = apply_relative_rotation(transform, overrides[joint.name])
            local_matrix = transform.matrix()
            global_matrix = (
                matrix_multiply(globals_[joint.parent], local_matrix)
                if joint.parent is not None else local_matrix
            )
            locals_.append(transform)
            globals_.append(global_matrix)
        skin_matrices = [
            matrix_multiply(globals_[index], self.bind_inverses[index])
            for index in range(len(self.joints))
        ]
        positions = []
        for vertex in self.vertices:
            if not vertex.weights:
                positions.append(vertex.position)
                continue
            position = (0.0, 0.0, 0.0)
            for joint_id, weight in vertex.weights:
                transformed = matrix_transform(skin_matrices[joint_id], vertex.position)
                position = vec_add(position, vec_scale(transformed, weight))
            positions.append(position)
        return {"locals": locals_, "globals": globals_, "positions": positions}

    def joint_position(self, pose, name):
        matrix = pose["globals"][self.by_name[name]]
        return (matrix[12], matrix[13], matrix[14])

    def dominant_positions(self, pose, bone_name):
        joint_id = self.by_name[bone_name]
        values = []
        for vertex, position in zip(self.vertices, pose["positions"]):
            if not vertex.weights:
                continue
            dominant = max(vertex.weights, key=lambda item: item[1])[0]
            if dominant == joint_id:
                values.append(position)
        return values


def measure_body(model, pose):
    joint = model.joint_position(pose, "body")
    positions = model.dominant_positions(pose, "body")
    maximum_y = max(position[1] for position in positions)
    return {
        "joint": joint,
        "min_x": min(position[0] for position in positions),
        "max_x": max(position[0] for position in positions),
        "min_y": min(position[1] for position in positions),
        "max_y": maximum_y,
        "min_z": min(position[2] for position in positions),
        "max_z": max(position[2] for position in positions),
        "rider_reference_offset": maximum_y - joint[1],
    }


NEUTRAL = {
    "body": (0.0, 0.0, 0.0),
    "neck1": (-35.0, 0.0, 0.0),
    "head": (35.0, 0.0, 0.0),
    "tail1": (0.0, 0.0, 0.0),
    "tail2": (0.0, 0.0, 0.0),
    "tail3": (0.0, 0.0, 0.0),
    "tail4": (0.0, 0.0, 0.0),
    "tail5": (0.0, 0.0, 0.0),
    "tail6": (0.0, 0.0, 0.0),
    "tail7": (0.0, 0.0, 0.0),
    "tail8": (0.0, 0.0, 0.0),
    "tail9": (0.0, 0.0, 0.0),
    "tail10": (0.0, 0.0, 0.0),
    "tail11": (0.0, 0.0, 0.0),
    "tail12": (0.0, 0.0, 0.0),
    "arm.upper.left": (61.57423, -0.05461, -0.10235),
    "arm.middle.left": (-18.58475, -0.21943, -0.74172),
    "hand.left": (47.42486, 0.35914, 1.44131),
    "arm.upper.right": (61.57423, 0.05461, 0.10235),
    "arm.middle.right": (-18.58475, 0.21943, 0.74172),
    "hand.right": (47.42486, -0.35914, -1.44131),
    "leg.upper.left": (23.02370, -43.40875, -16.26044),
    "leg.middle.left": (60.0, 29.92536, -54.41504),
    "foot.left": (-14.15170, 37.58786, -64.61183),
    "leg.upper.right": (23.02370, 43.40875, 16.26044),
    "leg.middle.right": (60.0, -29.92536, 54.41504),
    "foot.right": (-14.15170, -37.58786, 64.61183),
}

WING_CANDIDATES = {
    "A": {
        "wingbone1left": (-2.83532, -5.71907, 114.70081),
        "wingbone2left": (85.71068, -153.30936, 154.03973),
    },
    "B": {
        "wingbone1left": (103.31920, 165.95838, 102.37245),
        "wingbone2left": (-161.13435, -142.17581, 41.05886),
    },
    "C": {
        "wingbone1left": (-59.65056, 29.28398, -76.72062),
        "wingbone2left": (89.75625, 88.94553, -94.59124),
    },
    "D": {
        "wingbone1left": (-84.35256, 8.36327, -74.77486),
        "wingbone2left": (-174.63569, -159.76028, -4.23706),
    },
    "E": {
        "wingbone1left": (-69.22317, 9.41200, -24.01258),
        "wingbone2left": (180.15165, 144.18388, -20.95465),
    },
}
WING_CANDIDATES["B/D"] = {
    "wingbone1left": WING_CANDIDATES["B"]["wingbone1left"],
    "wingbone2left": WING_CANDIDATES["D"]["wingbone2left"],
}
WING_CANDIDATES["C/D"] = {
    "wingbone1left": WING_CANDIDATES["C"]["wingbone1left"],
    "wingbone2left": WING_CANDIDATES["D"]["wingbone2left"],
}


def mirrored_overrides(overrides):
    result = dict(overrides)
    for name, angles in overrides.items():
        if name.endswith("left"):
            right = name[:-4] + "right"
            result[right] = (angles[0], -angles[1], -angles[2])
    return result


def validate(model):
    pose = model.pose(NEUTRAL)
    minimum = min(position[1] for position in pose["positions"])
    head = model.joint_position(pose, "head")
    tail = model.joint_position(pose, "tail1")
    result = {
        "joints": len(model.joints),
        "vertices": len(model.vertices),
        "mesh_min_y": minimum,
        "ground_attach_offset": -3.0 * minimum,
        "head": head,
        "tail1": tail,
        "body": measure_body(model, pose),
        "weight_sums": [
            sum(weight for _, weight in vertex.weights) for vertex in model.vertices
        ],
    }
    for bone in ("foot.left", "foot.right", "hand.left", "hand.right"):
        positions = model.dominant_positions(pose, bone)
        result[bone] = {
            "count": len(positions),
            "min_y": min((position[1] for position in positions), default=None),
            "max_y": max((position[1] for position in positions), default=None),
        }
    result["wing_candidates"] = {}
    for name, wing in WING_CANDIDATES.items():
        overrides = dict(NEUTRAL)
        overrides.update(mirrored_overrides(wing))
        candidate_pose = model.pose(overrides)
        wing_ids = {
            model.by_name[bone] for bone in (
                "wingbone1left", "wingbone1right", "wingbone2left", "wingbone2right"
            )
        }
        positions = [
            position for vertex, position in zip(model.vertices, candidate_pose["positions"])
            if vertex.weights and max(vertex.weights, key=lambda item: item[1])[0] in wing_ids
        ]
        bone_names = ("wingbone1left", "wingbone2left")
        result["wing_candidates"][name] = {
            "count": len(positions),
            "min_y": min(position[1] for position in positions),
            "max_y": max(position[1] for position in positions),
            "min_z": min(position[2] for position in positions),
            "max_z": max(position[2] for position in positions),
            "max_abs_x": max(abs(position[0]) for position in positions),
            "joints": {
                bone: model.joint_position(candidate_pose, bone) for bone in bone_names
            },
            "max_bone_y": {
                bone: max(position[1] for position in model.dominant_positions(candidate_pose, bone))
                for bone in bone_names
            },
        }
    return result


def assert_validation(result):
    def near(actual, expected, label, tolerance=0.00001):
        if abs(actual - expected) > tolerance:
            raise AssertionError(f"{label}: forventede {expected}, fik {actual}")

    if result["joints"] != 40 or result["vertices"] != 1856:
        raise AssertionError("Modellens knogle- eller vertexantal er ændret")
    near(result["mesh_min_y"], 2.715869, "Meshminimum")
    near(result["ground_attach_offset"], -8.147606, "Jordoffset ved visual_size 3")
    near(result["head"][1], 18.790077, "Head Y")
    near(result["tail1"][1], 14.320489, "Tail1 Y")
    body = result["body"]
    near(body["joint"][1], 12.985734, "Kropsled Y")
    near(body["max_y"], 16.419107, "Ryggens maksimum Y")
    near(body["rider_reference_offset"], 3.433373, "Teoretisk rytterreference")
    for weight_sum in result["weight_sums"]:
        near(weight_sum, 1.0, "Vægtsum")
    front_soles = [result[bone]["min_y"] for bone in ("hand.left", "hand.right")]
    near(min(front_soles), 2.760169, "Laveste forsålhøjde")
    near(max(front_soles), 2.788978, "Højeste forsålhøjde")
    expected_wings = {
        "A": (4.855360, 3.056656),
        "B": (3.799165, 5.146875),
        "C": (4.539495, 7.863205),
        "D": (3.799701, 3.913384),
        "E": (10.024004, 7.991918),
        "B/D": (3.799165, 6.003514),
        "C/D": (4.539495, 10.322677),
    }
    for name, (minimum_y, maximum_x) in expected_wings.items():
        measurements = result["wing_candidates"][name]
        if measurements["count"] != 128:
            raise AssertionError(f"Vinge {name}: forventede 128 vertices")
        near(measurements["min_y"], minimum_y, f"Vinge {name} minimum Y")
        near(measurements["max_abs_x"], maximum_x, f"Vinge {name} maksimum X")
    candidate_c = result["wing_candidates"]["C"]
    near(candidate_c["joints"]["wingbone2left"][1], 19.628958, "Vinge C andet led Y")
    near(candidate_c["max_bone_y"]["wingbone2left"], 21.714165, "Vinge C spids maksimum")
    near(candidate_c["max_y"], 21.714939, "Vinge C højeste punkt")
    candidate_d = result["wing_candidates"]["D"]
    near(candidate_d["joints"]["wingbone2left"][1], 15.899957, "Vinge D andet led Y")
    near(candidate_d["max_bone_y"]["wingbone1left"], 16.848107, "Vinge D første leds maksimum")
    near(candidate_d["max_bone_y"]["wingbone2left"], 16.442567, "Vinge D spids maksimum")
    candidate_e = result["wing_candidates"]["E"]
    near(candidate_e["joints"]["wingbone2left"][1], 15.335947, "Vinge E andet led Y")
    near(candidate_e["max_y"], 17.041233, "Vinge E højeste punkt")
    near(candidate_e["min_z"], -9.011668, "Vinge E minimum Z")
    near(candidate_e["max_z"], 5.033953, "Vinge E maksimum Z")
    if candidate_e["min_y"] < body["min_y"] - 0.5:
        raise AssertionError("Vinge E: vingen når for langt ned mod benene")
    if candidate_e["max_y"] > body["max_y"] + 0.75:
        raise AssertionError("Vinge E: vingen ligger for højt over ryggen")
    if candidate_e["max_abs_x"] > 8.0:
        raise AssertionError("Vinge E: vingen er for bred")
    if candidate_e["min_z"] < body["min_z"] - 3.0 or candidate_e["max_z"] > body["max_z"] + 1.0:
        raise AssertionError("Vinge E: vingen ligger uden for kroppens længde")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()
    model = B3DModel(args.model)
    result = validate(model)
    assert_validation(result)
    if args.json:
        print(json.dumps(result, indent=2, ensure_ascii=False))
        return
    print(f"Knogler: {result['joints']}; vertices: {result['vertices']}")
    print(f"Mesh minimum Y: {result['mesh_min_y']:.6f} (forventet 2,715869)")
    print(f"Jordoffset ved visual_size 3: {result['ground_attach_offset']:.6f}")
    print(f"Head: {result['head']} (forventet Y 18,790077)")
    print(f"Tail1: {result['tail1']} (forventet Y 14,320489)")
    print(f"Kropsled Y: {result['body']['joint'][1]:.6f}; ryg maksimum Y: {result['body']['max_y']:.6f}")
    print(f"Teoretisk rytterreference: {result['body']['rider_reference_offset']:.6f}")
    print(f"Vægtsum interval: {min(result['weight_sums']):.6f}–{max(result['weight_sums']):.6f}")
    for bone in ("foot.left", "foot.right", "hand.left", "hand.right"):
        print(f"{bone}: {result[bone]}")
    for name, measurements in result["wing_candidates"].items():
        print(
            f"Vinge {name}: minimum Y={measurements['min_y']:.6f}; "
            f"maksimum Y={measurements['max_y']:.6f}; maksimum |X|={measurements['max_abs_x']:.6f}"
        )
    print("Numerisk B3D-validering bestået")


if __name__ == "__main__":
    main()
