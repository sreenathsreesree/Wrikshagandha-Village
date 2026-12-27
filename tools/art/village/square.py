"""The village square: a banyan on a round stone platform, four different houses
about it, a bullock cart, and the road going on. Called last by build_village.py,
so nothing that was planted before it moves. Original work, all of it code; the
house of the founder's own sheet is made in sheet_house/ and only gets its
solid shapes here."""
import math
import numpy as np
from kit import *
from layout import *

SHADED = ["midde", "midde_roof", "weaver", "weaver_roof", "potter", "potter_roof", "platform", "square_things", "banyan_wood"]
B = None                                                 # build_village, which calls build()
MUD, TEAK, TEAKD, LIME, WHITE = srgb("b98a5e"), srgb("7a4a2a"), srgb("4d2d1b"), srgb("efe3cb"), srgb("f6f1e4")
STONEC = srgb("9b8f80")
NEELI, NEELID, OXIDE, GREEN = srgb("6f9fae"), srgb("3f6f86"), srgb("8f4632"), srgb("3f6f5a")


def tone(c, s=.6, lo=.88, k=.24):
    """A painted colour that is never quite even."""
    c = np.asarray(c, float); return lambda P: c * (lo + k * vn(P[:, 0] + P[:, 1] * 1.3, P[:, 2], s))[:, None]


def washed(c):
    """Limewash: rain-darkened towards the foot."""
    c = np.asarray(c, float)
    def f(P):
        q = c * (.90 + .16 * vn(P[:, 0] + P[:, 1] * 1.7, P[:, 2], .9))[:, None]
        return q * (1 - .16 * sstep(1.7, .7, P[:, 2] + .5 * (vn(P[:, 0] + P[:, 1], P[:, 2] * .4, .5) - .5))[:, None] * np.array([.8, 1.0, 1.2]))
    return f


class House:
    """Built facing south round its own middle, then turned to its place."""
    def __init__(s, name):
        s.name = name; x, y, t, _ = HOUSES[name]; s.a = math.radians(t); s.at = np.array([x, y, B.gz(x, y) - .035]); s.h = Mesh(); s.r = Mesh()
        s.R = rot(s.a); s.T = np.eye(4); s.T[:3, :3] = s.R; s.T[:3, 3] = s.at

    def world(s, p): return s.R @ np.array(p, float) + s.at
    def box(s, c, d, rz=0, rx=0): B.box_solid(s.world(c), d, rz=rz + s.a, rx=rx, tag=s.name)
    def cyl(s, c, r, h): B.cyl_solid(s.world(c), r, h, tag=s.name)
    def put(me, n, x, y, **k): q = me.world((x, y, 0)); B.put(n, q[0], q[1], **k)

    def done(s, roof=True):
        B.new(s.name).merge(s.h, s.T)
        if roof: B.new(s.name + "_roof").merge(s.r, s.T)


def wall(m, a, b, z0, z1, col, holes=(), th=.18):
    """An upright wall from a to b (seen from its right hand side when walking a -> b), with openings (t0, t1, z0, z1)."""
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); ang = math.atan2(*(b - a)[::-1]); u = (b - a) / L
    def piece(t0, t1, q0, q1):
        if t1 - t0 > 1e-6 and q1 - q0 > 1e-6: c = a + u * (t0 + t1) / 2; m.box((c[0], c[1], (q0 + q1) / 2), (t1 - t0, th, q1 - q0), col, WALL, rz=ang, cell=.34, skip=("bottom",))
    x = 0
    for t0, t1, q0, q1 in sorted(holes): piece(x, t0, z0, z1); piece(t0, t1, z0, q0); piece(t0, t1, q1, z1); x = t1
    piece(x, L, z0, z1)


def window(m, x, y, z0, z1, w, frame=TEAK, shutter=None, rz=0):
    """Barred, with shutters folded back; out of the wall at (x, y), looking -y before turning."""
    R = rot(rz); at = lambda u, v, z: tuple(R @ np.array([u, v, 0]) + [x, y, z]); bx = lambda u, v, z, d, c: m.box(at(u, v, z), d, c, WOOD, rz=rz)
    bx(0, .02, (z0 + z1) / 2, (w, .03, z1 - z0), srgb("241810")); bx(0, -.02, z1 + .04, (w + .16, .16, .09), frame); bx(0, -.05, z0 - .04, (w + .2, .22, .07), frame)
    for sg in (-1, 1): bx(sg * (w / 2 + .03), -.02, (z0 + z1) / 2, (.07, .14, z1 - z0), frame)
    for u in np.linspace(-w / 2, w / 2, 7)[1:-1]: bx(u, -.03, (z0 + z1) / 2, (.026, .026, z1 - z0), TEAKD)
    if shutter is not None:
        for sg in (-1, 1):
            bx(sg * (w / 2 + .08 + w / 4), -.11, (z0 + z1) / 2, (w / 2, .03, z1 - z0), shutter)
            for z in (z0 + .12, (z0 + z1) / 2, z1 - .12): bx(sg * (w / 2 + .08 + w / 4), -.13, z, (w / 2 - .05, .02, .05), shutter * .7)


def door(m, y, z, w, h, col, x=0.0):
    m.box((x, y + .03, z + h / 2), (w, .05, h), srgb("20140c"), WOOD)
    for sg in (-1, 1):
        m.box((x + sg * w / 4, y - .01, z + h / 2), (w / 2 - .02, .05, h), jit(col, .05), WOOD, cell=.4)
        for q in (.18, .5, .82): m.box((x + sg * w / 4, y - .045, z + h * q), (w / 2 - .16, .025, h * .22), np.asarray(col) * .72, WOOD)
        m.box((x + sg * (w / 2 + .06), y - .03, z + h / 2), (.12, .18, h), TEAKD, WOOD)
    m.box((x, y - .03, z + h + .07), (w + .36, .20, .15), TEAKD, WOOD); m.box((x, y - .09, z + .03), (w + .1, .16, .06), srgb("e0a92e"), PAINT)
    for u in np.linspace(-w / 2 + .1, w / 2 - .1, 6): m.box((x + u, y - .172, z + .035), (.04, .012, .035), srgb("b3202a"), PAINT)
    for i, u in enumerate(np.linspace(-w / 2 - .1, w / 2 + .1, 13)):                                              # mango leaves over it
        q = z + h + .02 - .09 * math.sin(math.pi * i / 12); m.add([(x + u - .045, y - .17, q), (x + u - .05, y - .19, q - .13), (x + u, y - .20, q - .26), (x + u + .05, y - .19, q - .13), (x + u + .045, y - .17, q)], [(0, 1, 2, 3, 4)], jit(srgb("4c7a2e"), .2), PAINT)
        if i % 2 == 0: m.lathe((x + u, y - .20, q - .03), [(0, -.04), (.04, 0), (0, .04)], srgb("ef8f1c"), PAINT, 6)


def tiles(r, p0, p1, x0, x1, base="ab6847", pitch=.262, course=.40, sag_=.06):
    """Country tiles from ridge p0 to eave p1 (y, z), course by course."""
    p0, p1 = np.array(p0, float), np.array(p1, float); L = np.linalg.norm(p1 - p0); d = (p1 - p0) / L; nr = np.array([-d[1], d[0]]); nr = nr if nr[1] > 0 else -nr; cn = int(round(L / course)); seg = 4; up = d[0] < 0
    for c in range(cn):
        for x in np.arange(x0 + pitch / 2, x1, pitch):
            s0 = L * c / cn; s1 = s0 + L / cn * 1.20; jx = rng.normal(0, .010); lift = rng.normal(0, .009); sag = -sag_ * math.sin(math.pi * (x - x0) / (x1 - x0)); v = []
            for s_, r_, dz in ((s0, .128, .0), (s1, .145, .04)):
                q = p0 + d * s_
                for i in range(seg): t = math.pi * i / (seg - 1); k = r_ * math.sin(t) * .78 + dz + lift; v.append((x + jx + r_ * math.cos(t), q[0] + nr[0] * k, q[1] + nr[1] * k + sag))
            cc = srgb(base) * (.70 + .62 * float(vn(x, c * .5 + p0[0], 1.6))) * (1 + rng.uniform(-.14, .14)); a = rng.random(); cc = srgb("7b5a44") if a < .07 else srgb("d08a5a") if a > .95 else cc
            r.add(v, [((i, i + 1, seg + i + 1, seg + i) if up else (i, seg + i, seg + i + 1, i + 1)) for i in range(seg - 1)], cc * np.r_[np.full(seg, .80), np.full(seg, 1.06)][:, None], TILE, True)
    q = [(x, y, z - .06) for x, (y, z) in ((x0 - .05, p0), (x1 + .05, p0), (x1 + .05, p1), (x0 - .05, p1))]; r.add(q, [(0, 1, 2, 3)], srgb("5a3a26"), WOOD); r.add(q, [(0, 3, 2, 1)], srgb("4a2f1e"), WOOD)


def plinth(m, x0, x1, y0, y1, h, top, courses=2):
    """Dressed stone all the way round, a red-oxide floor on it."""
    for (ax, ay, bx, by) in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
        L = math.hypot(bx - ax, by - ay); n = max(1, int(L / .68)); ang = math.atan2(by - ay, bx - ax)
        for k in range(courses):
            for i in range(n): t = (i + .5 + .25 * (k % 2)) / n; t = min(t, 1 - .5 / n); m.box((ax + (bx - ax) * t, ay + (by - ay) * t, h * (k + .5) / courses - .03), (L / n * .97, .24, h / courses * .95), jit(STONEC, .16), STONE, rz=ang + rng.uniform(-.015, .015), wob=.012, cell=.4, skip=("bottom",))
    m.box(((x0 + x1) / 2, (y0 + y1) / 2, h - .02), (x1 - x0 + .2, y1 - y0 + .2, .07), top, PAINT, cell=.4, skip=("bottom",))


