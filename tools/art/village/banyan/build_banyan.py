"""The heart of the village: the ancient banyan and the round stone gathering place under it (founder's sheets, 28 December 2026).
Metres; x east, y up, z south; the middle of the circle at the ground is (0, 0, 0). Main steps to the south, side steps to the north west and north east.
    python build_banyan.py OUT      writes OUT/banyan.json and OUT/banyan.bin for generate_banyan.gd

The circle is 30 m wide, all of it in the tree's shade (founder, 28 December 2026), and 0.60 m high. Its rim is one long seat (0.45 m), so the whole village can sit round what happens in the open ring; the tree
stands in the middle on an island 9 m wide, whose edge is a seat too, with one broad stone to the south for the Banyan Keeper.
Every mesh has its own lighter shapes inside it. Two materials: stone, wood and earth (stone.png), and everything with leaves (leaves.png).
"""
import json, math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "library"))
import numpy as np
from paint_banyan import LAYERS, LEAF, SIZE

TAU = math.tau; L_ = {n: i for i, n in enumerate(LAYERS)}; V = lambda *a: np.array(a, float)
R, F = 15.0, .60                                          # the circle: its radius, and how high its floor is
SEAT, DEPTH = .45, .82                                    # the rim that is sat on: over the floor, and how deep
ISLAND, LEDGE, INNER = 4.5, .50, 3.70                     # the tree's island: its radius, how high its edge is over the floor, where the earth begins
SOIL = F + LEDGE - .05
STAIRS = [(90.0, 4.0), (218.0, 3.0), (322.0, 3.0)]        # flights: direction in degrees (0 east, 90 south), width
RISE, TREAD = .20, .38
POST = .74
KEEPER = (2.6, 1.55)                                      # the Keeper's stone, wide and deep
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
unit = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)
def pol(r, a, y=0.0): return np.stack(np.broadcast_arrays(r * np.cos(a), y, r * np.sin(a)), -1).astype(float)


def _hash(i): return np.modf(np.abs(np.sin(i * 127.1 + 311.7) * 43758.5453))[0]
def vnoise(p, s, seed=0):
    """Soft noise in space, 0..1; features s metres wide."""
    q = np.asarray(p, float) / s + seed * 17.3; i = np.floor(q); f = q - i; f = f * f * (3 - 2 * f); o = 0
    for c in range(8): d = V(c & 1, (c >> 1) & 1, (c >> 2) & 1); w = np.prod(np.where(d, f, 1 - f), -1); o = o + w * _hash((i + d) @ V(1, 57, 113) + seed)
    return o


class M:
    """A mesh: places, normals, tangents, texture places, colours (shade, moss, tone, layer) and how much the wind moves it."""
    def __init__(s): s.p, s.n, s.g, s.uv, s.c, s.w, s.t = [], [], [], [], [], [], []; s.k = 0
    def add(s, p, n, uv, c, t, g=None, w=0.0):
        p = np.asarray(p, float); k = len(p); s.p.append(p); s.n.append(np.broadcast_to(np.asarray(n, float), (k, 3))); s.uv.append(np.asarray(uv, float)); s.c.append(np.broadcast_to(np.asarray(c, float), (k, 4))); s.w.append(np.broadcast_to(np.asarray(w, float), (k,))); s.t.append(np.asarray(t, int).reshape(-1, 3) + s.k); s.g.append(None if g is None else np.broadcast_to(g, (k, 4))); s.k += k; return s
    def done(s):
        p, n, uv, c, w, t = np.concatenate(s.p), unit(np.concatenate(s.n)), np.concatenate(s.uv), np.concatenate(s.c), np.concatenate(s.w), np.concatenate(s.t)
        a, b, q = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]; ok = np.linalg.norm(np.cross(b - a, q - a), axis=1) > 1e-9; t = t[ok]; a, b, q = a[ok], b[ok], q[ok]                      # tangents from the texture places
        e1, e2 = b - a, q - a; d1, d2 = uv[t[:, 1]] - uv[t[:, 0]], uv[t[:, 2]] - uv[t[:, 0]]; det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; det = np.where(np.abs(det) < 1e-12, 1e-12, det)[:, None]; tu = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) / det; tv = (e2 * d1[:, :1] - e1 * d2[:, :1]) / det; T, B = np.zeros_like(p), np.zeros_like(p)
        for k in range(3): np.add.at(T, t[:, k], unit(tu)); np.add.at(B, t[:, k], unit(tv))
        T = unit(T - n * (T * n).sum(1, keepdims=True)); bad = ~np.isfinite(T).all(1) | (np.linalg.norm(T, axis=1) < .5); T[bad] = unit(np.cross(n[bad], V(.3, .8, .52))); sign = np.where((np.cross(n, T) * -B).sum(1) >= 0, 1.0, -1.0); return p, n, np.c_[T, sign], uv, c, w, t


# ================================================================== the tree's wood
def spline(P, n):
    """n places along a soft curve through the points, evenly spaced."""
    P = np.asarray(P, float); Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]); u = np.linspace(0, len(P) - 1, max(len(P) * 12, 40)); i = np.minimum(u.astype(int), len(P) - 2); f = (u - i)[:, None]; a, b, c, d = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
    C = .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C[:, :3], axis=0), axis=1))]; s = np.linspace(0, l[-1], n); return np.stack([np.interp(s, l, C[:, k]) for k in range(C.shape[1])], -1)


