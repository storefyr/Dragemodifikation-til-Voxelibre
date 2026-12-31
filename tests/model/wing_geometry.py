import argparse
import hashlib
import math
import struct
from pathlib import Path

from b3d_model import B3DModel, NEUTRAL, WING_CANDIDATES, mirrored_overrides

TOLERANCE = 1e-7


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


def distance(a, b):
    return math.sqrt(dot(subtract(a, b), subtract(a, b)))


def closest_point_triangle(point, a, b, c):
    ab = subtract(b, a)
    ac = subtract(c, a)
    ap = subtract(point, a)
    d1 = dot(ab, ap)
    d2 = dot(ac, ap)
    if d1 <= 0 and d2 <= 0:
        return a
    bp = subtract(point, b)
    d3 = dot(ab, bp)
    d4 = dot(ac, bp)
    if d3 >= 0 and d4 <= d3:
        return b
    vc = d1 * d4 - d3 * d2
    if vc <= 0 and d1 >= 0 and d3 <= 0:
        value = d1 / (d1 - d3)
        return add(a, scale(ab, value))
    cp = subtract(point, c)
    d5 = dot(ab, cp)
    d6 = dot(ac, cp)
    if d6 >= 0 and d5 <= d6:
        return c
    vb = d5 * d2 - d1 * d6
    if vb <= 0 and d2 >= 0 and d6 <= 0:
        value = d2 / (d2 - d6)
        return add(a, scale(ac, value))
    va = d3 * d6 - d5 * d4
    if va <= 0 and d4 - d3 >= 0 and d5 - d6 >= 0:
        value = (d4 - d3) / ((d4 - d3) + (d5 - d6))
        return add(b, scale(subtract(c, b), value))
    denominator = 1.0 / (va + vb + vc)
    v = vb * denominator
    w = vc * denominator
    return add(a, add(scale(ab, v), scale(ac, w)))


def point_triangle_distance(point, triangle):
    closest = closest_point_triangle(point, *triangle)
    return distance(point, closest), closest


def segment_segment_distance(p1, q1, p2, q2):
    d1 = subtract(q1, p1)
    d2 = subtract(q2, p2)
    r = subtract(p1, p2)
    a = dot(d1, d1)
    e = dot(d2, d2)
    f = dot(d2, r)
    epsilon = 1e-15
    if a <= epsilon and e <= epsilon:
        return distance(p1, p2), p1, p2
    if a <= epsilon:
        s = 0.0
        t = max(0.0, min(1.0, f / e))
    else:
        c = dot(d1, r)
        if e <= epsilon:
            t = 0.0
            s = max(0.0, min(1.0, -c / a))
        else:
            b = dot(d1, d2)
            denominator = a * e - b * b
            if denominator != 0:
                s = max(0.0, min(1.0, (b * f - c * e) / denominator))
            else:
                s = 0.0
            t = (b * s + f) / e
            if t < 0.0:
                t = 0.0
                s = max(0.0, min(1.0, -c / a))
            elif t > 1.0:
                t = 1.0
                s = max(0.0, min(1.0, (b - c) / a))
    c1 = add(p1, scale(d1, s))
    c2 = add(p2, scale(d2, t))
    return distance(c1, c2), c1, c2


def segment_triangle_intersection(p, q, triangle):
    a, b, c = triangle
    direction = subtract(q, p)
    edge1 = subtract(b, a)
    edge2 = subtract(c, a)
    h = cross(direction, edge2)
    determinant = dot(edge1, h)
    if abs(determinant) < 1e-12:
        return None
    inverse = 1.0 / determinant
    s = subtract(p, a)
    u = inverse * dot(s, h)
    if u < -1e-10 or u > 1.0 + 1e-10:
        return None
    qvec = cross(s, edge1)
    v = inverse * dot(direction, qvec)
    if v < -1e-10 or u + v > 1.0 + 1e-10:
        return None
    t = inverse * dot(edge2, qvec)
    if t < -1e-10 or t > 1.0 + 1e-10:
        return None
    return add(p, scale(direction, t))


