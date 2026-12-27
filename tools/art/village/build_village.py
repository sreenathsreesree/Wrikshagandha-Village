"""Builds the Telugu village slice's game models (stage 1 of 2).

    python build_village.py OUT_DIR

Needs Blender as a module (bpy 4.5) for baking the soft contact shading into
the vertices; everything else is numpy. Writes OUT_DIR/village.json + .bin,
which generate_village_assets.gd turns into Godot meshes.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from kit import *
from layout import *
import layout as LAY

OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
LIME, OCH, WHITE = srgb("efe3cb"), srgb("8a4a33"), srgb("f6f1e4")
TEAK, TEAKD, STONEC = srgb("7a4a2a"), srgb("4d2d1b"), srgb("9b8f80")
gz = lambda x, y: float(height(x, y))
M = {}                                                   # static meshes, by name
COL = []                                                 # solid shapes for the game
PLACE = {}                                               # instanced models: name -> [x, y, z, yaw, scale]


def new(n): M[n] = Mesh(); return M[n]
def box_solid(c, d, rz=0, rx=0, tag=""): COL.append(dict(kind="box", c=list(map(float, c)), d=list(map(float, d)), rz=float(rz), rx=float(rx), tag=tag))
def cyl_solid(c, r, h, tag=""): COL.append(dict(kind="cyl", c=list(map(float, c)), r=float(r), h=float(h), tag=tag))
def put(n, x, y, yaw=None, s=1.0, z=None): PLACE.setdefault(n, []).append([float(x), float(y), gz(x, y) if z is None else float(z), float(rng.uniform(0, 6.283) if yaw is None else yaw), float(s)])


# ================================================================ ground
def ground():
    g = new("ground")
    xs = np.arange(-30, 34.01, .42); ys = np.arange(-24, 63.01, .42); X, Y = np.meshgrid(xs, ys); Z = height(X, Y) - .035 * earth(X, Y)
    e = earth(X, Y); wet = np.maximum(sstep(1.22, 1.02, pond(X, Y) + .2 * (vn(X, Y, 1.1) - .5)), field(X, Y)); far = np.zeros_like(X)
    nx = len(xs); F = [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(len(ys) - 1) for i in range(nx - 1)]
    g.add(np.c_[X.ravel(), Y.ravel(), Z.ravel()], F, np.stack([e, wet, far], -1).reshape(-1, 3), EARTH, True)
    # in two pieces, so the half behind the player is not drawn
    P, N, C = g.P[0], g.N[0], g.C[0]; T = g.F[0]; north = P[T].mean(1)[:, 1] > 24.0
    for name, t in (("ground", T[~north]), ("ground_north", T[north])): ix, inv = np.unique(t, return_inverse=True); new(name).raw(P[ix], inv.reshape(-1, 3), N[ix], C[ix], EARTH)
    M["_ground_grid"] = dict(x0=-30.0, y0=-24.0, step=.42, nx=nx, ny=len(ys), z=Z)
    # far land, coarser, out to the hills; its inner edge meets the grid
    o = new("ground_far"); R = [0, 3, 8, 16, 28, 45, 70, 105]; seg = 96; cx, cy = 2.0, 19.5; v = []; c = []
    for k, r in enumerate(R):
        for i in range(seg):
            t = 2 * math.pi * i / seg; dx, dy = math.cos(t), math.sin(t); lim = min((32.0 if dx > 0 else 32.0) / max(abs(dx), 1e-6), 43.5 / max(abs(dy), 1e-6)); q = lim + r - (.4 if k == 0 else 0)
            x, y = cx + dx * q, cy + dy * q; x = np.clip(x, -30, 34) if k == 0 else x; y = np.clip(y, -24, 63) if k == 0 else y
            v.append((x, y, float(height(x, y)) - (.03 if k == 0 else 0))); c.append((0, 0, sstep(0, 30, r)))
    o.add(v, [(k * seg + i, (k + 1) * seg + i, (k + 1) * seg + (i + 1) % seg, k * seg + (i + 1) % seg) for k in range(len(R) - 1) for i in range(seg)], np.array(c, float), EARTH, True)
    # painted hills, three soft layers all the way round
    h = new("hills"); seg = 180
    for rad, hh, col, sd in ((112, 11, "8ea089", 3.0), (150, 21, "a3b3a4", 7.0), (200, 32, "b9c4ba", 11.0)):
        a = np.linspace(0, 2 * np.pi, seg, endpoint=False); top = hh * (.30 + .95 * vn(np.cos(a) * 3 + sd, np.sin(a) * 3 + sd, 1.0, 4)); v = []
        for lev in (-8.0, None): v += [(2 + rad * math.cos(t), 12 + rad * math.sin(t), (top[i] if lev is None else lev)) for i, t in enumerate(a)]
        h.add(v, [(i, seg + i, seg + (i + 1) % seg, (i + 1) % seg) for i in range(seg)], srgb(col), PAINT, True)


# ================================================================ the player's house
def lime(P):
    t = vn(P[:, 0] + P[:, 1] * 1.7, P[:, 2], .9); c = LIME * (0.9 + .16 * t[:, None])
    c = c * (1 - .20 * sstep(1.75, .85, P[:, 2] + .5 * (vn(P[:, 0] + P[:, 1], P[:, 2] * .4, .5) - .5))[:, None] * np.array([.8, 1.0, 1.25]))
    return c * (1 - .18 * sstep(.66, .80, vn(P[:, 0] * 1.3 + P[:, 1], P[:, 2], .8))[:, None] * np.array([.7, 1, 1.3]))


def ochre(P): return OCH * (.88 + .26 * vn(P[:, 0] + P[:, 1], P[:, 2], .5))[:, None]
def oxide(P): return srgb("8d4d3a") * (.86 + .26 * vn(P[:, 0], P[:, 1], .9))[:, None] * (1 + .16 * sstep(1.4, .2, np.abs(P[:, 0]))[:, None])


def kept(state, inc, has=0, spare=0):
    """The dice as the first house left them, so that everything planted after it stays where it was."""
    rng.bit_generator.state = dict(bit_generator="PCG64", state=dict(state=state, inc=inc), has_uint32=has, uinteger=spare)


DOOR = (.68, 2.62)                                       # half its width; its top
WIN = [(-2.25, 1.15, 1.43, 2.47), (2.25, 1.15, 1.43, 2.47)]      # front: middle, width, foot, head
WIN_W = (2.95, .90, 1.45, 2.42)                          # in the west wall, over the trunk
WIN_N = (-1.35, 1.10, 1.62, 2.58)                        # in the back wall


def pierced(m, along, at, thick, lo, hi, z0, z1, holes, col, skip=()):
    """A wall with real openings: whole columns between them, pieces above and below. along: 'x' or 'y'."""
    def piece(a, b, c, d):
        if b - a < 1e-6 or d - c < 1e-6: return
        cen, size = ((a + b) / 2, at, (c + d) / 2), (b - a, thick, d - c)
        if along == "y": cen, size = (at, (a + b) / 2, (c + d) / 2), (thick, b - a, d - c)
        m.box(cen, size, col, WALL, cell=.27, skip=skip)
    x = lo
    for a, b, c, d in sorted(holes): piece(x, a, z0, z1); piece(a, b, z0, c); piece(a, b, d, z1); x = b
    piece(x, hi, z0, z1)


def barred(m, along, at, mid, wide, z0, z1, out=0.0):
    """A teak frame with upright bars, standing in the wall; out: how far the sill reaches on each side."""
    def b(u, z, du, dz, th, col, off=0.0): m.box((u, at + off, z) if along == "x" else (at + off, u, z), (du, th, dz) if along == "x" else (th, du, dz), col, WOOD)
    b(mid, z1 + .02, wide + .12, .09, .22, TEAK); b(mid, z0 - .03, wide + .16, .07, .30 + out, TEAK)
    for sg in (-1, 1): b(mid + sg * (wide / 2 + .015), (z0 + z1) / 2, .08, z1 - z0, .22, TEAK)
    b(mid, (z0 + z1) / 2, wide, .035, .04, TEAKD)
    for d in np.linspace(-wide / 2 + .13, wide / 2 - .13, 6): b(mid + d, (z0 + z1) / 2, .036, z1 - z0, .036, srgb("8a5530"))


def house():
    h = new("house"); r = new("house_roof")
    for x in np.arange(-4.05, 4.0, .62):
        for k in range(2): h.box((x + .31 + (k * .2), -.2, .12 + .24 * k), (.6, .28, .225), jit(STONEC, .16), STONE, rz=rng.uniform(-.02, .02), wob=.012, cell=.32, skip=("back", "bottom"))
    for sx in (-1, 1):
        for y in np.arange(.1, 6.2, .72):
            for k in range(2): h.box((sx * 3.99, y + .3 * k, .12 + .24 * k), (.22, .70, .225), jit(STONEC, .16), STONE, rz=rng.uniform(-.02, .02), wob=.012, cell=.36, skip=("bottom",))
    h.box((0, 3.0, .24), (7.9, 6.3, .46), STONEC, STONE, cell=1.0, skip=("bottom",))
    h.box((0, .69, .5), (8.12, 2.06, .075), oxide, PAINT, cell=.26, skip=("bottom",))
    for k, (yy, zz, w) in enumerate(((-.94, .09, 2.5), (-.66, .27, 2.3), (-.40, .43, 2.1))): h.box((0, yy + .05 * k, zz - .01), (w, .36, .19), jit(srgb("a89a88"), .06), STONE, wob=.014, cell=.30, skip=("bottom",))
    pierced(h, "x", 1.68, .16, -3.62, 3.62, .475, 3.025, [(-DOOR[0], DOOR[0], .475, DOOR[1])] + [(m - w / 2, m + w / 2, z0, z1) for m, w, z0, z1 in WIN], lime, skip=("bottom",))
    pierced(h, "x", 6.02, .16, -3.62, 3.62, .475, 3.025, [(WIN_N[0] - WIN_N[1] / 2, WIN_N[0] + WIN_N[1] / 2, WIN_N[2], WIN_N[3])], lime, skip=("bottom",))
    pierced(h, "y", -3.54, .16, 1.60, 6.10, .475, 3.025, [(WIN_W[0] - WIN_W[1] / 2, WIN_W[0] + WIN_W[1] / 2, WIN_W[2], WIN_W[3])], lime, skip=("bottom",))
    h.box((3.54, 3.85, 1.75), (.16, 4.5, 2.55), lime, WALL, cell=.27, skip=("top", "bottom"))
    for sx in (-1, 1): h.add([(sx * 3.61, 1.62, 3.0), (sx * 3.61, 6.08, 3.0), (sx * 3.61, 3.9, 4.75)], [(0, 1, 2) if sx > 0 else (0, 2, 1)], LIME * .92, WALL)
    for sx in (-1, 1): h.box((sx * 2.2075, 1.585, .82), (2.855, .03, .62), ochre, PAINT, cell=.3, skip=("bottom", "back"))
    for sx in (-1, 1): h.box((sx * 3.61, 3.85, .82), (.05, 4.5, .62), ochre, PAINT, cell=.4, skip=("bottom",))
    h.box((0, 6.115, .82), (7.27, .03, .62), ochre, PAINT, cell=.5, skip=("bottom",))
    for z in (1.15, .56):
        for sx in (-1, 1): h.box((sx * 2.2, 1.567, z), (2.84, .012, .034), WHITE, PAINT, cell=.6, skip=("back",))
    for x in np.arange(-3.4, 3.5, .45):
        if -1.0 < x < .95: continue
        for dx, dz in ((0, .12), (0, -.12), (.12, 0), (-.12, 0)): h.ribbon([(x + dx * .3, 1.5665, .86 + dz * .3), (x + dx * .8 + dz * .35, 1.5665, .86 + dz * .8 + dx * .35), (x + dx * 1.25, 1.5665, .86 + dz * 1.25), (x + dx * .8 - dz * .35, 1.5665, .86 + dz * .8 - dx * .35), (x + dx * .3, 1.5665, .86 + dz * .3)], .024, WHITE, (0, -1, 0), PAINT)
    # door, frame, garland of mango leaves, windows
    for sx in (-1, 1): h.box((sx * (DOOR[0] + .045), 1.66, 1.56), (.13, .28, 2.14), TEAKD, WOOD, cell=.5)
    h.box((0, 1.66, DOOR[1] + .04), (1.62, .28, .12), TEAKD, WOOD, cell=.5); h.box((0, 1.50, DOOR[1] + .13), (1.85, .16, .13), TEAK, WOOD); h.box((0, 1.62, .555), (1.36, .24, .05), srgb("e0a92e"), PAINT)
    for x in np.linspace(-.6, .6, 7): h.box((x, 1.497, .557), (.04, .01, .035), srgb("b3202a"), PAINT)
    for i, x in enumerate(np.linspace(-.82, .82, 15)):
        zc = 2.74 - .10 * math.sin(math.pi * (i / 14)); h.add([(x - .045, 1.36, zc), (x - .05, 1.34, zc - .13), (x, 1.33, zc - .27), (x + .05, 1.34, zc - .13), (x + .045, 1.36, zc)], [(0, 1, 2, 3, 4)], jit(srgb("4c7a2e"), .2), PAINT)
        if i % 2 == 0: h.lathe((x, 1.33, zc - .03), [(0, -.045), (.045, 0), (0, .045)], srgb("ef8f1c"), PAINT, 7)
    for m, w, z0, z1 in WIN: barred(h, "x", 1.66, m, w, z0, z1, .06)
    barred(h, "y", -3.54, *WIN_W, .04); barred(h, "x", 6.02, *WIN_N, .04)
    for x in (-3.55, -1.25, 1.25, 3.55):
        h.box((x, .05, .66), (.42, .42, .28), jit(srgb("8d8173"), .06), STONE, taper=.85, wob=.008, cell=.2, skip=("bottom",))
        h.lathe((x, .05, .8), [(.13, 0), (.17, .08), (.12, .16), (.125, .9), (.15, 1.0), (.115, 1.08), (.11, 1.65), (.17, 1.75), (.17, 1.82)], jit(srgb("6d3f22"), .08), WOOD, 12)
        h.box((x, .05, 2.68), (.75, .17, .13), TEAK, WOOD); h.box((x, .05, 2.58), (.42, .17, .1), TEAKD, WOOD)
        cyl_solid((x, .05, 1.6), .19, 2.2, "pillar")
    h.box((0, .05, 2.8), (8.2, .2, .16), TEAK, WOOD, cell=.8)
    for x in np.arange(-4.1, 4.2, .55): r.box((x, .45, 2.93), (.07, 2.9, .09), TEAKD, WOOD, rx=.36)
    # country tiles, laid course by course; the ridge sags a little
    def tiles(p0, p1, x0, x1):
        p0 = np.array(p0); p1 = np.array(p1); L = np.linalg.norm(p1 - p0); d = (p1 - p0) / L; nr = np.array([0, -d[1], d[0]]); nr = nr if nr[2] > 0 else -nr
        cn = int(L / .30); X_ = np.arange(x0, x1, .205); seg = 5
        for c in range(cn):
            for x in X_:
                s0 = L * c / cn; s1 = s0 + L / cn * 1.22; jx = rng.normal(0, .008); lift = rng.normal(0, .008); sag = -.07 * math.sin(math.pi * (x - x0) / (x1 - x0)); v = []
                for s_, r_, dz in ((s0, .105, .0), (s1, .118, .035)):
                    for i in range(seg):
                        t = math.pi * i / (seg - 1); q = p0 + d * s_; v.append((x + jx + r_ * math.cos(t), q[0] + nr[1] * (r_ * math.sin(t) * .75 + dz + lift), q[1] + nr[2] * (r_ * math.sin(t) * .75 + dz + lift) + sag))
                tone = float(vn(x, c * .5 + p0[0], 1.6)); cc = srgb("ab6847") * (.70 + .62 * tone) * (1 + rng.uniform(-.14, .14))
                if rng.random() < .07: cc = srgb("7b5a44")
                if rng.random() < .05: cc = srgb("d08a5a")
                up = d[0] < 0; r.add(v, [((i, i + 1, seg + i + 1, seg + i) if up else (i, seg + i, seg + i + 1, i + 1)) for i in range(seg - 1)], cc * np.r_[np.full(seg, .82), np.full(seg, 1.06)][:, None], TILE, True)
        a = [(x0 - .05, *p0), (x1 + .05, *p0), (x1 + .05, *p1), (x0 - .05, *p1)]; q = [(p[0], p[1], p[2] - .06) for p in a]; r.add(q, [(0, 1, 2, 3)], srgb("5a3a26"), WOOD); r.add(q, [(0, 3, 2, 1)], srgb("4a2f1e"), WOOD)
    tiles((3.9, 4.98), (1.5, 3.55), -4.35, 4.35); tiles((1.5, 3.52), (-.8, 2.75), -4.35, 4.35); tiles((3.9, 4.98), (6.9, 3.0), -4.35, 4.35)
    for x in np.arange(-4.3, 4.35, .36): sag = -.07 * math.sin(math.pi * (x + 4.35) / 8.7); r.tube([(x, 3.9, 5.02 + sag), (x + .4, 3.9, 5.045 + sag)], .13, jit(srgb("a05a3c"), .18), TILE, 7)
    for sx in (-1, 1):
        for (a, b) in (((3.9, 4.98), (1.5, 3.55)), ((1.5, 3.52), (-.8, 2.75)), ((3.9, 4.98), (6.9, 3.0))): r.tube([(sx * 4.37, a[0], a[1] - .05), (sx * 4.37, b[0], b[1] - .05)], .07, TEAKD, WOOD, 6)
    # solids: the raised floor, a gentle ramp over the steps, the walls
    box_solid((0, 2.92, .20), (8.12, 6.56, .67), tag="floor"); box_solid((0, -.84, .125), (2.3, 1.24, .30), rx=math.atan2(.535, 1.06), tag="ramp")
    # the opening is a hand wider for the walkable mesh than for the eye, or its coarse cells would close it
    for c, d in (((-2.245, 1.68, 1.9), (2.83, .20, 2.9)), ((2.245, 1.68, 1.9), (2.83, .20, 2.9)), ((0, 1.68, 3.0), (1.7, .20, .7)), ((0, 6.02, 1.9), (7.3, .24, 2.9)), ((-3.54, 3.85, 1.9), (.24, 4.56, 2.9)), ((3.54, 3.85, 1.9), (.24, 4.56, 2.9))): box_solid(c, d, tag="wall")
    # everyday things on the arugu
    for (x, y, z, s) in ((-3.0, .95, .535, 1.0), (-2.45, 1.12, .535, .75), (-2.72, .62, .535, .72)): pot(h, x, y, z, s, jit(srgb("a65632"), .12)); cyl_solid((x, y, z + .3), .27 * s, .6)
    brass(h, 2.95, .95, .535); cyl_solid((2.95, .95, .75), .2, .45)
    tray(h, 1.98, 1.50, 1.02, 1.32); tray(h, -1.85, .95, .55, 0)
    for k in range(34): a = rng.normal(0, .10); b = rng.normal(0, .07); h.tube([(3.38, 1.40, 1.42), (3.38 + a * .5, 1.42 + b * .3, 1.0), (3.38 + a, 1.38 + b - .05, .56)], .008, jit(srgb("b79a5c"), .2), THATCH, 3)
    for k in range(26): q = k // 7; h.tube([(-4.15, 2.9 + .17 * (k % 7) + .085 * (q % 2), .07 + .145 * q), (-4.95, 2.95 + .17 * (k % 7) + .085 * (q % 2) + rng.normal(0, .03), .07 + .145 * q)], rng.uniform(.055, .078), jit(srgb("7d5a3b"), .2), WOOD, 6, cap=True)
    box_solid((-4.55, 3.4, .3), (.95, 1.35, .7))
    for (x, y, rz) in ((-.98, -1.36, .2), (-.80, -1.40, .05)):
        c, s_ = math.cos(rz), math.sin(rz); o = [(.045 * math.sin(a) * (1 + .2 * math.cos(a)), .125 * math.cos(a)) for a in np.linspace(0, 2 * np.pi, 12, endpoint=False)]; z0 = gz(x, y) - .02
        h.add([(x + c * u - s_ * w, y + s_ * u + c * w, z0 + zq) for zq in (0, .024) for u, w in o], [(i, (i + 1) % 12, 12 + (i + 1) % 12, 12 + i) for i in range(12)] + [tuple(range(12, 24))], jit(srgb("6b4630"), .15), WOOD)
        h.tube([(x + c * u - s_ * w, y + s_ * u + c * w, z0 + zq) for u, w, zq in ((-.035, .01, .02), (0, .06, .05), (.035, .01, .02))], .009, srgb("3f281a"), WOOD, 5)
    leaf = new("door_leaf")                                      # hinge at the origin, reaching along x
    leaf.box((.335, 0, 1.03), (.66, .045, 2.05), srgb("8a5530"), WOOD, cell=.3)
    for zz in (.42, 1.03, 1.64):
        for sy in (-1, 1): leaf.box((.335, sy * .030, zz), (.46, .02, .44), srgb("6b3f22"), WOOD); leaf.box((.335, sy * .044, zz), (.28, .016, .26), srgb("8a5530"), WOOD)
    for sy in (-1, 1): leaf.lathe((.585, sy * .05, 1.05), [(0, -.022), (.032, 0), (0, .022)], srgb("c79a3a"), BRASS, 8)
    kept(301730611478445392866789537549055141581, 7937318808080196428804369945471644491, 0, 0)


def tray(m, x, y, z, tilt):
    R = rot(0, tilt); v = []; n = 24
    for rr, hh in ((.02, 0), (.2, 0), (.27, .05), (.285, .05)): v += [list(R @ np.array([rr * math.cos(a), rr * math.sin(a), hh]) + [x, y, z]) for a in np.linspace(0, 2 * np.pi, n, endpoint=False)]
    F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(3) for i in range(n)]; m.add(v, [f[::-1] for f in F], srgb("c9a566"), THATCH, True); m.add(v, F, srgb("a8854e"), THATCH, True)


# ================================================================ the neighbour's chuttillu
def hut():
    nx, ny = HUT; z0 = gz(nx, ny); h = new("hut"); r = new("hut_roof"); A = np.linspace(0, 2 * np.pi, 72, endpoint=False); da = -1.93
    pp = lambda a, q, z: (nx + q * math.cos(a), ny + q * math.sin(a), z0 + z)
    def ring(prof, cols, wob, m):
        v = []; c = []
        for (q, z), cc in zip(prof, cols): rr = q + wob * (np.sin(A * 5 + 1) + .6 * np.sin(A * 11 + z * 3)); v += list(np.c_[nx + rr * np.cos(A), ny + rr * np.sin(A), np.full(72, z0 + z)]); c += list(np.asarray(cc)[None] * (1 + .05 * np.sin(A * 9 + z * 4))[:, None])
        h.add(v, [(k * 72 + i, k * 72 + (i + 1) % 72, (k + 1) * 72 + (i + 1) % 72, (k + 1) * 72 + i) for k in range(len(prof) - 1) for i in range(72)], np.array(c), m, True)
    ring([(2.72, -.25), (2.70, .08), (2.68, .20), (2.62, .27), (2.33, .29)], [srgb("a9805a"), srgb("a9805a"), srgb("b38a62"), srgb("bd946b"), srgb("bd946b")], .018, WALL)
    ring([(2.36, .27), (2.345, .45), (2.33, .65), (2.31, .88)], [srgb("7c4430"), OCH, OCH, OCH], .012, PAINT); ring([(2.315, .88), (2.30, 1.15), (2.29, 1.5), (2.27, 1.9), (2.26, 2.3)], [srgb("e2d2b4"), LIME, LIME, LIME, LIME], .012, WALL)
    def out(a, q, z, d, col, mat): h.box(pp(a, q, z), d, col, mat, rz=a + math.pi / 2)
    out(da, 2.20, 1.12, (.92, .30, 1.66), srgb("2c1a10"), WOOD)
    for k in range(5): out(da + (-2 + k) * .068, 2.36, 1.10, (.150, .05, 1.58), jit(TEAKD, .12), WOOD)
    for q in (-.225, .225): out(da + q, 2.37, 1.13, (.11, .17, 1.74), TEAK, WOOD)
    out(da, 2.37, 2.03, (1.20, .19, .13), TEAK, WOOD); out(da, 2.41, .335, (1.10, .24, .10), srgb("d9a637"), PAINT)
    for q in (-.12, -.04, .04, .12): out(da + q, 2.535, .335, (.045, .01, .05), srgb("9a3426"), PAINT)
    for a in np.arange(da + .36, da + 2 * math.pi - .30, .150):
        for q, z in ((-.018, .70), (.018, .70), (0, .755)): c = np.array(pp(a + q, 2.352, z)); n = np.array([math.cos(a + q), math.sin(a + q), 0]); t = np.array([-n[1], n[0], 0]); h.raw([c - t * .014, c - [0, 0, .014], c + t * .014, c + [0, 0, .014]], [(0, 1, 2), (0, 2, 3)], np.tile(n, (4, 1)), WHITE, PAINT)
    for k in range(30): a = da + .29 + k * .187; out(a, 2.335, .885, (.44, .016, .022), WHITE, PAINT)
    pr = [(3.42, 1.62), (3.50, 1.78), (3.40, 1.98), (2.5, 2.92), (1.5, 3.86), (.6, 4.74), (.16, 5.2), (.0, 5.42)]
    r.lathe((nx, ny, z0), pr, None, THATCH, 40, [srgb(c) for c in ("6d5633", "8f7448", "a08150", "a08150", "a5864f", "a08150", "7c6238", "7c6238")])
    r.lathe((nx, ny, z0), [(.05, 4.9), (2.2, 2.6), (3.42, 1.62)], srgb("5e4a2c"), THATCH, 24)                      # its dark underside
    for lay in range(13):
        t0 = lay / 13; n = int(300 * (1 - t0) + 34)
        for k in range(n):
            a = rng.uniform(0, 6.283); t = np.clip(t0 + rng.uniform(-.02, .02), 0, 1); q = 3.40 * (1 - t) + .14; z = 1.98 + 3.22 * t; L = rng.uniform(.46, .78); wd = rng.uniform(.017, .038); q2 = q + L * .715; dz = L * .69; d2 = rng.normal(0, .030) / max(q, .4); lift = rng.uniform(.03, .085); w = wd / max(q, .3)
            c = srgb("c0a067") * (.74 + .42 * rng.random()) * (1 - .10 * (lay % 2)); q3 = min(q2, 3.66); n_ = np.array([math.cos(a) * .7, math.sin(a) * .7, .72])
            r.raw([pp(a - w, q, z + lift), pp(a + d2, q3, z - dz + lift * .5), pp(a + w, q, z + lift)], [(0, 1, 2)], np.tile(n_, (3, 1)), np.array([c * .86, c * 1.08, c * .86]), THATCH)
    for k in range(620):
        a = rng.uniform(0, 6.283); q = rng.uniform(3.36, 3.56); z = rng.uniform(1.72, 1.92); L = rng.uniform(.16, .38); w = rng.uniform(.006, .013); c = srgb("b3935a") * (.72 + .45 * rng.random())
        r.raw([pp(a - w, q, z), pp(a + rng.normal(0, .012), q + .05, z - L), pp(a + w, q, z)], [(0, 1, 2)], np.tile([math.cos(a), math.sin(a), .25], (3, 1)), c, THATCH)
    for z, q in ((5.02, .33), (4.92, .42)): r.tube([pp(a, q, z) for a in np.linspace(0, 2 * math.pi, 16)], .028, srgb("7a5a34"), WOOD, 5)
    cyl_solid((nx, ny, z0 + 1.2), 2.62, 2.6, "hut")
    near = lambda a, q: (nx + q * math.cos(a), ny + q * math.sin(a)); g_ = lambda x, y: gz(x, y) - .035
    for a, q, s, zz in ((da + .52, 3.02, 1.25, 0), (da + .74, 3.0, .95, 0), (da + .62, 3.32, .72, 0), (da - .62, 2.52, .62, .28)):
        x, y = near(a, q); z = (z0 + zz) if zz else g_(x, y); pot(h, x, y, z, s, jit(srgb("a65632"), .12)); cyl_solid((x, y, z + .3), .30 * s, .7)
    x, y = near(da + 1.02, 3.35); z = g_(x, y)                                                                     # clay stove (poyyi)
    for q in (-.9, .9, 3.14): h.box((x + .17 * math.cos(q + da), y + .17 * math.sin(q + da), z + .12), (.17, .15, .26), jit(srgb("8d6a4c"), .08), WALL, rz=q + da)
    pot(h, x, y, z + .22, .72, srgb("4a3a30")); cyl_solid((x, y, z + .4), .32, .9)
    for k in range(4): h.tube([(x + .10 * math.cos(da + k * .12), y + .10 * math.sin(da + k * .12), z + .05), (x + .72 * math.cos(da + .05 + k * .13), y + .72 * math.sin(da + .05 + k * .13), z + .04 + .03 * (k % 2))], .024, jit(srgb("6f4f33"), .2), WOOD, 5)
    ax = da - 1.02; x0, y0 = near(ax, 3.15); u = np.array([-math.sin(ax), math.cos(ax)]); o = np.array([math.cos(ax), math.sin(ax)])
    for k in range(24): q0 = k // 8; q = -.62 + .155 * (k % 8) + .075 * (q0 % 2); b = np.array([x0, y0]) + u * q; z = g_(x0, y0) + .07 + .13 * q0; h.tube([(*(b - o * .34), z), (*(b + o * .36 + u * rng.normal(0, .03)), z)], rng.uniform(.052, .072), jit(srgb("7d5a3b"), .2), WOOD, 6, cap=True)
    box_solid((x0, y0, .3), (1.4, .8, .8), rz=ax + math.pi / 2)
    muggu(h, *near(da, 4.35), .62)
    vine = []
    for k in range(15): t = k / 14; a = da + .74 - .50 * t + .10 * math.sin(t * 9); q = 3.44 * (1 - .62 * t) + .14 if t > .06 else 3.55; z = (1.98 + 3.22 * .62 * t) if t > .06 else 1.75; vine.append((a, q + .06, z + .10))
    b = near(da + .80, 3.62); r.tube([(*b, g_(*b))] + [pp(*q) for q in vine], .017, srgb("5c7a36"), LEAF, 5)
    for q in vine[1:]: leaves(r, pp(q[0], q[1] + .04, q[2] + .02), .26, 26, .19, srgb("3f6b2f"), srgb("93b04c"), .6, wind=.15)
    for k in (4, 7, 10): a, q, z = vine[k]; r.lathe(pp(a - .09, q + .06, z - .05), [(0, -.02), (.10, .0), (.15, .07), (.13, .17), (.06, .25), (.02, .32)], jit(srgb("b9c77a"), .06), CLAY, 10)
    for k in (2, 5, 6, 9, 12): a, q, z = vine[k]; r.lathe(pp(a + .08, q + .10, z + .10), [(0, -.01), (.05, .03), (.07, .05), (.02, .03)], srgb("f3ead2"), PAINT, 6)
    for a in (*np.linspace(da + .30, da + .44, 3), *np.linspace(da - .95, da - .30, 8)): put("marigold", *near(a, 3.05), s=.9)
    for a, q, s in ((da + 1.45, 3.75, .95), (da - 1.5, 3.65, .85)): put("shrub_red", *near(a, q), s=s)


def muggu(m, cx, cy, R):
    """Fresh rice-flour drawing at the threshold."""
    z = gz(cx, cy) - .035 + .012; zf = lambda x, y: gz(x, y) - .035 * float(earth(x, y)) + .012
    for k in range(8):
        a = k * math.pi / 4; pts = []
        for t in np.linspace(.015, .985, 26): r = R * (.28 + .72 * math.sin(math.pi * t) ** .85); w = (t - .5) * .78; x, y = cx + r * math.cos(a + w), cy + r * math.sin(a + w); pts.append((x, y, zf(x, y)))
        m.ribbon(pts, .045, WHITE, (0, 0, 1), PAINT)
        for q, off, col, s in ((.66, 0, WHITE, .06), (1.12, .39, srgb("d8a22c") if k % 2 else srgb("b3402c"), .05)):
            x, y = cx + R * q * math.cos(a + off), cy + R * q * math.sin(a + off); t = np.linspace(0, 2 * np.pi, 12, endpoint=False); m.raw([(x, y, zf(x, y))] + [(x + s * math.cos(u), y + s * math.sin(u), zf(x, y)) for u in t], [(0, 1 + i, 1 + (i + 1) % 12) for i in range(12)], np.tile([0, 0, 1], (13, 1)), col, PAINT)
    for rr in (.22, .3): m.ribbon([(cx + R * rr * math.cos(t), cy + R * rr * math.sin(t), z) for t in np.linspace(0, 2 * math.pi, 41)], .035, WHITE, (0, 0, 1), PAINT)


# ================================================================ yard, well, seats, field, pond
def yard():
    m = new("yard"); tx, ty = TULASI; hz = gz(tx, ty)
    for (z, d, c) in ((.12, (1.15, 1.15, .28), LIME), (.36, (.88, .88, .22), OCH), (.82, (.6, .6, .72), LIME), (1.22, (.78, .78, .12), OCH), (1.33, (.62, .62, .12), LIME)): m.box((tx, ty, hz + z), d, (lambda P, c=c: c * (.90 + .16 * vn(P[:, 0] + P[:, 1], P[:, 2], .4))[:, None]), PAINT, cell=.2, skip=("bottom",))
    for sx, sy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
        cx, cy = tx + sx * .304, ty + sy * .304; m.ribbon([(cx + (.14 * math.cos(t) if sy else 0), cy + (.14 * math.cos(t) if sx else 0), hz + .84 + .18 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 33)], .03, srgb("a5402c"), (sx, sy, 0), PAINT)
    m.box((tx, ty - .302, hz + .72), (.13, .012, .17), srgb("3a2318"), PAINT)
    m.lathe((tx, ty - .42, hz + .47), [(0, 0), (.055, .012), (.075, .035), (.06, .03), (0, .018)], srgb("b9803a"), BRASS, 10)               # the lamp's dish
    cyl_solid((tx, ty, .7), .62, 1.6, "tulasi")
    t = new("tulasi_plant"); leaves(t, (tx, ty, hz + 1.74), .33, 210, .135, srgb("31572f"), srgb("86a451"), 1.1, wind=.6); blob(t, (tx, ty, hz + 1.66), .2, srgb("2a4a28"), 1.0, 7, 5, .4)
    for k in range(5): a = k * 1.26; t.tube([(tx, ty, hz + 1.36), (tx + .14 * math.cos(a), ty + .14 * math.sin(a), hz + 1.8)], .012, srgb("5a4630"), WOOD, 4)
    muggu(m, 0, -2.45, 1.05)
    # string cot with a folded blanket
    cx, cy, rz = COT; R = rot(rz)[:2, :2]; g0 = gz(cx, cy) - .035; T = lambda x, y, z: (*(R @ np.array([x, y]) + [cx, cy]), z + g0)
    for sx in (-1, 1):
        for sy in (-1, 1): m.tube([T(sx * .95, sy * .45, 0), T(sx * .95, sy * .45, .47)], .05, TEAK, WOOD, 8, cap=True)
        m.tube([T(sx * .95, -.5, .40), T(sx * .95, .5, .40)], .04, TEAK, WOOD, 6)
    for sy in (-1, 1): m.tube([T(-1, sy * .45, .40), T(1, sy * .45, .40)], .04, TEAK, WOOD, 6)
    for t_ in np.linspace(-.9, .9, 22): m.tube([T(t_, -.44, .425), T(t_ * .96 + .03, .44, .425)], .015, jit(srgb("d9c39a"), .1), CLOTH, 4)
    for t_ in np.linspace(-.4, .4, 11): m.tube([T(-.93, t_, .435), T(.93, t_, .435)], .015, jit(srgb("cbb283"), .1), CLOTH, 4)
    def pad(c, a_, b_, h_, rz_, col, stripe=None, ph=0):
        nu, nv = 36, 9; U = np.linspace(0, 2 * np.pi, nu, endpoint=False); V = np.linspace(-np.pi / 2, np.pi / 2, nv); sp = lambda x, p: np.sign(x) * np.abs(x) ** p; u, w = np.meshgrid(U, V)
        x = a_ * sp(np.cos(w), .30) * sp(np.cos(u), .22); y = b_ * sp(np.cos(w), .30) * sp(np.sin(u), .22); z = h_ * sp(np.sin(w), .55) + .006 * np.sin(x * 17 + ph) - .007 * (np.abs(x) / a_) ** 3
        cc = np.tile(np.asarray(col, float), (nu * nv, 1)); 
        if stripe is not None: t_ = np.abs(x.ravel() / a_); cc[(t_ > .6) & (t_ < .8)] = stripe
        q = np.stack([c[0] + math.cos(rz_) * x - math.sin(rz_) * y, c[1] + math.sin(rz_) * x + math.cos(rz_) * y, c[2] + z], -1).reshape(-1, 3); m.add(q, [(j * nu + i, j * nu + (i + 1) % nu, (j + 1) * nu + (i + 1) % nu, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu)], cc, CLOTH, True)
    bx = T(.62, .05, .45)
    for k, (a_, b_, dz, rr) in enumerate(((.29, .21, .030, 0), (.28, .205, .080, .03), (.265, .195, .128, -.05))): pad((bx[0] + .008 * k, bx[1] - .006 * k, bx[2] + dz), a_, b_, .029, rz + rr, srgb(("9a4630", "ddcfb2", "34506f")[k]), srgb("ddcfb2") if k == 2 else None, k * 1.7)
    box_solid((cx, cy, .22), (2.1, .84, .46), rz=rz, tag="cot")
    for (x, y, s) in ((4.75, .55, 1.2), (5.15, 1.1, .9), (-5.35, -1.35, 1.1)): pot(m, x, y, gz(x, y) - .035, s, jit(srgb("a65632"), .12)); cyl_solid((x, y, .3), .30 * s, .7)
    # mud walls with tiled tops
    for (x0, y0, x1, y1) in ((-10.4, 2.0, -6.9, 2.5), (9.3, 2.7, 13.4, 3.6)):
        n = 8
        for i in range(n):
            t_ = (i + .5) / n; x = x0 + (x1 - x0) * t_; y = y0 + (y1 - y0) * t_; z = gz(x, y); L = math.hypot(x1 - x0, y1 - y0) / n + .02; rz_ = math.atan2(y1 - y0, x1 - x0); hh = .92 + .05 * math.sin(i * 1.9)
            m.box((x, y, z + hh / 2 - .1), (L, .32, hh + .2), (lambda P: srgb("c79a6c") * (.86 + .24 * vn(P[:, 0] + P[:, 1], P[:, 2], .7))[:, None]), WALL, rz=rz_, cell=.3, skip=("bottom",)); m.box((x, y, z + hh + .03), (L, .42, .1), jit(srgb("a5673f"), .08), TILE, rz=rz_, wob=.01)
        box_solid(((x0 + x1) / 2, (y0 + y1) / 2, .5), (math.hypot(x1 - x0, y1 - y0), .34, 1.4), rz=math.atan2(y1 - y0, x1 - x0), tag="mudwall")
    # washing line
    a, b = np.array([6.0, -.7]), np.array([9.7, 1.0]); za, zb = gz(*a), gz(*b); line = [(a[0] + (b[0] - a[0]) * t_, a[1] + (b[1] - a[1]) * t_, za + (zb - za) * t_ + 1.95 - .20 * math.sin(math.pi * t_)) for t_ in np.linspace(0, 1, 13)]; A = np.array(line)
    for q, z in ((a, za), (b, zb)): m.tube([(*q, z - .1), (*q, z + 2.02)], .045, srgb("7d5a3b"), WOOD, 7); cyl_solid((*q, z + 1), .1, 2)
    m.tube(line, .008, srgb("cdb98a"), CLOTH, 4); c = new("cloth"); d = b - a; nrm = np.array([-d[1], d[0]]) / np.linalg.norm(d)
    for t0, t1, hh, col, brd, fo in ((.08, .52, 1.25, "4e7183", "a8542f", 7), (.57, .76, .95, "e4d8bd", "9a4630", 4), (.80, .93, .6, "b98a3e", "6e2b2a", 3)):
        nu, nv = 22, 9; v = []; cc = []; ww = []
        for j in range(nv):
            for i in range(nu):
                u = i / (nu - 1); s = j / (nv - 1); t_ = t0 + (t1 - t0) * u; p = np.array([np.interp(t_, np.linspace(0, 1, 13), A[:, k]) for k in range(3)]); of = .035 * (.25 + s) * math.sin(fo * 2 * math.pi * u + 1.3 * s) + .05 * s * math.sin(3 * u + 1)
                v.append((p[0] + nrm[0] * of, p[1] + nrm[1] * of, p[2] - hh * s * (1 - .06 * math.sin(9 * u)))); cc.append(srgb(brd) if (s > .87 or min(u, 1 - u) < .03) else srgb(col) * (.92 + .14 * math.sin(fo * 2 * math.pi * u))); ww.append(s ** 1.3)
        F = [(j * nu + i, (j + 1) * nu + i, (j + 1) * nu + i + 1, j * nu + i + 1) for j in range(nv - 1) for i in range(nu - 1)]; c.add(v, F, np.array(cc), CLOTH, True, np.array(ww))
    # flowers and shrubs round the yard
    for (x, y, s, k) in ((-3.9, -1.55, .8, "red"), (4.6, -1.05, .9, "red"), (-7.0, 1.1, 1.15, "pink"), (7.0, 2.1, 1.05, "yellow"), (-7.6, -.3, .85, "green"), (8.8, -11.0, .75, "green"), (14.6, -4.4, 1.2, "green"), (13.4, -2.0, .95, "pink"), (-1.0, -11.4, .65, "yellow"), (.2, -10.7, .7, "green"), (-9.8, 3.6, 1.1, "green"), (6.2, 8.2, 1.0, "red"), (-7.4, 11.0, 1.0, "pink"), (3.6, 9.4, .9, "yellow"), (16.8, 6.4, 1.2, "red"), (18.6, 10.6, 1.1, "green"), (9.0, 16.6, 1.0, "pink"), (-9.0, 15.4, 1.1, "green"), (-.2, -18.6, .9, "pink"), (-4.9, -17.2, .8, "red"), (17.4, -9.8, 1.2, "yellow"), (12.8, -13.4, 1.0, "red")): put("shrub_" + k, x, y, s=s)
    for x in (*np.linspace(-3.5, -1.7, 7), *np.linspace(2.45, 3.5, 5)): put("marigold", x + rng.uniform(-.1, .1), -.66 + rng.uniform(-.08, .05), s=rng.uniform(.85, 1.1))


def slab_seat(m, x, y, face, H):
    a = math.atan2(face[1], face[0]) + math.pi / 2; z = gz(x, y) - .02; R = rot(a)[:2, :2]
    stone = lambda base: (lambda P: srgb(base) * (.86 + .28 * vn(P[:, 0] + P[:, 2], P[:, 1], .28))[:, None])
    m.box((x, y, z + H - .055), (1.5, .46, .11), stone("a29a90"), STONE, rz=a, wob=.012, cell=.16)
    for sx in (-.52, .52): p = R @ np.array([sx, 0]); m.box((x + p[0], y + p[1], z + (H - .11) / 2), (.26, .37, H - .11), stone("8f877c"), STONE, rz=a, wob=.012, cell=.18, skip=("top", "bottom"))
    q = R @ np.array([0, .07]); box_solid((x + q[0], y + q[1], z + H / 2), (1.5, .30, H), rz=a, tag="seat")


def well():
    m = new("well"); X0, Y0 = WELL; g0 = gz(X0, Y0) - .035; b = Mesh()
    def wedge(r0, r1, a0, a1, z0, z1, c, mat, rough):
        n = 4; v = []
        for z in (z0, z1):
            for r in (r0, r1): v += [(r * math.cos(a) + rng.normal(0, rough * .3), r * math.sin(a) + rng.normal(0, rough * .3), z + rng.normal(0, rough * .2)) for a in np.linspace(a0, a1, n)]
        I = lambda z, r, i: z * 2 * n + r * n + i; f = []
        for i in range(n - 1): f += [(I(1, 0, i), I(1, 1, i), I(1, 1, i + 1), I(1, 0, i + 1)), (I(0, 1, i), I(0, 1, i + 1), I(1, 1, i + 1), I(1, 1, i)), (I(0, 0, i), I(1, 0, i), I(1, 0, i + 1), I(0, 0, i + 1))]
        f += [(I(0, 0, 0), I(0, 1, 0), I(1, 1, 0), I(1, 0, 0)), (I(0, 0, n - 1), I(1, 0, n - 1), I(1, 1, n - 1), I(0, 1, n - 1))]; b.add(v, f, c, mat)
    for k in range(20): a = k * 2 * math.pi / 20; wedge(1.10, 1.95, a + .012, a + 2 * math.pi / 20 - .012, -.06, .040, jit(srgb("a3978a"), .10), STONE, .012)
    for q in range(4):
        for k in range(13): a = (k + .5 * (q % 2)) * 2 * math.pi / 13; wedge(.72, 1.0, a + .018, a + 2 * math.pi / 13 - .018, .04 + .172 * q, .04 + .172 * (q + 1) - .014, jit(STONEC, .17), STONE, .012)
    for k in range(13): a = k * 2 * math.pi / 13; wedge(.68, 1.06, a + .008, a + 2 * math.pi / 13 - .008, .728, .818, jit(srgb("e6d9c0"), .05), PAINT, .012)
    b.lathe((0, 0, .585), [(1.008, 0), (1.012, .02), (1.012, .11), (1.004, .13)], OCH, PAINT, 40)
    a = np.linspace(0, 2 * np.pi, 24, endpoint=False); v = [(.71 * math.cos(t), .71 * math.sin(t), z) for z in (-1.1, .8) for t in a]; b.add(v, [(i, 24 + i, 24 + (i + 1) % 24, (i + 1) % 24) for i in range(24)], np.r_[np.tile(srgb("1d1a17"), (24, 1)), np.tile(srgb("6b6054"), (24, 1))], STONE, True)
    b.add([(.71 * math.cos(t), .71 * math.sin(t), -.25) for t in a], [tuple(range(24))], srgb("1d3b38"), BRASS)
    for sx in (-1, 1): b.box((sx * 1.02, 0, 1.06), (.24, .26, 2.12), (lambda P: srgb("8d8173") * (.84 + .3 * vn(P[:, 0] + P[:, 1], P[:, 2], .5))[:, None]), STONE, taper=.86, cell=.25, wob=.01, skip=("bottom",)); b.box((sx * 1.02, 0, 2.13), (.30, .22, .10), TEAKD, WOOD)
    b.tube([(-1.38, 0, 2.25), (0, 0, 2.235), (1.38, 0, 2.25)], [.085, .092, .085], srgb("6d4427"), WOOD, 12, cap=True)
    b.box((0, 0, 2.06), (.10, .05, .28), TEAKD, WOOD)
    for sx in (-1, 1): b.box((sx * .075, 0, 1.92), (.035, .07, .30), TEAK, WOOD)
    for k in range(4): b.tube([(-.42 + (.15 + .008 * k) * math.cos(t), .86 + (.10 + .006 * k) * math.sin(t) * .6, .838 + .022 * k) for t in np.linspace(0, 2 * np.pi, 19)], .012, srgb("c9ad78"), CLOTH, 5)
    brass(b, -1.35, -.95, .04, .95); pot(b, -1.72, -.55, .04, 1.0, srgb("a65632"))
    T = np.eye(4); T[:3, 3] = (X0, Y0, g0); m.merge(b, T)
    cyl_solid((X0, Y0, g0 + .5), 1.06, 1.2, "well")
    for sx in (-1, 1): box_solid((X0 + sx * 1.02, Y0, g0 + 1.1), (.26, .28, 2.2))
    cyl_solid((X0 - 1.35, Y0 - .95, .3), .2, .6); cyl_solid((X0 - 1.72, Y0 - .55, .3), .3, .7)
    # moving parts, each about its own origin: the wheel and the drawn pot
    w = new("well_wheel"); t_ = np.linspace(0, 2 * np.pi, 25); ring = lambda r, x: [(x, r * math.cos(t), r * math.sin(t)) for t in t_]
    for r, x, q, c in ((.145, -.03, .022, "8a5a34"), (.145, .03, .022, "8a5a34"), (.110, 0, .030, "5c3a22")): w.tube(ring(r, x), q, srgb(c), WOOD, 6)
    w.tube([(-.10, 0, 0), (.10, 0, 0)], .018, srgb("3f281a"), WOOD, 6)
    for k in range(6): t = k * math.pi / 3; w.tube([(0, 0, 0), (0, .12 * math.cos(t), .12 * math.sin(t))], .014, srgb("7a4e2d"), WOOD, 5)
    p = new("well_pot"); brass(p, 0, 0, -.39, .95); p.tube([(-.07, 0, -.06), (0, 0, .03), (.07, 0, -.06)], .010, srgb("c9ad78"), CLOTH, 5)
    s = new("seats")
    for _, x, y, f, H in SEATS: slab_seat(s, x, y, f, H)


def land():
    m = new("field")
    for i, (x0, x1, y0, y1) in enumerate(FIELDS):                                                                  # low earth bunds round each paddy
        for (ax, ay, bx, by) in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
            n = max(3, int(math.hypot(bx - ax, by - ay) / .8)); d = np.array([bx - ax, by - ay]); d = d / np.linalg.norm(d); o = np.array([-d[1], d[0]]); v = []; c = []
            for k in range(n + 1):
                q = np.array([ax, ay]) + (np.array([bx, by]) - [ax, ay]) * k / n; w = .30 + .05 * math.sin(k * 1.7 + i)
                for u, zz in ((-w, -.10), (-w * .62, .11), (0, .155), (w * .62, .11), (w, -.10)): v.append((*(q + o * u), zz + .02 * math.sin(k * 2.3 + u * 5))); c.append(srgb("a9835a" if abs(u) > .1 else "b99468") * (.86 + .28 * float(vn(q[0] + u, q[1], .6))))
            m.add(v, [(k * 5 + j, (k + 1) * 5 + j, (k + 1) * 5 + j + 1, k * 5 + j + 1) for k in range(n) for j in range(4)], np.array(c), EARTH, True)
    # steps down to the water
    for k in range(4): m.box((5.35 + .42 * k, -4.0 - .30 * k, -.03 - .13 * k), (1.9, .56, .2), jit(srgb("a3978a"), .08), STONE, rz=.62, wob=.014, cell=.3)
    px, py, rx, ry = POND
    for t in np.linspace(0, 2 * np.pi, 40, endpoint=False):
        if 1.85 < t < 3.15 or 3.4 < t < 4.2: continue
        x = px + rx * 1.13 * math.cos(t) + rng.normal(0, .12); y = py + ry * 1.13 * math.sin(t) + rng.normal(0, .12); s = rng.uniform(.14, .34); m.lathe((x, y, gz(x, y) - .06), [(s * .9, 0), (s, s * .35), (s * .6, s * .75), (0, s * .85)], jit(STONEC, .2), STONE, 8, squash=(1.0, rng.uniform(.7, 1)))
    # straw stack (gaddi vami)
    sx, sy = -12.4, 6.4; z = gz(sx, sy); th = new("straw"); pr = [(1.75, 0), (1.95, .5), (1.9, 1.3), (1.55, 2.1), (.95, 2.8), (.35, 3.35), (0, 3.55)]; th.lathe((sx, sy, z - .05), pr, None, THATCH, 28, [srgb(c) for c in ("b08d4a", "c4a052", "ceaa5a", "d2b066", "cfac60", "b9974f", "b9974f")])
    for k in range(1000):
        a = rng.uniform(0, 6.283); hh = rng.uniform(.1, 3.4); rr = float(np.interp(hh, [p[1] for p in pr], [p[0] for p in pr])); L = rng.uniform(.28, .55); da = rng.normal(0, .12); w = .02 / max(rr, .4)
        q = lambda a_, r_, z_: (sx + r_ * math.cos(a_), sy + r_ * math.sin(a_), z + z_); th.raw([q(a - w, rr + .03, hh), q(a + da, rr + .12, hh - L), q(a + w, rr + .03, hh)], [(0, 1, 2)], np.tile([math.cos(a), math.sin(a), .4], (3, 1)), jit(srgb("d0ac5c"), .22), THATCH)
    cyl_solid((sx, sy, 1.2), 1.9, 2.6, "straw")
    # the edge of the village: a low country fence, a mud wall with a gap at the lane
    f = new("fence"); x0, x1, y0, y1 = BOUNDS
    def fence(ax, ay, bx, by):
        L = math.hypot(bx - ax, by - ay); n = int(L / 1.7); P = [(ax + (bx - ax) * k / n, ay + (by - ay) * k / n) for k in range(n + 1)]; tops = []
        for k, (x, y) in enumerate(P):
            gap = ay == by == y1 and OPENING[0] < x < OPENING[1]; f = Mesh() if gap else M["fence"]
            x += rng.normal(0, .05); y += rng.normal(0, .05); z = gz(x, y); hh = .95 + rng.uniform(-.06, .08); f.tube([(x, y, z - .1), (x + rng.normal(0, .03), y, z + hh)], .045, jit(srgb("7d6246"), .16), WOOD, 5, cap=True); tops.append((x, y, z))
        for h_ in (.38, .72):
            for (a, b) in zip(tops[:-1], tops[1:]): f = Mesh() if ay == by == y1 and (OPENING[0] < a[0] < OPENING[1] or OPENING[0] < b[0] < OPENING[1]) else M["fence"]; f.tube([(a[0], a[1], a[2] + h_ + rng.normal(0, .03)), (b[0], b[1], b[2] + h_ + rng.normal(0, .03))], .024, jit(srgb("8e7150"), .16), WOOD, 4)
    fence(x1, y0, x1, y1); fence(x1, y1, x0 + .3, y1); fence(x0 + .3, y1, x0 + .3, 12.9)
    fence(2.0, y0, x1, y0); fence(-7.0, y0, -4.6, y0)
    cyl_solid((-3.55, y0 + .1, .7), .22, 1.8); cyl_solid((1.05, y0 + .1, .7), .22, 1.8)
    g = new("gate")                                                                                               # two old stone posts; the same pair marks the way back from the Meadow
    for gx in (-2.3, 2.3): g.box((gx, 0, .62), (.34, .34, 1.5), (lambda P: srgb("a3978a") * (.82 + .3 * vn(P[:, 0] + P[:, 1], P[:, 2], .4))[:, None]), STONE, taper=.84, cell=.25, wob=.012, skip=("bottom",)); g.lathe((gx, 0, 1.36), [(.15, 0), (.17, .04), (.10, .13), (0, .17)], srgb("a3978a"), STONE, 10)
    T = 1.0; s1 = y1; y1 = NORTH
    for lo, hi in ((x0 - 1, OPENING[0] - .1), (OPENING[1] + .1, x1 + 1)): box_solid(((lo + hi) / 2, s1 + .55, 1), (hi - lo, 1.5, 4), tag="hedge")
    for (cx, cy, dx, dy) in (((x0 + x1) / 2, y0 - T / 2, x1 - x0 + 2, T), ((x0 + x1) / 2, y1 + T / 2, x1 - x0 + 2, T), (x0 - T / 2, (y0 + y1) / 2, T, y1 - y0 + 2), (x1 + T / 2, (y0 + y1) / 2, T, y1 - y0 + 2)): box_solid((cx, cy, 2), (dx, dy, 8), tag="edge")
    # the pond is not for walking into: a ring of low walls at the water, open to the top steps
    for t in np.linspace(0, 2 * np.pi, 26, endpoint=False):
        k = 1.02 if not (2.2 < t < 2.95) else .93; box_solid((px + rx * k * math.cos(t), py + ry * k * math.sin(t), .2), (1.2 if abs(math.sin(t)) > .5 else 1.0, .3, 2.2), rz=math.atan2(ry * math.cos(t), -rx * math.sin(t)), tag="water")


def lotus():
    m = new("lotus"); px, py, rx, ry = POND
    for k in range(40):
        a, r = rng.uniform(0, 2 * np.pi), rng.uniform(.25, .82) ** .7; x, y = px + rx * .86 * r * math.cos(a), py + ry * .86 * r * math.sin(a); s = rng.uniform(.2, .42); g0 = rng.uniform(0, 6.28); z = WATER_Z + .015 + .002 * (k % 5)
        v = [(x, y, z - .005)] + [(x + s * math.cos(g0 + t), y + s * math.sin(g0 + t), z + .022 * math.sin(3 * t)) for t in np.linspace(.18, 6.1, 14)]; c = jit(srgb("5d8f4a"), .22); m.add(v, [(0, i, i + 1) for i in range(1, 14)], np.r_[[c * .8], np.tile(c * 1.05, (14, 1))], LEAF, True, .08)
        if k % 4 == 0:
            for ring, (n, rr, tilt) in enumerate(((9, .19, .45), (7, .13, .95))):
                for i in range(n):
                    t = 2 * math.pi * i / n + ring * .4; ux, uy = math.cos(t), math.sin(t); qx, qy = -uy, ux; hh = rr * 1.5 * math.sin(tilt); o = rr * math.cos(tilt); z1 = WATER_Z + .07; c = srgb("e58fa8") if ring == 0 else srgb("f4c3cf")
                    v = [(x, y, z1), (x + ux * o * .7 + qx * .055, y + uy * o * .7 + qy * .055, z1 + hh * .55), (x + ux * o * 1.2, y + uy * o * 1.2, z1 + hh), (x + ux * o * .7 - qx * .055, y + uy * o * .7 - qy * .055, z1 + hh * .55)]; nn = np.array([-ux * .5, -uy * .5, .8]); m.raw(v, [(0, 2, 1), (0, 3, 2)], np.tile(nn, (4, 1)), np.array([c * .85, c, c * 1.12, c]), LEAF, .08)
            m.lathe((x, y, WATER_Z + .08), [(.0, 0), (.035, .02), (.045, .06), (0, .065)], srgb("e0b53a"), PAINT, 7)


# ================================================================ plants, made once and placed many times
def plants():
    def neem(name, leafn, seed, lod=False):
        global rng
        m = new(name); bark = srgb("7a5c44")
        m.tube([(0, 0, -.25), (.02, 0, .25), (.12, 0, 1.2), (-.05, 0, 2.2), (.3, -.1, 3.1)], [.56, .42, .31, .26, .18] if not lod else [.36, .29, .23, .18, .14], bark, WOOD, 10 if not lod else 6, [0, 0, .0, .02, .04])
        for k in range(6):
            a = k * 1.05 + .3 + seed; e = (2.0 * math.cos(a), 2.0 * math.sin(a), 4.1 + .5 * math.sin(k * 2)); m.tube([(0, 0, 2.25), (e[0] / 2, e[1] / 2, 3.35), e], [.17, .12, .05], bark * .82, WOOD, 6 if not lod else 4, [.02, .06, .12])
        N = 13 if not lod else 6
        for k in range(N):
            a = k * 2.4 + seed; r = 2.1 * math.sqrt(k / N); c = (.2 + r * math.cos(a), r * math.sin(a), 5.2 - .42 * r + .45 * math.sin(k * 1.7 + seed)); blob(m, c, 1.0 if not lod else 1.35, srgb("4d7038"), .72, 8 if not lod else 6, 5 if not lod else 4, .25)
            leaves(m, c, 1.30 if not lod else 1.65, leafn, .225 if not lod else .44, srgb("406a38"), srgb("b9c65c"), .72, wind=.45, inner=.80)
    neem("neem_a", 330, 0.0); neem("neem_b", 320, 1.7); neem("neem_far", 34, .8, True)
    m = new("coconut"); H = 6.8; pts = [(1.0 * (t ** 1.8), 0, H * t) for t in np.linspace(0, 1, 9)]; pts[0] = (0, 0, -.2)
    rings = [srgb("8a7560") * (.86 + .28 * (k % 2)) for k in range(9)]; m.tube(pts, [.21 if k == 0 else .155 - .04 * k / 8 for k in range(9)], np.repeat(np.array(rings), 8, 0), WOOD, 8, [.0, .01, .02, .04, .06, .09, .12, .15, .18]); T0 = np.array(pts[-1])
    for k in range(20):
        a = k * 2.399; el = 1.15 - .092 * k; L = 2.8; ex = np.array([math.cos(a), math.sin(a), 0]); sd = np.array([-math.sin(a), math.cos(a), 0]); prev = None
        for i, t in enumerate(np.linspace(0, 1, 24)):
            rr = L * t * math.cos(el * (1 - t * .55)); c = T0 + ex * rr + np.array([0, 0, L * (t * math.sin(el) - .62 * t * t)])
            if prev is not None:
                w = .80 * math.sin(math.pi * min(1, t * .92 + .1)) ** .7; cc = jit(srgb("4f7a33") * (.78 + .6 * t), .12)
                for q in (-1, 1): tip = c + sd * q * w + ex * .24 + np.array([0, 0, -.3 * w]); v = [prev, c, tip]; n = np.array([0, 0, 1.0]) + sd * q * .35; m.raw(v if q > 0 else v[::-1], [(0, 1, 2)], np.tile(n / np.linalg.norm(n), (3, 1)), cc, LEAF, [.18 + .5 * t, .2 + .55 * t, .35 + .65 * t] if q > 0 else [.35 + .65 * t, .2 + .55 * t, .18 + .5 * t])
            prev = c
    for k in range(6): a = k * 1.05; m.lathe((T0[0] + .22 * math.cos(a), T0[1] + .22 * math.sin(a), T0[2] - .38), [(0, 0), (.12, .08), (.13, .18), (0, .3)], jit(srgb("7f8f3c"), .15), CLAY, 7)
    m = new("palmyra"); H = 8.8; m.tube([(0, 0, -.2), (.05, 0, H * .4), (0, 0, H)], [.30, .23, .20], srgb("5a4d41"), WOOD, 8, [0, .02, .05]); T0 = np.array([0, 0, H])
    for k in range(44):
        d = rng.normal(size=3); d[2] = d[2] * .95 + .12; d /= np.linalg.norm(d); c = T0 + d * .95 + np.array([0, 0, .45]); m.tube([T0 + np.array([0, 0, .2]), c], .03, srgb("6f7d45"), LEAF, 3, .08); u = np.cross(d, [0, 0, 1.]); u /= np.linalg.norm(u) + 1e-6; w = np.cross(u, d); cc = jit(srgb("5b7a3e"), .22)
        v = [c] + [c + (d * math.cos(t) * .74 + u * math.sin(t) * .82 + w * (.30 * math.cos(t) - .12 + .07 * math.cos(9 * t))) * (1.05 if i % 2 else .8) for i, t in enumerate(np.linspace(-1.35, 1.35, 13))]; n = d * .8 + np.array([0, 0, .5]); m.raw(v, [(0, i, i + 1) for i in range(1, 13)], np.tile(n / np.linalg.norm(n), (14, 1)), np.r_[[cc * .7], np.tile(cc * 1.05, (13, 1))], LEAF, .14)
    m = new("banana"); h = 2.6; m.tube([(0, 0, -.1), (.05, 0, h * .55), (0, 0, h * .8)], [.16, .12, .07], srgb("8c9a55"), WOOD, 8, [0, .06, .12])
    for k in range(8):
        a = k * 2.4 + .6; L = 1.65; ex = np.array([math.cos(a), math.sin(a), 0]); sd = np.array([-math.sin(a), math.cos(a), 0]); ww = [.02, .16, .24, .27, .27, .25, .2, .12, .02]; v = []; W = []; n = []
        for i, t in enumerate(np.linspace(0, 1, 9)):
            p = ex * L * t * .85 + np.array([0, 0, h * .8 + L * (.95 * t - 1.15 * t * t)]); v += [p + (sd + [0, 0, .25]) * ww[i], p - np.array([0, 0, .03]), p + (-sd + [0, 0, .25]) * ww[i]]; W += [.12 + .6 * t] * 3; n += [np.array([0, 0, 1]) - sd * .3, np.array([0, 0, 1.0]), np.array([0, 0, 1]) + sd * .3]
        c0 = jit(srgb("7aa540"), .12); m.raw(v, [q for i in range(8) for j in range(2) for q in ((3 * i + j, 3 * i + j + 1, 3 * i + j + 4), (3 * i + j, 3 * i + j + 4, 3 * i + j + 3))], np.array(n) / np.linalg.norm(n, axis=1, keepdims=True), np.tile(np.array([c0, c0 * .8, c0]), (9, 1)), LEAF, W)
    for kind, col in (("red", "d8432f"), ("pink", "e3658a"), ("yellow", "f0b429"), ("green", None)):
        m = new("shrub_" + kind); blob(m, (0, 0, .30), .40, srgb("3a5c33"), .85, 9, 6, .3); leaves(m, (0, 0, .33), .52, 215, .155, srgb("2c5230"), srgb("8fae4d"), .82, wind=.6, inner=.74)
        if col:
            for _ in range(11): d = rng.normal(size=3); d[2] = abs(d[2]) + .1; d /= np.linalg.norm(d); p = np.array([0, 0, .33]) + d * .54 * np.array([1, 1, .84]); m.lathe(p, [(0, -.03), (.07, .0), (.085, .045), (.02, .03)], jit(srgb(col), .1), PAINT, 6)
    m = new("marigold"); leaves(m, (0, 0, .09), .16, 34, .105, srgb("35592c"), srgb("7f9f48"), .9, wind=.35)
    for _ in range(5): m.lathe((rng.uniform(-.13, .13), rng.uniform(-.1, .1), rng.uniform(.17, .26)), [(0, -.02), (.05, 0), (.05, .035), (0, .055)], jit(srgb(rng.choice(["f0a020", "e8781c"])), .1), PAINT, 8)
    def tuft(name, n, spread, h0, h1, w, lo, hi, lean):
        m = new(name)
        for k in range(n):
            a, q = rng.uniform(0, 6.283), spread * math.sqrt(rng.random()); x, y = q * math.cos(a), q * math.sin(a); f = rng.uniform(0, 6.283); hh = rng.uniform(h0, h1); b = np.array([-math.sin(f), math.cos(f), 0]) * w * rng.uniform(.7, 1.3); tip = np.array([x + math.cos(f) * lean * hh * rng.uniform(.4, 1.3), y + math.sin(f) * lean * hh * rng.uniform(.4, 1.3), hh]); c = srgb(lo) * (1 - (t := rng.random())) + srgb(hi) * t
            p = np.array([x, y, -.02]); m.raw([p - b, p + b, tip], [(0, 1, 2)], np.tile([0, 0, 1.0], (3, 1)), np.array([c * .52, c * .52, c * 1.12]), LEAF, [0, 0, 1.0])
    tuft("grass", 9, .25, .06, .16, .0145, "668a38", "adb852", .35); tuft("reed", 9, .20, .40, .95, .020, "4f7434", "8aa348", .28); tuft("paddy", 13, .13, .40, .62, .013, "6f9a35", "a9c04a", .30)
    m = new("hen"); body = srgb("a8602f")
    m.lathe((0, 0, .19), [(0, -.085), (.055, -.065), (.082, -.01), (.07, .045), (.03, .075), (0, .08)], body, PAINT, 9, squash=(1, 1.5)); m.tube([(0, -.08, .22), (0, -.115, .29), (0, -.13, .345)], [.05, .036, .030], body * 1.1, PAINT, 7); m.lathe((0, -.138, .352), [(0, -.03), (.026, -.012), (.028, .012), (0, .032)], body * 1.15, PAINT, 7)
    m.tube([(0, .09, .22), (0, .16, .29), (0, .205, .35)], [.045, .035, .008], srgb("3a2a22"), PAINT, 6); m.tube([(0, -.162, .352), (0, -.196, .342)], [.011, .002], srgb("d59a2a"), PAINT, 5); m.box((0, -.135, .392), (.010, .045, .030), srgb("b0301f"), PAINT)
    for sx in (-1, 1): m.tube([(sx * .03, 0, .12), (sx * .032, 0, .01), (sx * .032, -.045, .004)], .007, srgb("c98c2c"), PAINT, 4); m.box((sx * .078, .015, .20), (.018, .15, .075), body * .72, PAINT, taper=.7)


def planting():
    solid_tree = lambda x, y, r: cyl_solid((x, y, gz(x, y) + 1.5), r, 3.6, "tree")
    for i, (x, y, s) in enumerate(((-8.6, 6.2, 1.22), (-13.6, 15.0, 1.25), (17.2, 8.0, 1.12), (3.4, 15.0, 1.25), (12.6, 21.2, 1.25), (11.9, -17.8, 1.08), (16.4, -14.2, 1.2), (-8.4, 20.4, 1.2), (19.4, -1.2, 1.1))): put("neem_a" if i % 2 == 0 else "neem_b", x, y, s=s); solid_tree(x, y, .36 * s)
    for (x, y, s, yaw) in ((6.7, 5.6, .98, .0), (7.4, 9.4, 1.12, 3.0), (-15.4, 8.8, 1.06, .4), (14.2, .8, .95, .2), (13.8, -9.6, 1.0, 2.5), (-6.6, 17.2, 1.05, 1.2)): put("coconut", x, y, yaw, s); solid_tree(x, y, .20)
    for (x, y, s) in ((5.2, 3.5, .95), (5.7, 4.6, 1.1), (5.1, 5.5, 1.0), (-7.6, 3.5, .85), (17.6, 13.2, 1.0), (18.3, 14.3, 1.1)): put("banana", x, y, s=s); solid_tree(x, y, .17)
    for k in range(26): a = rng.uniform(0, 6.283); r = rng.uniform(34, 80); put("palmyra", 2 + r * math.cos(a), 3 + r * .9 * math.sin(a), s=rng.uniform(.9, 1.25))
    n = 0
    while n < 78:
        a = rng.uniform(0, 6.283); r = rng.uniform(50, 118); x, y = 2 + r * math.cos(a), 3 + r * .9 * math.sin(a)
        if float(vn(x, y, 22.0)) < .45 or float(field(x, y)) > 0: continue
        put("neem_far", x, y, s=rng.uniform(1.0, 1.7)); n += 1
    x0, x1, y0, y1 = BOUNDS
    for (ax, ay, bx, by, st) in ((x1 + .8, y0, x1 + .8, y1, 2.0), (x0, y1 + .9, x1, y1 + .9, 2.1), (3.0, y0 - .9, x1, y0 - .9, 2.2)):
        L = math.hypot(bx - ax, by - ay)
        for d in np.arange(0, L, st): t = d / L; put("shrub_" + rng.choice(["green", "green", "green", "pink", "yellow"]), ax + (bx - ax) * t + rng.normal(0, .3), ay + (by - ay) * t + rng.normal(0, .3), s=rng.uniform(1.1, 1.8))
    # grass, thick near the lanes and thinner far out
    X = rng.uniform(-20, 25, 60000); Y = rng.uniform(-22, 26, 60000); k = grassy(X, Y) & (rng.random(60000) < .55 + .45 * vn(X, Y, 3.0)); G = np.c_[X[k], Y[k]][:17000]
    for x, y in G: put("grass", x, y, s=rng.uniform(.8, 1.35))
    X = rng.uniform(2.5, 14.5, 30000); Y = rng.uniform(-11, -1.5, 30000); p = pond(X, Y); sx, sy = SEATS[0][1], SEATS[0][2]
    k = (p > .98) & (p < 1.26) & ~((X < 7.1) & (Y > -5.5)) & ~((X < 6.2) & (Y < -6.9) & (Y > -10)); R = np.c_[X[k], Y[k]][:900]
    for x, y in R: put("reed", x, y, s=rng.uniform(.8, 1.15))
    for i, (a, b, c, d) in enumerate(FIELDS):
        step = .30 if i == 0 else .40
        for y in np.arange(c + .55, d - .45, step):
            for x in np.arange(a + .55, b - .45, step * .92): put("paddy", x + rng.normal(0, .035), y + rng.normal(0, .035), s=rng.uniform(.85, 1.15) * (1 if i == 0 else 1.25))


# ================================================================ inside the player's house
ROOM = (0.0, 3.85, .5385)                                # the middle of its floor, in the village
def room_solid(c, d, rz=0): box_solid((c[0] + ROOM[0], c[1] + ROOM[1], c[2] + ROOM[2]), d, rz=rz, tag="room")


def home():
    """The room behind the door: its own skin just inside the house's walls, open rafters under the tiles.
    Every face looks inwards, so from outside there is nothing of it to see. Origin at the middle of the floor."""
    out = new("home"); h = Mesh(); X, Y0, Y1 = 3.455, -2.085, 2.085; solid = room_solid; oz = ROOM[2]; oy = ROOM[1]
    EAVE_F, EAVE_B, RIDGE, RY = 3.02, 2.96, 4.27, .05
    h.box((0, 0, -.06), (2 * X + .1, Y1 - Y0 + .1, .12), (lambda P: srgb("8d4d3a") * (.84 + .28 * vn(P[:, 0], P[:, 1], 1.1))[:, None]), PAINT, cell=.2, skip=("bottom", "front", "back", "left", "right"))
    wallc = lambda P: lime(P + [0, 0, .35])
    def skin(p0, u, w, height, holes, c):
        """an inward-looking wall from p0 along u; height(t): its top; holes: (t0, t1, z0, z1)"""
        ts = sorted({0.0, w, *[q for g in holes for q in g[:2]]}); zs0 = sorted({0.0, *[q for g in holes for q in g[2:]]})
        T_ = np.unique(np.round(np.concatenate([np.linspace(a_, b_, max(2, int((b_ - a_) / .24) + 1)) for a_, b_ in zip(ts[:-1], ts[1:])]), 5))
        for t0, t1 in zip(T_[:-1], T_[1:]):
            top0, top1 = height(t0), height(t1); zz = np.unique(np.round(np.concatenate([np.linspace(a_, b_, max(2, int((b_ - a_) / .24) + 1)) for a_, b_ in zip(zs0, zs0[1:] + [2.6])]), 5))
            z_ = [q for q in zz if q < min(top0, top1) - .05]; rows = [(q, q) for q in z_] + [(top0, top1)]
            for (a0, a1), (b0, b1) in zip(rows[:-1], rows[1:]):
                mt, mz = (t0 + t1) / 2, (a0 + b0) / 2
                if any(g[0] < mt < g[1] and g[2] < mz < g[3] for g in holes): continue
                q = np.array([[*(np.array(p0) + np.array(u) * t0), a0], [*(np.array(p0) + np.array(u) * t1), a1], [*(np.array(p0) + np.array(u) * t1), b1], [*(np.array(p0) + np.array(u) * t0), b0]]); n_ = np.array([-u[1], u[0], 0.0]); h.raw(q, np.array([[0, 2, 1], [0, 3, 2]]), np.tile(n_, (4, 1)), c(q), WALL)
    lift = lambda z0, z1: (z0 - oz, z1 - oz); slope = lambda y: RIDGE + (EAVE_F - RIDGE) * (RY - y) / (RY - Y0) if y < RY else RIDGE + (EAVE_B - RIDGE) * (y - RY) / (Y1 - RY)
    # south (door, two windows), east, north (one window), west (one window): each runs so that its left hand is the room
    skin((-X, Y0), (1, 0), 2 * X, lambda t: EAVE_F, [(X - DOOR[0], X + DOOR[0], 0, DOOR[1] - oz)] + [(X + m - w / 2, X + m + w / 2, *lift(a_, b_)) for m, w, a_, b_ in WIN], wallc)
    skin((X, Y0), (0, 1), Y1 - Y0, lambda t: slope(Y0 + t), [], wallc)
    skin((X, Y1), (-1, 0), 2 * X, lambda t: EAVE_B, [(X - WIN_N[0] - WIN_N[1] / 2, X - WIN_N[0] + WIN_N[1] / 2, *lift(*WIN_N[2:]))], wallc)
    wy = Y1 - (WIN_W[0] - oy); skin((-X, Y1), (0, -1), Y1 - Y0, lambda t: slope(Y1 - t), [(wy - WIN_W[1] / 2, wy + WIN_W[1] / 2, *lift(*WIN_W[2:]))], wallc)
    # the red-earth dado and its white line, stopping at the door
    for sx in (-1, 1):
        h.box((sx * (X + DOOR[0] + .06) / 2, Y0 + .008, .42), (X - DOOR[0] - .06, .016, .84), ochre, PAINT, cell=.25, skip=("front", "bottom")); h.box((sx * (X + DOOR[0] + .06) / 2, Y0 + .02, .855), (X - DOOR[0] - .06, .012, .03), WHITE, PAINT, cell=.5)
        h.box((sx * (X - .008), 0, .42), (.016, Y1 - Y0, .84), ochre, PAINT, cell=.25, skip=("bottom",)); h.box((sx * (X - .02), 0, .855), (.012, Y1 - Y0, .03), WHITE, PAINT, cell=.5)
        h.box((sx * (DOOR[0] + .05), Y0 + .02, 1.04), (.12, .05, 2.10), TEAKD, WOOD, cell=.4)
    h.box((0, Y0 + .02, 2.13), (1.60, .06, .12), TEAKD, WOOD)
    h.box((0, Y1 - .008, .42), (2 * X, .016, .84), ochre, PAINT, cell=.25, skip=("back", "bottom")); h.box((0, Y1 - .02, .855), (2 * X, .012, .03), WHITE, PAINT, cell=.5)
    for x in np.arange(-3.2, 3.3, .32):                    # a row of small rice-flour lamps along the line
        h.ribbon([(x, Y1 - .029, .60), (x + .05, Y1 - .029, .67), (x, Y1 - .029, .76), (x - .05, Y1 - .029, .67), (x, Y1 - .029, .60)], .012, WHITE, (0, -1, 0), PAINT)
    # overhead: the tiles from below on their battens and rafters, a ridge pole, two tie beams with king posts
    under = lambda P: srgb("8a5236") * (.72 + .46 * vn(P[:, 0] * 2.2, P[:, 1] * 2.2, .35))[:, None]
    for ya, za, yb, zb in ((Y0 - .02, EAVE_F, RY, RIDGE), (RY, RIDGE, Y1 + .02, EAVE_B)):
        L_ = math.hypot(yb - ya, zb - za); d_ = np.array([0, (yb - ya) / L_, (zb - za) / L_]); n_ = np.array([0, d_[2], -d_[1]]); nx, ns = 26, 10
        gx, gs = np.meshgrid(np.linspace(-X - .02, X + .02, nx + 1), np.linspace(0, L_, ns + 1)); P = np.c_[gx.ravel(), ya + d_[1] * gs.ravel(), za + d_[2] * gs.ravel()]; F = np.array([t for j in range(ns) for i in range(nx) for t in ((j * (nx + 1) + i, (j + 1) * (nx + 1) + i, (j + 1) * (nx + 1) + i + 1), (j * (nx + 1) + i, (j + 1) * (nx + 1) + i + 1, j * (nx + 1) + i + 1))]); h.raw(P, F, np.tile(n_, (len(P), 1)), under(P), TILE)
        tilt = math.atan2(d_[2], d_[1])
        for s_ in np.arange(.12, L_, .29): h.box((0, ya + d_[1] * s_ + n_[1] * .015, za + d_[2] * s_ + n_[2] * .015), (2 * X, .055, .03), srgb("6b4228"), WOOD, rx=tilt, skip=("top", "left", "right"))
        for x in np.arange(-3.2, 3.3, .53): h.box((x, (ya + yb) / 2 + n_[1] * .065, (za + zb) / 2 + n_[2] * .065), (.075, L_, .10), TEAKD, WOOD, rx=tilt, cell=.5, skip=("top", "front", "back"))
    h.tube([(-X, RY, RIDGE - .17), (X, RY, RIDGE - .17)], .085, TEAKD, WOOD, 8)
    for x in (-1.15, 1.15): h.box((x, 0, 2.80), (.15, Y1 - Y0, .17), TEAK, WOOD, cell=.5, skip=("front", "back")); h.box((x, RY, 3.46), (.11, .11, 1.18), TEAK, WOOD)
    # rice-flour lines along the floor's edge, a small muggu inside the threshold
    e = .22; h.ribbon([(-X + e, Y0 + e, .004), (X - e, Y0 + e, .004), (X - e, Y1 - e, .004), (-X + e, Y1 - e, .004), (-X + e, Y0 + e, .004)], .022, WHITE, (0, 0, 1), PAINT)
    for k in range(8):
        a = k * math.pi / 4; pts = []
        for t in np.linspace(.015, .985, 20): q = .44 * (.28 + .72 * math.sin(math.pi * t) ** .85); w = (t - .5) * .78; pts.append((q * math.cos(a + w), -1.25 + q * math.sin(a + w), .005))
        h.ribbon(pts, .022, WHITE, (0, 0, 1), PAINT)
    # the lamp's niche; a shelf of brass
    h.box((.15, Y1 - .012, 1.35), (.34, .02, .44), srgb("5a3a28"), PAINT); h.lathe((.15, Y1 - .02, 1.57), [(.17, 0), (.12, .10), (0, .16)], srgb("5a3a28"), PAINT, 12, squash=(1, .06)); h.box((.15, Y1 - .07, 1.12), (.42, .14, .04), LIME, PAINT)
    h.lathe((.15, Y1 - .08, 1.145), [(0, 0), (.045, .01), (.062, .03), (.05, .026), (0, .016)], srgb("c79a3a"), BRASS, 10)
    h.box((1.72, Y1 - .15, 1.62), (1.7, .28, .05), TEAK, WOOD)
    for dx in (-.7, .7): h.box((1.72 + dx, Y1 - .13, 1.50), (.06, .22, .19), TEAKD, WOOD)
    for x, q in ((1.08, .62), (1.44, .78), (1.86, .60), (2.24, .72)): brass(h, x, Y1 - .16, 1.645, q, 14)
    for x, q in ((1.26, .36), (1.66, .34), (2.05, .38)): brass(h, x, Y1 - .10, 1.645, q, 10)
    tray(h, 2.95, Y1 - .05, 1.75, 1.45); tray(h, 2.62, Y1 - .04, 2.25, 1.45)
    # the string cot along the left wall, a rolled blanket, her trunk at its foot
    cx, cy = -2.72, .55
    for sx in (-1, 1):
        for sy in (-1, 1): h.tube([(cx + sx * .46, cy + sy * .95, 0), (cx + sx * .46, cy + sy * .95, .47)], .045, TEAK, WOOD, 8, cap=True)
        h.tube([(cx + sx * .46, cy - 1, .40), (cx + sx * .46, cy + 1, .40)], .04, TEAK, WOOD, 6); h.tube([(cx - .5, cy + sx * .95, .40), (cx + .5, cy + sx * .95, .40)], .04, TEAK, WOOD, 6)
    h.box((cx, cy, .43), (.88, 1.86, .05), (lambda P: srgb("ddcfb2") * (.9 + .2 * vn(P[:, 0], P[:, 1], .2))[:, None]), CLOTH, cell=.2, wob=.01); h.box((cx, cy - .25, .465), (.92, 1.2, .035), (lambda P: np.where(((P[:, 1] * 9) % 1 < .22)[:, None], srgb("ddcfb2"), srgb("9a4630"))), CLOTH, cell=.055, wob=.012)
    h.lathe((cx, cy + .72, .53), [(0, -.075), (.17, -.06), (.20, 0), (.17, .06), (0, .075)], srgb("e4d8bd"), CLOTH, 14, squash=(1.7, .9)); solid((cx, cy, .22), (1.02, 2.08, .45))
    tx, ty = -2.72, -1.25; h.box((tx, ty, .24), (.86, .50, .44), (lambda P: srgb("5d4a38") * (.85 + .3 * vn(P[:, 0], P[:, 2], .3))[:, None]), WOOD, cell=.2); h.box((tx, ty, .48), (.90, .54, .07), srgb("6b4d34"), WOOD, cell=.3)
    for dx in (-.28, .28): h.box((tx + dx, ty, .25), (.05, .52, .47), srgb("b08a4a"), BRASS)
    h.box((tx, ty - .262, .40), (.09, .02, .10), srgb("c79a3a"), BRASS); h.box((tx + .1, ty, .535), (.42, .30, .05), srgb("34506f"), CLOTH, wob=.012); solid((tx, ty, .3), (.95, .6, .6))
    # kitchen corner on the right: a mud stove, clay and brass, a grinding stone
    kx, ky = 2.75, 1.50; h.box((kx, ky, .15), (1.3, 1.05, .30), ochre, PAINT, cell=.2, skip=("bottom",))
    for dx in (-.32, .30):
        for a in (.5, 2.1, 3.7, 5.3): h.box((kx + dx + .15 * math.cos(a), ky + .15 * math.sin(a), .37), (.11, .10, .15), srgb("6d4431"), WALL, rz=a)
    pot(h, kx - .32, ky, .43, .62, srgb("41332a")); brass(h, kx + .30, ky, .43, .72, 14); solid((kx, ky, .4), (1.35, 1.1, .8))
    for x, y, z, s in ((3.1, .72, 0, .95), (3.08, .30, 0, .72), (3.1, .72, .50, .55)): pot(h, x, y, z, s, jit(srgb("a65632"), .1))
    solid((3.1, .52, .4), (.65, .95, .8)); h.lathe((2.35, -.95, 0), [(.23, 0), (.25, .06), (.24, .22), (.20, .24), (.13, .15), (0, .12)], STONEC * .85, STONE, 16); h.tube([(2.35, -.95, .16), (2.42, -.93, .52)], [.055, .035], STONEC * .75, STONE, 8, cap=True); cyl_solid((2.35 + ROOM[0], -.95 + ROOM[1], .2 + ROOM[2]), .27, .5, tag="room")
    ux, uy = 2.05, 1.72                                                                                              # a hanging net with a pot (utti)
    for a in (0, 2.1, 4.2): h.tube([(ux, uy, 3.05), (ux + .16 * math.cos(a), uy + .16 * math.sin(a), 2.18), (ux, uy, 1.98)], .008, srgb("c9ad78"), CLOTH, 4)
    pot(h, ux, uy, 2.0, .52, srgb("a65632"))
    # a palm mat on the floor, one rolled by the wall, a low stool, cloths on a peg rail
    h.box((.35, .55, .012), (1.75, 1.15, .012), (lambda P: srgb("c9b07a") * (.84 + .20 * ((np.floor(P[:, 0] * 14) + np.floor(P[:, 1] * 14)) % 2))[:, None]), THATCH, rz=.05, cell=.072)
    h.tube([(3.28, -.25, .02), (3.34, -.32, 1.25)], .085, srgb("c2a56c"), THATCH, 10, cap=True); h.box((1.55, .15, .10), (.46, .32, .05), TEAK, WOOD, rz=.3)
    for dx in (-.15, .15): h.box((1.55 + dx * math.cos(.3), .15 + dx * math.sin(.3), .04), (.05, .28, .08), TEAKD, WOOD, rz=.3)
    h.tube([(3.40, -.55, 1.75), (3.40, -1.75, 1.75)], .022, TEAKD, WOOD, 6)
    for y, c, brd, L in ((-.82, "b98a3e", "9a4630", .82), (-1.22, "55703f", "9a4630", 1.0), (-1.56, "e4d8bd", "34506f", .7)):
        v, cc = [], []
        for j in range(8):
            for i in range(9): u = i / 8; q = j / 7; v.append((3.36 + .025 * math.sin(u * 14 + j * .4) - .02 * q, y - .15 + .30 * u * (1 - .12 * q), 1.77 - L * q)); cc.append(srgb(brd) if q > .84 else srgb(c) * (.9 + .16 * math.sin(u * 14)))
        F = [(j * 9 + i, (j + 1) * 9 + i, (j + 1) * 9 + i + 1, j * 9 + i + 1) for j in range(7) for i in range(8)]; h.add(v, [f[::-1] for f in F], np.array(cc), CLOTH, True); h.add(v, F, np.array(cc), CLOTH, True)
    M_ = np.eye(4); M_[:3, 3] = ROOM; out.merge(h, M_)
    kept(176022827560376743486874994720185545555, 7937318808080196428804369945471644491, 0, 3596919693)


def carried():
    """Her winnowing tray, heaped with marigolds; its middle is the origin."""
    m = new("flower_tray"); v = []; n = 26
    for rr, hh in ((.02, -.028), (.10, -.026), (.145, .006), (.152, .012)): v += [(rr * 1.05 * math.cos(a), rr * .88 * math.sin(a), hh) for a in np.linspace(0, 2 * np.pi, n, endpoint=False)]
    F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(3) for i in range(n)]; c = np.array([srgb("c9a566") * (.86 + .24 * ((i // 2) % 2)) for i in range(4 * n)]); m.add(v, F, c, THATCH, True); m.add([(x, y, z - .006) for x, y, z in v], [f[::-1] for f in F], c * .8, THATCH, True)
    for k in range(26): a, q = rng.uniform(0, 6.28), .098 * math.sqrt(rng.random()); m.lathe((q * math.cos(a), q * .85 * math.sin(a), -.018 + .012 * rng.random()), [(.0, 0), (.0175, .004), (.0165, .014), (0, .018)], jit(srgb(("ee9a25", "e0701c", "f2bb3a")[k % 3]), .1), PAINT, 7)


def thatch_slope(r, y0, y1, xr, zr, xe, ze, n):
    """One side of a straw roof: a slab from ridge to eaves with loose straw laid on it."""
    d = np.array([xe - xr, ze - zr]); L = np.hypot(*d); d /= L; up = np.array([-d[1], d[0]]) * (1 if xe > xr else -1); sg = 1 if xe > xr else -1; ny = 13; ns = 7; v, c = [], []
    for j in range(ns + 1):
        for i in range(ny + 1): s = j / ns; y = y0 + (y1 - y0) * i / ny; bump = .05 * math.sin(i * 1.7 + j * 2.3) * (j > 0) + .03 * math.sin(math.pi * s); v.append((xr + d[0] * L * s + up[0] * bump, y, zr + d[1] * L * s + up[1] * bump)); c.append(srgb("a08150") * (.86 + .10 * (j % 2)))
    F = [(j * (ny + 1) + i, j * (ny + 1) + i + 1, (j + 1) * (ny + 1) + i + 1, (j + 1) * (ny + 1) + i) for j in range(ns) for i in range(ny)]; F = F if sg < 0 else [f[::-1] for f in F]; r.add(v, F, np.array(c), THATCH, True)
    u = [(x, y, z - .17) for x, y, z in v]; r.add(u, [f[::-1] for f in F], srgb("5e4a2c"), THATCH, True)
    for lay in range(9):
        t = 1 - lay / 9
        for k in range(n):
            y = rng.uniform(y0 - .05, y1 + .05); s = np.clip(t + rng.uniform(-.05, .05), .02, 1) * L; ln = rng.uniform(.46, .82); w = rng.uniform(.018, .040); h = rng.uniform(.03, .10); a = np.array([xr, zr]) + d * max(0, s - ln * .8) + up * (h + .03); b = np.array([xr, zr]) + d * (s + ln * .22) + up * h * .35; dy = rng.normal(0, .05); q = srgb("c0a067") * (.72 + .44 * rng.random()) * (1 - .10 * (lay % 2)); nn = (up[0], 0, up[1])
            r.raw([(a[0], y - w, a[1]), (b[0], y + dy, b[1]), (a[0], y + w, a[1])], [(0, 2, 1)] if sg < 0 else [(0, 1, 2)], np.tile(nn, (3, 1)), np.array([q * .86, q * 1.08, q * .86]), THATCH)
    for k in range(int(n * 2.6)):
        y = rng.uniform(y0, y1); w = rng.uniform(.006, .013); q = srgb("b3935a") * (.72 + .45 * rng.random()); x = xe + sg * rng.uniform(-.05, .05); z = ze + rng.uniform(-.06, .03); r.raw([(x, y - w, z), (x + sg * .04, y + rng.normal(0, .02), z - rng.uniform(.14, .34)), (x, y + w, z)], [(0, 2, 1)] if sg < 0 else [(0, 1, 2)], np.tile([sg * .9, 0, .25], (3, 1)), q, THATCH)


def goshala():
    """The cow shed: teak posts under a straw roof, a long clay manger on the open side, a low limewashed wall behind."""
    x0, x1, y0, y1 = GOSHALA; z = gz(5.0, -15.4) - .035; m = new("goshala"); r = new("goshala_roof"); xf, xb, xr = 4.62, 7.55, 6.1; ys = [y1, -13.62, -15.37, -17.07, y0]
    for x in (xf, xb):
        for y in ys: m.tube([(x, y, z - .1), (x + .02, y, z + 1.2), (x, y, z + 2.45)], .078, jit(TEAK, .10), WOOD, 8); m.box((x, y, z + .10), (.26, .26, .30), jit(srgb("a39684"), .08), STONE if "STONE" in globals() else WALL); cyl_solid((x, y, z + 1.0), .12, 2.2, "goshala")
        m.tube([(x, y0 - .55, z + 2.47), (x, y1 + .55, z + 2.47)], .070, TEAK, WOOD, 7, cap=True)
    for y in ys: m.tube([(xf - .75, y, z + 2.30), (xb + .75, y, z + 2.30)], .055, TEAKD, WOOD, 6, cap=True); m.tube([(xr, y, z + 2.30), (xr, y, z + 3.72)], .05, TEAKD, WOOD, 6); [m.tube([(xr, y, z + 3.72), (xe, y, z + 2.18)], .045, TEAKD, WOOD, 6) for xe in (3.62, 8.55)]
    m.tube([(xr, y0 - .7, z + 3.74), (xr, y1 + .7, z + 3.74)], .06, TEAK, WOOD, 6)
    for xe in (3.42, 8.75): thatch_slope(r, y0 - .72, y1 + .72, xr, z + 3.90, xe, z + 2.12, 150)
    for y in np.arange(y0 - .7, y1 + .7, .16): r.tube([(xr - .26, y, z + 3.80), (xr, y + .06, z + 4.00), (xr + .26, y, z + 3.80)], .055, jit(srgb("a5864f"), .14), THATCH, 5)
    for x in (xr - .13, xr + .13): r.tube([(x, y0 - .72, z + 3.97), (x, y1 + .72, z + 3.97)], .024, srgb("7a5a34"), WOOD, 5)
    # floor: worn stone slabs with straw
    for i in range(6):
        for j in range(10): a, b = (7.75 - 4.35) / 6, (y1 - y0) / 10; m.box((4.35 + a * (i + .5), y0 + b * (j + .5), z - .01 + rng.uniform(-.006, .006)), (a - .018, b - .018, .07), jit(srgb("a08e78"), .10), WALL)
    for k in range(420):
        x, y = rng.uniform(4.4, 7.4), rng.uniform(y0, y1); a = rng.uniform(0, 3.14); L = rng.uniform(.08, .22); w = .007; c = srgb("cfae68") * rng.uniform(.75, 1.15); u, v_ = np.array([math.cos(a), math.sin(a)]) * L, np.array([-math.sin(a), math.cos(a)]) * w; q = z + .032 + rng.uniform(0, .02); m.raw([(x - u[0], y - u[1], q), (x + v_[0], y + v_[1], q + .004), (x + u[0], y + u[1], q)], [(0, 2, 1), (0, 1, 2)], np.tile([0, 0, 1], (3, 1)), c, THATCH)
    # the manger: ochre clay with a white hand-drawn line, a bed of straw inside
    mx, mh = MANGER; ln = y1 - y0 + .1; cy = (y0 + y1) / 2; pl = lambda P: OCH * (.88 + .22 * vn(P[:, 0] + P[:, 1], P[:, 2], .5))[:, None]; li = lambda P: LIME * (.88 + .18 * vn(P[:, 1], P[:, 2], .5))[:, None]
    m.box((mx - .27, cy, z + mh / 2 - .05), (.10, ln, mh + .1), pl, PAINT, cell=.3); m.box((mx + .27, cy, z + mh / 2 - .08), (.10, ln, mh + .04), pl, PAINT, cell=.3); m.box((mx - .27, cy, z + mh + .02), (.15, ln + .06, .055), li, PAINT, cell=.4); m.box((mx + .27, cy, z + mh - .04), (.14, ln + .06, .05), li, PAINT, cell=.4)
    for y in (y0 - .02, y1 + .02): m.box((mx, y, z + mh / 2 - .05), (.64, .10, mh + .1), pl, PAINT)
    m.box((mx, cy, z + .16), (.46, ln - .1, .3), srgb("7a5e3e"), WALL)
    pts = [(mx - .324, y, z + .30 + .055 * math.sin((y - y0) * 7.18)) for y in np.linspace(y0 + .05, y1 - .05, 150)]; m.ribbon(pts, .020, WHITE, (-1, 0, 0), PAINT); m.ribbon([(a, b, 2 * (z + .30) - c) for a, b, c in pts], .020, WHITE, (-1, 0, 0), PAINT)
    for k in range(17):
        y = y0 + .05 + math.pi / 7.18 * (k + .5); c = (mx - .325, y, z + .30); t = np.linspace(0, 2 * np.pi, 10, endpoint=False)
        if y < y1 - .05: m.raw([c] + [(c[0], y + .026 * math.cos(u), c[2] + .026 * math.sin(u)) for u in t], [(0, 1 + (i + 1) % 10, 1 + i) for i in range(10)], np.tile([-1, 0, 0], (11, 1)), srgb("a5402c") if k % 2 else WHITE, PAINT)
    for k in range(950):
        x, y = mx + rng.uniform(-.19, .19), rng.uniform(y0 + .08, y1 - .08); a = rng.uniform(0, 6.28); L = rng.uniform(.10, .24); c = srgb("d2b46c") * rng.uniform(.70, 1.15); q = z + .31 + rng.uniform(0, .07) - 1.2 * (x - mx) ** 2; u = np.array([math.cos(a), math.sin(a)]) * L; w = .009; m.raw([(x - w, y, q), (x + u[0] * .5, y + u[1], q + rng.uniform(.0, .07)), (x + w, y, q)], [(0, 1, 2), (0, 2, 1)], np.tile([0, 0, 1], (3, 1)), c, THATCH)
    box_solid((mx, cy, .5), (.68, ln + .1, 1.4), tag="goshala")
    # behind: a low limewashed wall with an ochre foot; bamboo rails at both ends
    wx = 7.82; m.box((wx, cy, z + .62), (.24, y1 - y0 + .24, 1.44), lambda P: np.where((P[:, 2] < z + .46)[:, None], OCH, LIME) * (.88 + .18 * vn(P[:, 1], P[:, 2], .6))[:, None], PAINT, cell=.24); m.box((wx, cy, z + 1.38), (.34, y1 - y0 + .34, .08), jit(srgb("a5673f"), .06), TILE, cell=.4); box_solid((wx, cy, .7), (.30, y1 - y0 + .3, 1.8), tag="goshala")
    for y in (y0, y1):
        for h in (.55, .95, 1.32): m.tube([(xf, y, z + h), (wx, y, z + h + .02)], .034, jit(srgb("b9985a"), .10), WOOD, 6)
        box_solid(((xf + wx) / 2, y, .7), (wx - xf, .16, 1.8), tag="goshala")
    for y in ys[1:-1]: m.tube([(xf, y, z + 1.0), (6.3, y, z + .98)], .036, jit(srgb("b9985a"), .10), WOOD, 6)
    # strings of mango leaf and marigold along the open eaves
    n = 58
    for k in range(n):
        y = y0 + (y1 - y0) * (k + .5) / n; sagz = z + 2.36 - .13 * (1 - (2 * ((k + .5) / n * 4 % 1) - 1) ** 2); x = xf - .10
        if k % 3 == 1: m.lathe((x, y, sagz - .03), [(.0, 0), (.034, .012), (.034, .040), (0, .055)], jit(srgb("ee9a25"), .10), PAINT, 7)
        else: L = .17 + .03 * (k % 2); q = srgb("4c7a34") * (.85 + .35 * (k % 2)); m.raw([(x, y, sagz), (x, y - .030, sagz - L * .45), (x, y, sagz - L), (x, y + .030, sagz - L * .45)], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], np.tile([-1, 0, .2], (4, 1)), q, LEAF)
    # the cut green grass, on a mat by the path, and a stone water trough
    hx, hy = GRASS_HEAP; g = gz(hx, hy) - .035; m.lathe((hx, hy, g), [(.0, .012), (.72, .012), (.74, .0)], srgb("b08a52"), THATCH, 18)
    for k in range(1500):
        a = rng.uniform(0, 6.28); q = .62 * math.sqrt(rng.random()); h = .62 * (1 - (q / .66) ** 2) * rng.uniform(.55, 1) + .02; b = a + rng.normal(0, 1.1); L = rng.uniform(.18, .36); w = .010; x, y = hx + q * math.cos(a), hy + q * math.sin(a); c = mix_(srgb("4f7a2c"), srgb("a4c04c"), rng.random() * (.4 + h)); t = np.array([-math.sin(b), math.cos(b)]) * w
        m.raw([(x - t[0], y - t[1], g + h), (x + math.cos(b) * L, y + math.sin(b) * L, max(g + .02, g + h - L * rng.uniform(.15, .7))), (x + t[0], y + t[1], g + h)], [(0, 1, 2), (0, 2, 1)], np.tile([math.cos(a) * .5, math.sin(a) * .5, .75], (3, 1)), np.array([c * .8, c * 1.12, c * .8]), LEAF)
    cyl_solid((hx, hy, g + .3), .55, .8, "goshala")
    tx, ty = 1.5, -18.3; g = gz(tx, ty) - .035
    for dx, dy, sx, sy in ((-.33, 0, .12, 1.3), (.33, 0, .12, 1.3), (0, -.59, .78, .12), (0, .59, .78, .12)): m.box((tx + dx, ty + dy, g + .22), (sx, sy, .52), lambda P: srgb("9c9080") * (.84 + .28 * vn(P[:, 0] + P[:, 1], P[:, 2], .3))[:, None], WALL, cell=.2)
    m.box((tx, ty, g + .36), (.56, 1.08, .02), srgb("5f7f86"), PAINT); m.box((tx, ty, g + .1), (.6, 1.1, .3), srgb("6a6258"), WALL); box_solid((tx, ty, .4), (.8, 1.34, 1.0), tag="goshala")
    pot(m, 1.25, -17.25, gz(1.25, -17.25) - .035, .85, jit(srgb("a65632"), .1)); cyl_solid((1.25, -17.25, .3), .28, .7)
    muggu(m, 1.9, -14.95, .78)
    b = new("grass_bundle")                                                                              # an armful, tied; its middle is the origin
    for k in range(230):
        a = rng.uniform(0, 6.28); q = .085 * math.sqrt(rng.random()); sd = 1 if k % 3 else -1; L = rng.uniform(.26, .44) if sd > 0 else rng.uniform(.14, .24); sp = q * rng.uniform(1.2, 2.6); w = .008; c = mix_(srgb("4f7a2c"), srgb("a9c552"), rng.random()); y, z_ = q * math.cos(a), q * math.sin(a) * .8; b.raw([(0, y - w, z_), (sd * L, y + math.cos(a) * sp + rng.normal(0, .02), z_ + math.sin(a) * sp - .05 * (L / .4) ** 2), (0, y + w, z_)], [(0, 1, 2), (0, 2, 1)], np.tile([0, math.cos(a), max(.3, math.sin(a))], (3, 1)), np.array([c * .8, c * 1.12, c * .8]), LEAF)
    b.tube([(.01 * math.sin(t * 3), .088 * math.cos(t), .074 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 15)], .010, srgb("b9985a"), THATCH, 5)


mix_ = lambda a, b, t: np.asarray(a) * (1 - t) + np.asarray(b) * t


def shades():
    """What the two roofs cast on the ground: plain shapes, unseen themselves, far lighter than the tiles and straw."""
    m = new("roof_shade"); x0, x1 = -4.4, 4.4
    for a, b in (((3.9, 5.0), (1.5, 3.6)), ((1.5, 3.6), (-.8, 2.8)), ((3.9, 5.0), (6.9, 3.05))):
        q = [(x0, *a), (x1, *a), (x1, *b), (x0, *b)]; m.add(q, [(0, 1, 2, 3)], TEAKD, WOOD); m.add(q, [(3, 2, 1, 0)], TEAKD, WOOD)
    gy0, gy1 = GOSHALA[2] - .7, GOSHALA[3] + .7
    for xe in (3.42, 8.75): q = [(6.1, gy0, 3.86), (6.1, gy1, 3.86), (xe, gy1, 2.08), (xe, gy0, 2.08)]; m.add(q, [(0, 1, 2, 3)], TEAKD, WOOD); m.add(q, [(3, 2, 1, 0)], TEAKD, WOOD)
    x, y = HUT; m.lathe((x, y, gz(x, y)), [(3.55, 1.72), (3.45, 1.98), (.1, 5.3)], TEAKD, WOOD, 18); m.lathe((x, y, gz(x, y)), [(.1, 5.2), (3.55, 1.70)], TEAKD, WOOD, 18)


for f in (ground, house, hut, yard, well, land, lotus, plants, planting, home, carried, goshala, shades): f()
import square; square.build(sys.modules[__name__])
grid = M.pop("_ground_grid")


# ================================================================ soft contact shading, baked into the vertices
def bake():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 48; sc.cycles.device = "CPU"
    w = bpy.data.worlds.new("w"); sc.world = w; w.light_settings.distance = 1.6
    def obj(name, a, attr=True):
        me = bpy.data.meshes.new(name); me.vertices.add(len(a["p"])); me.vertices.foreach_set("co", a["p"].ravel()); f = a["f"]; me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.ravel()); me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, f.size, 3)); me.polygons.foreach_set("loop_total", np.full(len(f), 3)); me.update(); me.validate()
        me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool)); me.normals_split_custom_set_from_vertices(a["n"].tolist())
        if attr: at = me.color_attributes.new("AO", "FLOAT_COLOR", "POINT"); me.color_attributes.active_color = at
        o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o
    names = ["ground", "ground_north", *square.SHADED, "house", "house_roof", "home", "hut", "hut_roof", "goshala", "goshala_roof", "yard", "well", "seats", "field", "straw", "fence", "tulasi_plant"]; objs = {n: obj(n, ARR[n]) for n in names}
    mat = bpy.data.materials.new("m")
    for o in objs.values(): o.data.materials.append(mat)
    for n in ("neem_a", "neem_b", "coconut", "banana", "shrub_red", "shrub_pink", "shrub_yellow", "shrub_green"):       # they shade the ground beneath them
        a = ARR[n]; base = obj("_" + n, a, False)
        for x, y, z, yaw, s in PLACE.get(n, []):
            if not (-24 < x < 28 and -22 < y < 62): continue
            o = bpy.data.objects.new("i", base.data); o.location = (x, y, z); o.rotation_euler = (0, 0, yaw); o.scale = (s, s, s); sc.collection.objects.link(o)
        bpy.data.objects.remove(base)
    for n, o in objs.items():
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS"); at = o.data.color_attributes["AO"]; q = np.empty(len(at.data) * 4, np.float32); at.data.foreach_get("color", q); raw = np.clip(q.reshape(-1, 4)[:, 0], 0, 1); ARR[n]["ao"] = 1 - (1 - raw) * .62; print("AO", n, len(at.data), round(float(ARR[n]["ao"].mean()), 3), flush=True)


ARR = {n: m.arrays() for n, m in M.items()}
if "--fast" not in sys.argv: bake()
# plants: shade by depth inside their own mass
for n, a in ARR.items():
    if "ao" not in a:
        a["ao"] = np.ones(len(a["p"]))
        if n.startswith(("neem", "shrub", "marigold", "banyan", "tree_mid")): z = a["p"][:, 2]; a["ao"] = np.where(a["m"] == LEAF, .62 + .38 * sstep(z.min() + (z.max() - z.min()) * (.45 if n.startswith(("neem", "banyan", "tree_mid")) else .05), z.max(), z), 1.0)
blob_ = bytearray(); meta = dict(meshes={}, place={}, solids=COL, layout=dict(bounds=(*BOUNDS[:3], NORTH), houses=HOUSES, sheet_z=gz(*HOUSES['sheet'][:2]) - .035, tree=TREE, pond=POND, hut=HUT, well=WELL, tulasi=TULASI, cot=COT, water_z=WATER_Z, seats=[dict(id=i, x=x, y=y, z=gz(x, y), face=f, height=h) for i, x, y, f, h in SEATS]))


def dump(arr, t): o = len(blob_); blob_.extend(np.ascontiguousarray(arr, t).tobytes()); return o


for n, a in ARR.items():
    p = a["p"]; P = np.c_[p[:, 0], p[:, 2], -p[:, 1]]; N = np.c_[a["n"][:, 0], a["n"][:, 2], -a["n"][:, 1]]; N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    lin = np.clip(a["c"], 0, 1); s = np.where(lin <= .0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - .055) if not n.startswith("ground") else lin
    c = np.c_[s, a["ao"]]; f = a["f"][:, [0, 2, 1]]                                   # Godot winds the other way
    meta["meshes"][n] = dict(v=len(P), t=len(f), p=dump(P, "<f4"), n=dump(N, "<f4"), c=dump(np.clip(c * 255 + .5, 0, 255), "u1"), uv=dump(np.c_[a["m"], a["w"]], "<f4"), i=dump(f, "<i4"))
for n, L in PLACE.items(): q = np.array(L); meta["place"][n] = dict(count=len(q), o=dump(np.c_[q[:, 0], q[:, 2], -q[:, 1], q[:, 3], q[:, 4]], "<f4"))
z = grid.pop("z"); meta["grid"] = dict(grid, o=dump(z, "<f4"))
open(os.path.join(OUT, "village.bin"), "wb").write(blob_); json.dump(meta, open(os.path.join(OUT, "village.json"), "w"))
tot = 0
for n, a in ARR.items(): k = len(PLACE.get(n, [])); tot += len(a["f"]) * max(1, k); print(f"{n:14s} tris {len(a['f']):7d}  x{k}")
print("all triangles", tot, "bin MB", round(len(blob_) / 1e6, 1), "solids", len(COL))