NL = 12                                                   # great limbs, low and high by turns
def skeleton(seed=8):
    """Every strand of wood as (x, y, z, radius) points: ropes that rise from the roots, wind round the trunk and go out as limbs."""
    r = np.random.default_rng(seed); S = []; N = 19
    def put(kind, pts, **k): S.append(dict(kind=kind, at=np.array(pts, float), **k))
    put("core", [(0, SOIL - .3, 0, 1.50), (0, SOIL + .8, 0, 1.45), (0, SOIL + 2.0, 0, 1.38), (.05, SOIL + 3.2, 0, 1.40), (0, SOIL + 4.3, .05, 1.30), (0, SOIL + 5.4, 0, .92), (0, SOIL + 6.4, 0, .40)])
    limbs = []
    for k in range(NL):                                     # the great limbs: low and wide, then steeper ones inside them
        a = TAU * (k + .30 * r.normal(0, .5)) / NL + .15; low = k % 2 == 0; y0 = SOIL + (2.5 if low else 3.3) + r.uniform(-.25, .25); reach = r.uniform(11.4, 12.6) if low else r.uniform(8.4, 9.8); up = r.uniform(4.2, 5.0) if low else r.uniform(5.9, 7.0); w = r.uniform(-.22, .22); q = []
        for t, b in ((0, 0), (.09, .20), (.24, .43), (.46, .62), (.72, .79), (1, 1)): rr = .62 + (reach - .62) * t; aa = a + w * math.sin(t * 4.2) * .8 + r.normal(0, .03); q.append((*pol(rr, aa, y0 + up * b + .22 * math.sin(t * 7 + k)), (.78 if low else .68) * (1 - t) ** .95 + .09))
        limbs.append((a, np.array(q))); put("limb", q, a=a)
    for k in range(5):                                      # and those that go up into the crown
        a = TAU * k / 5 + .5 + r.normal(0, .12); q = [(*pol(.40 + (r.uniform(3.6, 4.8) - .40) * t ** 1.25, a + .35 * math.sin(3 * t), SOIL + 3.2 + 8.6 * t), .66 * (1 - t) ** .85 + .07) for t in (0, .18, .38, .6, .82, 1)]; put("limb", q, a=a); limbs.append((a, np.array(q)))
    for i in range(N):                                      # the strands of the trunk
        a = TAU * (i + r.normal(0, .16)) / N; big = i % 2 == 0; g = 1.14 if big else r.uniform(.80, .98); tw = r.uniform(.30, .60); tip = r.uniform(3.45, 3.70) if big else r.uniform(2.35, 2.75); wob = r.normal(0, .10, 8); lim = min(limbs[:NL], key=lambda q: abs(math.remainder(q[0] - (a + tw), TAU))); end = lim[1]
        pts = [(tip, 0, SOIL - .14, .09), (tip * .88, .02, SOIL + .09, .17), (2.42 if big else 2.12, .06, SOIL + .33, .25), (1.94, .12, SOIL + .84, .33), (1.72, .24, SOIL + 1.55, .43), (1.56, .46, SOIL + 2.5, .43)]; q = [(*pol(rr, a + tw * t + wob[j] * (1.5 if j < 3 else .6), y), w * g) for j, (rr, t, y, w) in enumerate(pts)]
        o = unit(V(*r.normal(0, 1, 3)) * V(1, .6, 1)); q += [(*(end[1][:3] * .5 + pol(1.56, a + tw * .8, end[1][1]) * .5 + V(0, .1, 0)), .40 * g), (*(end[2][:3] + o * end[2][3] * .55), .30 * g), (*(end[3][:3] + o * end[3][3] * .55), .18 * g), (*(end[4][:3] + o * .05), .08)]; put("strand", q, a=a)
        for z in range(2):                    # smaller roots leave it and wander over the earth
            s = r.choice([-1, 1]) if z == 0 else -s; o = r.uniform(.20, .42) * s; e = r.uniform(3.0, 3.66); q = [(*pol(2.0, a + .05, SOIL + .62), .20), (*pol(2.45, a + o * .35, SOIL + .22), .15), (*pol(2.85, a + o * .75, SOIL + .09), .11), (*pol(e, a + o, SOIL + .02), .075), (*pol(e + .16, a + o * 1.15, SOIL - .14), .03)]; put("root", q)
    return S, limbs


OUTER, INNERS = 84, 28                                    # cushions over the dome, and under it
def crown(limbs, seed=5):
    """Where the leaves are: soft cushions over a wide low dome, each held by a branch. Returns (x, y, z, radius, how high it is) and the branches."""
    r = np.random.default_rng(seed); pads, twigs = [], []; n = OUTER
    for k in range(n):
        h = (k + .5) / n; y = 1 - h * 1.16; a = k * 2.39996 + r.normal(0, .10); rr = math.sqrt(max(0, 1 - max(y, -.12) ** 2)); wide = 12.9 * (1 + .07 * math.sin(3 * a + 1) + .05 * math.sin(5 * a)); size = r.uniform(1.85, 2.95) * (1.0 if y > .1 else .92); lift = max(y, 0) ** .82; pads.append((*pol(rr * wide * (1 if y > 0 else 1.0), a, 8.9 + 5.7 * lift - 1.2 * max(-y, 0) - .35 * rr ** 6 + r.normal(0, .42)), size))
    for k in range(INNERS): a = k * 2.39996 + 1; d = 3.6 + 7.6 * math.sqrt((k + .5) / INNERS); pads.append((*pol(d, a, 9.5 + r.uniform(-.2, 1.0) + .18 * (9 - d)), r.uniform(1.6, 2.1)))
    for k, (a, q) in enumerate(limbs[:NL]): e = q[-1]; pads.append((e[0] * 1.02, e[1] + .55, e[2] * 1.02, r.uniform(1.8, 2.2))); e = q[-2] * .6 + q[-1] * .4; o = pol(1.5 * (1 if k % 2 else -1), a + math.pi / 2); pads.append((e[0] + o[0], e[1] + .95, e[2] + o[2], r.uniform(1.5, 1.9)))      # and at the ends of the great limbs, so none is bare
    on = np.concatenate([spline(q, 40)[10:] for _, q in limbs])
    for p in pads:
        d = np.linalg.norm(on[:, :3] - p[:3], axis=1) + 1.3 * np.maximum(on[:, 1] - p[1] + .8, 0); b = on[np.argmin(d)]; e = V(*p[:3]) - V(0, .25 * p[3], 0); m = (b[:3] + e) / 2 + r.normal(0, .22, 3) - V(0, .22, 0); w = min(.16, b[3] * .75); twigs.append(dict(kind="twig", at=np.array([(*b[:3], w), (*m, w * .62), (*e, .03)])))
        for z in range(1 + (len(twigs) % 4 == 0)): a = r.random() * TAU; f = e + V(math.cos(a), .25, math.sin(a)) * p[3] * .62; twigs.append(dict(kind="twiglet", at=np.array([(*m, w * .42), (*((m + f) / 2 + V(0, .10, 0)), w * .30), (*f, .02)])))
    return np.array(pads), twigs


class Field:
    """How far from the wood a place is, all strands melted a little into one another."""
    def __init__(s, S):
        A, B = [], []
        for q in S:
            if q["kind"] in ("twiglet",): continue
            P = spline(q["at"], 14 if q["kind"] != "twig" else 5); A.append(P[:-1]); B.append(P[1:])
        s.a, s.b = np.concatenate(A), np.concatenate(B)
    def __call__(s, x, k=.085):
        out = np.empty(len(x)); d = s.b[:, :3] - s.a[:, :3]; dd = (d * d).sum(1)
        for i in range(0, len(x), 3000):
            q = x[i:i + 3000, None] - s.a[None, :, :3]; t = np.clip((q * d).sum(-1) / dd, 0, 1); e = np.linalg.norm(q - t[..., None] * d, axis=-1) - (s.a[:, 3] + (s.b[:, 3] - s.a[:, 3]) * t); m = e.min(1); out[i:i + 3000] = m - k * np.log(np.exp(-(e - m[:, None]) / k).sum(1))
        return out


