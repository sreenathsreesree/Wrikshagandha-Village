"""The village library: building modules and props as light meshes, each with three levels of detail in one file.

Every part is made once here and used again wherever it fits (see README.md). All of them wear the one texture stack
(textures.py), so a whole building is one material. Metres; x right, y up, +z the front; a part stands on y = 0.
    python parts.py OUT      writes OUT/parts.json (numbers) and OUT/parts.bin (the meshes) for generate_library.gd
"""
import json, math, os, sys
import numpy as np
from textures import GARLANDS, GREENS, HEAPS, JOIN, LAYERS, LEAVES, STRIPS

TAU = math.tau; L_ = {n: i for i, n in enumerate(LAYERS)}
SIZE = dict(roof=(1.92, 1.80), plaster=(2.4, 2.4), blocks=(1.8, 1.2), paving=(1.8, 1.8), wood=(1.6, .8))      # metres one repeat covers
LONG = dict(band=1.6, cane=1.5, mat=1.6, cloth=1.5, clay=2.0, brass=1.0, rope=.5)
V = lambda *a: np.array(a, float)


def rect(layer, x, y, w, h, pad=1.5): return (L_[layer], (x + pad) / 512, (y + pad) / 512, (x + w - pad) / 512, (y + h - pad) / 512)
def strip(n, pad=1.5): y, h = STRIPS[n]; return (L_["strips"], (y + pad) / 512, (y + h - pad) / 512)
def green(n): return rect("greens", *GREENS[n])
def join(n): return rect("joinery", *JOIN[n], pad=1)
def cluster(n): cx, cy = LEAVES[n]; return rect("leaves", cx * 256, cy * 256, 256, 256, 1)


class Mesh:
    def __init__(s): s.p = []; s.n = []; s.uv = []; s.c = []; s.t = []
    def verts(s, p, n, uv, layer, tint):
        o = len(s.p); k = len(p); s.p += [tuple(q) for q in p]; s.n += [tuple(q) for q in (n if np.ndim(n) == 2 else [n] * k)]; s.uv += [tuple(q) for q in uv]
        tint = [tint] * k if np.ndim(tint) == 0 or (np.ndim(tint) == 1 and len(tint) == 3 and k != 3) else tint; s.c += [(*(np.ones(3) * q), layer) for q in tint]; return o
    def quad(s, a, b, c, d, uv, layer, tint=1.0, normal=None, both=False):
        """Corners against the clock seen from the front: lower left, lower right, upper right, upper left."""
        n = np.cross(V(*b) - a, V(*d) - a); n = n / (np.linalg.norm(n) + 1e-12); o = s.verts([a, b, c, d], n if normal is None else V(*normal), uv, layer, tint); s.t += [(o, o + 1, o + 2), (o, o + 2, o + 3)]
        if both: o = s.verts([a, b, c, d], -n if normal is None else V(*normal), uv, layer, tint); s.t += [(o, o + 2, o + 1), (o, o + 3, o + 2)]
    def add(s, m, at=(0, 0, 0), turn=0.0, scale=1.0):
        """Another mesh, set down here."""
        o = len(s.p); a = math.radians(turn); R = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
        if m.p: s.p += [tuple(q) for q in (np.array(m.p) * scale) @ R.T + V(*at)]; s.n += [tuple(q) for q in np.array(m.n) @ R.T]
        s.uv += m.uv; s.c += m.c; s.t += [(i + o, j + o, k + o) for i, j, k in m.t]; return s
    # --- what the parts are made from
    def face(s, a, b, c, d, mat, tint=1.0, shift=(0, 0), turn=False, both=False):
        """A flat face in a material that repeats, or in a place of the stack."""
        a, b, c, d = [V(*q) for q in (a, b, c, d)]
        if isinstance(mat, str):
            w, h = np.linalg.norm(b - a), np.linalg.norm(d - a); su, sv = SIZE[mat]; u, v = (w / su, h / sv) if not turn else (h / su, w / sv); x, y = shift; uv = [(x, y + v), (x + u, y + v), (x + u, y), (x, y)] if not turn else [(x, y), (x, y + v), (x + u, y + v), (x + u, y)]; s.quad(a, b, c, d, uv, L_[mat], tint, both=both)
        elif len(mat) == 3: ly, v0, v1 = mat; w = np.linalg.norm(b - a) / shift[1] if shift[1] else 1; s.quad(a, b, c, d, [(shift[0], v1), (shift[0] + w, v1), (shift[0] + w, v0), (shift[0], v0)], ly, tint, both=both)
        else: ly, x0, y0, x1, y1 = mat; s.quad(a, b, c, d, [(x0, y1), (x1, y1), (x1, y0), (x0, y0)], ly, tint, both=both)
    def box(s, c, size, mat="wood", tint=1.0, skip="", top=None, seed=0):
        """skip: faces nobody can see: l r d u b f (left, right, down, up, back, front)."""
        x, y, z = c; w, h, d = [q / 2 for q in size]; r = np.random.default_rng(int(seed * 7 + abs(x) * 31 + abs(y) * 57 + abs(z) * 91 + 3)); sh = tuple(np.round(r.random(2) * 4) / 4) if mat == "wood" else (0, 0); long = int(np.argmax(size)); P = lambda i, j, k: (x + i * w, y + j * h, z + k * d)
        def f(name, a, b, c_, d_, axis, k=1.0, m=None):
            if name in skip: return
            s.face(a, b, c_, d_, m or mat, tint * k, sh, turn=(m or mat) == "wood" and axis != long)
        f("f", P(-1, -1, 1), P(1, -1, 1), P(1, 1, 1), P(-1, 1, 1), 0); f("b", P(1, -1, -1), P(-1, -1, -1), P(-1, 1, -1), P(1, 1, -1), 0); f("r", P(1, -1, 1), P(1, -1, -1), P(1, 1, -1), P(1, 1, 1), 2); f("l", P(-1, -1, -1), P(-1, -1, 1), P(-1, 1, 1), P(-1, 1, -1), 2)
        f("u", P(-1, 1, 1), P(1, 1, 1), P(1, 1, -1), P(-1, 1, -1), 0, 1.06, top); f("d", P(-1, -1, -1), P(1, -1, -1), P(1, -1, 1), P(-1, -1, 1), 0, .62)
    def lathe(s, prof, sides, mat, around=1.0, tint=None, turn=0.0, flat=False, cap=None, v=None):
        """prof: (radius, height) from below; mat: a strip or a place of the stack."""
        ly = mat[0]; prof = np.array(prof, float); run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(prof, axis=0).T))]); run = run / run[-1] if v is None else np.array(v, float); tint = np.ones(len(prof)) if tint is None else np.array(tint, float) * np.ones(len(prof)); o = len(s.p)
        d = np.gradient(prof, axis=0); nr, ny = d[:, 1], -d[:, 0]; m = np.hypot(nr, ny) + 1e-9; nr, ny = nr / m, ny / m
        for j, (r, y) in enumerate(prof):
            for i in range(sides + 1):
                a = turn + TAU * i / sides; x, z = math.sin(a), math.cos(a); u = i / sides * around
                uv = (u, mat[2] + (mat[1] - mat[2]) * run[j]) if len(mat) == 3 else (mat[1] + (mat[3] - mat[1]) * abs((u * 2) % 2 - 1), mat[4] + (mat[2] - mat[4]) * run[j]); s.p.append((r * x, y, r * z)); s.n.append((nr[j] * x, ny[j], nr[j] * z)); s.uv.append(uv); s.c.append((tint[j],) * 3 + (ly,))
        k = sides + 1
        for j in range(len(prof) - 1):
            for i in range(sides):
                a, b, c, d_ = o + j * k + i, o + j * k + i + 1, o + (j + 1) * k + i + 1, o + (j + 1) * k + i
                if prof[j][0] > 1e-4: s.t.append((a, b, c))
                if prof[j + 1][0] > 1e-4: s.t.append((a, c, d_))
    def disc(s, r, y, sides, uv_of, layer, tint=1.0, up=1):
        o = s.verts([(0, y, 0)] + [(r * math.sin(TAU * i / sides), y, r * math.cos(TAU * i / sides)) for i in range(sides)], (0, up, 0), [uv_of(0, 0)] + [uv_of(math.sin(TAU * i / sides), math.cos(TAU * i / sides)) for i in range(sides)], layer, tint)
        s.t += [(o, o + 1 + i, o + 1 + (i + 1) % sides) if up > 0 else (o, o + 1 + (i + 1) % sides, o + 1 + i) for i in range(sides)]
    def card(s, c, w, h, mat, yaw=0.0, lean=0.0, tint=1.0, both=True, up=.75, roll=0.0):
        """A cut-out held up on its lower edge at c; lit mostly from above so leaves stay soft."""
        a, l, q = math.radians(yaw), math.radians(lean), math.radians(roll); R = V(math.cos(a), 0, -math.sin(a)); F = V(math.sin(a), 0, math.cos(a)); U = V(0, 1, 0) * math.cos(l) + F * math.sin(l); R, U = R * math.cos(q) + U * math.sin(q), U * math.cos(q) - R * math.sin(q); c = V(*c); n = F * (1 - up) + V(0, up, 0); n = n / np.linalg.norm(n); ly, x0, y0, x1, y1 = mat
        s.quad(c - R * w / 2, c + R * w / 2, c + R * w / 2 + U * h, c - R * w / 2 + U * h, [(x0, y1), (x1, y1), (x1, y0), (x0, y0)], ly, tint, n, both)


