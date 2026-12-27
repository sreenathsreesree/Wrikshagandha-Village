"""The great banyan's own textures, painted here from height and colour with the village library's brushes. The founder's texture sheet (28 December 2026)
gives the colours and the kinds; nothing is cut from it.
    python paint_banyan.py OUT      writes OUT/stone.png (8 layers of 1024, one under the other), OUT/bumps.png (the same as normals, 512), OUT/leaves.png (1024, with clear ground)
"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "library"))
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
import textures as T
from textures import Canvas, W, XX, YY, blur, bud, fbm, finish, flower, leaf, light, mix, noise, rgb, ruffled, smooth, GREEN, LIGHTG, DARKG, WHITE, YOLK, RED, PINK

LAYERS = ["bark", "pale", "slabs", "wall", "stone", "carved", "soil", "moss"]
SIZE = dict(bark=(1.7, 2.2), pale=(1.7, 2.2), slabs=(5.2, 5.2), wall=(2.4, 1.2), stone=(1.6, 1.6), carved=(1, 1), soil=(3.0, 3.0), moss=(1.6, 1.6))      # metres one repeat covers
full = lambda q: np.broadcast_to(rgb(q), (W, W, 3))


def warped(a, dx, dy): yy, xx = np.mgrid[0:W, 0:W].astype(float); return nd.map_coordinates(a, [(yy + dy) % W, (xx + dx) % W], order=1, mode="wrap")


def bark(pale=False):
    """Ropes of old wood running up, folded into one another, with cracks across them. x goes round the wood, y along it."""
    s = 300 if pale else 200; bend = 34 * fbm(230, s + 1, stretch=(1, 1.6)); r1 = 1 - np.abs(fbm(105, s + 2, stretch=(.62, 5.0), octaves=2)) * 2.1; r2 = 1 - np.abs(fbm(44, s + 3, stretch=(.62, 5.0), octaves=2)) * 2.0; r3 = 1 - np.abs(fbm(17, s + 4, stretch=(.6, 4.5), octaves=2)) * 1.8
    h = .56 * np.clip(r1, 0, 1) ** 1.25 + .30 * np.clip(r2, 0, 1) ** 1.2 + .14 * np.clip(r3, 0, 1); h = warped(h, bend, 0 * bend); crack = np.abs(warped(fbm(60, s + 6, stretch=(2.6, .7), octaves=3), bend, 0 * bend)); c_ = smooth(.055, .0, crack) * smooth(.35, .75, h) * smooth(-.1, .5, fbm(140, s + 7)); h = h - .20 * c_ + .045 * fbm(9, s + 8, stretch=(.8, 1.8)); h = (h - h.min()) / np.ptp(h)
    k = smooth(.12, .92, h); lo, mid, hi = (("7a5034", "b98659", "e4bf90") if pale else ("4d3224", "9a6848", "d3a377")); c = mix(full(lo), full(mid), smooth(0, .55, k)); c = mix(c, full(hi), smooth(.50, 1.0, k) * .85); c = mix(c, full("9c5a38"), smooth(.1, .8, fbm(150, s + 9)) * .30)
    if not pale: c = mix(c, full("8d8a78"), smooth(.40, .85, fbm(120, s + 10) + .35 * fbm(26, s + 11)) * smooth(.45, .8, k) * .55); c = mix(c, full("66702f"), smooth(.45, .95, fbm(170, s + 12) + .3 * fbm(20, s + 13)) * smooth(.75, .25, k) * .55)
    H = blur(h, .8) * .085; return finish(c * light(H, W / 1.7, .72, (-.7, .35))[..., None] * 1.10, 21 + pale, .05), H, W / 1.7


def cells(n, seed, wob, relax=14):
    """Broken slabs that repeat both ways: the distance to the nearest joint (pixels), who each one is, and where its middle is."""
    r = np.random.default_rng(seed); p = r.random((n, 2)) * W; nine = [(a * W, b * W) for a in (-1, 0, 1) for b in (-1, 0, 1)]; g = r.random((60000, 2)) * W
    for _ in range(relax):
        t = cKDTree(np.concatenate([p + o for o in nine])); i = t.query(g)[1]; q = np.array([(g[i % n == k] - np.array(nine)[(i // n)[i % n == k]]).mean(0) if (i % n == k).any() else p[k] for k in range(n)]); p = (p * .45 + q * .55) % W
    t = cKDTree(np.concatenate([p + o for o in nine])); x = XX + wob * fbm(70, seed + 1) + wob * .4 * fbm(18, seed + 2); y = YY + wob * fbm(70, seed + 3) + wob * .4 * fbm(18, seed + 4); d, i = t.query(np.c_[x.ravel(), y.ravel()], k=4); P = t.data[i]; e = np.full(len(i), 1e9)
    for k in (1, 2, 3): e = np.minimum(e, (d[:, k] ** 2 - d[:, 0] ** 2) / (2 * np.linalg.norm(P[:, k] - P[:, 0], axis=1) + 1e-9))
    return e.reshape(W, W), (i[:, 0] % n).reshape(W, W), np.stack([x, y], -1) - P[:, 0].reshape(W, W, 2)


def slabs():
    """5.2 m of great flat stones, no two alike, worn smooth by feet, with earth and moss in the joints."""
    e, who, rel = cells(26, 412, 15); r = np.random.default_rng(5); a, b = r.random(26), r.normal(0, 1, (26, 2)); body = smooth(2.5, 15, e); tilt = (rel * b[who]).sum(-1) / W * .010; h = body * (.020 + .006 * a[who]) + tilt * body + .0042 * fbm(60, 414) * body + .0016 * fbm(10, 415); cr = np.abs(fbm(150, 416, octaves=4)); cr = smooth(.016, .0, cr) * (a[who] > .72) * body; h = h - .006 * cr
    c = mix(full("a08d7c"), full("77685e"), a[who]); c = mix(c, full("b2977b"), smooth(.55, .95, r.random(26)[who]) * .75); c = mix(c, full("8c7f7a"), smooth(.6, 1, r.random(26)[who]) * .6); c = mix(c, full("bda78c"), smooth(.05, .9, fbm(120, 417)) * .32); c = mix(c, full("5d5048"), smooth(.25, .9, fbm(46, 418) + .4 * fbm(9, 419)) * .35)
    joint = 1 - smooth(3, 11, e + 2.5 * fbm(14, 421)); j = mix(full("57412f"), full("6b7a34"), smooth(-.15, .5, fbm(90, 420))); c = mix(c, j, joint * .95); c = mix(c, full("7b8147"), smooth(24, 8, e) * smooth(.15, .7, fbm(100, 422)) * .55 * (1 - joint)); c = c * (1 - .45 * cr)[..., None]
    return finish(c * light(h, W / 5.2, .85, cast=.5)[..., None] * 1.07, 23, .04), h, W / 5.2


def wall():
    """2.4 x 1.2 m: three courses of rough blocks for the walls' faces."""
    h, who, joint = T._stones(3, .30, 2.4, 431, 5.5, .030, .016); c = mix(full("a28f7b"), full("6f6157"), np.clip(who * 1.15, 0, 1)); c = mix(c, full("b0906c"), smooth(.1, .9, fbm(120, 433)) * .45); c = mix(c, full("3f332b"), joint * .9); g = smooth(.18, .8, fbm(110, 434) + .3 * fbm(16, 435)); c = mix(c, full("6c7836"), g * (.35 + .5 * joint)); hh = h + .006 * g * noise(5, 436)
    return finish(c * light(hh, W / 2.4, .85, cast=.7)[..., None] * 1.10, 24, .045), hh, W / 2.4