def post(m, x, y, z, h, col=TEAK, s=1.0):
    """A turned teak pillar on a stone foot, with a bracket."""
    m.box((x, y, z + .13), (.36 * s, .36 * s, .26), jit(srgb("8d8173"), .06), STONE, taper=.86, wob=.008, cell=.2, skip=("bottom",)); k = h - .26
    m.lathe((x, y, z + .26), [(a * s, b * k) for a, b in ((.12, 0), (.155, .045), (.11, .09), (.115, .48), (.14, .54), (.105, .60), (.10, .90), (.155, .96), (.155, 1.0))], jit(col, .08), WOOD, 10); m.box((x, y, z + h - .06), (.66 * s, .16, .12), TEAKD, WOOD)


def rosettes(m, x0, x1, y, z, col=WHITE, step=.46, s=1.0):
    """The white hand-painted border on a wall looking -y."""
    for zz in (z - .17 * s, z + .17 * s): m.ribbon([(x0, y, zz), ((x0 + x1) / 2, y, zz), (x1, y, zz)], .026, col, (0, -1, 0), PAINT)
    for x in np.arange(x0 + step / 2, x1 - .05, step):
        for k in range(4): a = k * math.pi / 2 + math.pi / 4; dx, dz = math.cos(a) * .10 * s, math.sin(a) * .10 * s; m.raw([(x + dx * .2, y, z + dz * .2), (x + dx * .75 + dz * .32, y, z + dz * .75 - dx * .32), (x + dx * 1.2, y, z + dz * 1.2), (x + dx * .75 - dz * .32, y, z + dz * .75 + dx * .32)], [(0, 1, 2), (0, 2, 3)], np.tile([0, -1, 0], (4, 1)), col, PAINT)


LIGHT_POT = [(.0, 0), (.16, .0), (.262, .10), (.3, .23), (.262, .36), (.150, .445), (.125, .485), (.178, .54), (.14, .54), (.1, .46)]


def lightpot(m, x, y, z, s, c, seg=11):
    """One of many: the same pot as the others, in a third of the triangles."""
    n = len(LIGHT_POT); m.lathe((x, y, z), [(a * s, b * s) for a, b in LIGHT_POT], None, CLAY, seg, [np.array(c) * (.80 + .20 * min(1, b / .10)) * (.5 if k > n - 3 else 1) for k, (a, b) in enumerate(LIGHT_POT)])


def dado(m, x0, x1, y, z0, z1, col): m.box(((x0 + x1) / 2, y, (z0 + z1) / 2), (x1 - x0, .03, z1 - z0), tone(col, .5), PAINT, cell=.4, skip=("bottom", "back"))


# ================================================================ the four houses
def sheet():
    """The founder's own house: its model comes from sheet_house/; here is only what stops the feet."""
    h = House("sheet"); h.box((0, 0, .38), (8.6, 7.1, .86)); h.box((0, -4.02, .28), (2.4, 1.62, .34), rx=math.atan2(.80, 1.5))
    for c, d in (((-3.58, .875, 2.2), (.26, 4.9, 3.0)), ((3.58, .875, 2.2), (.26, 4.9, 3.0)), ((0, 3.18, 2.2), (7.4, .26, 3.0)), ((0, -1.43, 2.2), (7.4, .26, 3.0)), ((4.98, 1.75, 1.0), (1.34, 2.2, 2.2)), ((-2.45, -1.97, 1.05), (1.5, .45, .6))): h.box(c, d)
    for x in (-3.95, -1.26, 1.26, 3.95): h.cyl((x, -3.29, 1.8), .20, 2.4)
    for x, y, r in ((-3.05, -4.1, .42), (-2.38, -4.17, .30), (2.35, -4.07, .34)): h.cyl((x, y, .4), r, 1.0)
    m = Mesh(); M_ = B.new("sheet_yard"); q = h.world((0, -6.6, 0)); B.muggu(M_, q[0], q[1], .66)
    for x in (-4.4, -3.9, 3.7, 4.2, 4.7): h.put("marigold", x, -4.25 - .1 * (x % 1), s=1.0)
    h.put("shrub_red", 6.3, -2.8, s=.95); h.put("shrub_pink", -5.6, -2.0, s=1.0); h.put("shrub_yellow", -5.7, .6, s=.9)