CAT = {}
def part(kind, uses, solid=()):
    """solid: simple collision, as boxes (x, y, z, w, h, d)."""
    def keep(f): CAT[f.__name__] = dict(make=f, kind=kind, uses=uses, solid=list(solid)); return f
    return keep


# ================================================================== building modules
F = .60; W2, D2 = 3.0, 1.75                                  # platform height; half its width and depth
WALL = 2.32; T = .16; BAND = .48
EAVE, RIDGE, RX, RZ = 2.70, 3.92, 3.60, 2.42                 # the roof: heights above the ground, half its width and depth


def _stone_block(m, x0, x1, z0, z1, h, skip="", rim=.10, over=.04, L=0):
    """A stone body with a slab course on top."""
    low = [.62, .62, 1.0, 1.0]
    b = h - (rim if L < 2 else 0); sides = dict(f=((x0, z1), (x1, z1)), r=((x1, z1), (x1, z0)), b=((x1, z0), (x0, z0)), l=((x0, z0), (x0, z1)))
    for k, (p, q) in sides.items():
        if k in skip: continue
        m.face((p[0], 0, p[1]), (q[0], 0, q[1]), (q[0], b, q[1]), (p[0], b, p[1]), "blocks", [np.ones(3) * t for t in low], (0, .5))
    o = over if L < 1 else 0; e = dict(l=x0 - (o if "l" not in skip else 0), r=x1 + (o if "r" not in skip else 0), b=z0 - (o if "b" not in skip else 0), f=z1 + (o if "f" not in skip else 0))
    if L < 2:
        for k, (p, q) in dict(f=((e["l"], e["f"]), (e["r"], e["f"])), r=((e["r"], e["f"]), (e["r"], e["b"])), b=((e["r"], e["b"]), (e["l"], e["b"])), l=((e["l"], e["b"]), (e["l"], e["f"]))).items():
            if k not in skip: m.face((p[0], b, p[1]), (q[0], b, q[1]), (q[0], h, q[1]), (p[0], h, p[1]), "paving", .92, (.0, .04))
    rows = [e["f"], e["b"]] if L == 2 or z1 - z0 < 3 else [e["f"], .55, e["b"]]; tone = [1.06, .80] if len(rows) == 2 and z1 - z0 >= 3 else [1.04, 1.04] if len(rows) == 2 else [1.08, .98, .70]
    for k in range(len(rows) - 1): m.face((e["l"], h, rows[k]), (e["r"], h, rows[k]), (e["r"], h, rows[k + 1]), (e["l"], h, rows[k + 1]), "paving", [tone[k], tone[k], tone[k + 1], tone[k + 1]], (0, .35 * k))      # darker under the roof, towards the back


@part("module", "platform for a 6 x 3.5 m building", [(0, .30, 0, 6.08, .60, 3.58)])
def plinth_6x3(L): m = Mesh(); _stone_block(m, -W2, W2, -D2, D2, F, L=L); return m


def _steps(L, w):
    m = Mesh(); r = .30
    if L == 2: m.face((-w, 0, .9), (w, 0, .9), (w, .45, 0), (-w, .45, 0), "paving", .85); return m
    for k in range(3):
        z1, z0, y1, y0 = (k + 1) * r, k * r, .45 - .15 * k, .30 - .15 * k; m.face((-w, y0, z1), (w, y0, z1), (w, y1, z1), (-w, y1, z1), "blocks", [.72, .72, 1, 1], (.13 * k, .02)); m.face((-w, y1, z1), (w, y1, z1), (w, y1, z0), (-w, y1, z0), "paving", [1.08, 1.08, .86, .86], (.2 * k, .07))
        for s_ in (-1, 1): a, b = ((s_ * w, 0, z1), (s_ * w, 0, z0)) if s_ > 0 else ((s_ * w, 0, z0), (s_ * w, 0, z1)); m.face(a, b, (b[0], y1, b[2]), (a[0], y1, a[2]), "blocks", .82, (.3 * k, .1))
    return m
@part("module", "three steps up to 0.6 m, 2.3 m wide; their back edge at z = 0")
def steps_3(L): return _steps(L, 1.15)
@part("module", "three narrow steps up to 0.6 m, 1.2 m wide, for a back door; their back edge at z = 0")
def steps_3_narrow(L): return _steps(L, .60)


def _wall(long, L, tall=WALL):
    """Lime-washed mud with the painted band at its foot, both sides; it stands on z = 0, 0.16 m thick."""
    m = Mesh(); h = T / 2; band = strip("band"); shade = [V(1, 1, 1), V(1, 1, 1), V(.80, .78, .76), V(.80, .78, .76)]
    for z, s_ in ((h, 1), (-h, -1)):
        a, b = (-long / 2 * s_, long / 2 * s_); m.face((a, 0, z), (b, 0, z), (b, BAND, z), (a, BAND, z), band, [.80, .80, 1, 1], (0, 1.6)); m.face((a, BAND, z), (b, BAND, z), (b, tall, z), (a, tall, z), "plaster", shade, (.3 * (s_ > 0), .1))
    for s_ in (-1, 1):
        x = s_ * long / 2; a, b = ((x, h), (x, -h)) if s_ > 0 else ((x, -h), (x, h))
        if L < 2: m.face((a[0], 0, a[1]), (b[0], 0, b[1]), (b[0], BAND, b[1]), (a[0], BAND, a[1]), band, .85, (.13, 1.6)); m.face((a[0], BAND, a[1]), (b[0], BAND, b[1]), (b[0], tall, b[1]), (a[0], tall, a[1]), "plaster", [1, 1, .85, .85])
    return m