def stone():
    """1.6 m of one worn stone: the tops people sit on, the steps, boulders."""
    h = .010 * fbm(130, 441) + .0065 * fbm(34, 442) + .0022 * fbm(8, 443); pit = smooth(.52, .9, fbm(20, 444)); h = h - .005 * pit; c = mix(full("b09b86"), full("8a7a6d"), smooth(-.4, .8, fbm(150, 445) + .3 * fbm(24, 446))); c = mix(c, full("c4a988"), smooth(.15, .9, fbm(80, 447)) * .45); c = mix(c, full("5e5148"), pit * .45); c = mix(c, full("737c42"), smooth(.55, 1, fbm(90, 448)) * .35)
    return finish(c * light(h, W / 1.6, .85)[..., None] * 1.05, 25, .045), h, W / 1.6


def carved():
    """One stone face with a banyan leaf in a lotus ring, cut into it: the posts at the steps."""
    y, x = (YY - W / 2) / (W / 2), (XX - W / 2) / (W / 2); r = np.hypot(x, y); a = np.arctan2(y, x); d = np.minimum(1 - np.abs(x), 1 - np.abs(y)); h = .030 * smooth(0, .05, d); frame = smooth(.10, .125, d) - smooth(.155, .18, d); h = h - .016 * frame
    pet = .60 + .12 * np.abs(np.cos(a * 8)) ** .7; ring = smooth(pet, pet - .035, r) * smooth(.50, .53, r); h = h + .020 * ring - .010 * smooth(.02, 0, np.abs(np.sin(a * 8)) * r * .125) * ring; h = h - .014 * (smooth(.03, .0, np.abs(r - .48)))
    v = -(y - .02) / .40; w = .30 * np.clip(1 - v * v, 0, 1) ** .75 * (1.05 - .45 * v); on = smooth(w + .01, w - .03, np.abs(x)) * (np.abs(v) < 1); vein = smooth(.016, 0, np.abs(x)) + .7 * smooth(.10, .02, np.abs(((v * 5.5 - np.abs(x) * 9) % 1) - .5)) * (np.abs(x) > .02); h = h + on * (.022 - .008 * np.clip(vein, 0, 1)); h = h + smooth(.02, .008, np.abs(x)) * smooth(.40, .42, y) * smooth(.47, .45, y) * .016
    H = blur(h, 1.4, "nearest"); g = .0030 * fbm(40, 451) + .0012 * fbm(8, 452); c = mix(full("ad9984"), full("877769"), smooth(-.4, .8, fbm(150, 453))); c = mix(c, full("4f443b"), np.clip(blur(H, 16, "nearest") - H, 0, .02) / .02 * .8); c = mix(c, full("6c7836"), smooth(.35, 1, fbm(100, 454)) * smooth(.004, .014, blur(H, 16, "nearest") - H) * .6)
    return finish(c * light(H + g, W / 1.0, .85, mode="nearest")[..., None] * 1.08, 26, .04), H + g, W / 1.0