def midde():
    """A flat-roofed terrace house (midde illu) in white and indigo: an upper room, and a stair outside that can be climbed."""
    H = House("midde"); h, r = H.h, H.r; F, T = .45, 3.42; X0, X1, Y0, Y1 = -3.7, 3.7, -1.5, 3.5; w = washed(srgb("f1ead8"))
    plinth(h, X0 - .1, X1 + .1, Y0 - 1.55, Y1 + .1, F, tone(srgb("8d4d3a"), .9)); h.box((0, Y0 - 1.95, F * .33), (2.3, .42, F * .62), jit(srgb("a89a88"), .06), STONE, wob=.012, cell=.3); h.box((0, Y0 - 1.72, F * .55), (2.1, .3, F * .8), jit(srgb("a89a88"), .06), STONE, wob=.012, cell=.3)
    wall(h, (X0, Y0), (X1, Y0), F, T, w); wall(h, (X1, Y0), (X1, Y1), F, T, w); wall(h, (X1, Y1), (X0, Y1), F, T, w); wall(h, (X0, Y1), (X0, Y0), F, T, w)
    y = Y0 - .10; dado(h, X0 - .08, -.72, y, F, 1.30, NEELI); dado(h, .72, X1 + .08, y, F, 1.30, NEELI); rosettes(h, X0 - .05, -.78, y - .02, 1.08); rosettes(h, .78, X1 + .05, y - .02, 1.08)
    for sx in (-1, 1): h.box((sx * (X1 + .10), 1.0, (F + 1.30) / 2), (.03, 5.1, 1.30 - F), tone(NEELI, .5), PAINT, cell=.5, skip=("bottom",))
    h.box((0, Y1 + .10, (F + 1.30) / 2), (7.5, .03, 1.30 - F), tone(NEELI, .5), PAINT, cell=.6, skip=("bottom",)); door(h, y, F, 1.2, 2.12, srgb("3f7f78"))
    for x in (-2.35, 2.35): window(h, x, y, 1.62, 2.58, .92, NEELID, srgb("3f7f78"))
    for x in (-1.12, 1.12):                                                                                          # lamp niches beside the door
        h.box((x, y - .005, 1.72), (.26, .03, .30), srgb("3a2a22"), PAINT); h.lathe((x, y - .02, 1.87), [(.13, -.01), (.10, .06), (.03, .12), (0, .13)], srgb("3a2a22"), PAINT, 8, squash=(1, .2)); h.lathe((x, y - .06, 1.575), [(.0, 0), (.05, .01), (.06, .04)], srgb("a65632"), CLAY, 8)
    # the porch: a small tiled awning on two posts
    for x in (-1.75, 1.75): post(h, x, Y0 - 1.30, F, 2.02, NEELID, .82); H.cyl((x, Y0 - 1.30, 1.5), .17, 2.2)
    h.box((0, Y0 - 1.30, F + 2.09), (4.3, .16, .14), TEAK, WOOD, cell=.8); tiles(r, (Y0 - .08, 3.12), (Y0 - 1.95, 2.42), -2.25, 2.25, sag_=.03)
    for sx in (-1, 1): h.box((sx * 2.6, Y0 - .62, F + .20), (1.5, .52, .40), tone(srgb("8d4d3a"), .7), PAINT, cell=.3, skip=("bottom",))       # built-in seats
    # the terrace: edge band, parapet with a row of openings, waterspouts
    h.box((0, 1.0, T + .02), (7.95, 5.55, .13), tone(LIME * .93), WALL, cell=.5); h.box((0, 1.0, T + .10), (7.5, 5.1, .05), tone(srgb("b58a68"), .8), PAINT, cell=.5, skip=("bottom",)); PT = T + .74; gap = (2.20, 3.5)                       # the stair arrives through the gap
    def parapet(a, b):
        a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); n = max(2, int(L / .62)); ang = math.atan2(*(b - a)[::-1]); mid = (a + b) / 2
        r.box((*mid, T + .17), (L, .15, .20), w, WALL, rz=ang, cell=.6); r.box((*mid, PT - .04), (L + .1, .21, .10), tone(NEELI, .5), PAINT, rz=ang, cell=.6)
        for i in range(n + 1): r.box((*(a + (b - a) * i / n), T + .46), (.17, .15, .42), w, WALL, rz=ang)
        H.box((*mid, T + .55), (L + .1, .22, 1.3), rz=ang)
    parapet((X0, Y0), (.55, Y0)); parapet((X1, Y0), (.55, Y0)); parapet((X1, Y0), (X1, .0)); parapet((X0, Y1), (.45, Y1)); parapet((X0, Y0), (X0, gap[0]))
    for x in (-2.8, -.4): h.box((x, Y0 - .32, T - .06), (.10, .42, .08), jit(STONEC, .1), STONE)
    # the upper room
    u0, u1, v0, v1, U = .45, X1, .10, Y1, T + 2.45; wall(r, (u0, v0), (u1, v0), T + .1, U, w); wall(r, (u1, v0), (u1, v1), T + .1, U, w); wall(r, (u1, v1), (u0, v1), T + .1, U, w); wall(r, (u0, v1), (u0, v0), T + .1, U, w)
    dado(r, u0 - .08, u1 + .08, v0 - .10, T + .12, T + .62, NEELI); door(r, v0 - .10, T + .12, .86, 1.82, srgb("3f7f78"), x=1.25); window(r, 2.75, v0 - .10, T + .95, T + 1.72, .7, NEELID, None); window(r, u0 - .10, 1.8, T + .95, T + 1.72, .8, NEELID, None, rz=-math.pi / 2)
    r.box(((u0 + u1) / 2, (v0 + v1) / 2, U + .05), (u1 - u0 + .5, v1 - v0 + .5, .13), tone(LIME * .93), WALL, cell=.5); r.box(((u0 + u1) / 2, (v0 + v1) / 2, U + .15), (u1 - u0 + .3, v1 - v0 + .3, .12), tone(NEELI, .5), PAINT, cell=.6)
    # the stair: whitewashed masonry along the west wall
    n = 14; sy0, sy1 = Y0 - 1.3, Y1 - 1.15; dy = (sy1 - sy0) / n
    for k in range(n): z = (T + .12) * (k + 1) / n; h.box((X0 - .56, sy0 + dy * (k + .5) + .0, z / 2), (.92, dy, z), w, WALL, cell=.5, skip=("bottom",)); h.box((X0 - .56, sy0 + dy * (k + .5) - .02, z + .012), (.94, dy + .03, .035), jit(srgb("9d5a44"), .05), PAINT)
    h.box((X0 - .56, (sy1 + Y1) / 2 + .03, (T + .12) / 2), (.92, Y1 - sy1 + .1, T + .12), w, WALL, cell=.5, skip=("bottom",)); h.box((X0 - .56, (sy1 + Y1) / 2 + .02, T + .135), (.96, Y1 - sy1 + .14, .04), jit(srgb("9d5a44"), .05), PAINT)
    for t0, t1 in ((0, .5), (.5, 1)):                                                                                  # its outer edge, a low sloping wall
        a, b = (sy0 + (sy1 - sy0) * t for t in (t0, t1)); za, zb = ((T + .12) * t for t in (t0, t1)); q = [(X0 - 1.10, a, za + .18), (X0 - 1.10, b, zb + .18), (X0 - 1.10, b, zb + .74), (X0 - 1.10, a, za + .74)]
        q2 = [(x + .13, yy, z) for x, yy, z in q]; r.add(q + q2, [(0, 3, 2, 1), (4, 5, 6, 7), (3, 7, 6, 2), (0, 1, 5, 4), (0, 4, 7, 3), (1, 2, 6, 5)], srgb("ece4d0"), WALL)
    r.box((X0 - 1.035, (sy1 + Y1) / 2, T + .46), (.13, Y1 - sy1 + .1, .60), w, WALL); r.box((X0 - .56, Y1 + .03, T + .46), (1.08, .13, .60), w, WALL)
    # what the feet meet: one slope that runs a few centimetres over the landing (its upright face would stop them), and the landing level with the terrace
    rise, run = T + .125, sy1 - sy0; a = math.atan2(rise, run); L = math.hypot(rise, run); H.box((X0 - .56, (sy0 + sy1) / 2 + .10 * math.sin(a) - .045 * math.cos(a), rise / 2 - .10 * math.cos(a) - .045 * math.sin(a)), (.92, L + .21, .2), rx=a)
    H.box((X0 - .56, (sy1 + Y1 + .12) / 2, rise - .15), (.92, Y1 + .02 - sy1, .30)); H.box((X0 - .56, Y1 - .9, 1.1), (.86, 1.6, 2.0)); H.box((X0 - .56, Y1 + .07, T + .6), (1.1, .16, 1.6))
    H.box((X0 - 1.06, (sy0 + sy1) / 2, rise / 2 + .55), (.12, L, 1.0), rx=a); H.box((X0 - 1.06, (sy1 + Y1) / 2, T + .6), (.12, Y1 - sy1 + .2, 1.6))
    H.box((0, 1.0, 1.70), (7.6, 5.2, 3.44)); H.box((0, 1.0, T + .02), (7.7, 5.3, .21)); H.box(((u0 + u1) / 2, (v0 + v1) / 2, T + 1.2), (u1 - u0 + .2, v1 - v0 + .2, 2.4))
    H.box((0, Y0 - .72, .18), (7.6, 1.66, .56)); H.box((0, Y0 - 1.95, .10), (2.3, 1.1, .24), rx=math.atan2(.45, .95))
    # on the terrace: chillies drying on a cloth, a pot, a rolled mat, a string bed's worth of quiet
    h2 = r; z = T + .13; h2.box((-1.75, .55, z + .01), (2.5, 1.9, .02), srgb("d9cba8"), CLOTH)
    for k in range(420):
        x, y_, a = rng.uniform(-2.85, -.65), rng.uniform(-.25, 1.35), rng.uniform(0, 6.28); L_ = rng.uniform(.05, .09); u = np.array([math.cos(a), math.sin(a)]) * L_; v = np.array([-math.sin(a), math.cos(a)]) * .013; c = jit(srgb("b3241a" if k % 5 else "7c1a14"), .2); zz = z + .035 + rng.uniform(0, .03); h2.raw([(x - u[0], y_ - u[1], zz), (x + v[0], y_ + v[1], zz + .012), (x + u[0], y_ + u[1], zz), (x - v[0], y_ - v[1], zz + .012)], [(0, 3, 1), (1, 3, 2)], np.tile([0, 0, 1], (4, 1)), c, PAINT)
    B.pot(h2, -3.2, -.95, z, .85, jit(srgb("a65632"), .1)); B.pot(h2, -2.75, -1.1, z, .6, jit(srgb("a65632"), .1)); h2.tube([(-.2, 2.9, z + .1), (-1.7, 3.05, z + .1)], .10, srgb("c2a062"), THATCH, 9, cap=True)
    # by the wall: pots, a brass vessel
    for x, yy, s in ((3.25, -2.55, 1.0), (2.75, -2.75, .7)): B.pot(h, x, yy, F, s, jit(srgb("a65632"), .12)); H.cyl((x, yy, F + .3), .28 * s, .7)
    B.brass(h, -3.2, -2.6, F); H.cyl((-3.2, -2.6, F + .2), .2, .5)
    for x in (-1.6, -2.1, 1.6, 2.1, 2.6): H.put("marigold", x, -3.35, s=.95)
    H.put("shrub_yellow", 4.75, -1.6, s=1.0); H.put("shrub_red", 4.8, .9, s=.9); H.put("banana", 5.1, 3.4, s=1.0); H.put("banana", 5.8, 2.6, s=.9)
    H.done()


def hank(m, x, y, z, col, s=1.0):
    """Dyed yarn hung over a pole."""
    for k in range(7):
        q = (k - 3) * .018 * s; c = jit(col, .13); m.tube([(x + q, y - .05, z - .02), (x + q * 1.1, y - .07 - .01 * (k % 2), z - .3 * s), (x + q * .9, y - .05, z - .60 * s), (x + q * .7, y + .0, z - .68 * s), (x + q * .9, y + .05, z - .58 * s), (x + q * 1.1, y + .07, z - .3 * s), (x + q, y + .05, z - .02), (x + q, y, z + .035), (x + q, y - .05, z - .02)], .017 * s, c, CLOTH, 4)