@part("module", "mud wall, 5.8 m", [(0, WALL / 2, 0, 5.8, WALL, T)])
def wall_5m8(L): return _wall(5.8, L)
@part("module", "mud wall, 2.3 m", [(0, WALL / 2, 0, 2.3, WALL, T)])
def wall_2m3(L): return _wall(2.3, L)


@part("module", "plank door in its frame, 0.78 x 1.78 m; its back against a wall")
def door(L):
    m = Mesh(); w, h, t = .36, 1.70, .075
    if L < 2:
        for x in (-1, 1): m.box((x * (w + t / 2), h / 2, .035), (t, h, .07), "wood", .95, "bd")
        m.box((0, h + .05, .045), (2 * w + .28, .10, .09), "wood", 1.0, "b")
    m.face((-w, 0, .015), (w, 0, .015), (w, h, .015), (-w, h, .015), join("door"), [.78, .78, .92, .92]); return m


@part("module", "closed wooden shutter, 0.62 x 0.86 m, for any wall")
def shutter(L):
    m = Mesh(); w, h, t = .28, .80, .055
    if L == 0:
        for x in (-1, 1): m.box((x * (w + t / 2), h / 2, .03), (t, h, .06), "wood", .92, "b")
        for y in (-t / 2, h + t / 2): m.box((0, y, .038), (2 * w + .16, t, .076), "wood", 1.0, "b")
    m.face((-w, 0, .012), (w, 0, .012), (w, h, .012), (-w, h, .012), join("shutter"), .9); return m


@part("module", "carved timber post, 2.06 m", [(0, 1.03, 0, .30, 2.06, .30)])
def post_carved(L):
    m = Mesh(); H = 2.06; r = join("post"); tex = lambda v0, v1: (r[0], r[1], r[4] + (r[2] - r[4]) * v1, r[3], r[4] + (r[2] - r[4]) * v0)
    if L == 2: m.box((0, H / 2, 0), (.21, H, .21), "wood", .92, "ud"); return m
    def square(half, y0, y1, v0, v1, tint=1.0):
        for k in range(4):
            a = k * math.pi / 2; R = V(math.cos(a), 0, -math.sin(a)); N = V(math.sin(a), 0, math.cos(a)); q = N * half; m.face(q - R * half + V(0, y0, 0), q + R * half + V(0, y0, 0), q + R * half + V(0, y1, 0), q - R * half + V(0, y1, 0), tex(v0, v1), tint)
    square(.150, 0, .13, 0, .062, .85); square(.122, .13, .50, .065, .245); m.face((-.15, .13, .15), (.15, .13, .15), (.15, .13, -.15), (-.15, .13, -.15), "wood", 1.05); m.face((-.122, .50, .122), (.122, .50, .122), (.122, .50, -.122), (-.122, .50, -.122), "wood", .92)      # the block's top, or one looks into the post round the shaft
    n = 8 if L == 0 else 5; prof = [(.118, .49), (.137, .54), (.108, .60), (.137, .69), (.110, .82), (.124, .95), (.088, 1.68), (.125, 1.74), (.098, 1.80), (.145, 1.88)] if L == 0 else [(.122, .49), (.13, .69), (.125, .95), (.092, 1.68), (.145, 1.88)]
    m.lathe(prof, n, tex(.245, .905), 4, turn=math.pi / 8, tint=np.where(np.array([q[0] for q in prof]) < .11, .86, 1.02)); square(.150, 1.87, H, .91, 1.0, .95); m.face((-.15, 1.87, -.15), (.15, 1.87, -.15), (.15, 1.87, .15), (-.15, 1.87, .15), "wood", .6); return m


@part("module", "timber beam, 6.6 m along x")
def beam_6m6(L): m = Mesh(); m.box((0, .10, 0), (6.6, .20, .17), "wood", .92, "u" + ("lr" if L == 2 else "")); return m


@part("module", "open timber gable: tie beam, king post, struts, rafters; stands in the x-y plane, 4.8 m wide")
def gable_frame(L):
    m = Mesh(); up = RIDGE - EAVE; z = .05
    m.face((-RZ + .30, .06, -.02), (RZ - .30, .06, -.02), (.12, up - .12, -.02), (-.12, up - .12, -.02), "wood", V(.62, .56, .52)) if L < 2 else m.face((-RZ, 0, 0), (RZ, 0, 0), (.02, up, 0), (-.02, up, 0), "wood", .55)
    if L == 2: return m
    m.box((0, .10, z), (4.0, .17, .12), "wood", .95, "b")
    if L == 0:
        m.box((0, .55, z), (.13, .80, .10), "wood", 1.0, "bud")
        for x in (-1, 1): m.box((x * .52, .44, z - .01), (.09, .52, .08), "wood", .9, "bud"); m.box((x * .98, .33, z - .01), (.08, .30, .08), "wood", .85, "bud")
    for s_ in (-1, 1):                                       # the rafters that carry the roof's edge
        a, b = V(s_ * RZ, -.02, 0), V(0, up - .02, 0); d = (b - a) / np.linalg.norm(b - a); n = V(-d[1], d[0], 0) * s_ * .16; P = [a - n * .0, b, b - V(0, .20, 0), a - V(0, .16, 0)]
        f = [q + V(0, 0, z + .09) for q in P]; g = [q + V(0, 0, z - .03) for q in P]; m.face(*( (f[3], f[2], f[1], f[0]) if s_ < 0 else (f[2], f[3], f[0], f[1])), "wood", 1.02); m.face(*((g[2], g[3], f[3], f[2]) if s_ > 0 else (g[3], g[2], f[2], f[3])), "wood", .6)
    return m


@part("module", "tiled roof for a 6 x 3.5 m building, 7.2 x 4.84 m: one flat face to a slope, tiles only painted; stands at eave height")
def roof_tiled_7x5(L):
    m = Mesh(); up = RIDGE - EAVE; e = green("eave"); th = .05
    for s_ in (1, -1):
        a, b, c, d = V(-RX * s_, 0, RZ * s_), V(RX * s_, 0, RZ * s_), V(RX * s_, up, 0), V(-RX * s_, up, 0); m.face(a, b, c, d, "roof", [1.0, 1.0, .95, .95], (0, .02))
        if L < 2:
            k = V(0, th, 0); m.face(b - k, a - k, d - k, c - k, "wood", V(.50, .46, .44), (0, 0), turn=True)      # the boards seen from under the eaves
            n = 2 * RX / 1.92; hang = V(0, -.085, .012 * s_); m.quad(a + hang, b + hang, b + V(0, .012, 0), a + V(0, .012, 0), [(0, e[4]), (n, e[4]), (n, e[2]), (0, e[2])], e[0], .88, (0, .35, .94 * s_), both=True)      # the lowest tiles' lips, cut out
    r = .085; q = strip("clay"); n = 3 if L == 0 else 2                                                               # the ridge: half round, its joints painted
    ring = [(math.cos(math.pi * i / n), math.sin(math.pi * i / n)) for i in range(n + 1)]
    for i in range(n):
        (z0, y0), (z1, y1) = ring[i], ring[i + 1]; A = lambda x, y, z: V(x, up - .035 + y * r, z * r * 1.25); m.quad(A(-RX - .03, y0, z0), A(RX + .03, y0, z0), A(RX + .03, y1, z1), A(-RX - .03, y1, z1), [(0, .92), (3.9, .92), (3.9, .985), (0, .985)], L_["roof"], 1.08)
    if L == 0:
        for k in range(9):                                    # collars over the joints
            x = -RX + .40 + k * .80; w = .035
            for i in range(0, n): (z0, y0), (z1, y1) = ring[i], ring[i + 1]; A = lambda x_, y, z: V(x_, up - .035 + y * r * 1.22, z * r * 1.25 * 1.22); m.quad(A(x - w, y0, z0), A(x + w, y0, z0), A(x + w, y1, z1), A(x - w, y1, z1), [(0, .30), (.05, .30), (.05, .36), (0, .36)], L_["roof"], 1.12)
    return m


