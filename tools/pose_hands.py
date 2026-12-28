"""Puts real anatomy on the carrot and on the knife.
   python3 tools/pose_hands.py <folder of MakeHuman> [left right thomas_left ... aya_right]      (needs numpy and scipy)
The body, its bones and weights come from MakeHuman and are CC0, see docs/credits.md.
The arm is cut off below the elbow, its fingers are bent joint by joint until they reach the points in POSES,
the skin follows the bones (dual quaternions, so knuckles keep their volume), is smoothed twice
and saved as plain numbers for tools/save_hands.gd."""
import json, sys, os
import numpy as np
from scipy.optimize import least_squares
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation as R

ROOT = os.path.join(sys.argv[1], "makehuman/data")
SCALE = 1.22  # how big the hand is next to the carrot

# Knuckle, two joints and tip of every finger, in the space of the game: the thumb first.
# Left: the carrot lies along X, fingers go over it. Right: the handle runs along Z, the blade points to -Z.
POSES = {
    "left": {
        "wrist": (-0.74, 0.66, 1.22), "elbow": (-2.00, 0.86, 3.20),
        "fingers": [
            [(-0.46, 0.52, 0.94), (-0.14, 0.36, 0.80), (0.12, 0.21, 0.64), (0.33, 0.13, 0.48)],
            [(0.00, 0.76, 0.62), (0.22, 0.84, 0.24), (0.36, 0.62, -0.01), (0.42, 0.385, -0.09)],
            [(-0.16, 0.81, 0.51), (0.04, 0.91, 0.08), (0.17, 0.66, -0.19), (0.22, 0.375, -0.24)],
            [(-0.33, 0.79, 0.44), (-0.16, 0.87, 0.03), (-0.05, 0.62, -0.21), (-0.02, 0.37, -0.25)],
            [(-0.49, 0.71, 0.42), (-0.36, 0.76, 0.09), (-0.28, 0.55, -0.09), (-0.25, 0.37, -0.15)]],
    },
    "right": {
        "wrist": (0.34, 0.40, 1.46), "elbow": (1.36, 0.60, 3.30),
        "fingers": [
            [(0.12, 0.38, 0.98), (-0.10, 0.30, 0.68), (-0.17, 0.22, 0.38), (-0.15, 0.15, 0.14)],
            [(0.35, 0.36, 0.40), (0.34, 0.42, 0.06), (0.24, 0.28, -0.17), (0.13, 0.03, -0.28)],
            [(0.42, 0.30, 0.46), (0.42, 0.10, 0.18), (0.24, -0.14, 0.15), (-0.03, -0.17, 0.19)],
            [(0.47, 0.24, 0.57), (0.44, -0.02, 0.38), (0.23, -0.18, 0.36), (-0.01, -0.17, 0.39)],
            [(0.48, 0.17, 0.70), (0.43, -0.04, 0.58), (0.25, -0.17, 0.56), (0.05, -0.17, 0.58)]],
    },
    # Thomas, who sits at the counter: one hand lies on the wood (y = 0), the other holds a fork as the cook holds the knife.
    "thomas_left": {
        "wrist": (0.00, 0.40, 1.25), "elbow": (-1.20, 0.62, 4.10),
        "fingers": [
            [(0.25, 0.36, 0.92), (0.50, 0.27, 0.66), (0.62, 0.18, 0.38), (0.66, 0.11, 0.16)],
            [(0.28, 0.50, 0.32), (0.34, 0.50, -0.11), (0.37, 0.30, -0.40), (0.38, 0.10, -0.55)],
            [(0.06, 0.54, 0.24), (0.08, 0.56, -0.24), (0.09, 0.34, -0.57), (0.09, 0.11, -0.76)],
            [(-0.15, 0.50, 0.30), (-0.18, 0.51, -0.15), (-0.19, 0.31, -0.46), (-0.19, 0.10, -0.64)],
            [(-0.34, 0.42, 0.42), (-0.41, 0.41, 0.09), (-0.44, 0.25, -0.13), (-0.45, 0.09, -0.27)]],
    },
}
POSES["thomas_right"] = dict(POSES["right"], elbow=(1.50, 0.95, 4.10))
# Emma, a young doctor. Her hand lies looser, the fingers closer together.
POSES["emma_left"] = {
    "wrist": (0.00, 0.40, 1.22), "elbow": (-1.10, 0.62, 4.10),
    "fingers": [
        [(0.24, 0.35, 0.90), (0.42, 0.27, 0.62), (0.50, 0.18, 0.36), (0.52, 0.11, 0.14)],
        [(0.25, 0.49, 0.32), (0.27, 0.52, -0.10), (0.27, 0.32, -0.40), (0.26, 0.10, -0.54)],
        [(0.06, 0.53, 0.24), (0.06, 0.58, -0.23), (0.05, 0.36, -0.56), (0.04, 0.11, -0.72)],
        [(-0.13, 0.49, 0.30), (-0.15, 0.53, -0.14), (-0.17, 0.33, -0.44), (-0.18, 0.10, -0.60)],
        [(-0.30, 0.42, 0.42), (-0.35, 0.43, 0.10), (-0.38, 0.27, -0.12), (-0.39, 0.09, -0.26)]],
}
POSES["emma_right"] = POSES["thomas_right"]
# Leo is young and thin, Oscar broad and no longer young.
for man in ("leo", "oscar"):
    POSES[man + "_left"], POSES[man + "_right"] = POSES["thomas_left"], POSES["thomas_right"]