def weaver():
    """A weaver's long tiled house: sky-blue lime, a pit loom on the verandah, dyed yarn drying in front."""
    H = House("weaver"); h, r = H.h, H.r; F = .42; X, Y0, Y1 = 3.45, -.7, 3.2; w = washed(srgb("a9c9c4")); T = 2.95
    plinth(h, -X - .15, X + .15, -2.75, Y1 + .15, F, tone(srgb("8d4d3a"), .9)); h.box((0, -3.12, .13), (2.0, .4, .26), jit(srgb("a89a88"), .06), STONE, wob=.012, cell=.3)
    wall(h, (-X, Y0), (X, Y0), F, T, w); wall(h, (X, Y0), (X, Y1), F, T, w); wall(h, (X, Y1), (-X, Y1), F, T, w); wall(h, (-X, Y1), (-X, Y0), F, T, w); ry, rz, eb = 1.25, 4.70, (Y1 + .65, 2.92); ef = (-3.15, 2.42)
    for sx in (-1, 1): q = [(sx * (X + .085), Y0 - .08, T), (sx * (X + .085), Y1 + .08, T), (sx * (X + .085), ry, rz - .16)]; h.add(q, [(0, 1, 2) if sx > 0 else (0, 2, 1)], srgb("9dbdb8"), WALL); h.box((sx * (X + .10), ry, T + .55), (.05, .5, .42), srgb("2c1d14"), WOOD); [h.box((sx * (X + .12), ry + u, T + .55), (.05, .04, .42), TEAK, WOOD) for u in (-.25, -.08, .08, .25)]
    y = Y0 - .10; dado(h, -X - .08, -.62, y, F, 1.22, OXIDE); dado(h, .62, X + .08, y, F, 1.22, OXIDE); rosettes(h, -X - .05, -.70, y - .02, 1.0); rosettes(h, .70, X + .05, y - .02, 1.0)
    for sx in (-1, 1): h.box((sx * (X + .10), (Y0 + Y1) / 2, (F + 1.22) / 2), (.03, Y1 - Y0 + .15, 1.22 - F), tone(OXIDE, .5), PAINT, cell=.5, skip=("bottom",))
    h.box((0, Y1 + .10, (F + 1.22) / 2), (2 * X + .16, .03, 1.22 - F), tone(OXIDE, .5), PAINT, cell=.6, skip=("bottom",))
    door(h, y, F, 1.05, 2.0, srgb("8a5530")); window(h, 2.15, y, 1.5, 2.4, .9, TEAK, None); window(h, -2.15, y, 1.5, 2.4, .9, TEAK, None); window(h, X + .10, 1.2, 1.5, 2.35, .85, TEAK, None, rz=math.pi / 2); window(h, -X - .10, 1.2, 1.5, 2.35, .85, TEAK, None, rz=-math.pi / 2)
    for x in (-3.35, -1.12, 1.12, 3.35): post(h, x, -2.45, F, 2.06, TEAK, .86); H.cyl((x, -2.45, 1.4), .17, 2.2)
    h.box((0, -2.45, F + 2.12), (7.6, .16, .14), TEAK, WOOD, cell=.8)
    for x in np.arange(-3.6, 3.7, .6): r.box((x, -1.85, 2.72), (.06, 2.5, .08), TEAKD, WOOD, rx=math.atan2(rz - ef[1], ry - ef[0]))
    tiles(r, (ry, rz), ef, -X - .55, X + .55, "b56c46"); tiles(r, (ry, rz), eb, -X - .55, X + .55, "b56c46")
    for x in np.arange(-X - .5, X + .5, .40): sag = -.06 * math.sin(math.pi * (x + X + .55) / (2 * X + 1.1)); r.tube([(x, ry, rz + .04 + sag), (x + .44, ry, rz + .065 + sag)], .14, jit(srgb("a05a3c"), .18), TILE, 6)
    for sx in (-1, 1):
        for q in (ef, eb): r.tube([(sx * (X + .57), ry, rz - .05), (sx * (X + .57), q[0], q[1] - .05)], .065, TEAKD, WOOD, 5)
    H.box((0, .20, .16), (2 * X + .3, 5.95, .54)); H.box((0, -3.12, .10), (2.0, .95, .24), rx=math.atan2(.42, .85)); H.box((0, (Y0 + Y1) / 2, 1.8), (2 * X + .2, Y1 - Y0 + .2, 2.8))
    # the loom: frame, warp and the cloth growing on it (red with a gold border)
    lx, ly = -2.22, -1.62; L = 1.75
    for sx in (-1, 1):
        for sy in (-1, 1): h.box((lx + sx * .86, ly + sy * .52, F + .62), (.09, .09, 1.24), TEAK, WOOD)
        h.box((lx + sx * .86, ly, F + 1.20), (.08, 1.16, .08), TEAK, WOOD); h.box((lx + sx * .86, ly, F + .52), (.07, 1.1, .07), TEAKD, WOOD)
    h.tube([(lx - .9, ly - .50, F + .60), (lx + .9, ly - .50, F + .60)], .07, TEAK, WOOD, 8, cap=True); h.tube([(lx - .9, ly + .50, F + .66), (lx + .9, ly + .50, F + .66)], .07, TEAK, WOOD, 8, cap=True)
    red, gold = srgb("a3203a"), srgb("d9a637"); ys = np.linspace(-.50, .02, 7)
    for x0, x1, c in ((-.70, -.56, gold), (-.56, .56, red), (.56, .70, gold)): h.add([(lx + x, ly + yy, F + .67 + .06 * (yy + .5)) for yy in ys for x in (x0, x1)], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(6)], c, CLOTH, True)
    for yy in (-.40, -.28, -.16, -.04): h.ribbon([(lx - .55, ly + yy, F + .682 + .06 * (yy + .5)), (lx, ly + yy, F + .682 + .06 * (yy + .5)), (lx + .55, ly + yy, F + .682 + .06 * (yy + .5))], .018, gold, (0, 0, 1), CLOTH)
    for x in np.linspace(-.68, .68, 34): h.raw([(lx + x - .006, ly + .02, F + .705), (lx + x + .006, ly + .02, F + .705), (lx + x + .006, ly + .48, F + .735), (lx + x - .006, ly + .48, F + .735)], [(0, 1, 2), (0, 2, 3)], np.tile([0, 0, 1], (4, 1)), jit(srgb("c9485a"), .15), CLOTH)
    h.box((lx, ly + .10, F + .86), (1.66, .05, .30), srgb("6a4a30"), WOOD); h.box((lx, ly + .10, F + 1.03), (1.7, .07, .07), TEAK, WOOD); h.tube([(lx, ly + .10, F + 1.05), (lx, ly + .1, F + 1.95)], .012, srgb("b79a5c"), THATCH, 4); h.box((lx, ly - .80, F + .20), (1.1, .28, .07), TEAK, WOOD); [h.box((lx + q, ly - .80, F + .09), (.07, .24, .18), TEAKD, WOOD) for q in (-.45, .45)]; H.box((lx, ly - .15, .9), (1.95, 1.6, 1.2))
    # folded cloth on a chest by the door
    h.box((1.75, -1.0, F + .24), (1.0, .46, .48), srgb("6d3f22"), WOOD, cell=.3); H.box((1.75, -1.0, F + .4), (1.05, .5, .9))
    for k, c in enumerate(("2f5f8a", "d9a637", "8a2f5a", "3f7f58", "c9562c")): h.box((1.72 + .02 * (k % 2), -1.0, F + .515 + .062 * k), (.60 - .02 * k, .34, .056), jit(srgb(c), .06), CLOTH, rz=.04 * (k % 3))
    # yarn drying on bamboo: indigo, madder, turmeric, leaf green
    px, py = 2.95, -4.45
    for sx in (-1, 1): h.tube([(px + sx * 1.35, py, -.1), (px + sx * 1.35, py + .02, 1.62)], .045, srgb("b9985a"), WOOD, 6); H.cyl((px + sx * 1.35, py, .9), .10, 1.9)
    h.tube([(px - 1.5, py, 1.58), (px + 1.5, py, 1.60)], .035, srgb("c4a566"), WOOD, 6, cap=True); H.box((px, py, .8), (2.7, .22, 1.7))
    for k, c in enumerate(("2f4f86", "2f4f86", "a83232", "c9483a", "d99a22", "e0b03a", "3f7048", "7a2f66")): hank(h, px - 1.12 + .32 * k, py, 1.60, srgb(c), 1.0 + .05 * (k % 3))
    # a spinning wheel's place: baskets of cotton
    for x, yy in ((.95, -1.95), (2.7, -1.75)):
        h.lathe((x, yy, F), [(.17, 0), (.23, .10), (.25, .20), (.235, .21)], srgb("b98f52"), THATCH, 12)
        for k in range(9): a = k * 2.4; q = .15 * math.sqrt(k / 9); h.lathe((x + q * math.cos(a), yy + q * math.sin(a), F + .20 + .03 * (k % 2)), [(0, -.05), (.075, .0), (.06, .06), (0, .085)], srgb("f3eee2"), CLOTH, 6)
        H.cyl((x, yy, F + .2), .25, .7)
    for x in (-3.4, -2.9, -2.3, -1.6): H.put("marigold", x, -3.3, s=.95)
    H.put("shrub_pink", -4.6, -1.7, s=1.0); H.put("shrub_red", 4.7, -.4, s=1.0); H.done()


def oval_thatch(r, rx, ry, L, z0, z1, n=250):
    """A straw roof on an oval house: from its eaves up to a short ridge along x."""
    def at(a, t, lift=0.0): k = t ** 1.06; c, s = math.cos(a), math.sin(a); return np.array([(rx * c) * (1 - k) + L * c * k * (abs(c) ** .5 if c else 0), ry * s * (1 - k) + .05 * s * k, z0 + (z1 - z0) * k ** .94 + lift])
    A = np.linspace(0, 2 * np.pi, 40, endpoint=False); lev = [-.05, 0, .12, .3, .5, .7, .86, 1.0]; v, c = [], []
    for j, t in enumerate(lev):
        for a in A: q = at(a, max(t, 0)); q[2] -= .17 if t < 0 else 0; q[:2] *= .985 if t < 0 else 1; v.append(q); c.append(srgb("6d5633") if t < 0 else srgb("a08150") * (.86 + .1 * (j % 2)))
    k = 40; F = [(j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i) for j in range(len(lev) - 1) for i in range(k)]; r.add(v, F, np.array(c), THATCH, True)
    u = [np.array(at(a, t)) - [0, 0, .16] for t in (0, .5, 1) for a in A]; r.add(u, [(j * k + i, (j + 1) * k + i, (j + 1) * k + (i + 1) % k, j * k + (i + 1) % k) for j in range(2) for i in range(k)], srgb("5e4a2c"), THATCH, True)
    for lay in range(10):
        t0 = lay / 10
        for q in range(int(n * (1 - .62 * t0))):
            a = rng.uniform(0, 6.283); t = np.clip(t0 + rng.uniform(-.03, .03), 0, .97); e = .004; T_ = at(a, t + .012) - at(a, t); T_ /= np.linalg.norm(T_) + 1e-9; S = at(a + e, t) - at(a - e, t); S /= np.linalg.norm(S) + 1e-9; N_ = np.cross(S, T_); N_ = N_ if N_[2] > 0 else -N_; ln = rng.uniform(.46, .80); w = rng.uniform(.018, .040); h = rng.uniform(.03, .09); p = at(a, t); up = p + T_ * ln * .62 + N_ * (h + .02); dn = p - T_ * ln * .34 + N_ * h * .4 + S * rng.normal(0, .04); cc = srgb("bf9f68") * (.72 + .44 * rng.random()) * (1 - .10 * (lay % 2))
            tri = [up - S * w, dn, up + S * w]; f = (0, 1, 2) if np.cross(tri[1] - tri[0], tri[2] - tri[0]) @ N_ > 0 else (0, 2, 1); r.raw(tri, [f], np.tile(N_, (3, 1)), np.array([cc * .86, cc * 1.08, cc * .86]), THATCH)
    for q in range(620):
        a = rng.uniform(0, 6.283); p = at(a, 0) + [0, 0, rng.uniform(-.1, .02)]; o = np.array([math.cos(a) / rx, math.sin(a) / ry, 0]); o /= np.linalg.norm(o); s = np.array([-o[1], o[0], 0]); w = rng.uniform(.007, .014); r.raw([p - s * w, p + o * .05 - [0, 0, rng.uniform(.16, .36)], p + s * w], [(0, 1, 2)], np.tile(o + [0, 0, .25], (3, 1)), srgb("b3935a") * (.72 + .45 * rng.random()), THATCH)
    for x in np.arange(-L - .1, L + .1, .17): r.tube([(x, -.24, z1 - .12), (x + .05, 0, z1 + .08), (x, .24, z1 - .12)], .06, jit(srgb("a5864f"), .14), THATCH, 5)