@part("module", "row of joist ends under an eave, 6.4 m")
def joist_ends(L):
    m = Mesh()
    if L == 0:
        for k in range(7): m.box((-3.15 + k * 1.05, .06, 0), (.12, .13, .62), "wood", .98, "ub", seed=k)
    return m


@part("module", "stone ledge to sit on, 1.9 m along x, seat at 0.435 m", [(0, .2175, 0, 1.9, .435, .48)])
def ledge_stone(L):
    m = Mesh(); w, d, h, t = .95, .24, .435, .09
    if L == 2: m.box((0, h / 2, 0), (2 * w, h, 2 * d), "paving", .9, "bd"); return m
    m.box((0, h - t / 2, 0), (2 * w, t, 2 * d), "paving", 1.0, "b"); m.face((-w + .3, 0, d - .09), (w - .3, 0, d - .09), (w - .3, h - t, d - .09), (-w + .3, h - t, d - .09), "blocks", [.45, .45, .38, .38])
    for x in (-1, 1): m.box((x * (w - .16), (h - t) / 2, 0), (.28, h - t, 2 * d - .05), "blocks", .92, "bud")
    return m


@part("module", "stone stand for water pots, 2.3 m along z", [(0, .36, 0, .66, .72, 2.36)])
def pot_stand(L): m = Mesh(); _stone_block(m, -.31, .31, -1.15, 1.15, .72, "l", L=L); return m


# ================================================================== furniture
@part("furniture", "low wooden counter, 1.7 x 0.6 m", [(0, .32, 0, 1.7, .64, .56)])
def counter(L):
    m = Mesh(); w, d, h = .82, .25, .62; q = join("counter"); m.box((0, h, 0), (1.76, .055, .58), "wood", 1.12, "" if L < 2 else "bd")
    for k in range(4 if L < 2 else 1): n = 4 if L < 2 else 1; a, b = -w + 2 * w * k / n, -w + 2 * w * (k + 1) / n; m.face((a, .02, d), (b, .02, d), (b, h - .02, d), (a, h - .02, d), q, [.8, .8, .95, .95])
    for x, a, b in ((w, d, -d), (-w, -d, d)): m.face((x, .02, a), (x, .02, b), (x, h - .02, b), (x, h - .02, a), "wood", .82, turn=True)
    if L == 0:
        for x in (-1, 1): m.box((x * w, h / 2, d), (.09, h, .07), "wood", 1.05, "ud")
    return m


@part("furniture", "two shelves on brackets, 1.55 m, for any wall")
def shelves(L):
    m = Mesh()
    for y in (.10, .52): m.box((0, y, .13), (1.55, .045, .26), "wood", 1.05, "b", seed=y)
    if L == 0:
        for x in (-1, 1): m.box((x * .66, .27, .06), (.07, .56, .09), "wood", .95, "b"); m.box((x * .66, .04, .13), (.06, .08, .18), "wood", .85, "bu")
    elif L == 1:
        for x in (-1, 1): m.box((x * .66, .27, .05), (.07, .50, .07), "wood", .9, "bud")
    return m


@part("furniture", "low wooden stool, seat at 0.36 m", [(0, .18, 0, .46, .36, .38)])
def stool_low(L):
    m = Mesh(); m.box((0, .335, 0), (.48, .05, .38), "wood", 1.1, "" if L == 0 else "d")
    if L < 2:
        for x in (-1, 1): m.box((x * .19, .155, 0), (.05, .31, .32), "wood", .92, "ud")
    if L == 0: m.box((0, .17, 0), (.34, .05, .06), "wood", .95, "lr")
    return m


@part("furniture", "woven mat, 1.7 x 1.1 m")
def mat_woven(L):
    m = Mesh(); q = strip("mat")
    for k in range(3 if L == 0 else 1): n = 3 if L == 0 else 1; z1, z0 = .55 - 1.1 * k / n, .55 - 1.1 * (k + 1) / n; m.quad((-.85, .012, z1), (.85, .012, z1), (.85, .012, z0), (-.85, .012, z0), [(0, q[2]), (1.1, q[2]), (1.1, q[1]), (0, q[1])], q[0], 1.0)
    return m


# ================================================================== props
def _heap(m, kind, r, y, up, sides, rings, seed, tint=1.0):
    cx, cy = HEAPS[kind]; rr = np.random.default_rng(seed); uv = lambda x, z: ((cx + .5 + .47 * x) / 2, (cy + .5 + .47 * z) / 2); ly = L_["heaps"]; o = len(m.p)
    m.p.append((0, y + up, 0)); m.n.append((0, 1, 0)); m.uv.append(uv(0, 0)); m.c.append((1.08 * tint,) * 3 + (ly,))
    for j in range(1, rings + 1):
        t = j / rings
        for i in range(sides):
            a = TAU * (i + .5 * (j % 2)) / sides; jag = 1 + (.09 * rr.standard_normal() if sides > 6 else 0) * (1 if j < rings else .5); x, z = math.sin(a), math.cos(a); h = up * (1 - t ** 2) * jag + (.018 * rr.random() if sides > 6 else 0); n = V(x * t * .9, 1, z * t * .9); n /= np.linalg.norm(n)
            m.p.append((r * t * x, y + h, r * t * z)); m.n.append(tuple(n)); m.uv.append(uv(t * x, t * z)); m.c.append(((1.04 - .22 * t ** 3) * tint,) * 3 + (ly,))
    for i in range(sides): m.t.append((o, o + 1 + i, o + 1 + (i + 1) % sides))
    for j in range(1, rings):
        A, B = o + 1 + (j - 1) * sides, o + 1 + j * sides; s_ = j % 2
        for i in range(sides):
            k = (i + 1) % sides
            if s_: m.t += [(A + i, B + i, B + k), (A + i, B + k, A + k)]
            else: m.t += [(A + i, B + i, B + k), (A + i, B + k, A + k)]