def wood(S, twigs, field, level):
    m = M(); step = (.43, .78, 1.6, 3.2)[level]
    for q in S + twigs:
        kind = q["kind"]
        if kind == "twiglet" and level > 0 or kind == "twig" and level > 1 or kind == "root" and level > 1 or kind == "strand" and level > 2: continue
        P = q["at"]; long = np.linalg.norm(np.diff(P[:, :3], axis=0), axis=1).sum(); fat = P[:, 3].max(); sides = dict(core=(12, 9, 9, 7), strand=(9, 6, 4, 3), limb=(9, 6, 5, 3), root=(6, 4, 3, 3), twig=(5, 3, 3, 3), twiglet=(3, 3, 3, 3))[kind][level]; n = max(3, int(long / step / (1 if fat > .2 else .55)) + 1); 
        if kind in ("twig", "twiglet"): n = (5, 3, 2, 2)[level] if kind == "twig" else 3
        if level >= 2 and kind == "limb": n = 5 if level == 2 else 3
        C = spline(P, n); T = unit(np.gradient(C[:, :3], axis=0)); u = unit(np.cross(T[0], V(.13, .21, 1.0) if abs(T[0][2]) < .8 else V(1, .2, .1))); U = []
        for t in T: u = unit(u - t * (u @ t)); U.append(u)
        U = np.array(U); W = np.cross(T, U); a = np.arange(sides + 1) / sides * TAU; dirs = U[:, None] * np.cos(a)[None, :, None] + W[:, None] * np.sin(a)[None, :, None]; rad = C[:, 3][:, None] * np.ones((1, sides + 1))
        p = C[:, None, :3] + dirs * rad[..., None]; lump = (vnoise(p, .55, 3) - .5) * .30 + (vnoise(p * V(1, .35, 1), .22, 4) - .5) * .22; lump[:, -1] = lump[:, 0]
        if fat > .1: rad = rad * (1 + lump); low = sm(SOIL + 1.4, SOIL, p[..., 1]) * (kind in ("strand", "root")); rad = rad * (1 + .22 * low * np.abs(dirs[..., 1])); p = C[:, None, :3] + dirs * rad[..., None]      # roots stand up a little like boards
        run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C[:, :3], axis=0), axis=1))]; around = max(1, round(TAU * C[:, 3].mean() / SIZE["bark"][0] * 1.25)) if fat > .12 else .5; uv = np.stack(np.broadcast_arrays((a / TAU * around)[None], -(run / SIZE["bark"][1])[:, None]), -1)
        k = sides + 1; i, j = np.meshgrid(np.arange(n - 1), np.arange(sides), indexing="ij"); o = i * k + j; t = np.stack([o, o + k, o + 1, o + 1, o + k, o + k + 1], -1).reshape(-1, 3); p, d_ = p.reshape(-1, 3), dirs.reshape(-1, 3)
        if np.einsum("ij,ij->i", np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), d_[t[:, 0]]).mean() > 0: t = t[:, [0, 2, 1]]      # against the clock is the back in this engine
        thin = q.get("thin"); layer = "pale" if (kind == "root" or kind == "strand" and hash((round(P[0, 0], 2))) % 4 == 0) and not thin else "bark"; m.add(p, d_, uv.reshape(-1, 2), (1, 0, .5, L_[layer]), t)
    p, n, g, uv, c, w, t = m.done()
    d = field(p); e = .03; G = np.stack([field(p + V(e, 0, 0)) - d, field(p + V(0, e, 0)) - d, field(p + V(0, 0, e)) - d], -1); fused = unit(G); small = sm(.02, .10, -d) * 0; n2 = unit(n * .42 + fused * .58)
    deep = field(p[t].mean(1)); keep = ~((d[t] < -.26).all(1) & (deep < -.26)); t = t[keep]                                                       # what lies inside other wood is never seen
    ao = np.ones(len(p))
    for h in (.12, .32, .8): ao = ao * np.clip(.42 + .58 * field(p + fused * h) / h, .34, 1) ** (.75 if h < .5 else .5)
    ao = ao * (.62 + .38 * sm(SOIL - .05, SOIL + .5, p[:, 1])) * (1 - .25 * sm(8.0, 12.0, p[:, 1])); damp = sm(SOIL + 2.4, SOIL, p[:, 1]) * .55 + .45 * sm(.2, .9, fused[:, 1]); mo = np.clip((vnoise(p, .8, 9) - .47) * 3.2, 0, 1) * damp * sm(-1.4, .6, -p[:, 2] + .4 * p[:, 0]) ** .5; tone = .60 + .34 * (vnoise(p, 1.4, 12) - .5) + .30 * (ao - .6)
    c = np.c_[ao, mo * .8, np.clip(tone, 0, 1), c[:, 3]]; used, inv = np.unique(t, return_inverse=True); return p[used], n2[used], g[used], uv[used], c[used], w[used], inv.reshape(-1, 3)


def hanging(limbs, level, seed=3):
    """Thin roots in bunches from the great limbs, all ending well over people's heads."""
    m = M(); r = np.random.default_rng(seed); n = 0
    for b in range(66):
        q = limbs[b % NL][1]; C = spline(q, 40); at = C[int(r.uniform(11, 37))]
        for k in range(r.integers(2, 6)):
            n += 1; o = r.normal(0, .24, 2); top = at[:3] + V(o[0], -at[3] * .6, o[1]); lowest = F + r.uniform(2.75, 4.0); 
            if top[1] - lowest < .5: continue
            end = max(lowest, top[1] - r.uniform(1.2, 4.4)); w = r.uniform(.016, .036); sw = r.normal(0, .10, 2); keep = level == 0 or level == 1 and n % 2 == 0 or level == 2 and n % 5 == 0; w = w * (1, 1.5, 2.6, 3)[level]
            if not keep or level > 2: continue
            y = np.linspace(top[1], end, (5, 3, 2)[level]); t_ = (top[1] - y) / (top[1] - end + 1e-6); mid = np.stack([top[0] + sw[0] * np.sin(t_ * 2.4), y, top[2] + sw[1] * np.sin(t_ * 2.4)], -1); a = np.arange(4) / 3 * TAU; d = np.stack([np.cos(a), 0 * a, np.sin(a)], -1); p = mid[:, None] + d[None] * (w * (1 - .72 * t_))[:, None, None]; j, i = np.meshgrid(np.arange(3), np.arange(len(y) - 1)); o_ = i * 4 + j; f = np.stack([o_, o_ + 1, o_ + 4, o_ + 1, o_ + 5, o_ + 4], -1).reshape(-1, 3)
            uv = np.stack(np.broadcast_arrays((a / TAU * .16 + .07 * n)[None], ((top[1] - y) / 2.2)[:, None]), -1); s = 1 if (np.cross(p[0, 1] - p[0, 0], p[1, 0] - p[0, 0]) @ d[0]) < 0 else -1; f = f if s == 1 else f[:, [0, 2, 1]]; m.add(p.reshape(-1, 3), np.tile(d, (len(y), 1)), uv.reshape(-1, 2), (.80 * r.uniform(.8, 1.1), 0, r.uniform(.35, .8), L_["bark"]), f, w=np.repeat(t_ ** 1.5 * .55, 4))
    return m


# ================================================================== leaves
def rect(n, turn=0, pad=2):
    x, y, w, h = LEAF[n]; q = V((x + pad), (y + pad), (x + w - pad), (y + h - pad)) / 1024 if False else np.array([x + pad, y + pad, x + w - pad, y + h - pad]) / 1024; c = [(q[0], q[3]), (q[2], q[3]), (q[2], q[1]), (q[0], q[1])]; return np.array(c[turn:] + c[:turn])