def triangle_distance(first, second):
    edges_first = ((first[0], first[1]), (first[1], first[2]), (first[2], first[0]))
    edges_second = ((second[0], second[1]), (second[1], second[2]), (second[2], second[0]))
    for p, q in edges_first:
        hit = segment_triangle_intersection(p, q, second)
        if hit is not None:
            return 0.0, hit, hit
    for p, q in edges_second:
        hit = segment_triangle_intersection(p, q, first)
        if hit is not None:
            return 0.0, hit, hit
    best = (float("inf"), None, None)
    for point in first:
        value, closest = point_triangle_distance(point, second)
        if value < best[0]:
            best = (value, point, closest)
    for point in second:
        value, closest = point_triangle_distance(point, first)
        if value < best[0]:
            best = (value, closest, point)
    for p1, q1 in edges_first:
        for p2, q2 in edges_second:
            value, c1, c2 = segment_segment_distance(p1, q1, p2, q2)
            if value < best[0]:
                best = (value, c1, c2)
    return best


def read_faces(path, vertex_count):
    data = Path(path).read_bytes()
    faces = []
    mesh_vertex_start = 0

    def header(position):
        name = data[position:position + 4].decode("ascii")
        size = struct.unpack_from("<i", data, position + 4)[0]
        return name, position + 8, position + 8 + size

    def walk(position, end):
        nonlocal mesh_vertex_start
        while position < end:
            name, content, chunk_end = header(position)
            if name == "NODE":
                cursor = data.index(0, content) + 1 + 40
                walk(cursor, chunk_end)
            elif name == "MESH":
                cursor = content + 4
                current_start = mesh_vertex_start
                while cursor < chunk_end:
                    child_name, child_content, child_end = header(cursor)
                    if child_name == "VRTS":
                        flags, sets, set_size = struct.unpack_from("<iii", data, child_content)
                        floats = 3 + sets * set_size
                        if flags & 1:
                            floats += 3
                        if flags & 2:
                            floats += 4
                        count = (child_end - child_content - 12) // (4 * floats)
                        mesh_vertex_start = current_start + count
                    elif child_name == "TRIS":
                        cursor2 = child_content + 4
                        while cursor2 < child_end:
                            triangle = struct.unpack_from("<III", data, cursor2)
                            faces.append(tuple(current_start + index for index in triangle))
                            cursor2 += 12
                    cursor = child_end
            position = chunk_end

    name, content, end = header(0)
    if name != "BB3D":
        raise ValueError("Manglende BB3D-header")
    walk(content + 4, end)
    if mesh_vertex_start != vertex_count:
        raise AssertionError((mesh_vertex_start, vertex_count))
    if not faces or any(index < 0 or index >= vertex_count for face in faces for index in face):
        raise AssertionError("Ugyldige trekantindeks")
    return faces


def triangle_bounds(triangle):
    return [
        (min(point[axis] for point in triangle), max(point[axis] for point in triangle))
        for axis in range(3)
    ]


def lower_bound_squared(first, second):
    return sum(
        max(first[axis][0] - second[axis][1], second[axis][0] - first[axis][1], 0.0) ** 2
        for axis in range(3)
    )


def contact_points(first, second):
    second_bounds = [triangle_bounds(triangle) for triangle in second]
    hits = []
    for triangle in first:
        bound = triangle_bounds(triangle)
        for other, other_bound in zip(second, second_bounds):
            if lower_bound_squared(bound, other_bound) > 1e-12:
                continue
            value, point, _ = triangle_distance(triangle, other)
            if value < TOLERANCE:
                hits.append(point)
    return hits


def classify_faces(model, faces):
    groups = {name: [] for name in ("left", "right", "body", "tail", "legs", "neck_head")}
    owners = []
    for face in faces:
        dominant = {
            max(model.vertices[index].weights, key=lambda item: item[1])[0]
            for index in face
        }
        if len(dominant) != 1:
            raise AssertionError(f"Flade {face} har ikke én dominerende knogle")
        bone = model.joints[next(iter(dominant))].name
        if bone in ("wingbone1left", "wingbone2left"):
            group = "left"
        elif bone in ("wingbone1right", "wingbone2right"):
            group = "right"
        elif bone == "body":
            group = "body"
        elif bone.startswith("tail"):
            group = "tail"
        elif bone.startswith(("arm.", "hand.", "leg.", "foot.")):
            group = "legs"
        elif bone == "head" or bone.startswith(("neck", "mouth.", "nose.")):
            group = "neck_head"
        else:
            raise AssertionError(f"Ukendt fladegruppe for {bone}")
        groups[group].append(face)
        owners.append(group in ("left", "right"))
    expected = {"left": 32, "right": 32, "body": 60, "tail": 288, "legs": 288, "neck_head": 228}
    actual = {name: len(values) for name, values in groups.items()}
    if actual != expected or len(faces) != 928:
        raise AssertionError(f"Uventet fladefordeling: {actual}; alle={len(faces)}")
    return groups, owners