def _basket(L, kind, r=.30, h=.19, up=.13):
    m = Mesh(); q = strip("cane"); n = (12, 8, 5)[L]; k = max(1, round(TAU * r / .75))
    if L == 0: m.lathe([(r * .74, 0), (r * .92, h * .55), (r, h), (r * 1.04, h + .018), (r * .93, h + .012)], n, q, k, [.62, .92, 1.0, 1.15, .8], v=[0, .5, .86, 1.0, .9])
    else: m.lathe([(r * .74, 0), (r, h)], n, q, k, [.62, 1.0])
    if kind:
        _heap(m, kind, r * .95, h - .02, up, (9, 7, 5)[L], (3, 2, 1)[L], int(r * 1000) + len(kind), 1.12)
        if L == 0:                                            # loose flowers lying on the heap round off its outline
            rr = np.random.default_rng(int(r * 999)); q1 = green("one_" + kind); n1 = 17
            for k in range(n1):
                a, d = k * 2.4 + .3, r * .80 * math.sqrt((k + .5) / n1); t = d / (r * .95); w = r * rr.uniform(.21, .27) * (1.15 if kind == "lotus" else 1); x, z = math.sin(a), math.cos(a); y = h - .02 + up * (1 - t * t) + .012
                tip = V(x * t * 1.1 + rr.normal(0, .22), 1.0, z * t * 1.1 + rr.normal(0, .22)); tip /= np.linalg.norm(tip); e1 = np.cross(tip, V(math.sin(k * 1.7), 0, math.cos(k * 1.7))); e1 /= np.linalg.norm(e1); e2 = np.cross(tip, e1); c = V(x * d, y, z * d) + tip * .010
                m.quad(c - e1 * w - e2 * w, c - e1 * w + e2 * w, c + e1 * w + e2 * w, c + e1 * w - e2 * w, [(q1[1], q1[4]), (q1[3], q1[4]), (q1[3], q1[2]), (q1[1], q1[2])], q1[0], rr.uniform(1.0, 1.14), tip) if np.dot(np.cross(e2, e1), tip) > 0 else m.quad(c - e1 * w - e2 * w, c + e1 * w - e2 * w, c + e1 * w + e2 * w, c - e1 * w + e2 * w, [(q1[1], q1[4]), (q1[3], q1[4]), (q1[3], q1[2]), (q1[1], q1[2])], q1[0], rr.uniform(1.0, 1.14), tip)
    else: m.disc(r * .75, .01, n, lambda x, z: (.5 + x * .2, (q[1] + q[2]) / 2 + z * .05), q[0], .55)
    return m
@part("prop", "cane basket of jasmine, 0.6 m")
def basket_jasmine(L): return _basket(L, "jasmine")
@part("prop", "cane basket of marigolds, 0.72 m")
def basket_marigold(L): return _basket(L, "marigold", .36, .22, .18)
@part("prop", "small cane basket of roses, 0.48 m")
def basket_rose(L): return _basket(L, "rose", .24, .17, .11)
@part("prop", "cane basket of lotus, 0.74 m")
def basket_lotus(L): return _basket(L, "lotus", .37, .24, .16)
@part("prop", "empty cane basket, 0.6 m")
def basket_empty(L): return _basket(L, None)


def _garland(L, kind, long=.72, r=.052, cord=.16, twin=False):
    """Hangs down from y = 0."""
    m = Mesh(); col = GARLANDS[kind]; box = rect("garlands", col * 128, 0, 128, 512, 1); q = strip("rope"); n = (6, 4, 0)[L]
    for x in ((-.045, .045) if twin and L < 2 else (0,)):
        g = Mesh(); w = r * (1.0 if not (twin and L == 2) else 1.8)
        if L < 2: g.lathe([(r * .35, -cord - long), (r * 1.08, -cord - long + .045), (r, -cord - long * .55), (r * .92, -cord - .05), (r * .3, -cord)] if L == 0 else [(r * .8, -cord - long), (r, -cord - .02)], n, box, 1, np.array([.85, 1.08, 1.15, 1.1, .85]) if L == 0 else [1.0, 1.12])
        else: g.face((-w, -cord - long, 0), (w, -cord - long, 0), (w, -cord, 0), (-w, -cord, 0), box, .95, both=True)
        m.add(g, (x, 0, 0), turn=20 if x > 0 else 0)
    if L == 0: m.quad((-.006, -cord - .01, 0), (.006, -cord - .01, 0), (.006, 0, 0), (-.006, 0, 0), [(0, q[2]), (.02, q[2]), (.02, q[1]), (0, q[1])], q[0], .8, both=True)
    return m
@part("prop", "hanging jasmine garland, 0.9 m")
def garland_jasmine(L): return _garland(L, "jasmine")
@part("prop", "hanging marigold garland, doubled, 0.9 m")
def garland_marigold(L): return _garland(L, "marigold", twin=True)
@part("prop", "hanging garland of jasmine and red roses, 0.9 m")
def garland_mixed(L): return _garland(L, "mixed")
def _drape(L, kind, wide=.19, drop=.34, r=.038):
    """A loop laid over an edge: goes down, round and up again; hangs from y = 0 in front of z = 0."""
    m = Mesh(); col = GARLANDS[kind]; box = rect("garlands", col * 128, 0, 128, 512, 1); n, k = ((8, 4), (5, 4), (0, 0))[L]
    if L == 2: m.face((-wide / 2 - r, -drop, r), (wide / 2 + r, -drop, r), (wide / 2 + r, 0, r), (-wide / 2 - r, 0, r), box, .8); return m
    P = []
    straight, bend = drop - wide / 2, math.pi * wide / 2; whole = 2 * straight + bend                  # down, half round, up again, in equal steps
    for i in range(n):
        d = whole * i / (n - 1)
        if d < straight: P.append(V(-wide / 2, -d, r))
        elif d > straight + bend: P.append(V(wide / 2, -(whole - d), r))
        else: a = (d - straight) / (wide / 2); P.append(V(-math.cos(a) * wide / 2, -straight - math.sin(a) * wide / 2, r))
    o = len(m.p)
    for i, p in enumerate(P):
        d = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]; d /= np.linalg.norm(d); s_ = V(-d[1], d[0], 0)
        for j in range(k + 1): a = TAU * j / k; q = s_ * math.cos(a) + V(0, 0, 1) * math.sin(a); f = j / k; m.p.append(tuple(p + q * r)); m.n.append(tuple(q)); m.uv.append((box[1] + (box[3] - box[1]) * abs(f * 2 - 1), box[2] + (box[4] - box[2]) * i / (n - 1) * .8)); m.c.append((1.12 - .22 * (p[1] < -drop * .8),) * 3 + (box[0],))
    for i in range(n - 1):
        for j in range(k): a, b, c, d = o + i * (k + 1) + j, o + i * (k + 1) + j + 1, o + (i + 1) * (k + 1) + j + 1, o + (i + 1) * (k + 1) + j; m.t += [(a, c, b), (a, d, c)]
    return m
@part("prop", "jasmine loop laid over an edge")
def drape_jasmine(L): return _drape(L, "drape")
@part("prop", "marigold loop laid over an edge")
def drape_marigold(L): return _drape(L, "marigold", .17, .22)