def card(m, c, n, size, uv, colour, normals, w, spin=0.0, bend=.16):
    """A square of leaves facing n, its middle pushed out so that it is never flat."""
    n = unit(V(*n)); u = unit(np.cross(V(0, 1, 0) if abs(n[1]) < .95 else V(1, 0, 0), n)); v = np.cross(n, u); a, b = math.cos(spin), math.sin(spin); u, v = u * a + v * b, v * a - u * b; s = size / 2; p = np.array([c - u * s - v * s, c + u * s - v * s, c + u * s + v * s, c - u * s + v * s, c + n * size * bend]); m.add(p, normals(p), np.r_[uv, [uv.mean(0)]], colour, [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)], w=w)


SKY = [(9.4, 2.6, 1.7), (-3.2, 9.8, 1.6), (-10.2, -1.8, 1.7), (2.4, -10.6, 1.7), (-6.4, -8.0, 1.3), (6.2, 8.2, 1.2)]      # small gaps where the sun comes through: x, z, how wide
def foliage(pads, level, seed=2, shade=False):
    m = M(); r = np.random.default_rng(seed); mid = V(0, 8.0, 0); many, big = ((1.0, 1.0), (.42, 1.45), (.13, 2.35), (.055, 3.3))[level]
    for i, (x, y, z, s) in enumerate(pads):
        if any(math.hypot(x - gx, z - gz) < gr for gx, gz, gr in SKY): continue
        if shade and _hash(i * 3.7 + 2) < .34: continue      # the shadow is thinner than the crown: patches of sun lie on the stones
        c = V(x, y, z); inner = OUTER <= i < OUTER + INNERS; out = unit((c - mid) * V(1, 1.35, 1)); n = max(1, int(round((27 if not inner else 13) * (s / 2.3) ** 2 * many + (r.random() - .5 if level > 1 else 0)))); high = sm(6.5, 15.0, y)
        def soft(p, c=c, out=out): d = unit((p - c) * V(1, 1.5, 1)); return unit(d * .62 + out * .42 + V(0, .30, 0))
        for k in range(n):                                  # over the cushion's top and sides, thickest where it can be seen
            h = 1 - (k + .5) / n * 1.32; a = k * 2.39996 + i; q = math.sqrt(max(0, 1 - h * h)); d = V(q * math.cos(a), h, q * math.sin(a)); d = unit(d + out * .34); p = c + d * V(1, .56, 1) * s * r.uniform(.86, 1.05); face = unit(d * 1.0 + V(*r.normal(0, .24, 3)) + V(0, .22, 0)); up = .5 + .5 * d[1]; ao = np.clip(.34 + .56 * up + .30 * high * up + .14 * (d @ out), .22, 1.06); sun = np.clip(-.12 + .86 * up * (.4 + .6 * high) + r.normal(0, .13), 0, 1); kind = "b" if r.random() < .20 * up else "a" if r.random() < .66 else "c"
            card(m, p, face, r.uniform(1.75, 2.25) * big, rect(kind, r.integers(4)), (ao, sun, r.random(), 1), soft, .35 + .65 * q, r.random() * TAU)
        if level < 3:
            for k in range((5 if not inner else 7) if level == 0 else 2 if level == 1 else 1): a = k * 2.4 + i * 1.3; d = s * .62 * math.sqrt((k + .4) / 5); card(m, c + V(d * math.cos(a), -s * .40 + r.normal(0, .12), d * math.sin(a)), unit(V(*r.normal(0, .30, 3)) - V(0, 1, 0)), r.uniform(1.8, 2.3) * (1, 1.35, 1.9)[level], rect("c", r.integers(4)), (r.uniform(.66, .86), .16, r.random(), 1), lambda p: np.broadcast_to(V(0, -1, 0) * .5 + out * .5, (len(p), 3)), .3, r.random() * TAU, .10)
        if not shade or level < 2:                          # a dark heart, so that no light comes straight through the middle
            sides, rings = ((7, 4), (6, 3), (5, 3), (4, 3))[level]; la = np.linspace(-1, 1, rings + 1); a = np.arange(sides + 1) / sides * TAU; q = np.sqrt(1 - np.clip(la, -.995, .995) ** 2); d = np.stack([q[:, None] * np.cos(a), np.broadcast_to(la[:, None], (rings + 1, sides + 1)), q[:, None] * np.sin(a)], -1).reshape(-1, 3); k_ = .56 if level < 2 else .80; p = c + d * V(1, .48, 1) * s * k_; ii, jj = np.meshgrid(np.arange(rings), np.arange(sides), indexing="ij"); o = ii * (sides + 1) + jj; t = np.stack([o, o + sides + 1, o + 1, o + 1, o + sides + 1, o + sides + 2], -1).reshape(-1, 3); up = .5 + .5 * d[:, 1]
            spot = np.array([(150 + 6 * a_, 1024 - 260 + 0 * a_) for a_ in np.tile(np.arange(sides + 1), rings + 1)]) / 1024 * 0 + np.array(SOLID); m.add(p, unit(d * .7 + out * .4), spot, np.c_[.46 + .30 * up, .16 * up, np.full(len(d), .5), np.ones(len(d))], t, w=.25)
    return m
SOLID = (.25, .72)                                        # a place in the picture that is all leaf; checked in main()


def figs(m, pads, seed=6):
    r = np.random.default_rng(seed)
    for k in range(60): x, y, z, s = pads[r.integers(len(pads))]; a = r.random() * TAU; p = V(x + math.cos(a) * s * .8, y - s * .38, z + math.sin(a) * s * .8); card(m, p, V(math.cos(a), .1, math.sin(a)), .25, rect("figs"), (.9, 0, .5, 1), lambda q: np.broadcast_to(V(math.cos(a), .5, math.sin(a)), (len(q), 3)), .4)


# ================================================================== the stone circle
def gap(a, more=0.0):
    """Is this direction (radians) in one of the openings, posts and all?"""
    return any(abs(math.remainder(a - math.radians(d), TAU)) < (w / 2 + POST + more) / R for d, w in STAIRS)