def posed_triangles(faces, positions):
    return [tuple(positions[index] for index in face) for face in faces]


def rear_point(point):
    return abs(point[0]) < 0.25 and point[2] < -6.0


def edge(a, b, point):
    return (point[0] - a[0]) * (b[1] - a[1]) - (point[1] - a[1]) * (b[0] - a[0])


def visibility(faces, owners, positions, view):
    size = 128
    depth_map = [float("inf")] * (size * size)
    owner_map = [False] * (size * size)
    for face, wing in zip(faces, owners):
        projected = []
        depths = []
        for index in face:
            x, y, z = positions[index]
            horizontal = x if view == "rear" else z
            depth = z if view == "rear" else -x
            projected.append((64.0 + 4.0 * horizontal, 64.0 - 4.0 * (y - 12.0)))
            depths.append(depth)
        a, b, c = projected
        denominator = edge(a, b, c)
        if abs(denominator) < 1e-12:
            continue
        minimum_x = max(0, int(math.floor(min(point[0] for point in projected))))
        maximum_x = min(size - 1, int(math.ceil(max(point[0] for point in projected))))
        minimum_y = max(0, int(math.floor(min(point[1] for point in projected))))
        maximum_y = min(size - 1, int(math.ceil(max(point[1] for point in projected))))
        for py in range(minimum_y, maximum_y + 1):
            for px in range(minimum_x, maximum_x + 1):
                point = (float(px), float(py))
                w0 = edge(b, c, point) / denominator
                w1 = edge(c, a, point) / denominator
                w2 = edge(a, b, point) / denominator
                if w0 < -1e-12 or w1 < -1e-12 or w2 < -1e-12:
                    continue
                depth = w0 * depths[0] + w1 * depths[1] + w2 * depths[2]
                index = py * size + px
                if depth < depth_map[index]:
                    depth_map[index] = depth
                    owner_map[index] = wing
    visible = [index for index, depth in enumerate(depth_map) if math.isfinite(depth)]
    wing_pixels = sum(owner_map[index] for index in visible)
    other_pixels = len(visible) - wing_pixels
    return {
        "wing": wing_pixels,
        "other": other_pixels,
        "fraction": wing_pixels / len(visible) if visible else 0.0,
    }


def evaluate(model, faces, groups, owners, candidate):
    wing = WING_CANDIDATES["E" if candidate == "E/E" else candidate]
    overrides = dict(NEUTRAL)
    overrides.update(mirrored_overrides(wing))
    positions = model.pose(overrides)["positions"]
    posed = {name: posed_triangles(values, positions) for name, values in groups.items()}
    for side in ("left", "right"):
        for triangle in posed[side]:
            area_twice = math.sqrt(dot(
                cross(subtract(triangle[1], triangle[0]), subtract(triangle[2], triangle[0])),
                cross(subtract(triangle[1], triangle[0]), subtract(triangle[2], triangle[0])),
            ))
            if area_twice <= 1e-8:
                raise AssertionError(f"Degenereret vingetrekant i {candidate}")
    wing_hits = contact_points(posed["left"], posed["right"])
    wings = posed["left"] + posed["right"]
    group_hits = {
        name: contact_points(wings, posed[name])
        for name in ("body", "tail", "legs", "neck_head")
    }
    wing_ids = {
        model.by_name[name]
        for name in ("wingbone1left", "wingbone1right", "wingbone2left", "wingbone2right")
    }
    wing_positions = [
        position
        for vertex, position in zip(model.vertices, positions)
        if vertex.weights and max(vertex.weights, key=lambda item: item[1])[0] in wing_ids
    ]
    return {
        "wing_wing": len(wing_hits),
        "rear": sum(rear_point(point) for point in wing_hits),
        "groups": {
            name: {
                "contacts": len(hits),
                "rear": sum(rear_point(point) for point in hits),
            }
            for name, hits in group_hits.items()
        },
        "bounds": {
            "min_y": min(point[1] for point in wing_positions),
            "max_y": max(point[1] for point in wing_positions),
            "max_abs_x": max(abs(point[0]) for point in wing_positions),
            "min_z": min(point[2] for point in wing_positions),
            "max_z": max(point[2] for point in wing_positions),
        },
        "visibility": {
            view: visibility(faces, owners, positions, view)
            for view in ("rear", "side")
        },
    }


