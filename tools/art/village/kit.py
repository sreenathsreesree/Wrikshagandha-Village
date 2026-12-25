"""Mesh kit for the Telugu village slice: numpy mesh builder, noise, palette.

Original work: every shape is written here as code. No outside models,
textures or images. Coordinates are Blender's (x right, y away, z up); the
exporter turns them into Godot's (x, z, -y).

Each vertex carries: position, normal, colour (linear), material id, wind
weight. The Godot shaders read the id for roughness and brush texture.
"""
import math
import numpy as np
from scipy.interpolate import PchipInterpolator

rng = np.random.default_rng(11)
WALL, WOOD, TILE, STONE, PAINT, THATCH, CLAY, BRASS, CLOTH, EARTH, LEAF = range(11)


def srgb(h):
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


_g = np.random.default_rng(11).random((256, 256))


def vn(x, y, s=1.0, o=3):
    """Value noise, 0..1, feature size s."""
    x = np.asarray(x, float); y = np.asarray(y, float); r = 0; a = 1; t = 0
    for k in range(o):
        u = x / s * 2 ** k + 17.3 * k; v = y / s * 2 ** k + 9.1 * k
        i = np.floor(u).astype(int); j = np.floor(v).astype(int); f = u - i; g = v - j
        f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g)
        G = lambda a_, b_: _g[a_ % 256, b_ % 256]
        r = r + a * ((G(i, j) * (1 - f) + G(i + 1, j) * f) * (1 - g) + (G(i, j + 1) * (1 - f) + G(i + 1, j + 1) * f) * g)
        t += a; a *= .5
    return r / t


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def jit(c, a=.12): return np.asarray(c, float) * (1 + rng.uniform(-a, a))


def rot(rz=0, rx=0, ry=0):
    cz, sz, cx, sx, cy, sy = math.cos(rz), math.sin(rz), math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry)
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]); X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    return Z @ Y @ X