def slab(m, P, y0, y1, layer, tone, bevel=.035, sides=True, uvs=1.6, moss=0.0, ao0=.75, skirt=None, seed=0.0, planar=True):
    """A stone with a level top, its upper edge worn round. P: its four corners from above (x, z), going round."""
    P = np.asarray(P, float); mid = P.mean(0); q = mid + (P - mid) * (1 - bevel * 1.5 / np.linalg.norm(P - mid, axis=1, keepdims=True)); area = np.cross(P[1] - P[0], P[2] - P[0]); P, q = (P, q) if area < 0 else (P[::-1], q[::-1]); lay = L_[layer]; j = V(_hash(seed + mid[0] * 3.1), _hash(seed + mid[1] * 5.3)) * 3; f3 = lambda p, y: np.c_[p[:, 0], np.full(len(p), y), p[:, 1]]
    n_out = np.stack([unit((P[k] + P[(k + 1) % 4]) / 2 - mid) for k in range(4)]); m.add(f3(q, y1), (0, 1, 0), q / uvs + j, (1, moss, tone, lay), [(0, 2, 1), (0, 3, 2)])
    for k in range(4):
        b = (k + 1) % 4; o = V(n_out[k][0], 0, n_out[k][1]); l = np.linalg.norm(P[b] - P[k]); a_, b_ = P[[k, b]], q[[k, b]]; e = np.r_[f3(a_, y1 - bevel), f3(b_, y1)]; m.add(e, np.r_[np.tile(unit(o * .8 + V(0, .6, 0)), (2, 1)), np.tile(unit(o * .25 + V(0, 1, 0)), (2, 1))], np.r_[a_, b_] / uvs + j, (1.06, moss * .8, min(tone + .10, 1), lay), [(0, 3, 1), (0, 2, 3)])
        if sides is True or (sides and k in sides): h = y1 - bevel - y0; m.add(np.r_[f3(a_, y0), f3(a_, y1 - bevel)], o, np.array([(0, 0), (l, 0), (0, -h), (l, -h)]) / uvs + j, np.array([(ao0, moss, tone, lay)] * 2 + [(1, moss * .7, tone, lay)] * 2), [(0, 3, 1), (0, 2, 3)])


def arc(m, r, a0, a1, y0, y1, n, layer, out, tone=.5, low=.55, moss=.6, high=1.0):
    """A wall's face that bends with the circle."""
    a = np.linspace(a0, a1, n + 1); w, h = SIZE[layer]; p = np.r_[pol(r, a, y0), pol(r, a, y1)]; nn = np.tile(pol(1.0 if out else -1.0, a), (2, 1)); uv = np.r_[np.c_[a * r / w, np.full(n + 1, -y0 / h)], np.c_[a * r / w, np.full(n + 1, -y1 / h)]]; mo = moss * np.clip((vnoise(p, 1.3, 5) - .30) * 2.0, 0, 1); c = np.c_[np.r_[np.full(n + 1, low), np.full(n + 1, high)], mo * np.r_[np.ones(n + 1), np.full(n + 1, .35)], tone + .25 * (vnoise(p, 2.2, 6) - .5), np.full(2 * n + 2, L_[layer])]
    i = np.arange(n); k = n + 1; t = np.concatenate([np.c_[i, i + 1, i + k], np.c_[i + 1, i + k + 1, i + k]]); m.add(p, nn, uv, c, t if out else t[:, [0, 2, 1]])


def ring(m, r0, r1, y0, y1, wide, layer, seed, skip=None, bevel=.035, sides=(0, 1, 2, 3), jitter=.012, tone=.55, a0=0.0, a1=TAU, moss=.25, join=.010):
    """Stones laid one after another round the circle."""
    r = np.random.default_rng(seed); n = max(1, int(round((a1 - a0) * (r0 + r1) / 2 / wide))); cut = np.linspace(a0, a1, n + 1); cut[1:-1] += r.uniform(-.17, .17, n - 1) * (a1 - a0) / n
    for k in range(n):
        a, b = cut[k] + join / r1, cut[k + 1] - join / r1
        if skip and (skip(a) or skip(b)): continue
        d = r.normal(0, jitter, 3); P = [(r0 * math.cos(a), r0 * math.sin(a)), (r0 * math.cos(b), r0 * math.sin(b)), (r1 * math.cos(b), r1 * math.sin(b)), (r1 * math.cos(a), r1 * math.sin(a))]; mid = pol((r0 + r1) / 2, (a + b) / 2)[None]; mo = moss * float(np.clip((vnoise(mid, 2.4, 8)[0] - .38) * 3, 0, 1)); slab(m, P, y0, y1 + d[0], layer, float(np.clip(tone + r.normal(0, .17), 0, 1)), bevel, sides, seed=seed + k, moss=mo)


def spans(more=0.0):
    """The stretches of the rim between the openings, as (from, to) in radians."""
    e = sorted((math.radians(d) - (w / 2 + POST * .5 + more) / R, math.radians(d) + (w / 2 + POST * .5 + more) / R) for d, w in STAIRS); return [(e[k][1], e[(k + 1) % 3][0] + (TAU if k == 2 else 0)) for k in range(3)]


def floor(m, level):
    """The great floor: worn pale where people walk and dance, mossy and dark along the walls."""
    segs, r = ((96, np.r_[4.40, np.linspace(5.0, R - 1.0, 11), R - .74]), (48, V(4.4, 6, 8.5, 11, 13, R - .74)), (30, V(4.4, 9, R - .74)), (24, V(0, R - .7)))[level]; a = np.arange(segs + 1) / segs * TAU; p = pol(r[:, None], a[None], F).reshape(-1, 3); d = np.repeat(r, segs + 1); ang = np.tile(a, len(r)); k = segs + 1; i, j = np.meshgrid(np.arange(len(r) - 1), np.arange(segs), indexing="ij"); o = i * k + j; t = np.stack([o, o + k, o + 1, o + 1, o + k, o + k + 1], -1).reshape(-1, 3)
    t = t[:, [0, 2, 1]] if np.cross(p[t[0, 1]] - p[t[0, 0]], p[t[0, 2]] - p[t[0, 0]])[1] > 0 else t; way = np.zeros(len(p))
    for s, w in STAIRS: off = np.abs(np.array([math.remainder(q - math.radians(s), TAU) for q in ang])) * d; way = np.maximum(way, sm(w * .75, .3, off) * (np.cos(ang - math.radians(s)) > 0))
    danced = sm(6.0, 7.6, d) * sm(R - 2.2, R - 4.4, d); n1 = vnoise(p, 3.2, 21); n2 = vnoise(p, 1.3, 22); ao = 1 - .36 * sm(5.6, 4.5, d) - .36 * sm(R - 1.9, R - .8, d) * (1 - way); mo = np.clip((n1 * .65 + n2 * .35 - .47) * 3.4, 0, 1) * np.clip(sm(8.2, 4.8, d) * .75 + sm(R - 3.8, R - 1.0, d) * .95 + .10, 0, 1) * (1 - way); tone = .48 + .16 * danced + .16 * way + .34 * (n1 - .5) + .20 * (n2 - .5)
    m.add(p, (0, 1, 0), p[:, [0, 2]] / SIZE["slabs"][0], np.c_[ao, mo * .8, np.clip(tone, 0, 1), np.full(len(p), L_["slabs"])], t)


def boxat(c, w, d, turn):
    """Corners (x, z) of a box seen from above; `turn` is the way its depth points."""
    f = V(math.cos(turn), math.sin(turn)); s = V(-f[1], f[0]); c = V(*c); return [c - s * w / 2 - f * d / 2, c + s * w / 2 - f * d / 2, c + s * w / 2 + f * d / 2, c - s * w / 2 + f * d / 2]