def potter():
    """A potter's oval mud house under straw, with an open work shed: wheel, clay, and pots drying in rows."""
    H = House("potter"); h, r = H.h, H.r; rx, ry = 2.75, 1.95; oy = 1.35; A = np.linspace(0, 2 * np.pi, 64, endpoint=False)
    def ring(prof, cols, m):
        v, c = [], []
        for (q, z), cc in zip(prof, cols): w = q + .016 * np.sin(A * 5 + 1) + .01 * np.sin(A * 11 + z * 3); v += list(np.c_[(rx + w) * np.cos(A), oy + (ry + w) * np.sin(A), np.full(64, z)]); c += list(np.asarray(cc)[None] * (1 + .06 * np.sin(A * 9 + z * 4) + .05 * np.sin(A * 4))[:, None])
        h.add(v, [(k * 64 + i, k * 64 + (i + 1) % 64, (k + 1) * 64 + (i + 1) % 64, (k + 1) * 64 + i) for k in range(len(prof) - 1) for i in range(64)], np.array(c), m, True)
    ring([(.46, -.2), (.45, .10), (.42, .24), (.36, .29), (.04, .30)], [MUD * .8, MUD * .86, MUD * .95, MUD, MUD], WALL); ring([(.05, .28), (.04, .55), (.03, .86)], [OXIDE * .9, OXIDE, OXIDE], PAINT); ring([(.03, .86), (.02, 1.3), (.0, 1.8), (.0, 2.3)], [MUD * 1.04, MUD * 1.1, MUD * 1.08, MUD], WALL)
    out = lambda a, q, z: np.array([(rx + q) * math.cos(a), oy + (ry + q) * math.sin(a), z])
    for a in np.arange(-math.pi / 2 + .34, 1.5 * math.pi - .28, .135):                                             # white finger dots in threes
        for da, z in ((-.03, .64), (.03, .64), (0, .72)): c = out(a + da, .048, z); n = np.array([math.cos(a) / rx, math.sin(a) / ry, 0]); n /= np.linalg.norm(n); t = np.array([-n[1], n[0], 0]); h.raw([c - t * .022, c - [0, 0, .022], c + t * .022, c + [0, 0, .022]], [(0, 1, 2), (0, 2, 3)], np.tile(n, (4, 1)), WHITE, PAINT)
    door(h, oy - ry - .07, .30, .95, 1.72, srgb("7d5632")); oval_thatch(r, rx + .92, ry + .92, 1.15, 1.92, 4.75); H.box((0, oy, 1.2), (4.7, 3.4, 2.8)); [H.cyl((s * 1.35, oy, 1.2), 1.72, 2.8) for s in (-1, 1)]
    for x, z in ((-1.35, 1.25), (1.35, 1.25)): a = math.atan2(-math.sqrt(1 - (x / rx) ** 2), x / rx); c = out(a, .02, z + .2); window(h, c[0], c[1] - .03, z, z + .55, .52, TEAK, None, rz=math.atan2(c[0] / rx ** 2, -(c[1] - oy) / ry ** 2) if False else x * .16)
    # the shed: bamboo posts, a flat roof of palm leaf
    sx0, sx1, sy0, sy1 = 3.15, 6.0, -2.1, 1.5; zt = 2.12
    for x in (sx0, sx1):
        for y in (sy0, sy1): h.tube([(x, y, -.1), (x + .02, y, 1.1), (x, y, zt)], .058, jit(srgb("9c7a48"), .1), WOOD, 6); H.cyl((x, y, 1), .10, 2.2)
        r.tube([(x, sy0 - .35, zt), (x, sy1 + .35, zt + .10)], .05, srgb("8a6a3c"), WOOD, 6, cap=True)
    for y in np.linspace(sy0 - .25, sy1 + .25, 6): r.tube([(sx0 - .35, y, zt + .06 + .024 * y), (sx1 + .35, y, zt + .06 + .024 * y)], .034, srgb("b9985a"), WOOD, 5)
    for k in range(210):
        x, y = rng.uniform(sx0 - .45, sx1 + .45), rng.uniform(sy0 - .5, sy1 + .5); a = rng.normal(0, .35) + (math.pi if k % 2 else 0); L = rng.uniform(.45, .85); w = rng.uniform(.05, .10); u = np.array([math.cos(a), math.sin(a)]) * L; v_ = np.array([-math.sin(a), math.cos(a)]) * w; z = zt + .12 + .024 * y + rng.uniform(0, .06); c = jit(srgb("a98f55" if k % 3 else "8b8a4a"), .2); q = [(x - u[0], y - u[1], z), (x + v_[0], y + v_[1], z + .03), (x + u[0], y + u[1], z - .02), (x - v_[0], y - v_[1], z + .03)]; r.raw(q + q, [(0, 3, 1), (1, 3, 2), (4, 5, 7), (5, 6, 7)], np.r_[np.tile([0, 0, 1], (4, 1)), np.tile([0, 0, -1], (4, 1))], np.r_[np.tile(c, (4, 1)), np.tile(c * .6, (4, 1))], THATCH)
    # the wheel, a wet pot growing on it, a heap of clay, a bowl of water
    wx, wy = 4.55, -.55; h.lathe((wx, wy, .0), [(.10, 0), (.10, .14)], srgb("5a4030"), WOOD, 8); h.lathe((wx, wy, .14), [(.0, 0), (.50, 0), (.52, .03), (.52, .075), (.50, .10), (.0, .10)], srgb("8a7a68"), STONE, 24); h.lathe((wx, wy, .24), [(.0, 0), (.13, .0), (.17, .07), (.19, .14), (.17, .21), (.11, .26), (.10, .29), (.125, .32), (.115, .325), (.08, .28)], srgb("7c5a44"), CLAY, 16); H.cyl((wx, wy, .4), .55, 1.0)
    h.lathe((5.45, .75, .0), [(.52, -.02), (.50, .14), (.38, .30), (.2, .40), (0, .43)], srgb("7a5640"), WALL, 12, squash=(1, .8)); H.cyl((5.45, .75, .3), .5, .9); h.lathe((3.85, -.15, .0), [(.0, .01), (.15, .01), (.20, .08), (.215, .13), (.20, .135)], srgb("a65632"), CLAY, 12); h.box((4.55, .28, .10), (.6, .24, .2), srgb("7d5a3b"), WOOD)
    # pots: rows drying in the sun, some fired red, some still grey; a stack against the wall
    for i in range(3):
        for j in range(6 - i): x, y = -3.7 + .62 * j + .1 * i, -2.35 - .62 * i; s = (.72, .60, .52)[i] * rng.uniform(.93, 1.07); lightpot(h, x, y, -.01, s, jit(srgb("8f7a68" if (i + j) % 4 == 0 else "ab5a34"), .10))
    H.box((-2.2, -2.95, .3), (3.6, 1.8, .8))
    for x, y, z, s in ((3.3, 1.15, 0, .95), (3.75, 1.2, 0, .8), (4.25, 1.15, 0, .9), (3.52, 1.15, .47, .72), (4.02, 1.15, .45, .70), (3.77, 1.15, .82, .56)): lightpot(h, x, y, z, s, jit(srgb("a65632"), .10))
    H.box((3.8, 1.15, .5), (1.6, .7, 1.4))
    # the kiln: a low clay dome with a sooty mouth
    kx, ky = -4.6, 1.6; h.lathe((kx, ky, -.05), [(1.02, 0), (1.05, .35), (.95, .72), (.68, 1.02), (.32, 1.15), (.24, 1.16), (.22, 1.05)], None, WALL, 20, [MUD * .75, MUD * .85, MUD * .9, MUD * .8, MUD * .55, srgb("2a1d16"), srgb("1a120d")]); d = np.array([.55, -.83]); c = np.array([kx, ky]) + d * .95
    h.lathe((c[0], c[1], .22), [(.30, -.02), (.29, .16), (.20, .30), (.06, .36), (0, .365)], srgb("1f1510"), WALL, 10); H.cyl((kx, ky, .6), 1.08, 1.6)
    for k in range(10): q = k // 4; h.tube([(kx - 1.5, ky + .5 - .16 * (k % 4) - .08 * (q % 2), .07 + .13 * q), (kx - 2.2, ky + .55 - .16 * (k % 4) - .08 * (q % 2), .07 + .13 * q)], .065, jit(srgb("7d5a3b"), .2), WOOD, 6, cap=True)
    for x in (-1.6, -1.15, 1.2, 1.6): H.put("marigold", x, -1.15, s=.95)
    H.put("shrub_green", 2.4, 4.3, s=1.1); H.put("shrub_pink", -3.2, 3.9, s=1.0); H.put("banana", 5.2, 3.2, s=1.0); H.put("banana", 4.4, 3.8, s=.9); H.done()