@part("prop", "a garland being tied: lies over a sitter's lap, 0.4 m wide")
def garland_lap(L):
    m = Mesh(); box = rect("garlands", GARLANDS["drape"] * 128, 0, 128, 512, 1); n, k = ((11, 6), (7, 4), (4, 4))[L]; r = .021
    T_ = np.linspace(-1, 1, n); P = [V(.205 * math.sin(t * 1.35), -.15 * max(0, abs(t) - .52) ** 1.25 * 2.4 - .012 * math.cos(t * 6), .055 * t * t + .015 * math.sin(t * 7)) for t in T_]; o = len(m.p); run = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(P, P[1:])])]) / .95
    for i, p in enumerate(P):
        d = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]; d /= np.linalg.norm(d); s_ = np.cross(d, V(0, 0, 1)); s_ /= np.linalg.norm(s_); u_ = np.cross(s_, d)
        for j in range(k + 1): a = TAU * j / k; q = s_ * math.cos(a) + u_ * math.sin(a); f = j / k; m.p.append(tuple(p + q * r)); m.n.append(tuple(q)); m.uv.append((box[1] + (box[3] - box[1]) * abs(f * 2 - 1), box[2] + (box[4] - box[2]) * run[i])); m.c.append((1.12,) * 3 + (box[0],))
    for i in range(n - 1):
        for j in range(k): a, b, c, d = o + i * (k + 1) + j, o + i * (k + 1) + j + 1, o + (i + 1) * (k + 1) + j + 1, o + (i + 1) * (k + 1) + j; m.t += [(a, b, c), (a, c, d)]
    v = np.array(m.p); t = m.t[0]; out = np.dot(np.cross(v[t[1]] - v[t[0]], v[t[2]] - v[t[0]]), V(*m.n[t[0]]))
    if out < 0: m.t = [(a, c, b) for a, b, c in m.t]
    return m


@part("prop", "mango leaves on a cord, 2.1 m, hangs from y = 0")
def toran_mango(L):
    m = Mesh(); q = green("toran"); n = 4 if L == 0 else 1; h = .36
    for k in range(n): a, b = -1.05 + 2.1 * k / n, -1.05 + 2.1 * (k + 1) / n; sag = lambda x: -.06 * (1 - (x / 1.05) ** 2); u = lambda x: (x + 1.05) / 1.45; m.quad((a, sag(a) - h, 0), (b, sag(b) - h, 0), (b, sag(b), 0), (a, sag(a), 0), [(u(a), q[4]), (u(b), q[4]), (u(b), q[2]), (u(a), q[2])], q[0], 1.0, (0, .5, .87), both=True)
    return m


@part("prop", "hanging brass oil lamp, 0.62 m, hangs from y = 0")
def lamp_hanging(L):
    m = Mesh(); b = strip("brass"); q = green("chain"); n = (7, 5, 4)[L]
    if L < 2: m.lathe([(.02, -.62), (.055, -.585), (.03, -.55), (.115, -.50), (.125, -.475), (.03, -.485), (.022, -.42), (.045, -.385), (.0, -.33)] if L == 0 else [(.03, -.60), (.12, -.49), (.02, -.47), (.0, -.34)], n, b, 2, [.6, .9, .8, 1, 1.2, .8, 1, 1.1, 1.1] if L == 0 else [.7, 1.1, .9, 1])
    else: m.lathe([(.03, -.60), (.12, -.48), (.0, -.36)], n, b, 1)
    if L == 0:
        for k in range(3):                                    # three chains to one ring
            a = TAU * k / 3; x, z = math.sin(a), math.cos(a); p0, p1 = V(x * .112, -.48, z * .112), V(0, -.14, 0); s_ = V(z, 0, -x) * .013; m.quad(p0 - s_, p0 + s_, p1 + s_, p1 - s_, [(q[1], q[4]), (q[3], q[4]), (q[3], q[2]), (q[1], q[2])], q[0], 1.0, both=True)
    if L < 2: s_ = .013; m.quad((-s_, -.16, 0), (s_, -.16, 0), (s_, 0, 0), (-s_, 0, 0), [(q[1], q[4]), (q[3], q[4]), (q[3], q[2] + .2), (q[1], q[2] + .2)], q[0], 1.0, both=True)
    return m


@part("prop", "clay water pot with a damp cloth and a lid, 0.70 m", [(0, .35, 0, .56, .70, .56)])
def water_pot(L):
    m = Mesh(); q = strip("clay"); c = strip("cloth"); n = (10, 8, 5)[L]; R = .33
    prof = [(.17, 0), (.27, .09), (R, .27), (.31, .42), (.21, .55)]; m.lathe(prof if L < 2 else [prof[0], prof[2], prof[4]], n, q, 1, [.62, .85, 1.0, 1.0, .9] if L < 2 else [.65, 1, .95])
    if L < 2:                                                 # the cloth, tied at the neck, its hem falling in points
        o = len(m.p); k = n; top, neck = (.165, .605), (.185, .575)
        for j, (r, y, v, t) in enumerate(((.178, .600, 0, .85), (.285, .505, .42, 1.06), (.358, .375, 1.0, 1.04))):
            for i in range(k + 1):
                a = TAU * i / k; x, z = math.sin(a), math.cos(a); dip = (.055 * (1 if i % 2 else -1) if j == 2 else 0); rr = r - (.022 if j == 2 and dip < 0 else 0); m.p.append((rr * x, y - dip, rr * z)); e = V(x, .55, z) / math.hypot(1, .55); m.n.append(tuple(e)); m.uv.append((i / k * 1.5, c[1] + (c[2] - c[1]) * v)); m.c.append((t,) * 3 + (c[0],))
        for j in range(2):
            for i in range(k): a, b, d, e = o + j * (k + 1) + i, o + j * (k + 1) + i + 1, o + (j + 1) * (k + 1) + i + 1, o + (j + 1) * (k + 1) + i; m.t += [(a, e, d), (a, d, b)]
    m.lathe([(.175, .57), (.195, .60), (.195, .635), (.15, .66), (.0, .67)] if L == 0 else [(.19, .57), (.19, .64), (.0, .67)], n, q, 1, [.7, 1, 1.1, 1.05, 1.0] if L == 0 else [.75, 1.05, 1.0]); return m


def _bowl(L, mat, r=.10, h=.075, tint=1.0):
    m = Mesh(); q = strip(mat); n = (7, 6, 4)[L]; m.lathe([(r * .45, 0), (r * .85, h * .5), (r, h)], n, q, 1, np.array([.65, .95, 1.1]) * tint) if L < 2 else m.lathe([(r * .5, 0), (r, h)], n, q, 1, np.array([.7, 1.1]) * tint)
    m.disc(r * .97, h * .80, n, lambda x, z: (.5 + x * .1, q[1] + (q[2] - q[1]) * (.55 + .35 * z)), q[0], .62 * tint); return m
@part("prop", "brass bowl, 0.2 m")
def bowl_brass(L): return _bowl(L, "brass")
@part("prop", "clay bowl, 0.24 m")
def bowl_clay(L): return _bowl(L, "clay", .12, .085)
@part("prop", "brass drinking cup, 0.14 m")
def cup_brass(L): m = Mesh(); q = strip("brass"); n = (9, 6, 4)[L]; m.lathe([(.040, 0), (.044, .02), (.046, .10), (.058, .135)] if L == 0 else [(.044, 0), (.054, .135)], n, q, 1, [.7, 1, 1, 1.2] if L == 0 else [.8, 1.1]); m.disc(.052, .12, n, lambda x, z: (.5, q[1] + (q[2] - q[1]) * .8), q[0], .5); return m