def soil():
    """3 m of dark leaf earth between the roots, dry leaves in it."""
    h = .02 * fbm(60, 461) + .008 * fbm(14, 462); base = mix(full("5f4230"), full("7d583c"), smooth(-.3, .7, fbm(90, 463))); base = mix(base, full("66722f"), smooth(.25, .8, fbm(130, 464) + .3 * fbm(18, 465)) * .75); c = Canvas(W, W, finish(base * light(h, W / 3, .8)[..., None], 27, .05), wrap=True); r = np.random.default_rng(466)
    for k in range(230): q = [rgb(z) for z in ("b9813f", "9a6230", "c99a52", "7a4a2a", "8f7a36")][r.integers(5)] * r.uniform(.8, 1.08); c.dab(leaf(r.random() * 6.28, r.uniform(.36, .52), r.normal(0, .15)), *(r.random(2) * W), r.uniform(20, 36), q, .5)
    L = c.c.mean(-1); return np.clip(c.c, 0, 1), h + .012 * (L - blur(L, 6)), W / 3


def moss():
    h = .5 + .5 * fbm(11, 471, octaves=3); big = fbm(60, 472); H = .012 * h + .014 * big; c = mix(full("4d5f22"), full("8d9c3c"), np.clip(h * .9 + .25 * big, 0, 1)); c = mix(c, full("b3b456"), smooth(.62, .95, h) * .55); return finish(c * light(H, W / 1.6, .8)[..., None] * 1.05, 28, .03), H, W / 1.6


def normals(h, ppm, strong, mode="wrap"):
    h = blur(h, 1.0, mode); gy, gx = np.gradient(np.pad(h, 2, mode="wrap" if mode == "wrap" else "edge")); gx, gy = gx[2:-2, 2:-2] * ppm * strong, gy[2:-2, 2:-2] * ppm * strong; n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return n * .5 + .5