# ================================================================ the banyan and its platform
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)


def cone(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def banyan():
    """Many stems grown into one, roots let down from the boughs and taken hold, a wide crown."""
    from skimage.measure import marching_cubes
    tx, ty = TREE; z0 = B.gz(tx, ty) - .035; base = .60; st = np.random.default_rng(5)                              # its own dice
    boughs = []
    for k in range(9):
        a = k * 2 * math.pi / 9 + .25 + st.uniform(-.14, .14); L = st.uniform(5.6, 7.6); up = st.uniform(4.9, 6.2); s0 = st.uniform(2.0, 3.0); b0 = a + st.uniform(-.25, .25)
        boughs.append(curve([(.35 * math.cos(a), .35 * math.sin(a), s0 - .5), (1.0 * math.cos(a), 1.0 * math.sin(a), s0 + .55), (2.9 * math.cos(a + .06), 2.9 * math.sin(a + .06), s0 + 1.75), (L * .72 * math.cos(b0), L * .72 * math.sin(b0), up - .4), (L * math.cos(b0), L * math.sin(b0), up)], 12))
    lo, hi, h = np.array([-3.4, -3.4, .05]), np.array([3.4, 3.4, 6.2]), .095; ax = [np.arange(l, u + h, h) for l, u in zip(lo, hi)]; g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    d = cone(g, (0, 0, .2), (.05, 0, 2.7), .80, .56); d = smin(d, cone(g, (.05, 0, 2.5), (0, .1, 5.6), .52, .22), .25)
    for k in range(15):                                                                                              # the grown-together stems, winding up from their own feet
        a = k * 2 * math.pi / 15 + st.uniform(-.1, .1); tw = st.uniform(-.35, .35); r0, r1 = st.uniform(1.25, 1.75), st.uniform(.62, .76); q = [np.array([r0 * math.cos(a), r0 * math.sin(a), .45]), np.array([(r1 + .22) * math.cos(a + tw * .3), (r1 + .22) * math.sin(a + tw * .3), .95]), np.array([r1 * math.cos(a + tw * .7), r1 * math.sin(a + tw * .7), 1.8]), np.array([r1 * 1.02 * math.cos(a + tw), r1 * 1.02 * math.sin(a + tw), 2.9])]; w = st.uniform(.10, .19)
        for i in range(3): d = smin(d, cone(g, q[i], q[i + 1], (w * .8, w, w * .95)[i], (w, w * .95, w * .7)[i]), .07)
    for c in boughs:
        rad = np.interp(np.linspace(0, 1, 12), [0, .3, 1], [.36, .27, .10])
        for i in range(11):
            if np.abs(c[i][:2]).max() < 3.6: d = smin(d, cone(g, c[i], c[i + 1], rad[i], rad[i + 1]), .16)
    pillars = []
    for k, (a, q) in enumerate(((.55, 2.55), (2.35, 2.75), (3.55, 2.45), (5.95, 2.9))):                                # roots that reached the ground and thickened
        p = np.array([q * math.cos(a), q * math.sin(a)]); c = min(boughs, key=lambda c: np.min(np.linalg.norm(c[:, :2] - p, axis=1))); i = np.argmin(np.linalg.norm(c[:, :2] - p, axis=1)); t = c[i]; w = (.15, .12, .17, .11)[k]; pillars.append((p, w))
        d = smin(d, cone(g, (*p, .45), (*(p * .985), 2.0), w * 1.15, w * .8), .10); d = smin(d, cone(g, (*(p * .985), 2.0), t, w * .8, w), .12)
    d = d + .034 * np.sin(np.arctan2(g[..., 1], g[..., 0]) * 19 + g[..., 2] * 1.6 + 1.5 * np.sin(g[..., 2] * 1.1)) * sstep(1.9, 1.3, np.hypot(g[..., 0], g[..., 1])) * sstep(3.6, 2.6, g[..., 2]); d = np.maximum(d, .12 - g[..., 2] + .0)
    v, t, _, _ = marching_cubes(d, 0, spacing=(h,) * 3); v = v + lo; t = t[:, ::-1]; v, t = lighter(v, t, 6400)
    bark = srgb("86786a"); n = np.zeros_like(v); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); [np.add.at(n, t[:, i], fn) for i in range(3)]; vol = np.einsum("ij,ij->i", v[t[:, 0]], np.cross(v[t[:, 1]], v[t[:, 2]])).sum()
    if vol < 0: t = t[:, ::-1]; n = -n
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; an = np.arctan2(v[:, 1], v[:, 0]); rr = np.hypot(v[:, 0], v[:, 1]); c = bark * (.72 + .46 * vn(an * 5, v[:, 2] * .55, .9))[:, None]; g_ = np.sin(an * 19 + v[:, 2] * 1.6 + 1.5 * np.sin(v[:, 2] * 1.1)) * sstep(3.4, 2.4, v[:, 2]) * sstep(2.0, 1.5, rr); c = c * (1 - .30 * g_)[:, None]; c = c * (1 + .16 * n[:, 2:3]); moss = sstep(.55, .75, vn(an * 3 + 5, v[:, 2], 1.1)) * sstep(3, 1, v[:, 2]); c = c * (1 - .3 * moss[:, None]) + srgb("6f7f4a") * (.3 * moss)[:, None]
    o = np.array([tx, ty, z0]); w = B.new("banyan_wood"); w.raw(v + o, t, n, c, WOOD)
    m = B.new("banyan")
    m.tube([np.array(q) + o for q in ((0, .09, 5.1), (.02, .12, 5.7), (.12, .2, 6.6), (.3, .34, 7.7))], [.25, .22, .16, .08], bark * .82, WOOD, 7, 0.0)      # the middle stem goes on up into the leaves
    for e in ((1.3, .5, 7.5), (-.9, 1.1, 7.4), (-.4, -1.0, 7.6)): m.tube([np.array(q) + o for q in ((.05, .14, 5.9), (e[0] * .45, e[1] * .45, 6.8), e)], [.14, .10, .05], bark * .78, WOOD, 6, 0.0)
    for c_ in boughs:                                                                                               # past the sculpted part the boughs go on as plain limbs
        rad = np.interp(np.linspace(0, 1, 12), [0, .3, 1], [.36, .27, .10]); i = max(1, np.argmax(np.abs(c_[:, :2]).max(1) > 3.0) - 1); m.tube(c_[i:] + o, rad[i:] * .98, bark * .82, WOOD, 7, 0.0)
        for j, sg in ((6, 1), (8, -1), (9, 1)): p = c_[j]; e = p + np.array([sg * -p[1], sg * p[0], 0]) / np.linalg.norm(p[:2]) * st.uniform(1.2, 2.2) + np.array([0, 0, st.uniform(.5, 1.2)]) + np.r_[p[:2] * .10, 0]; m.tube([p + o, (p + e) / 2 + o + [0, 0, .12], e + o], [.12, .08, .04], bark * .78, WOOD, 5, [0, .05, .15])
    # thin roots hanging in the air, in small groups
    for c_ in boughs:
        for _ in range(6):
            j = st.integers(3, 10); p = c_[j] + np.r_[st.normal(0, .22, 2), 0]; L = min(st.uniform(1.0, 2.6), p[2] - 2.35)
            if L < .5: continue
            for q in range(3): s = p + np.r_[st.normal(0, .07, 2), 0]; l = L * st.uniform(.65, 1); m.tube([s + o, s + o + [st.normal(0, .03), st.normal(0, .03), -l * .55], s + o + [st.normal(0, .06), st.normal(0, .06), -l]], [.020, .016, .006], jit(srgb("8f7355"), .15), WOOD, 3, [0, .22, .5])
    # the crown: a low wide dome of leaf masses
    N = 34
    for k in range(N):
        a = k * 2.39996 + .4; q = 8.1 * math.sqrt((k + .4) / N); z = 8.15 - .040 * q * q + .38 * math.sin(k * 1.7); R = (1.75 if q > 5.5 else 2.0) * st.uniform(.92, 1.1); c = (tx + q * math.cos(a), ty + q * math.sin(a), z0 + z); blob(m, c, R * .60, srgb("3a6034"), .62, 8, 5, .22); leaves(m, c, R * 1.02, 245, .345, srgb("2f5a31"), srgb("a4bb56"), .70, wind=.40, inner=.60)
    # what the crown casts on the ground, in few shapes
    s = B.new("banyan_shade")
    for k in range(16): a = k * 2.39996 + .4; q = 7.6 * math.sqrt((k + .4) / 16); blob(s, (tx + q * math.cos(a), ty + q * math.sin(a), z0 + 7.7 - .036 * q * q), 1.75, srgb("2f5230"), .5, 7, 4, .22)
    B.cyl_solid((tx, ty, z0 + 2), 1.32, 4, "banyan")
    for p, w_ in pillars: B.cyl_solid((tx + p[0], ty + p[1], z0 + 1.5), w_ + .06, 3, "banyan")
    return o, pillars


def lighter(v, t, n):
    """The same shape with about n triangles."""
    import bpy
    me = bpy.data.meshes.new("l"); me.from_pydata(v.tolist(), [], t.tolist()); o = bpy.data.objects.new("l", me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    m = o.modifiers.new("s", "SMOOTH"); m.factor = .5; m.iterations = 2; bpy.ops.object.modifier_apply(modifier="s"); m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1, n / len(t)); m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier="d")
    q = np.array([x.co for x in o.data.vertices]); f = np.array([tuple(p.vertices) for p in o.data.polygons]); bpy.data.objects.remove(o); return q, f