def post(m, c, w, y0, y1, turn, level, seed):
    """A square stone post, a banyan leaf in a lotus ring cut into each face, and a worn cap."""
    P = np.array(boxat(c, w, w, turn)); mid = P.mean(0); f3 = lambda p, y: V(p[0], y, p[1]); cap = .15; top = y1 - cap; panel = max(y0, top - w)
    for k in range(4):
        a, b = P[k], P[(k + 1) % 4]; o = unit((a + b) / 2 - mid); n = V(o[0], 0, o[1]); a, b = (a, b) if np.cross(V(b[0] - a[0], 0, b[1] - a[1]), V(0, 1, 0)) @ n < 0 else (b, a)
        m.add([f3(a, panel), f3(b, panel), f3(b, top), f3(a, top)], n, [(0, 1), (1, 1), (1, 0), (0, 0)], [(.86, .35, .55, L_["carved"])] * 2 + [(.95, .1, .6, L_["carved"])] * 2, [(0, 1, 2), (0, 2, 3)])
        if panel > y0: h = (panel - y0) / 1.6; m.add([f3(a, y0), f3(b, y0), f3(b, panel), f3(a, panel)], n, [(seed, h), (seed + w / 1.6, h), (seed + w / 1.6, 0), (seed, 0)], [(.5, .8, .4, L_["stone"])] * 2 + [(.85, .4, .5, L_["stone"])] * 2, [(0, 1, 2), (0, 2, 3)])
    slab(m, boxat(c, w + .13, w + .13, turn), top - .01, y1, "stone", .62, .04 if level == 0 else .02, seed=seed, moss=.25)


def boulder(m, c, s, level, seed):
    """A stone nobody shaped."""
    n, k = ((9, 6), (7, 4), (5, 3), (4, 2))[level]; a = np.arange(n + 1) / n * TAU; la = np.linspace(-.6, 1.52, k + 1); d = np.stack([np.cos(la)[:, None] * np.cos(a), np.broadcast_to(np.sin(la)[:, None], (k + 1, n + 1)), np.cos(la)[:, None] * np.sin(a)], -1).reshape(-1, 3); q = d * V(*s) * (.78 + .50 * vnoise(d * 1.0 + seed, .8, seed))[:, None]; q.reshape(k + 1, n + 1, 3)[:, -1] = q.reshape(k + 1, n + 1, 3)[:, 0]; p = q + V(*c); i, j = np.meshgrid(np.arange(k), np.arange(n), indexing="ij"); o = i * (n + 1) + j; t = np.stack([o, o + n + 1, o + 1, o + 1, o + n + 1, o + n + 2], -1).reshape(-1, 3); nn = unit(d / V(*s) + .45 * (np.stack([vnoise(d + seed, .5, e) for e in (1, 2, 3)], -1) - .5))
    if (np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]) * d[t[:, 0]]).sum() > 0: t = t[:, [0, 2, 1]]
    m.add(p, nn, np.c_[np.tile(a / TAU * 2 * max(s), k + 1), np.repeat(la * max(s) * .6, n + 1)], np.c_[.55 + .45 * sm(-.3, .5, d[:, 1]), np.clip(d[:, 1] * 1.3 * vnoise(p, .6, 3), 0, .9), .35 + .3 * vnoise(p, .9, 2), np.full(len(p), L_["stone"])], t)


OUTSIDE = [(a, r + R - 18.0, s) for a, r, s in [(21, 18.8, (.62, .46, .5)), (57, 18.9, (.44, .30, .40)), (128, 18.8, (.72, .52, .55)), (133, 19.2, (.36, .26, .36)), (176, 18.8, (.50, .38, .44)), (246, 18.9, (.60, .44, .5)), (283, 18.8, (.46, .32, .42)), (352, 18.9, (.66, .5, .52))]]; INSIDE = [(35, 3.05, (.34, .26, .30)), (160, 3.1, (.42, .32, .34)), (287, 3.05, (.36, .24, .30))]