def assert_evaluation(candidate, result):
    expected = {
        "E/E": {
            "wing_wing": 72,
            "rear": 2,
            "groups": {"body": (186, 2), "tail": (0, 0), "legs": (192, 0), "neck_head": (0, 0)},
            "bounds": (10.076016, 17.041148, 7.420529, -9.011678, 5.033952),
            "visibility": {"rear": (549, 1873), "side": (721, 2145)},
        },
        "C/D": {
            "wing_wing": 0,
            "rear": 0,
            "groups": {"body": (38, 0), "tail": (0, 0), "legs": (144, 0), "neck_head": (0, 0)},
            "bounds": (5.130452, 20.478746, 10.322760, -9.484544, 5.476286),
            "visibility": {"rear": (1888, 1825), "side": (2170, 1513)},
        },
    }[candidate]
    for key in ("wing_wing", "rear"):
        if result[key] != expected[key]:
            raise AssertionError(f"{candidate} {key}: forventede {expected[key]}, fik {result[key]}")
    for name, (contacts, rear) in expected["groups"].items():
        actual = result["groups"][name]
        if actual != {"contacts": contacts, "rear": rear}:
            raise AssertionError(f"{candidate} {name}: forventede {(contacts, rear)}, fik {actual}")
    for key, value in zip(("min_y", "max_y", "max_abs_x", "min_z", "max_z"), expected["bounds"]):
        if abs(result["bounds"][key] - value) > 0.00001:
            raise AssertionError(f"{candidate} {key}: forventede {value}, fik {result['bounds'][key]}")
    for view, (wing, other) in expected["visibility"].items():
        actual = result["visibility"][view]
        if (actual["wing"], actual["other"]) != (wing, other):
            raise AssertionError(f"{candidate} synlighed {view}: forventede {(wing, other)}, fik {actual}")


def print_evaluation(candidate, result):
    groups = result["groups"]
    print(
        f"{candidate}: vinge–vinge={result['wing_wing']}; bag={result['rear']}; "
        f"krop={groups['body']['contacts']}; ben={groups['legs']['contacts']}; "
        f"hale={groups['tail']['contacts']}; hals/hoved={groups['neck_head']['contacts']}"
    )
    for view, label in (("rear", "bag"), ("side", "side")):
        values = result["visibility"][view]
        percentage = f"{100.0 * values['fraction']:.3f} %".replace(".", ",")
        print(f"  synlighed {label}: vinge={values['wing']}; anden={values['other']}; andel={percentage}")


def self_test():
    triangle = ((0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0))
    value, closest = point_triangle_distance((0.25, 0.25, 2.0), triangle)
    assert abs(value - 2.0) < 1e-12
    assert distance(closest, (0.25, 0.25, 0.0)) < 1e-12
    other = ((0.0, 0.0, 1.0), (1.0, 0.0, 1.0), (0.0, 1.0, 1.0))
    value, _, _ = triangle_distance(triangle, other)
    assert abs(value - 1.0) < 1e-12
    crossing = ((0.25, 0.25, -1.0), (0.25, 0.25, 1.0), (0.5, 0.25, 0.0))
    value, _, _ = triangle_distance(triangle, crossing)
    assert value == 0.0


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    args = parser.parse_args()
    self_test()
    model = B3DModel(args.model)
    faces = read_faces(args.model, len(model.vertices))
    groups, owners = classify_faces(model, faces)
    print(f"Model-SHA-256: {hashlib.sha256(args.model.read_bytes()).hexdigest()}")
    print(f"Flader: {len(faces)}; rene vingetrekant pr. side: {len(groups['left'])}")
    for candidate in ("E/E", "C/D"):
        result = evaluate(model, faces, groups, owners, candidate)
        print_evaluation(candidate, result)
        assert_evaluation(candidate, result)
    print("Numerisk vingegeometrivalidering bestået")


if __name__ == "__main__":
    main()