# ------------------------------------------------------------------ leaves, cut out
def broad(turn, fat=.50, shine=1.0):
    """A banyan's leaf: broad, thick, blunt, a pale rib and veins that meet near the edge, one half in light."""
    def f(u, v):
        c, s = math.cos(turn), math.sin(turn); a, b = u * c + v * s, -u * s + v * c; w = fat * np.clip(1 - np.abs(a) ** 2.3, 0, 1) ** .72 * (1.06 - .22 * a); q = np.abs(b) / np.maximum(w, .02); m = smooth(1.0, .92, q) * (np.abs(a) < 1); rib = smooth(.040, .012, np.abs(b)) * (a < .93); side = smooth(.80, .98, np.cos((a * 5.2 - np.abs(b) * 4.6) * math.tau)) * smooth(.04, .12, np.abs(b)) * smooth(.95, .8, q)
        t = .80 + .15 * np.sign(-b * (1 if math.cos(turn) > 0 else -1)) + .26 * rib + .13 * side + .16 * shine * smooth(.45, 0, np.abs(q - .45)) * smooth(-.6, .4, a) - .12 * smooth(.75, 1.0, q) + .05 * a; return m, t
    return f
def stick(c, x0, y0, x1, y1, w, col):
    for i in range(50): t = i / 49; c.dab(lambda u, v: (smooth(1, .7, np.hypot(u, v)), .95 - .25 * u), x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, w * (1 - .4 * t), col, .05)
BG = [rgb(q) for q in ("2f5a1e", "3f7426", "4f8a2c", "6aa236", "8fbd42")]; YOUNG = [rgb(q) for q in ("a9c544", "c7cf52", "b98f3c")]
def spray(seed, n, young=0, dark=1.0):
    """Leaves that turn outward from a few twigs; the later ones lie on top and in the light."""
    c = Canvas(512, 512); r = np.random.default_rng(seed); m = 256
    for k in range(5): a = k * 1.257 + r.normal(0, .2); stick(c, m, m, m + math.cos(a) * 170, m + math.sin(a) * 170, 6, rgb("6d5a34"))
    for k in range(n):
        f = k / n; a = k * 2.39996 + r.normal(0, .25); d = 212 * math.sqrt(1 - f) * .86 + 14; s = r.uniform(56, 74) * (1 - .12 * f); x, y = m + math.cos(a) * d, m + math.sin(a) * d; d2 = min(1, (512 / 2 - 8 - s * .95) / max(d, 1)); x, y = m + math.cos(a) * d * min(1, d2), m + math.sin(a) * d * min(1, d2); g = BG[int(np.clip(f * 3.4 + r.normal(0, .55), 0, 4))] * r.uniform(.92, 1.08) * dark; c.dab(broad(a + r.normal(0, .38), r.uniform(.46, .56)), x, y, s, g, .55)
    for k in range(young): a = k * 2.1 + r.random(); d = r.uniform(20, 120); c.dab(broad(a + r.normal(0, .3), .40), m + math.cos(a) * d, m + math.sin(a) * d, r.uniform(38, 50), YOUNG[k % 3], .45)
    return c
def plant(kind, seed):
    c = Canvas(256, 256); r = np.random.default_rng(seed); m = 128; g = lambda k: (DARKG * 1.15 if k < .3 else GREEN if k < .72 else LIGHTG) * r.uniform(.88, 1.1)
    if kind == "fern":
        for k in range(11):
            a = np.linspace(-1.2, 1.2, 11)[(k * 4) % 11] + r.normal(0, .05); L = r.uniform(170, 215) * (1 - .18 * abs(a))
            for i in range(15): t = (i + 1) / 15; q = a * (1 + .35 * t); x, y = m + math.sin(q) * L * t * .62, 250 - math.cos(q) * L * t; w = 25 * math.sin(math.pi * (.15 + .82 * t)) ** .8; [c.dab(leaf(-math.pi / 2 + q + z * 1.05, .24), x + z * math.cos(q) * w * .5, y + z * math.sin(q) * w * .5, w, g(k / 11 * .7 + .3 * t), .3) for z in (-1, 1)]
    elif kind == "broad":
        for k in range(17): a = np.linspace(-1.25, 1.25, 17)[(k * 7) % 17] + r.normal(0, .05); L = r.uniform(78, 104) * (1 if k < 9 else .8); c.dab(broad(-math.pi / 2 + a, .30), m + math.sin(a) * L * .92, 250 - math.cos(a) * L * .98, L, g(k / 17), .5)
    else:
        for k in range(64): a = r.uniform(-1.5, 1.5); d = 205 * math.sqrt(r.uniform(.02, 1)); c.dab(leaf(-math.pi / 2 + a + r.normal(0, .5), .38), m + d * math.sin(a) * .56, 250 - d * math.cos(a) * .92, r.uniform(20, 32), g(k / 64), .45)
        col = dict(pink=[rgb("ee6f9c"), rgb("f48fb0"), rgb("e2558a")], white=[WHITE, WHITE, rgb("f7efd8")], gold=[rgb("f2a92c"), rgb("f7c04a"), rgb("e58a1c")])[kind]
        for k in range(13): a = -1.3 + k * .215 + r.normal(0, .08); d = r.uniform(110, 205); t = r.random() * 6; x, y = m + d * math.sin(a) * .54, 244 - d * math.cos(a) * .88; c.dab(flower(5, t, .42, .6), x, y, r.uniform(20, 27), col[k % 3], .5); c.dab(bud(t, .5), x, y, 5, YOLK, 0)
    return c