def circle(level):
    m = M(); top = F + SEAT; n = (92, 42, 28, 24)[level]; floor(m, level); bev = (.040, .030, .0, .0)[level]
    for a0, a1 in spans():                                  # the rim: wall outside, seat above, its face to the ring
        k = max(2, int(n * (a1 - a0) / TAU)); arc(m, R - .04, a0, a1, -.40, top - .13, k, "wall", True); arc(m, R - DEPTH + .05, a0, a1, F - .02, top - .13, k, "wall", False, low=.60, moss=.45)
        if level < 2: ring(m, R - DEPTH, R + .03, top - .14, top, (.92, 1.9)[level], "stone", 31, a0=a0, a1=a1, bevel=(.045, .03)[level], jitter=(.010, 0)[level])
        else: b = np.linspace(a0, a1, k + 1); p = np.r_[pol(R - DEPTH, b, top), pol(R + .03, b, top)]; i = np.arange(k); m.add(p, (0, 1, 0), p[:, [0, 2]] / 1.6, (1, .15, .55, L_["stone"]), np.concatenate([np.c_[i, i + 1, i + k + 1], np.c_[i + 1, i + k + 2, i + k + 1]]) if False else np.concatenate([np.c_[i, i + k + 1, i + 1], np.c_[i + 1, i + k + 1, i + k + 2]])[:, [0, 2, 1]])
    if level < 2:                                           # rings of dressed stone let into the floor: round the tree, where they dance, and before the rim
        for r0, r1, w, s in ((5.45, 5.85, .85, 41), (9.55, 10.0, .95, 42), (R - 1.95, R - 1.55, 1.0, 43)):
            if level == 0: ring(m, r0, r1, F - .02, F + .012, w, "stone", s, bevel=.016, sides=False, jitter=.002, tone=.97, moss=.08)
            else: a = np.linspace(0, TAU, 49); p = np.r_[pol(r0, a, F + .01), pol(r1, a, F + .01)]; i = np.arange(48); m.add(p, (0, 1, 0), p[:, [0, 2]] / 1.6, (1.0, .05, .97, L_["stone"]), np.concatenate([np.c_[i, i + 1, i + 49], np.c_[i + 1, i + 50, i + 49]]))
    # the island: its wall, its seat, the Keeper's stone to the south, the earth
    half = (KEEPER[0] / 2 + .02) / ISLAND; a0, a1 = math.pi / 2 + half, math.pi / 2 - half + TAU; k = (44, 22, 14, 10)[level]; arc(m, ISLAND - .05, a0, a1, F - .02, F + LEDGE - .13, k, "wall", True, low=.55, moss=.8)
    if level < 2: ring(m, INNER - .02, ISLAND + .02, F + LEDGE - .14, F + LEDGE, (.78, 1.5)[level], "stone", 51, a0=a0, a1=a1, bevel=(.045, .03)[level], jitter=(.012, 0)[level], moss=.4)
    c = (0, ISLAND - .30); slab(m, boxat(c, KEEPER[0], KEEPER[1], math.pi / 2), F + LEDGE - .10, F + LEDGE + .05, "stone", .72, .05 if level == 0 else .03, seed=7, moss=.05); slab(m, boxat(c, KEEPER[0] - .16, KEEPER[1] - .14, math.pi / 2), F - .02, F + LEDGE - .095, "wall", .5, .01, uvs=1.7, seed=3, ao0=.55)
    slab(m, boxat((0, ISLAND - .30 + KEEPER[1] / 2 + .24), 1.8, .50, math.pi / 2), F - .02, F + .28, "stone", .60, .045 if level == 0 else .03, seed=9, moss=.15)      # one step up to it
    k = (30, 18, 12, 8)[level]; rr = (V(0, 1.4, 2.4, 3.2, 3.78), V(0, 2.2, 3.78), V(0, 3.78), V(0, 3.78))[level]; a = np.arange(k + 1) / k * TAU; p = pol(rr[:, None], a[None]).reshape(-1, 3); p[:, 1] = SOIL - .03 + .16 * sm(3.7, 1.5, np.hypot(p[:, 0], p[:, 2])) + .07 * (vnoise(p, .9, 4) - .5); ii, jj = np.meshgrid(np.arange(len(rr) - 1), np.arange(k), indexing="ij"); o = ii * (k + 1) + jj; t = np.stack([o, o + 1, o + k + 1, o + 1, o + k + 2, o + k + 1], -1).reshape(-1, 3); q = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])[:, 1]; t = t[:, [0, 2, 1]] if q.sum() > 0 else t; m.add(p, (0, 1, 0), p[:, [0, 2]] / 3.0, np.c_[.55 + .4 * sm(2.2, 3.4, np.hypot(p[:, 0], p[:, 2])), np.clip((vnoise(p, .9, 6) - .35) * 2.2, 0, .9), np.full(len(p), .5), np.full(len(p), L_["soil"])], t)
    for d, w in STAIRS:                                     # three rises; two treads and the edge of the floor
        t = math.radians(d); f = V(math.cos(t), math.sin(t)); s = V(-f[1], f[0]); front = R - .02
        for z, (y, r0, r1) in enumerate(((F + .004, R - DEPTH - .04, front), (F - RISE, front - .05, front + TREAD), (F - 2 * RISE, front + TREAD - .05, front + 2 * TREAD + .02))):
            n_ = (4 if w > 3.5 else 3) if level == 0 else 1; e = np.linspace(-w / 2, w / 2, n_ + 1); e[1:-1] += np.random.default_rng(int(d) + z).uniform(-.14, .14, n_ - 1)
            for k in range(n_): slab(m, boxat(f * (r0 + r1) / 2 + s * (e[k] + e[k + 1]) / 2, e[k + 1] - e[k] - .012, r1 - r0, t), -.30 if z else F - .25, y, "stone", .60 + .1 * ((k + z) % 2), .032 if level == 0 else .02, seed=d + z * 3 + k, moss=.12 if z else .02)
        for z in (-1, 1):
            c = f * (R - .36) + s * z * (w / 2 + POST / 2); post(m, c, POST, -.35, F + SEAT + .30, t, level, .3 + z * .2); c = f * (front + TREAD + .10) + s * z * (w / 2 + .29); slab(m, boxat(c, .56, 1.02, t), -.35, F - .02, "stone", .5, .045 if level == 0 else .03, seed=d + z, moss=.45, ao0=.5)
    for a, r, s in OUTSIDE: boulder(m, pol(r, math.radians(a), .04), s, level, a) if level < 3 else None
    for a, r, s in INSIDE: boulder(m, pol(r, math.radians(a), SOIL + .02), s, level, a) if level < 2 else None
    return m


def clump(m, c, kind, s, r, out=None, level=0, ao=.62):
    """A plant: a few cut-outs leaning apart, lit from above."""
    n = (3, 2, 1)[level]; o = r.random() * math.pi
    for k in range(n):
        a = o + math.pi * k / n; u = V(math.cos(a), 0, math.sin(a)); f = V(-u[2], 0, u[0]); f = f if out is None or f @ out > 0 else -f; w = s * (1.25 if kind == "broad" else 1.12) * (1.0, 1.15, 1.3)[level]; p0 = c - u * w / 2; p1 = c + u * w / 2; h = V(0, 1, 0) * s + f * s * .20 * (1 if k % 2 else -.4); P = np.array([p0, p1, p1 + h, p0 + h]); m.add(P, np.array([unit(V(0, 1, 0) * .7 + f * .3 - u * .5), unit(V(0, 1, 0) * .7 + f * .3 + u * .5), unit(V(0, 1, 0) + f * .2 - u * .3), unit(V(0, 1, 0) + f * .2 + u * .3)]), rect(kind), np.array([(ao * .62, .0, .5, 1)] * 2 + [(ao + .42, .35, .5, 1)] * 2), [(0, 1, 2), (0, 2, 3)], w=V(0, 0, .8, .8) * s)


def planting(level, seed=77):
    """What grows by itself along the walls and between the roots, and the leaves the tree has dropped."""
    m = M(); r = np.random.default_rng(seed)
    for k in range(100):
        a = TAU * (k + r.uniform(-.4, .4)) / 100; q = r.random(); kind = "broad" if q < .26 else "fern" if q < .44 else "pink" if q < .66 else "white" if q < .82 else "gold" if q < .90 else "grass_"; d = R + r.uniform(.30, .80) + .55 * (r.random() < .35); s = r.uniform(.62, 1.02) * (1.0 if kind != "white" else .85); keep = level < 2 or k % 2 == 0
        if any(abs(math.remainder(a - math.radians(e), TAU)) * R < w / 2 + 1.05 for e, w in STAIRS) or not keep or level > 2 or vnoise(pol(R, a)[None], 3.4, 31)[0] < .30: continue
        clump(m, pol(d, a, -.04), "fern" if kind == "grass_" else kind, s, r, pol(1, a), level)
    for k in range(30):
        a = TAU * (k + r.uniform(-.35, .35)) / 30; d = r.uniform(3.12, 3.56); kind = ("broad", "fern", "pink", "broad", "fern", "white")[k % 6]
        if level > 1: break
        if abs(math.remainder(a - math.pi / 2, TAU)) < .30: continue
        clump(m, pol(d, a, SOIL - .03), kind, r.uniform(.48, .80), r, pol(1, a), level, .5)
    if level < 2:
        for r_, y, n, s in ((R + .02, -.03, 72, 1.32), (INNER + .03, SOIL - .02, 0, .8)):      # grass at the wall's foot
            for k in range(n):
                a = TAU * k / n
                if any(abs(math.remainder(a - math.radians(e), TAU)) * R < w / 2 + 1.35 for e, w in STAIRS) or level == 1 and k % 2: continue
                u = pol(1, a + math.pi / 2); o = pol(1, a); c = pol(r_ + .05, a, y); h = .30 * r.uniform(.8, 1.25); w = s * (1 if level == 0 else 1.9); m.add([c - u * w / 2, c + u * w / 2, c + u * w / 2 + V(0, h, 0) + o * .10, c - u * w / 2 + V(0, h, 0) + o * .10], unit(o * .4 + V(0, 1, 0)), rect("grass"), [(.5, .1, .5, 1)] * 2 + [(1, .35, .5, 1)] * 2, [(0, 1, 2), (0, 2, 3)], w=V(0, 0, .3, .3))
    if level == 0:
        for k in range(230):
            q = r.random(); d = r.uniform(4.75, 6.2) if q < .28 else r.uniform(R - 2.1, R - .95) if q < .52 else math.sqrt(r.uniform(5 ** 2, (R - 1.5) ** 2)); a = r.random() * TAU; t = r.random() * TAU; s = r.uniform(.15, .27); u, v = pol(1, t), pol(1, t + math.pi / 2); c = pol(d, a, F + .016 + .012 * r.random()); lift = r.uniform(.0, .05); m.add([c - u * s * .28 - v * s * .5, c + u * s * .28 - v * s * .5 + V(0, lift, 0), c + u * s * .28 + v * s * .5, c - u * s * .28 + v * s * .5 + V(0, lift, 0)], (0, 1, 0), rect("dry%d" % (r.random() < .45)), (r.uniform(.85, 1.1), 0, .5, 1), [(0, 1, 2), (0, 2, 3)])
    return m