SAGE = (TREE[0], TREE[1] - 2.42)                         # where he sits; he looks south, to the lane


def platform(o, pillars):
    m = B.new("platform"); tx, ty, z = o; R = PLATFORM; n = 34; step = math.radians(270)
    for c in range(3):                                                                                              # three courses of dressed stone, each a little in from the one below
        for k in range(n):
            a = 2 * math.pi * (k + .5 * (c % 2)) / n; q = R - .05 * c
            if abs((a - step + math.pi) % (2 * math.pi) - math.pi) < .30 and c < 0: continue
            m.box((tx + q * math.cos(a), ty + q * math.sin(a), z + .10 + .19 * c), (2 * math.pi * R / n * .97, .34, .185), jit(srgb("9d9182"), .15), STONE, rz=a + math.pi / 2 + rng.uniform(-.012, .012), wob=.014, cell=.36, skip=("bottom",))
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    for q0, q1, zz, col in ((R - .62, R + .06, .60, "b3a694"),):                                                      # broad coping slabs, good for sitting on
        for k in range(n // 2 + 1):
            b0, b1 = 2 * math.pi * k / (n // 2 + 1) + .008, 2 * math.pi * (k + 1) / (n // 2 + 1) - .008; bs = np.linspace(b0, b1, 4); top = [(tx + q * math.cos(b), ty + q * math.sin(b), z + zz + rng.uniform(-.004, .004)) for q in (q0, q1) for b in bs]; low = [(x, y, z + zz - .10) for x, y, _ in top]; cc = jit(srgb(col), .09)
            m.add(top + low, [(i, 4 + i, 5 + i, 1 + i) for i in range(3)] + [(4 + i, 12 + i, 13 + i, 5 + i) for i in range(3)], cc, STONE)
    ring = [(0, .575), (.9, .585), (1.7, .580), (R - .60, .572)]; seg = 40; P = np.array([(tx + r_ * math.cos(b), ty + r_ * math.sin(b), z + h_) for r_, h_ in ring[1:] for b in np.linspace(0, 2 * np.pi, seg, endpoint=False)])
    m.add(P, [(j * seg + i, (j + 1) * seg + i, (j + 1) * seg + (i + 1) % seg, j * seg + (i + 1) % seg) for j in range(2) for i in range(seg)], srgb("a98660") * (.86 + .26 * vn(P[:, 0], P[:, 1], .7))[:, None], EARTH, True)
    for k, (w, zz, dy) in enumerate(((2.3, .20, .92), (2.1, .40, .52))): m.box((tx, ty - R - dy + .16, z + zz / 2), (w, .46, zz), jit(srgb("a89a88"), .06), STONE, wob=.014, cell=.3, skip=("bottom",))
    B.cyl_solid((tx, ty, z + .25), R + .05, .70, "platform"); B.box_solid((tx, ty - R - .67, z + .19), (2.2, 1.35, .24), rx=math.atan2(.60, 1.15), tag="platform")
    # the sage's seat: a low slab, a reed mat, a folded saffron cloth
    sx, sy = SAGE; f = z + .58; m.box((sx, sy, f + .07), (1.62, 1.24, .16), tone(srgb("a99c8a"), .5), STONE, wob=.012, cell=.25, skip=("bottom",)); m.box((sx, sy, f + .165), (1.42, 1.06, .03), (lambda P: srgb("bf9a5a") * (.86 + .22 * (np.floor(P[:, 0] * 14) % 2))[:, None]), THATCH, cell=.07); m.box((sx, sy + .02, f + .195), (1.22, .92, .035), tone(srgb("c9702c"), .4), CLOTH, cell=.2, wob=.01)
    B.cyl_solid((sx, sy, f + .6), .62, 1.4, "sage")
    # beside him: palm-leaf books on a stand, a water pot, a lamp
    bx, by = sx - 1.02, sy + .10; m.box((bx, by, f + .13), (.46, .34, .05), TEAK, WOOD); [m.box((bx + u, by, f + .055), (.05, .30, .11), TEAKD, WOOD) for u in (-.18, .18)]
    for k in range(5): m.box((bx + rng.uniform(-.015, .015), by - .07 + .03 * (k % 2), f + .172 + .031 * k), (.40, .075, .028), jit(srgb("d6b57a" if k % 2 else "8f5a30"), .06), WOOD, rz=rng.uniform(-.1, .1))
    for k in range(3): m.box((bx + .01, by + .09, f + .172 + .031 * k), (.38, .075, .028), jit(srgb("cfa868" if k % 2 else "7c4a28"), .06), WOOD, rz=.05 * k)
    B.brass(m, sx + 1.02, sy - .05, f, .62, 14)
    # low stone benches turned to him
    for x, y, fc, H_ in BENCHES: bench(m, x, y, fc, H_)
    B.muggu(m, tx, ty - R - 2.35, .85)
    # threads tied round the trunk, a string of marigold between the hanging roots
    for k, (zz, c) in enumerate(((1.42, "c23a2c"), (1.47, "e0b03a"), (1.53, "c23a2c"), (1.60, "d8d0b8"), (1.68, "c23a2c"), (1.36, "e0b03a"))): m.tube([(tx + (1.035 - .17 * (zz - 1.36)) * math.cos(b), ty + (1.035 - .17 * (zz - 1.36)) * math.sin(b), z + zz + .025 * math.sin(b * 3 + k)) for b in np.linspace(0, 2 * math.pi, 40)], .013, srgb(c), CLOTH, 3)
    pts = [(tx + p[0], ty + p[1]) for p, _ in pillars]; ends = [(pts[2], (tx - .75, ty - .75)), ((tx + .80, ty - .75), pts[3])]
    for a_, b_ in ends:
        for k in range(26):
            t = k / 25; x, y = a_[0] + (b_[0] - a_[0]) * t, a_[1] + (b_[1] - a_[1]) * t; zz = z + 2.55 - .42 * math.sin(math.pi * t); c = jit(srgb("ee9a25" if k % 5 else "d8432f"), .1); m.lathe((x, y, zz), [(0, -.05), (.052, -.01), (.05, .03), (0, .055)], c, PAINT, 6)
    for x in (tx - .98, tx + .98): m.lathe((x, ty - R - .10, z + .60), [(0, 0), (.055, .005), (.075, .03), (.07, .035), (.04, .02)], srgb("a65632"), CLAY, 10)


BENCHES = [(TREE[0] - 2.75, TREE[1] - 5.75, (.62, .78), .42), (TREE[0] + 2.75, TREE[1] - 5.75, (-.62, .78), .42)]


def bench(m, x, y, face, H):
    z = B.gz(x, y) - .035; a = math.atan2(face[1], face[0]) - math.pi / 2; R = rot(a)
    for u in (-.52, .52): q = R @ np.array([u, 0, 0]); m.box((x + q[0], y + q[1], z + (H - .10) / 2), (.22, .36, H - .10), jit(srgb("958a7b"), .1), STONE, rz=a, wob=.012, cell=.25, skip=("bottom",))
    m.box((x, y, z + H - .055), (1.55, .46, .12), jit(srgb("ab9f8e"), .06), STONE, rz=a, wob=.012, cell=.25); B.box_solid((x, y, z + H / 2 - .02), (1.55, .46, H), rz=a, tag="bench")


# ================================================================ the cart, the fences, the planting
def cart():
    """A bullock cart at rest, its pole on the ground."""
    x, y, a = CART; z = B.gz(x, y) - .035; m = Mesh(); W = .82
    for sx in (-1, 1):
        c = np.array([sx * .78, 0, W]); t = np.linspace(0, 2 * np.pi, 25); m.tube([c + [0, W * .95 * math.cos(b), W * .95 * math.sin(b)] for b in t], .055, srgb("6b4326"), WOOD, 6); m.tube([c + [0, W * math.cos(b), W * math.sin(b)] for b in t], .022, srgb("4a4642"), BRASS, 4)
        for k in range(12): b = k * math.pi / 6; m.tube([c, c + [0, W * .92 * math.cos(b), W * .92 * math.sin(b)]], [.040, .030], jit(srgb("8a5a34"), .08), WOOD, 5)
        m.tube([c - [.13, 0, 0], c + [.13, 0, 0]], .13, srgb("7a4a2a"), WOOD, 10, cap=True); m.tube([c - [.05, 0, 0], c + [.05, 0, 0]], .15, srgb("b3402c"), PAINT, 10, cap=True)
    m.tube([(-.95, 0, W), (.95, 0, W)], .05, TEAKD, WOOD, 7, cap=True); tilt = -.20; R = rot(0, tilt); at = lambda p: R @ np.array(p, float) + [0, 0, W + .10]
    for u in np.linspace(-.50, .50, 6): m.box(at((u, .0, .05)), (.17, 2.3, .045), jit(srgb("8f6a42"), .12), WOOD, rx=tilt, cell=.6)
    for u in (-.58, .58):
        m.box(at((u, 0, .0)), (.08, 2.5, .10), TEAK, WOOD, rx=tilt); m.box(at((u, 0, .52)), (.05, 2.3, .05), srgb("b9985a"), WOOD, rx=tilt)
        for v in np.linspace(-1.05, 1.05, 7): m.tube([at((u, v, .0)), at((u, v, .54))], .022, srgb("b9985a"), WOOD, 5)
    m.tube([at((-.52, -1.1, -.02)), at((-.10, -2.6, .0)), at((-.06, -3.6, .0))], .05, TEAK, WOOD, 6, cap=True); m.tube([at((.52, -1.1, -.02)), at((.10, -2.6, .0)), at((.06, -3.6, .0))], .05, TEAK, WOOD, 6, cap=True); e = at((0, -3.5, .06)); m.tube([e - [.95, 0, 0], e, e + [.95, 0, 0]], [.035, .055, .035], srgb("9c6a3c"), WOOD, 7, cap=True)
    for k in range(260):
        p = at((rng.uniform(-.48, .48), rng.uniform(-.9, 1.0), .10 + .30 * rng.random() ** 1.5)); b = rng.uniform(0, 6.28); u = np.array([math.cos(b), math.sin(b), rng.uniform(-.2, .3)]) * rng.uniform(.18, .36); w = np.array([-math.sin(b), math.cos(b), 0]) * .014; q = [p - u, p + w, p + u]; m.raw(q, [(0, 1, 2), (0, 2, 1)], np.tile([0, 0, 1], (3, 1)), jit(srgb("d0ac5c"), .22), THATCH)
    m.box(at((0, .05, .16)), (1.0, 1.9, .22), srgb("b8954c"), THATCH, rx=tilt, taper=.8)
    T = np.eye(4); T[:3, :3] = rot(a); T[:3, 3] = (x, y, z); return m, T


def around():
    m = B.new("square_things"); c, T = cart(); m.merge(c, T); x, y, a = CART; B.box_solid((x, y, 1), (1.9, 2.5, 2.2), rz=a, tag="cart"); q = rot(a) @ np.array([0, -2.45, 0]); B.box_solid((x + q[0], y + q[1], .4), (1.0, 2.4, 1.2), rz=a, tag="cart")
    # fences and hedges to the new edge; the road goes on between two stone posts, behind a bamboo bar
    x0, x1 = BOUNDS[:2]; s1 = BOUNDS[3]; f = B.M["fence"]
    def fence(ax, ay, bx, by):
        L = math.hypot(bx - ax, by - ay); n = max(1, int(L / 1.8)); tops = []
        for k in range(n + 1):
            x, y = ax + (bx - ax) * k / n + rng.normal(0, .05), ay + (by - ay) * k / n + rng.normal(0, .05); z = B.gz(x, y); f.tube([(x, y, z - .1), (x + rng.normal(0, .03), y, z + .95 + rng.uniform(-.06, .08))], .045, jit(srgb("7d6246"), .16), WOOD, 5, cap=True); tops.append((x, y, z))
        for h in (.38, .72):
            for p, q in zip(tops[:-1], tops[1:]): f.tube([(p[0], p[1], p[2] + h), (q[0], q[1], q[2] + h)], .024, jit(srgb("8e7150"), .16), WOOD, 4)
    gx = 3.1; fence(x1, s1, x1, NORTH); fence(x1, NORTH, gx + 1.5, NORTH); fence(gx - 1.5, NORTH, x0 + .3, NORTH); fence(x0 + .3, NORTH, x0 + .3, s1)
    for sx in (-1, 1): z = B.gz(gx + sx * 1.4, NORTH); m.box((gx + sx * 1.4, NORTH, z + .58), (.32, .32, 1.5), tone(srgb("a3978a"), .4, .82, .3), STONE, taper=.84, cell=.25, wob=.012, skip=("bottom",)); m.lathe((gx + sx * 1.4, NORTH, z + 1.31), [(.15, 0), (.17, .04), (.10, .13), (0, .17)], srgb("a3978a"), STONE, 10)
    m.tube([(gx - 1.5, NORTH - .16, B.gz(gx, NORTH) + .78), (gx + 1.5, NORTH - .18, B.gz(gx, NORTH) + .86)], .045, srgb("b9985a"), WOOD, 7, cap=True)
    for ax, ay, bx, by in ((x0 - .7, s1, x0 - .7, NORTH), (x1 + .8, s1, x1 + .8, NORTH), (x0, NORTH + .9, gx - 1.8, NORTH + .9), (gx + 1.8, NORTH + .9, x1, NORTH + .9)):
        L = math.hypot(bx - ax, by - ay)
        for d in np.arange(0, L, 2.3): t = d / L; B.put("shrub_" + rng.choice(["green", "green", "green", "pink", "yellow"]), ax + (bx - ax) * t + rng.normal(0, .3), ay + (by - ay) * t + rng.normal(0, .3), s=rng.uniform(1.1, 1.8))
    # nothing far off may stand in the square or its lane
    B.PLACE.update({n: [p for p in L if not (24.0 < p[1] < 26.5 and OPENING[0] - .8 < p[0] < OPENING[1] + .8)] for n, L in B.PLACE.items() if n.startswith("shrub_")})      # the old hedge stands open for the lane
    for n in ("palmyra", "neem_far"): B.PLACE[n] = [p for p in B.PLACE[n] if not (-21 < p[0] < 26 and 22 < p[1] < 62)]
    for x, y, s in ((-16.0, 53.6, 1.5), (-3.2, 60.5, 1.6), (9.5, 61.5, 1.7), (24.8, 52.0, 1.5), (25.4, 40.5, 1.6), (25.0, 28.0, 1.5), (-21.0, 40.0, 1.6), (-21.5, 29.0, 1.5), (18.5, 61.0, 1.5), (-10.5, 61.8, 1.6)): B.put("tree_mid", x, y, s=s * .92)
    for x, y, s, yaw in ((-15.8, 41.2, 1.08, .3), (-14.6, 39.6, .96, 2.2), (19.8, 42.0, 1.10, 3.3), (18.9, 27.6, 1.0, 2.6), (-3.4, 53.2, 1.06, 1.2), (8.0, 54.4, .98, 4.0)): B.put("coconut", x, y, yaw, s); B.cyl_solid((x, y, 1.5), .22, 3.6, "tree")
    for x, y, s, n in ((-9.6, 26.8, 1.15, "neem_b"), (8.4, 27.4, 1.1, "neem_a")): B.put(n, x, y, s=s); B.cyl_solid((x, y, 1.5), .36 * s, 3.6, "tree")
    X = rng.uniform(-20, 25, 60000); Y = rng.uniform(26, 58, 60000); k = grassy(X, Y) & (rng.random(60000) < .55 + .45 * vn(X, Y, 3.0))
    for x, y in np.c_[X[k], Y[k]][:8600]: B.put("grass", x, y, s=rng.uniform(.8, 1.35))
    for x, y in ((-6.2, 39.6), (-5.6, 38.9), (8.6, 40.2), (8.0, 41.3), (-2.4, 47.4), (-1.6, 47.9)): B.put("shrub_" + ("pink" if x < 0 else "yellow"), x, y, s=.8)


def tree_mid():
    """The trees just over the fence: between the full neems of the yards and the light ones far away."""
    m = B.new("tree_mid"); bark = srgb("7a5c44"); m.tube([(0, 0, -.25), (.02, 0, .25), (.10, 0, 1.2), (-.05, 0, 2.2), (.25, -.1, 3.2)], [.50, .38, .29, .24, .17], bark, WOOD, 8, [0, 0, 0, .02, .04])
    for k in range(6): a = k * 1.05 + .7; e = (2.0 * math.cos(a), 2.0 * math.sin(a), 4.2 + .5 * math.sin(k * 2)); m.tube([(0, 0, 2.2), (e[0] / 2, e[1] / 2, 3.35), e], [.16, .11, .05], bark * .82, WOOD, 5, [.02, .06, .12])
    for k in range(12): a = k * 2.4 + .9; r = 2.15 * math.sqrt(k / 12); c = (.15 + r * math.cos(a), r * math.sin(a), 5.25 - .42 * r + .45 * math.sin(k * 1.7)); blob(m, c, .92, srgb("456a36"), .70, 7, 5, .25); leaves(m, c, 1.34, 130, .31, srgb("3c6636"), srgb("b3c25a"), .74, wind=.45, inner=.70)


def shades():
    """What the straw and tile roofs cast on the ground, in a few plain shapes."""
    m = B.new("square_shade")
    def both(q): m.add(q, [(0, 1, 2, 3)], TEAKD, WOOD); m.add(q, [(3, 2, 1, 0)], TEAKD, WOOD)
    H = House("weaver")
    for a, b in (((1.25, 4.66), (-3.1, 2.40)), ((1.25, 4.66), (3.8, 2.90))): both([H.world((x, y, z)) for x, (y, z) in ((-4, a), (4, a), (4, b), (-4, b))])
    H = House("potter"); both([H.world(p) for p in ((2.8, -2.5, 2.1), (6.3, -2.5, 2.1), (6.3, 1.9, 2.2), (2.8, 1.9, 2.2))]); A = np.linspace(0, 2 * np.pi, 16, endpoint=False)
    v = [H.world((3.6 * math.cos(a), 1.35 + 2.8 * math.sin(a), 1.95)) for a in A] + [H.world((1.2 * math.cos(a), 1.35 + .1 * math.sin(a), 4.6)) for a in A]; f = [(i, (i + 1) % 16, 16 + (i + 1) % 16, 16 + i) for i in range(16)]; m.add(v, f, TEAKD, WOOD); m.add(v, [q[::-1] for q in f], TEAKD, WOOD)


def build(module):
    global B
    B = module; sheet(); midde(); weaver(); potter(); o, p = banyan(); platform(o, p); around(); tree_mid(); shades()
    for n in ("midde", "midde_roof", "weaver", "weaver_roof", "potter", "potter_roof", "banyan", "banyan_wood", "platform", "square_things"): print("square", n, B.M[n].arrays()["f"].shape[0], flush=True)