@part("prop", "banana leaf laid flat, 0.8 m")
def leaf_banana(L): m = Mesh(); q = green("banana"); m.quad((-.40, .014, .19), (.40, .014, .19), (.40, .014, -.19), (-.40, .014, -.19), [(q[1], q[4]), (q[3], q[4]), (q[3], q[2]), (q[1], q[2])], q[0], .95); return m
@part("prop", "open lotus, 0.3 m")
def lotus_open(L):
    m = Mesh(); q = green("lotus"); mid = ((q[1] + q[3]) / 2, (q[2] + q[4]) / 2); w = (q[3] - q[1]) / 2; n = 6
    for s_, y0, y1 in (((.15, .0, .07), (.10, .03, .13)) if L == 0 else ((.15, 0, .08),)):
        o = m.verts([(0, y0 + .015, 0)] + [(s_ * math.sin(TAU * i / n), y1, s_ * math.cos(TAU * i / n)) for i in range(n)], (0, 1, 0), [mid] + [(mid[0] + w * math.sin(TAU * i / n), mid[1] + w * math.cos(TAU * i / n)) for i in range(n)], q[0], 1.0)
        for i in range(n): a, b, c = o, o + 1 + i, o + 1 + (i + 1) % n; m.t += [(a, b, c)] + ([(a, c, b)] if L == 0 else [])
    return m


def _pot(m, L, r=.19, h=.28):
    q = strip("clay"); n = (10, 6, 4)[L]; m.lathe([(r * .68, 0), (r * .95, h * .82), (r * 1.10, h * .84), (r * 1.10, h), (r * .92, h)] if L == 0 else [(r * .68, 0), (r * 1.06, h)], n, q, 1, [.62, 1, .8, 1.12, .9] if L == 0 else [.7, 1.05])
    if L < 2: m.disc(r * .95, h - .03, n, lambda x, z: (x * .1, z * .1), L_["wood"], V(.42, .34, .28))
@part("prop", "hibiscus in a clay pot, 0.9 m", [(0, .3, 0, .36, .6, .36)])
def plant_hibiscus(L):
    m = Mesh(); _pot(m, L); q = cluster("hibiscus")
    for k in range((4, 2, 1)[L]): m.card((0, .20, 0), .78, .74, q, 45 * k + 12, 0, [.72, .72, 1.08, 1.08])
    return m
@part("prop", "leafy plant in a clay pot, 0.8 m", [(0, .3, 0, .36, .6, .36)])
def plant_leafy(L):
    m = Mesh(); _pot(m, L, .18, .26); q = cluster("croton")
    for k in range((3, 2, 1)[L]): m.card((0, .20, 0), .72, .60, q, 60 * k + 25, 0, [.72, .72, 1.08, 1.08])
    return m
@part("prop", "spray of leaves, 0.3 m")
def leaf_spray(L): m = Mesh(); q = green("spray"); m.card((0, 0, 0), .30, .26, q, 0, 25); (m.card((0, 0, 0), .30, .24, q, 80, 10) if L == 0 else None); return m
@part("prop", "grass at the foot of a wall, 1.6 m")
def grass_foot(L): m = Mesh(); q = green("grass"); (m.card((0, -.02, 0), 1.6, .26, q, 0, 8, [.75, .75, 1.05, 1.05], up=.9) if L < 2 else None); return m


@part("prop", "jasmine climbing a 2 m post and along the beam to the right")
def jasmine_climber(L):
    m = Mesh(); r = np.random.default_rng(21); way = [V(.02, .05, .10), V(-.05, .7, .13), V(.05, 1.35, .12), V(.06, 1.85, .15), V(.45, 2.10, .18), V(.95, 2.16, .16)]; run = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(way, way[1:])])]); n = (19, 9, 4)[L]
    for k in range(n):
        t = (k + .5) / n * run[-1]; i = min(int(np.searchsorted(run, t)) - 1, len(way) - 2); f = (t - run[i]) / (run[i + 1] - run[i]); p = way[i] + (way[i + 1] - way[i]) * f; s_ = r.uniform(.46, .62) * (1, 1.3, 1.9)[L]; side = (-1) ** k; p = p + V(side * .07, 0, .05 * (k % 3)); m.card(p - V(0, s_ / 2, 0), s_, s_, cluster("vine_a" if k % 2 else "vine_b"), (side * r.uniform(15, 60) if p[1] < 1.9 else r.uniform(-25, 25)), r.uniform(-14, 6), [.80, .80, 1.08, 1.08], up=.55, roll=r.uniform(-60, 60) * 0)
    if L == 0:
        for a, b in zip(way[:4], way[1:5]): d = V(.016, 0, 0); m.quad(a - d, a + d, b + d, b - d, [(0, .1), (.05, .1), (.05, .6), (0, .6)], L_["wood"], .8, both=True)
    return m


# ================================================================== whole buildings: lists of parts, nothing of their own
B = F                                                        # the floor
SHOP = [("plinth_6x3", 0, 0, 0, 0), ("steps_3", -.05, 0, D2, 0), ("steps_3_narrow", -.85, 0, -D2, 180), ("stool_low", .20, B, -.06, 0), ("pot_stand", W2 + .31, 0, -.35, 0),
    ("wall_5m8", 0, B, -1.62, 0), ("wall_2m3", -2.86, B, -.55, 90), ("wall_2m3", 2.86, B, -.55, 90), ("door", -.85, B, -1.54, 0), ("door", -.85, B, -1.70, 180), ("shutter", 2.30, B + .82, -1.54, 0),
    ("post_carved", -2.80, B, 1.52, 0), ("post_carved", -1.56, B, 1.52, 0), ("post_carved", 2.80, B, 1.52, 0), ("beam_6m6", 0, B + 2.06, 1.52, 0), ("beam_6m6", 0, B + 2.20, -1.62, 0), ("joist_ends", 0, B + 2.02, 1.86, 0), ("joist_ends", 0, B + 2.02, -1.95, 180),
    ("roof_tiled_7x5", 0, EAVE, 0, 0), ("gable_frame", 3.36, EAVE, 0, 90), ("gable_frame", -3.36, EAVE, 0, -90), ("ledge_stone", -2.53, B, -.50, 90),
    ("counter", .75, B, -.62, 0), ("shelves", .42, B + .92, -1.54, 0), ("mat_woven", 1.50, B, .62, 0),
    ("basket_rose", .74, B, .52, 0), ("basket_marigold", 1.24, B, .12, 30), ("basket_jasmine", 1.62, B, .80, 10), ("basket_lotus", 2.32, B, .55, 50), ("leaf_banana", 1.00, B + .012, .96, 18), ("lotus_open", .92, B + .02, 1.0, 0), ("lotus_open", 1.19, B + .02, .92, 25, .72), ("lotus_open", 1.98, B, 1.18, 0, .8),
    ("drape_jasmine", .52, B + .655, -.33, 0), ("drape_jasmine", .82, B + .655, -.33, 0), ("drape_jasmine", 1.12, B + .655, -.33, 0), ("drape_marigold", 1.40, B + .655, -.33, 0), ("bowl_brass", .32, B + .65, -.52, 0), ("lotus_open", 1.05, B + .65, -.62, 0, .6),
    ("bowl_clay", -.10, B + 1.462, -1.40, 0), ("bowl_clay", .22, B + 1.462, -1.40, 40), ("bowl_clay", .58, B + 1.462, -1.40, 80, 1.15), ("bowl_brass", .98, B + 1.462, -1.40, 0, 1.1), ("bowl_brass", -.02, B + 1.042, -1.40, 0, 1.2), ("leaf_spray", .40, B + 1.042, -1.40, 0), ("bowl_brass", .82, B + 1.042, -1.40, 0, 1.15),
    ("garland_mixed", -2.50, B + 2.06, 1.50, 0, .92), ("garland_jasmine", -2.28, B + 2.06, 1.58, 0), ("garland_jasmine", -2.10, B + 2.06, 1.58, 30), ("garland_marigold", -1.86, B + 2.06, 1.58, 0), ("toran_mango", -.24, B + 2.10, 1.625, 0), ("lamp_hanging", 1.18, B + 2.06, 1.50, 0),
    ("garland_jasmine", 1.55, B + 2.06, 1.58, 0), ("garland_jasmine", 1.75, B + 2.06, 1.58, 50), ("garland_marigold", 2.06, B + 2.06, 1.58, 0), ("garland_mixed", 2.38, B + 2.06, 1.58, 0),
    ("water_pot", W2 + .29, .72, .30, 0), ("water_pot", W2 + .29, .72, -.38, 20), ("water_pot", W2 + .29, .72, -1.06, 40), ("jasmine_climber", -2.80, B, 1.56, 0),
    ("plant_hibiscus", -3.05, 0, 2.18, 0, 1.12), ("plant_leafy", -2.38, 0, 2.20, 20), ("plant_leafy", 1.72, 0, 2.14, 70, .95), ("plant_hibiscus", 2.42, 0, 2.16, 40), ("plant_hibiscus", -3.34, 0, -1.2, 90), ("grass_foot", -2.0, 0, 1.86, 0), ("grass_foot", 2.0, 0, 1.86, 0), ("grass_foot", 3.66, 0, -.4, 90), ("grass_foot", -3.06, 0, .3, -90), ("grass_foot", -2.35, 0, -1.8, 180), ("grass_foot", 1.4, 0, -1.8, 180)]