# ================================================================== everything, written out
def solids():
    """Simple shapes to stand on, sit on and bump into. Boxes: middle, size, turn (degrees); drums: middle, radius, height; ramps: as in the level."""
    out = dict(drums=[(0, F / 2 - .2, 0, R - .02, F + .4), (0, F + LEDGE / 2, 0, ISLAND, LEDGE), (0, SOIL + 2.2, 0, 3.12, 4.6)], boxes=[], ramps=[])
    for a0, a1 in spans(-.2):
        n = int(math.ceil((a1 - a0) / math.radians(9)))
        for k in range(n): a = a0 + (a1 - a0) * (k + .5) / n; w = (a1 - a0) / n * R + .06; out["boxes"].append((*pol(R - DEPTH / 2, a, (F + SEAT) / 2 - .15), DEPTH, F + SEAT + .3, w, -math.degrees(a)))
    out["boxes"].append((0, F + LEDGE / 2 + .02, ISLAND - .30, KEEPER[1], LEDGE + .06, KEEPER[0], -90))
    for d, w in STAIRS:
        t = math.radians(d); f = pol(1, t); s = pol(1, t + math.pi / 2); out["ramps"].append(dict(turn=d, width=w, rise=F, run=2 * TREAD + .25, at=R - .02, base=0))
        for z in (-1, 1): out["boxes"].append((*(f * (R - .36) + s * z * (w / 2 + POST / 2) + V(0, .5, 0)), POST, 1.7, POST, -d)); out["boxes"].append((*(f * (R - .02 + TREAD + .1) + s * z * (w / 2 + .29) + V(0, .12, 0)), 1.02, .92, .56, -d))
    out["ramps"].append(dict(turn=90, width=1.8, rise=LEDGE + .05, run=1.02, at=ISLAND - .30 + KEEPER[1] / 2, base=F))
    for a, r, s in OUTSIDE: out["drums"].append((*pol(r, math.radians(a), .15), max(s) * .8, .9))
    return out


def seats():
    """Where one may sit, and which way one looks: all round the rim, towards the tree; four on the island's edge, looking out; and the Keeper's own place."""
    out = []; n = 0
    for a0, a1 in spans(.5):
        k = int((a1 - a0) * R / 5.6)
        for i in range(k): a = a0 + (a1 - a0) * (i + .5) / k; n += 1; out.append(dict(name="Rim%02d" % n, at=[*pol(R - DEPTH / 2 - .04, a, F + SEAT)], turn=math.degrees(math.atan2(math.cos(a), math.sin(a))), over=True))
    for i, d in enumerate((20, 160, 235, 305)): a = math.radians(d); out.append(dict(name="Tree%d" % (i + 1), at=[*pol((ISLAND + INNER) / 2 + .10, a, F + LEDGE)], turn=math.degrees(math.atan2(-math.cos(a), -math.sin(a))), over=False))
    return out


def main(out):
    from PIL import Image
    global SOLID
    A = np.asarray(Image.open(os.path.join(out, "leaves.png")))[..., 3][512:1024, 0:512] > 250; k = 9; best = np.array([[A[y:y + k * 2, x:x + k * 2].all() * (1000 - abs(x - 256) - abs(y - 256)) for x in range(0, 490, 6)] for y in range(0, 490, 6)]); y, x = np.unravel_index(best.argmax(), best.shape); SOLID = ((x * 6 + k) / 1024, (512 + y * 6 + k) / 1024)
    S, limbs = skeleton(); pads, twigs = crown(limbs); field = Field(S + twigs); blob = bytearray(); info = dict(meshes={}, solids=solids(), seats=seats(), sizes=dict(radius=R, floor=F, seat=SEAT, island=ISLAND, ledge=LEDGE), stairs=STAIRS)
    def join(*q):
        q = [z.done() if isinstance(z, M) else z for z in q]; o = 0; T = []
        for z in q: T.append(z[6] + o); o += len(z[0])
        return [np.concatenate([z[k] for z in q]) for k in range(6)] + [np.concatenate(T)]
    def leafy(level): m = foliage(pads, level); figs(m, pads) if level == 0 else None; return join(m)
    jobs = dict(tree_wood=lambda l: join(wood(S, twigs, field, l), *([hanging(limbs, l)] if l < 3 else [])), tree_leaves=leafy, tree_shade=lambda l: join(foliage(pads, l + 1, shade=True)) if l < 2 else None, wood_shade=lambda l: join(wood(S, twigs, field, l + 1)) if l < 2 else None, circle_shade=lambda l: join(circle(2)) if l == 0 else None, circle=lambda l: join(circle(l)), circle_plants=lambda l: join(planting(l)) if l < 3 else None)
    for n, f in jobs.items():
        lods = []
        for l in range(4):
            q = f(l)
            if q is None: continue
            p, nn, g, uv, c, w, t = q; at = len(blob); assert np.isfinite(np.concatenate([a.ravel() for a in q[:6]])).all(), n
            for a in (p, nn, g, uv, c, w): blob += np.asarray(a, "<f4").tobytes()
            blob += np.asarray(t, "<i4").tobytes(); lods.append(dict(at=at, verts=len(p), tris=len(t)))
        info["meshes"][n] = lods; b = q[0] if q else p; print(f"{n:14s}", [z["tris"] for z in lods], "triangles")
    p = np.frombuffer(blob, "<f4", count=3 * info["meshes"]["tree_leaves"][0]["verts"], offset=info["meshes"]["tree_leaves"][0]["at"]).reshape(-1, 3); print("crown", p.min(0).round(1), p.max(0).round(1), "seats", len(info["seats"]), "solids", {k: len(v) for k, v in info["solids"].items()}); open(out + "/banyan.bin", "wb").write(blob); json.dump(info, open(out + "/banyan.json", "w"))


if __name__ == "__main__": main(sys.argv[1])