LEAF = dict(a=(0, 0, 512, 512), b=(512, 0, 512, 512), c=(0, 512, 512, 512), fern=(512, 512, 256, 256), broad=(768, 512, 256, 256), pink=(512, 768, 168, 168), white=(680, 768, 168, 168), gold=(848, 768, 168, 168), grass=(512, 936, 380, 88), dry0=(896, 940, 40, 80), dry1=(938, 940, 40, 80), figs=(980, 940, 44, 44))      # x, y, w, h
def leaves():
    C = np.zeros((1024, 1024, 3)); A = np.zeros((1024, 1024))
    def put(n, c):
        x, y, w, h = LEAF[n]; col, al = T._bleed(c.c, c.a), c.a
        if col.shape[:2] != (h, w): im = Image.fromarray((np.dstack([col, al]).clip(0, 1) * 255).astype("u1")).resize((w, h), Image.LANCZOS); q = np.asarray(im) / 255; col, al = q[..., :3], q[..., 3]
        C[y:y + h, x:x + w] = col; A[y:y + h, x:x + w] = al
    put("a", spray(21, 34)); put("b", spray(22, 30, 7)); put("c", spray(23, 36, 0, .82)); [put(k, plant(k, 30 + i)) for i, k in enumerate(("fern", "broad", "pink", "white", "gold"))]
    c = Canvas(760, 176); r = np.random.default_rng(41)
    for k in range(230): x = r.uniform(10, 750); L = r.uniform(50, 82); a = r.normal(0, .30); c.dab(leaf(-math.pi / 2 + a, .085, .3 * np.sign(a)), x + math.sin(a) * L, 172 - math.cos(a) * L * .98, L, (DARKG * 1.2 if k < 80 else GREEN if k < 170 else LIGHTG) * r.uniform(.9, 1.1), .3)
    put("grass", c)
    for n, q in (("dry0", "c08a45"), ("dry1", "9a5f30")): c = Canvas(80, 160); c.dab(broad(-math.pi / 2, .46, .4), 40, 80, 74, rgb(q) * 1.15, 0); put(n, c)
    c = Canvas(88, 88); ball = lambda u, v: (smooth(1, .92, np.hypot(u, v)), .62 + .45 * np.clip(.8 - (u + v) * .5 - np.hypot(u, v) * .5, 0, 1.2)); [c.dab(ball, x, y, 19, rgb(q), .5) for x, y, q in ((28, 30, "8c2f35"), (58, 28, "a94440"), (44, 52, "b5524a"), (22, 58, "7f8a36"), (66, 56, "93303a"))]; put("figs", c); return C, A


def main(out):
    os.makedirs(out, exist_ok=True); col, bump = [], []
    for n in LAYERS:
        c, h, ppm = bark(n == "pale") if n in ("bark", "pale") else globals()[n](); strong = dict(bark=1.15, pale=1.0, slabs=1.5, wall=1.2, stone=1.1, carved=1.3, soil=1.0, moss=1.0)[n]; b = normals(h, ppm, strong, "nearest" if n == "carved" else "wrap"); rough = blur(h, 1); rough = (rough - rough.min()) / (np.ptp(rough) + 1e-9)
        col.append(np.dstack([np.clip(c, 0, 1), rough])); bump.append(b.reshape(512, 2, 512, 2, 3).mean((1, 3))); print(n, "mean", c.mean((0, 1)).round(2))
    im = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype("u1")); im(np.concatenate(col)).save(out + "/stone.png"); im(np.concatenate(bump)).save(out + "/bumps.png"); C, A = leaves(); im(np.dstack([C, A])).save(out + "/leaves.png")
if __name__ == "__main__": main(sys.argv[1])