class Mesh:
    """Triangle soup collector. smooth parts share vertices, flat parts do not."""

    def __init__(s): s.P = []; s.N = []; s.C = []; s.M = []; s.W = []; s.F = []; s.k = 0

    def raw(s, v, tri, n, c, m, w=0.0):
        v = np.asarray(v, float); L = len(v); c = np.asarray(c, float)
        s.P.append(v); s.N.append(np.asarray(n, float)); s.C.append(np.tile(c, (L, 1)) if c.ndim == 1 else c)
        s.M.append(np.full(L, m, float)); s.W.append(np.full(L, w, float) if np.isscalar(w) else np.asarray(w, float))
        s.F.append(np.asarray(tri, int).reshape(-1, 3) + s.k); s.k += L

    def add(s, v, faces, c, m, smooth=False, w=0.0):
        v = np.asarray(v, float); c = np.asarray(c, float); C = np.tile(c, (len(v), 1)) if c.ndim == 1 else c
        T = np.array([(f[0], f[i], f[i + 1]) for f in faces for i in range(1, len(f) - 1)], int)
        fn = np.cross(v[T[:, 1]] - v[T[:, 0]], v[T[:, 2]] - v[T[:, 0]])
        W = np.full(len(v), w, float) if np.isscalar(w) else np.asarray(w, float)
        if smooth:
            n = np.zeros_like(v)
            for i in range(3): np.add.at(n, T[:, i], fn)
            n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
            s.raw(v, T, n, C, m, W)
        else:
            fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-12
            idx = T.ravel(); s.raw(v[idx], np.arange(len(idx)).reshape(-1, 3), np.repeat(fn, 3, 0), C[idx], m, W[idx])

    # ---- shapes
    def box(s, c, d, col, m, rz=0, rx=0, ry=0, taper=1.0, wob=0.0, cell=None, skip=()):
        """Box; with cell, faces are split so baked shading has vertices to sit on."""
        R = rot(rz, rx, ry); d = np.array(d, float) / 2; c = np.array(c, float)
        faces = dict(top=(2, 1), bottom=(2, -1), front=(1, -1), back=(1, 1), left=(0, -1), right=(0, 1))
        off = rng.normal(0, wob, (8, 3)) if wob else None
        for name, (ax, sg) in faces.items():
            if name in skip: continue
            u, v = [i for i in range(3) if i != ax]
            nu = max(1, int(round(2 * d[u] / cell))) if cell else 1; nv = max(1, int(round(2 * d[v] / cell))) if cell else 1
            U, V = np.meshgrid(np.linspace(-1, 1, nu + 1), np.linspace(-1, 1, nv + 1)); P = np.zeros((U.size, 3))
            P[:, u] = U.ravel() * d[u]; P[:, v] = V.ravel() * d[v]; P[:, ax] = sg * d[ax]
            tp = np.where(P[:, 2] > 0, taper, 1.0) if taper != 1 else 1.0
            if taper != 1: P[:, 0] *= tp; P[:, 1] *= tp
            if off is not None:
                g = (P / np.maximum(d, 1e-6) + 1) / 2; w = np.zeros((len(P), 3))
                for k in range(8):
                    b = [(k >> i) & 1 for i in range(3)]; q = np.prod([g[:, i] if b[i] else 1 - g[:, i] for i in range(3)], axis=0); w += q[:, None] * off[k]
                P = P + w
            I = lambda i, j: j * (nu + 1) + i
            flip = (sg > 0) == (ax == 1)
            F = [(I(i, j), I(i + 1, j), I(i + 1, j + 1), I(i, j + 1)) if not flip else (I(i, j), I(i, j + 1), I(i + 1, j + 1), I(i + 1, j)) for j in range(nv) for i in range(nu)]
            Q = P @ R.T + c; T = np.array([(f[0], f[a], f[a + 1]) for f in F for a in (1, 2)])
            fn = np.cross(Q[T[:, 1]] - Q[T[:, 0]], Q[T[:, 2]] - Q[T[:, 0]]).sum(0); fn /= np.linalg.norm(fn) + 1e-12
            cc = col(Q) if callable(col) else col
            s.raw(Q, T, np.tile(fn, (len(Q), 1)), cc, m)

    def lathe(s, c, prof, col, m, seg=16, cols=None, cap=False, squash=(1, 1)):
        a = np.linspace(0, 2 * np.pi, seg, endpoint=False); v = []; cc = []
        for k, (r, z) in enumerate(prof):
            v += [[c[0] + r * math.cos(t) * squash[0], c[1] + r * math.sin(t) * squash[1], c[2] + z] for t in a]; cc += [(cols[k] if cols is not None else col)] * seg
        F = [(k * seg + i, k * seg + (i + 1) % seg, (k + 1) * seg + (i + 1) % seg, (k + 1) * seg + i) for k in range(len(prof) - 1) for i in range(seg)]
        s.add(v, F, np.array(cc), m, True)

    def tube(s, pts, rad, col, m, seg=7, w=0.0, cap=False):
        P = np.array(pts, float); n = len(P); v = []; rad = rad if hasattr(rad, "__len__") else [rad] * n; ref = None
        for k in range(n):
            d = P[min(k + 1, n - 1)] - P[max(k - 1, 0)]; d = d / (np.linalg.norm(d) + 1e-12)
            if ref is None: ref = np.cross(d, [.31, .2, .93]) if abs(d[2]) < .9 else np.cross(d, [1, .1, .0])
            u = ref - d * (ref @ d); u /= np.linalg.norm(u) + 1e-12; ref = u; q = np.cross(d, u)
            v += [P[k] + rad[k] * (u * math.cos(2 * math.pi * i / seg) + q * math.sin(2 * math.pi * i / seg)) for i in range(seg)]
        F = [(k * seg + i, k * seg + (i + 1) % seg, (k + 1) * seg + (i + 1) % seg, (k + 1) * seg + i) for k in range(n - 1) for i in range(seg)]
        W = w if np.isscalar(w) else np.repeat(np.asarray(w, float), seg)
        s.add(v, F, col, m, True, W)
        if cap:
            for k, order in ((0, -1), (n - 1, 1)): s.add([v[k * seg + i] for i in range(seg)], [tuple(range(seg))[::order]], np.asarray(col) * 1.12, m)

    def ribbon(s, pts, w, col, nrm, m):
        P = np.array(pts, float); n = len(P); nrm = np.array(nrm, float); closed = np.linalg.norm(P[0] - P[-1]) < 1e-4; v = []
        for k in range(n):
            d = (P[(k + 1) % (n - 1)] - P[(k - 1) % (n - 1)]) if closed else (P[min(k + 1, n - 1)] - P[max(k - 1, 0)])
            t = np.cross(d, nrm); t /= np.linalg.norm(t) + 1e-12; v += [P[k] + t * w / 2, P[k] - t * w / 2]
        F = np.array([t for k in range(n - 1) for t in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))]); V = np.array(v)
        if np.cross(V[F[0, 1]] - V[F[0, 0]], V[F[0, 2]] - V[F[0, 0]]) @ nrm < 0: F = F[:, ::-1]
        s.raw(V, F, np.tile(nrm, (2 * n, 1)), col, m)

    def merge(s, o, T=None):
        for i in range(len(o.P)):
            p, n = o.P[i], o.N[i]
            if T is not None: p = p @ T[:3, :3].T + T[:3, 3]; n = n @ np.linalg.inv(T[:3, :3]); n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
            s.P.append(p); s.N.append(n); s.C.append(o.C[i]); s.M.append(o.M[i]); s.W.append(o.W[i])
        base = s.k
        for f in o.F: s.F.append(f + base)
        s.k += o.k

    def arrays(s): return dict(p=np.vstack(s.P), n=np.vstack(s.N), c=np.vstack(s.C), m=np.concatenate(s.M), w=np.concatenate(s.W), f=np.vstack(s.F))