BUILDINGS = dict(flower_shop=dict(parts=SHOP, uses="Malli's flower shop and water shelter, 6 x 3.5 m", floor=(-2.78, 2.78, -1.54, 1.72, B + .004),
    stands=[(0, -1.62, 5.8, .16, .30), (-2.86, -.55, .16, 2.3, .28), (2.86, -.55, .16, 2.3, .28), (-2.53, -.5, .48, 1.9, .32), (.75, -.62, 1.6, .5, .34), (.74, .52, .24, .24, .30), (1.24, .12, .4, .4, .30), (1.62, .80, .32, .32, .30), (2.32, .55, .4, .4, .30), (.20, -.06, .4, .3, .26), (-2.8, 1.52, .24, .24, .30), (-1.56, 1.52, .24, .24, .30), (2.8, 1.52, .24, .24, .30)],
    solid=[(0, .30, 0, 6.08, .60, 3.58), (0, B + 1.16, -1.62, 5.9, 2.32, .20), (-2.86, B + 1.16, -.55, .20, 2.32, 2.3), (2.86, B + 1.16, -.55, .20, 2.32, 2.3), (-2.80, B + 1.03, 1.52, .30, 2.06, .30), (-1.56, B + 1.03, 1.52, .28, 2.06, .28), (2.80, B + 1.03, 1.52, .30, 2.06, .30), (-2.53, B + .2175, -.50, .48, .435, 1.9), (.75, B + .33, -.62, 1.7, .66, .56), (1.62, B + .16, .46, 2.2, .32, .95), (W2 + .31, .70, -.35, .70, 1.40, 2.36)],
    ramps=[dict(x=-.05, z=D2 + .06, w=2.3, rise=F + .004, run=.98, turn=0), dict(x=-.85, z=-D2 - .06, w=1.2, rise=F + .004, run=.98, turn=180)], seats=[dict(at=(-2.53, B + .435, -.50), face=90)]))


TINY = ("bowl_brass", "bowl_clay", "cup_brass", "lotus_open", "leaf_banana", "leaf_spray", "lamp_hanging", "grass_foot", "mat_woven", "shutter", "drape_marigold", "steps_3x")      # not seen from far off


def _shaded_floor(b):
    """The floor again, a finger's breadth higher, in small squares, darker round whatever stands on it."""
    x0, x1, z0, z1, y = b["floor"]; m = Mesh(); nx, nz = 17, 9; X, Z = np.linspace(x0, x1, nx + 1), np.linspace(z0, z1, nz + 1); gx, gz = np.meshgrid(X, Z); shade = 1.08 - .30 * np.clip((.9 - gz) / 2.4, 0, 1)
    for cx, cz, w, d, k in b["stands"]: q = np.hypot(np.maximum(np.abs(gx - cx) - w / 2, 0), np.maximum(np.abs(gz - cz) - d / 2, 0)); shade = shade * (1 - k * np.exp(-(q / .17) ** 2))
    su, sv = SIZE["paving"]; o = len(m.p)
    for j in range(nz + 1):
        for i in range(nx + 1): m.p.append((X[i], y, Z[j])); m.n.append((0, 1, 0)); m.uv.append((X[i] / su, Z[j] / sv)); m.c.append((float(np.clip(shade[j, i], .5, 1.1)),) * 3 + (L_["paving"],))
    for j in range(nz):
        for i in range(nx): a, b_, c, d = o + j * (nx + 1) + i, o + j * (nx + 1) + i + 1, o + (j + 1) * (nx + 1) + i + 1, o + (j + 1) * (nx + 1) + i; m.t += [(d, c, b_), (d, b_, a)]
    return m


def build():
    out = {}
    for n, c in CAT.items(): out[n] = [c["make"](L) for L in range(3)]
    for n, b in BUILDINGS.items():
        out[n] = []
        for L in range(3):
            m = Mesh()
            for q in b["parts"]:
                if L == 2 and q[0] in TINY or L == 1 and q[0] in (("lotus_open", "leaf_spray") if q[2] > B + .5 else ()): continue
                m.add(out[q[0]][L], q[1:4], q[4], q[5] if len(q) > 5 else 1.0)
            if L == 0 and b.get("floor"): m.add(_shaded_floor(b))
            out[n].append(m)
    return out


def main(to):
    os.makedirs(to, exist_ok=True); all_ = build(); data = bytearray(); info = dict(parts={}, buildings={}, layers=LAYERS)
    for n, lods in all_.items():
        e = dict(lods=[])
        for m in lods:
            t = np.array(m.t, "<i4").reshape(-1, 3)[:, [0, 2, 1]]; k = len(m.p); e["lods"].append(dict(verts=k, tris=len(t), at=len(data)))      # Godot winds the other way
            for a in (np.array(m.p, "<f4").reshape(-1, 3), np.array(m.n, "<f4").reshape(-1, 3), np.array(m.uv, "<f4").reshape(-1, 2), np.array(m.c, "<f4").reshape(-1, 4), t): data += a.tobytes()
        if n in CAT: c = CAT[n]; e.update(kind=c["kind"], uses=c["uses"], solid=c["solid"]); info["parts"][n] = e
        else: b = BUILDINGS[n]; e.update(uses=b["uses"], solid=b["solid"], ramps=b["ramps"], seats=b["seats"], parts=[dict(part=q[0], at=q[1:4], turn=q[4], scale=q[5] if len(q) > 5 else 1.0) for q in b["parts"]]); info["buildings"][n] = e
        print("%-18s %s" % (n, "  ".join("%5d" % q["tris"] for q in e["lods"])))
    open(os.path.join(to, "parts.bin"), "wb").write(data); json.dump(info, open(os.path.join(to, "parts.json"), "w"))


if __name__ == "__main__": main(sys.argv[1])