# Aya takes food with her fingers: thumb, first and middle finger meet.
POSES["aya_right"] = {
    "wrist": (0.00, 0.62, 1.22), "elbow": (1.10, 0.95, 4.10),
    "fingers": [
        [(-0.24, 0.46, 0.92), (-0.38, 0.28, 0.64), (-0.34, 0.09, 0.34), (-0.20, -0.06, 0.10)],
        [(-0.25, 0.68, 0.32), (-0.30, 0.60, -0.10), (-0.25, 0.27, -0.26), (-0.16, -0.02, -0.16)],
        [(-0.06, 0.72, 0.24), (-0.07, 0.64, -0.23), (-0.06, 0.28, -0.36), (-0.06, -0.03, -0.20)],
        [(0.13, 0.68, 0.30), (0.17, 0.54, -0.12), (0.17, 0.24, -0.20), (0.12, 0.03, -0.02)],
        [(0.30, 0.60, 0.42), (0.37, 0.44, 0.12), (0.36, 0.22, 0.02), (0.30, 0.09, 0.14)]],
}


def read_body(who):
    points, uvs, faces, body = [], [], [], False
    for line in open(f"{ROOT}/3dobjs/base.obj"):
        part = line.split()
        if not part:
            continue
        if part[0] == "v":
            points.append([float(x) for x in part[1:4]])
        elif part[0] == "vt":
            uvs.append([float(x) for x in part[1:3]])
        elif part[0] == "g":
            body = part[1] == "body"
        elif part[0] == "f" and body:
            pair = [p.split("/") for p in part[1:]]
            faces.append([(int(p[0]) - 1, int(p[1]) - 1) for p in pair])
    points = np.array(points)
    # An ordinary young person, neither thin nor stout: half of a man and half of a woman.
    young = [("macrodetails/caucasian-male-young", 0.35), ("macrodetails/caucasian-female-young", 0.30),
                       ("macrodetails/asian-male-young", 0.20), ("macrodetails/asian-female-young", 0.15),
                       ("macrodetails/universal-male-young-averagemuscle-averageweight", 0.55),
                       ("macrodetails/universal-female-young-averagemuscle-averageweight", 0.45)]
    # Thomas is a lean old man.
    aged = [("macrodetails/caucasian-male-old", 1.0), ("macrodetails/universal-male-old-averagemuscle-averageweight", 0.45),
            ("macrodetails/universal-male-old-averagemuscle-minweight", 0.55)]
    her = [("macrodetails/caucasian-female-young", 0.7), ("macrodetails/asian-female-young", 0.3),
           ("macrodetails/universal-female-young-averagemuscle-averageweight", 0.6), ("macrodetails/universal-female-young-averagemuscle-minweight", 0.4)]
    thin = [("macrodetails/african-male-young", 1.0), ("macrodetails/universal-male-young-averagemuscle-averageweight", 0.5),
            ("macrodetails/universal-male-young-averagemuscle-minweight", 0.5)]
    broad = [("macrodetails/caucasian-male-old", 0.5), ("macrodetails/caucasian-male-young", 0.5), ("macrodetails/universal-male-old-averagemuscle-averageweight", 0.5),
             ("macrodetails/universal-male-young-averagemuscle-maxweight", 0.5)]
    for name, much in {"thomas": aged, "emma": her, "aya": her, "leo": thin, "oscar": broad}.get(who, young):
        for line in open(f"{ROOT}/targets/{name}.target"):
            part = line.split()
            if len(part) == 4 and part[0][0] != "#":
                points[int(part[0])] += much * np.array([float(x) for x in part[1:]])
    return points, np.array(uvs), faces