# ---- leaves: solid shapes with soft normals (no transparency, cheap on a phone)
def leaves(ms, c, r, n, size, lo, hi, flat=.8, light=(-.35, -.2, .6), wind=1.0, inner=.62):
    c = np.array(c, float); d = rng.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; rad = rng.uniform(inner, 1.05, n)[:, None]
    p = c + d * rad * r * np.array([1, 1, flat]); t = np.cross(d, rng.normal(size=(n, 3))); t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
    b = np.cross(d, t) + d * .35; sz = size * rng.uniform(.65, 1.3, n)[:, None]
    q = np.stack([p - b * sz * .45, p + t * sz * .27 - b * sz * .04, p + b * sz * .70, p - t * sz * .27 - b * sz * .04], 1).reshape(-1, 3)
    k = (np.clip((d @ np.array(light)) * .5 + .5, 0, 1) ** 1.1 * rad[:, 0])[:, None]
    col = np.array(lo) * (1 - k) + np.array(hi) * k; col = col * rng.uniform(.84, 1.16, n)[:, None]
    nn = d * np.array([1, 1, 1.2]) + np.array([0, 0, .25]); nn /= np.linalg.norm(nn, axis=1)[:, None]
    i = np.arange(n)[:, None] * 4; T = np.concatenate([i + [0, 1, 2], i + [0, 2, 3]], 1).reshape(-1, 3)
    ms.raw(q, T, np.repeat(nn, 4, 0), np.repeat(col, 4, 0), LEAF, np.repeat(rng.uniform(.7, 1.0, n) * wind, 4))


def blob(ms, c, r, col, flat=.8, seg=9, rings=6, wind=.5):
    """A dark core inside a leaf mass, so gaps read as shade and not as holes."""
    c = np.array(c, float); v = [c + [0, 0, r * flat]]
    for j in range(1, rings):
        a = math.pi * j / rings
        for i in range(seg): t = 2 * math.pi * i / seg + .5 * (j % 2); v.append(c + r * np.array([math.sin(a) * math.cos(t), math.sin(a) * math.sin(t), math.cos(a) * flat]))
    v.append(c - [0, 0, r * flat]); L = len(v) - 1; F = [(0, 1 + i, 1 + (i + 1) % seg) for i in range(seg)]
    for j in range(rings - 2):
        for i in range(seg): a, b = 1 + j * seg + i, 1 + j * seg + (i + 1) % seg; F.append((a, a + seg, b + seg, b))
    F += [(L, L - seg + (i + 1) % seg, L - seg + i) for i in range(seg)]
    ms.add(v, F, col, LEAF, True, wind)


def curve(pts, n):
    P = np.array(pts, float); i = np.arange(len(P)); q = np.linspace(0, len(P) - 1, n)
    return np.stack([PchipInterpolator(i, P[:, k])(q) for k in range(P.shape[1])], 1)


POT = curve([(.0, 0), (.16, .0), (.235, .055), (.285, .15), (.3, .25), (.275, .34), (.21, .41), (.135, .455), (.125, .485), (.15, .515), (.182, .54), (.172, .553), (.14, .54), (.1, .46)], 22)
BRASS_POT = curve([(0, 0), (.095, 0), (.125, .012), (.165, .055), (.193, .115), (.196, .17), (.172, .225), (.125, .268), (.095, .292), (.088, .318), (.098, .345), (.128, .368), (.140, .378), (.133, .386), (.110, .376), (.080, .345)], 26)


def pot(ms, x, y, z, s, c, seg=16):
    n = len(POT); ms.lathe((x, y, z), [(a * s, b * s) for a, b in POT], None, CLAY, seg, [np.array(c) * (1 + .05 * math.sin(b * 95)) * (.80 + .20 * min(1, b / .10)) * (.5 if k > n - 3 else 1) for k, (a, b) in enumerate(POT)])


def brass(ms, x, y, z, s=1.0, seg=18):
    n = len(BRASS_POT); ms.lathe((x, y, z), [(a * s, b * s) for a, b in BRASS_POT], None, BRASS, seg, [srgb("d2a648") * (1 - .45 * (k > n - 3) - .22 * max(0, 1 - b / .06)) for k, (a, b) in enumerate(BRASS_POT)])