def turn_of(a, b):
    """The shortest turn that takes direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    axis = np.cross(a, b)
    s, c = np.linalg.norm(axis), a @ b
    return R.from_rotvec(axis / max(s, 1e-9) * np.arctan2(s, c))


def dual(q, t):
    """Turn and shift as a dual quaternion (w, x, y, z twice)."""
    x, y, z, w = q.as_quat()
    real = np.array([w, x, y, z])
    a, b, c = t
    return np.concatenate([real, 0.5 * np.array([-a * x - b * y - c * z, a * w + b * z - c * y, -a * z + b * w + c * x, a * y - b * x + c * w])])


def subdivide(points, faces, uv):
    """One Catmull-Clark step. `faces` hold (point, uv) pairs; weights ride along as extra columns of `points`."""
    n = len(points)
    F = np.array([[p for p, _ in f] for f in faces])
    T = np.array([[t for _, t in f] for f in faces])
    centre = points[F].mean(1)
    edges, ids = {}, np.zeros_like(F)
    for i, f in enumerate(F):
        for k in range(4):
            key = tuple(sorted((f[k], f[(k + 1) % 4])))
            e = edges.setdefault(key, [len(edges), []])
            e[1].append(i)
            ids[i, k] = e[0]
    middle = np.zeros((len(edges), points.shape[1]))
    fsum, fcount = np.zeros_like(points), np.zeros(n)
    esum, rim, rimcount = np.zeros_like(points), np.zeros_like(points), np.zeros(n)
    for (a, b), (e, near) in edges.items():
        half = (points[a] + points[b]) / 2
        if len(near) == 2:
            middle[e] = (points[a] + points[b] + centre[near[0]] + centre[near[1]]) / 4
        else:
            middle[e] = half
            for v in (a, b):
                rim[v] += half
                rimcount[v] += 1
        for v in (a, b):
            esum[v] += half
    for i, f in enumerate(F):
        for v in f:
            fsum[v] += centre[i]
            fcount[v] += 1
    c = np.maximum(fcount, 1)[:, None]
    moved = (fsum / c + 2 * esum / c + (c - 3) * points) / c
    on_rim = rimcount > 0
    moved[on_rim] = (points[on_rim] * 2 + rim[on_rim]) / (2 + rimcount[on_rim])[:, None]
    new = np.vstack([moved, middle, centre])
    # Texture places are split the plain way.
    uv_list, uv_ids = list(uv), {}

    def uv_mid(*which):
        key = tuple(sorted(which))
        if key not in uv_ids:
            uv_ids[key] = len(uv_list)
            uv_list.append(np.mean([uv[w] for w in which], axis=0))
        return uv_ids[key]
    out = []
    for i, f in enumerate(F):
        t = T[i]
        cc = (n + len(edges) + i, uv_mid(*t))
        for k in range(4):
            out.append([(f[k], t[k]), (n + ids[i, k], uv_mid(t[k], t[(k + 1) % 4])), cc, (n + ids[i, k - 1], uv_mid(t[k - 1], t[k]))])
    return new, out, np.array(uv_list)


def pose(side, body, uvs, faces, rig, weights):
    letter = "L" if side.endswith("left") else "R"
    joint = lambda name: body[rig["joints"][name]].mean(0)
    chains = [[f"finger{i}-{k}.{letter}" for k in (1, 2, 3)] for i in range(1, 6)]
    bones = [f"lowerarm01.{letter}", f"lowerarm02.{letter}", f"wrist.{letter}"] + [f"metacarpal{i}.{letter}" for i in range(1, 5)] + sum(chains, [])
    names = {b: i for i, b in enumerate(bones)}
    W = np.zeros((len(body), len(bones)))
    for b in bones:
        for v, w in weights["weights"].get(b, []):
            W[v, names[b]] = w
    # The hand and the end of the forearm; the rest is inside the sleeve.
    elbow, wrist = joint(bones[0] + "____head"), joint(bones[2] + "____head")
    along = (body - elbow) @ (wrist - elbow) / ((wrist - elbow) @ (wrist - elbow))
    keep = (W.sum(1) > 0.35) & (along > 0.66)
    part = [f for f in faces if all(keep[p] for p, _ in f)]

    goal = POSES[side]
    want = np.array(goal["fingers"], float)
    want_wrist = np.array(goal["wrist"], float)
    rest = np.array([[joint(b + "____head") for b in c] + [joint(c[2] + "____tail")] for c in chains]) * SCALE
    home = wrist * SCALE
    # First guess for the palm: a turn and a shift that bring wrist and knuckles near their places.
    have = np.vstack([home, rest[1:, 0]])
    aim = np.vstack([want_wrist, want[1:, 0]])
    u, s, vt = np.linalg.svd((aim - aim.mean(0)).T @ (have - have.mean(0)))
    guess = R.from_matrix(u @ np.diag([1, 1, np.sign(np.linalg.det(u @ vt))]) @ vt)

    # Hinges, fixed in the hand. Their direction is the one in which a relaxed finger is already bent.
    across = rest[1, 0] - rest[4, 0]
    curl = sum(np.cross(r[1] - r[0], r[2] - r[1]) + np.cross(r[2] - r[1], r[3] - r[2]) for r in rest[1:])
    across *= np.sign(across @ curl)
    hinge = []
    for c, r in enumerate(rest):
        line = r[3] - r[0]
        axis = across - line * (across @ line) / (line @ line) if c else np.cross(r[1] - r[0], r[2] - r[1]) + np.cross(r[2] - r[1], r[3] - r[2])
        axis = axis / np.linalg.norm(axis)
        up = np.cross(axis, (r[1] - r[0]) / np.linalg.norm(r[1] - r[0]))
        hinge.append((axis, up))

    # One search over the whole hand: where the palm is and how every joint bends, within what a living hand can do.
    def build(x):
        palm = R.from_rotvec(x[:3]) * guess
        at = x[3:6]
        chain_points = []
        for c, r in enumerate(rest):
            q, rot = _bend(r, hinge[c][0], hinge[c][1], x[6 + c * 5:11 + c * 5])
            chain_points.append((palm.apply(q - home) + at, rot))
        return palm, at, chain_points

    importance = np.array([0.35, 0.25, 0.35, 2.2])
    relaxed = np.radians([0, 25, 35, 22, 0])

    def miss(x):
        palm, at, got = build(x)
        out = [1.0 * (at - want_wrist), 0.05 * x[:3]]
        for c in range(5):
            out.append(((got[c][0] - want[c]) * importance[:, None]).ravel())
            bend = x[6 + c * 5:11 + c * 5]
            out.append((bend - relaxed) * [0.10, 0.03, 0.03, 0.03, 0.25])
            out.append([0.10 * (bend[3] - 0.6 * bend[2])])
        return np.concatenate(out)
    low, high = np.radians([-16, -25, 2, 0, -10]), np.radians([16, 85, 105, 65, 10])
    low_t, high_t = np.radians([-35, -30, -8, -12, -30]), np.radians([35, 45, 50, 65, 30])
    bounds = (np.concatenate([[-2] * 3, want_wrist - 1.2, low_t, np.tile(low, 4)]), np.concatenate([[2] * 3, want_wrist + 1.2, high_t, np.tile(high, 4)]))
    start = np.concatenate([[0] * 3, want_wrist, np.clip(relaxed, low_t, high_t), np.tile(relaxed, 4)])
    best = least_squares(miss, start, bounds=bounds)
    palm, at, got = build(best.x)
    print(side, "wrist at", at.round(2), "moved by", np.linalg.norm(at - want_wrist).round(2))
    turns = {b: (palm, at - palm.apply(home)) for b in bones}
    for c, chain in enumerate(chains):
        q, rot = got[c]
        print("  finger", c + 1, "at", q.round(3).tolist())
        print("  finger", c + 1, "bent", np.degrees(best.x[6 + c * 5:11 + c * 5]).round(), "tip misses by", np.linalg.norm(q[3] - want[c, 3]).round(3))
        for k in range(3):
            turn = palm * rot[k]
            turns[chain[k]] = (turn, q[k] - turn.apply(rest[c, k]))
    # The forearm turns towards the elbow; the wrist takes the difference.
    arm = turn_of(palm.apply(elbow * SCALE - home), np.array(goal["elbow"], float) - at)
    for b in bones[:2]:
        turn = arm * palm
        turns[b] = (turn, at - turn.apply(home))

    duals = np.array([dual(*turns[b]) for b in bones])
    pivot = duals[2, :4]
    duals[(duals[:, :4] @ pivot) < 0] *= -1
    used = sorted({p for f in part for p, _ in f})
    renamed = {p: i for i, p in enumerate(used)}
    part = [[(renamed[p], t) for p, t in f] for f in part]
    ww = W[used] / W[used].sum(1, keepdims=True)
    mix = ww @ duals
    mix /= np.linalg.norm(mix[:, :4], axis=1, keepdims=True)
    q0, q1 = mix[:, :4], mix[:, 4:]
    spin = R.from_quat(q0[:, [1, 2, 3, 0]])
    move = 2 * (q0[:, :1] * q1[:, 1:] - q1[:, :1] * q0[:, 1:] + np.cross(q0[:, 1:], q1[:, 1:]))
    done = spin.apply(body[used] * SCALE) + move
    # The relaxed shape rides along: folds, nails and blush are easiest to find on it.
    done = np.hstack([done, body[used] * SCALE])
    for _ in range(2):
        done, part, uvs = subdivide(done, part, uvs)
    calm, done = done[:, 3:], done[:, :3]
    colour, fold, nail = paint(calm, rest, hinge)
    tris = []
    for f in part:
        i = [p for p, _ in f]
        tris += [i[0], i[1], i[2], i[0], i[2], i[3]]
    F = np.array([[p for p, _ in f] for f in part])
    normal = np.zeros_like(done)
    flat = np.cross(done[F[:, 2]] - done[F[:, 0]], done[F[:, 3]] - done[F[:, 1]])
    for k in range(4):
        np.add.at(normal, F[:, k], flat)
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    # Soft shade where fingers lie close to each other or to the palm.
    tree = cKDTree(done)
    size = np.zeros(len(done))
    for k in range(4):
        np.add.at(size, F[:, k], np.linalg.norm(flat, axis=1) / 8)
    shade = np.ones(len(done))
    for i, near in enumerate(tree.query_ball_point(done + normal * 0.03, 0.22, workers=-1)):
        way = done[near] - done[i] - normal[i] * 0.004
        far = np.linalg.norm(way, axis=1) + 1e-6
        up = np.maximum(way @ normal[i] / far - 0.12, 0)
        facing = np.maximum(-(normal[near] @ normal[i]) * 0.5 + 0.5, 0)
        shade[i] = 1 / (1 + 1.5 * np.sum(size[near] * up * facing / (far * far + 0.002)))
    colour = np.clip(colour * (0.30 + 0.70 * shade[:, None]) ** [0.8, 1.05, 1.15], 0, 1)
    return {"points": done.round(4).ravel().tolist(), "normals": normal.round(3).ravel().tolist(), "colours": colour.round(3).ravel().tolist(),
            "folds": fold.round(4).ravel().tolist(), "nails": nail.round(4).ravel().tolist(), "triangles": [int(t) for t in tris]}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def paint(points, rest, hinge):
    """Colour in linear light, folds (how far from the joint, how strong) and nails (across, along, on the back or not)."""
    skin, rosy, pale = np.array([0.650, 0.455, 0.365]), np.array([0.650, 0.345, 0.275]), np.array([0.730, 0.555, 0.460])
    blush, light = np.zeros(len(points)), np.zeros(len(points))
    fold = np.tile([0.5, 0.0], (len(points), 1))
    nail = np.tile([4.0, 0.0, 0.0], (len(points), 1))
    # Which finger a point belongs to: the nearest one.
    reach = np.full((5, len(points)), 9.0)
    for c in range(5):
        for k in range(3):
            a, ab = rest[c, k], rest[c, k + 1] - rest[c, k]
            t = np.clip((points - a) @ ab / (ab @ ab), 0, 1)
            reach[c] = np.minimum(reach[c], np.linalg.norm(points - a - t[:, None] * ab, axis=1))
    owner = reach.argmin(0)
    for c in range(5):
        axis, palmar = hinge[c]
        mine = owner == c
        for k in range(1, 3):
            along = rest[c, k + 1] - rest[c, k - 1]
            along /= np.linalg.norm(along)
            back = -np.cross(axis, along)
            way = points - rest[c, k]
            s = way @ along
            round_ = way - s[:, None] * along
            n = (round_ @ back) / (np.linalg.norm(round_, axis=1) + 1e-6)
            near = np.linalg.norm(way, axis=1)
            much = smooth(0.25, 0.80, n) * smooth(0.10, 0.03, np.abs(s)) * mine * (near < 0.24) * (1.0 if c or k > 1 else 0.35)
            better = much > fold[:, 1]
            fold[better] = np.stack([0.5 + s * 4.0, much], 1)[better]
            blush = np.maximum(blush, 0.75 * smooth(0.20, 0.04, near) * smooth(-0.2, 0.7, n) * mine)
        blush = np.maximum(blush, 0.45 * smooth(0.24, 0.05, np.linalg.norm(points - rest[c, 0], axis=1)) * (c > 0))
        along = rest[c, 3] - rest[c, 2]
        long = np.linalg.norm(along)
        along /= long
        back = -np.cross(axis, along)
        way = points - rest[c, 2]
        v, across, high = way @ along / long, way @ axis, way @ back
        here = mine & (v > 0.45) & (v < 0.9)
        wide = np.quantile(np.abs(across[here]), 0.97)
        centre = np.median(high[here])
        tip = mine & (v > 0.1)
        nail[tip] = np.stack([across / wide, v, smooth(-0.1, 0.35, (high - centre) / wide)], 1)[tip]
        blush = np.maximum(blush, 0.85 * smooth(0.45, 1.0, v) * mine * (v < 1.6))
        light = np.maximum(light, 0.5 * smooth(0.15, 0.5, v) * smooth(0.75, 0.5, v) * mine)
    colour = skin + (rosy - skin) * blush[:, None]
    colour = colour + (pale - colour) * (light * 0.5)[:, None]
    return colour, fold, nail


def _bend(r, flex, up, x):
    spread, a, b, c, roll = x
    first = R.from_rotvec(up * spread) * R.from_rotvec(flex * a)
    axis = (r[1] - r[0]) / np.linalg.norm(r[1] - r[0])
    first = first * R.from_rotvec(axis * roll)
    second = first * R.from_rotvec(flex * b)
    third = second * R.from_rotvec(flex * c)
    q = [r[0]]
    for turn, k in ((first, 0), (second, 1), (third, 2)):
        q.append(q[-1] + turn.apply(r[k + 1] - r[k]))
    return np.array(q), [first, second, third]


if __name__ == "__main__":
    rig = json.load(open(f"{ROOT}/rigs/default.mhskel"))
    weights = json.load(open(f"{ROOT}/rigs/default_weights.mhw"))
    os.makedirs("build", exist_ok=True)
    result = {side: pose(side, *read_body(side.split("_")[0]), rig, weights) for side in sys.argv[2:] or POSES}
    for side in result:
        print(side, len(result[side]["points"]) // 3, "corners")
    json.dump(result, open("build/hands.json", "w"))
