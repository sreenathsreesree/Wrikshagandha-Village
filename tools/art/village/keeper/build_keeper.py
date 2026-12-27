"""The Banyan Keeper, until his own sheet comes: the village's own old head, white
beard and all, on the hero's body (so that he can walk and sit with the clips there
are), with long loose silver hair, cloth of undyed cotton and earth, bare feet, a
small seed pouch, and one naturally bent stick. Everything on one painting.

  godot --headless --path . -s res://tools/art/village/keeper/generate_keeper.gd -- dump DIR
  python3 build_keeper.py PEOPLE_DIR DIR
  godot --headless --path . -s res://tools/art/village/keeper/generate_keeper.gd -- build DIR
"""
import json, sys, numpy as np
from PIL import Image, ImageFilter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, gaussian_filter1d

P, D = sys.argv[1].rstrip("/") + "/", sys.argv[2].rstrip("/") + "/"
V = lambda *a: np.array(a, float)
unit = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
SIZE = 2048
LIFT = V(0, .8985, .0805)                    # the old head stands where the young one stood: eye to eye
# where each part of the old paintings goes: (left, top, wide, high) in the old one (0..1), left and top (px), scale
AT = dict(face=("sage", (0, 0, .4395, .4395), 0, 0, 1.0), beard=("sage", (0, .7325, .2585, .2675), 0, 912, 1.0), brows=("sage", (.648, .7325, .098, .098), 1640, 663, 1.0),
          eyes=("sage", (.7505, .7325, .2495, .125), 540, 1146, 1.0), cloth=("hero_cloth", (0, 0, 1, .5795), 912, 0, .55), scarf=("hero_cloth", (0, .5805, .27, .4195), 912, 663, .55), skin=("hero_skin", (.75, .62, .25, .25), 1230, 663, .75))
HAIR, WOOD, SACK = (1062, 1146, 704, 860), (1776, 1146, 120, 860), (1906, 1146, 130, 130)
BONES = [b[0] for b in json.load(open(D + "Hero_bones.json"))]


def load(n):
    b = open(D + n + ".bin", "rb").read(); o = 0; d = {}
    for i, t, c, size in json.load(open(D + n + ".json")):
        k = {0: "v", 1: "n", 2: "t", 4: "uv", 10: "b", 11: "w", 12: "i"}[i]; d[k] = np.frombuffer(b[o:o + size], "<i4" if i in (10, 12) else "<f4").copy(); o += size
    for k, c in (("v", 3), ("n", 3), ("t", 4), ("uv", 2), ("b", 4), ("w", 4), ("i", 3)): d[k] = d[k].reshape(-1, c)
    _, w = np.unique((d["v"] * 20000).round().astype(int), axis=0, return_inverse=True); w = w.ravel(); t = w[d["i"]]; r = np.r_[t[:, 0], t[:, 1]]; c = np.r_[t[:, 1], t[:, 2]]
    d["part"] = connected_components(coo_matrix((np.ones(len(r)), (r, c)), (w.max() + 1,) * 2), False)[1][w]; return d


def cut(d, keep):
    """The triangles asked for, with only the corners they use."""
    used, i = np.unique(d["i"][keep], return_inverse=True); return {k: (i.reshape(-1, 3) if k == "i" else d[k][used]) for k in d}


def moved(d, name):
    """The part's corners on the new painting."""
    _, (l, t, w, h), x, y, s = AT[name]; d["uv"] = (V(x, y) + (d["uv"] - V(l, t)) * 2048 * s) / SIZE; return d


def bound(d, pairs):
    """Hang corners on bones by hand: pairs of (bone, share per corner)."""
    n = len(d["v"]); d["b"] = np.zeros((n, 4), int); d["w"] = np.zeros((n, 4))
    for k, (b, s) in enumerate(pairs): d["b"][:, k] = BONES.index(b); d["w"][:, k] = s
    d["w"] /= d["w"].sum(1, keepdims=True); return d


def lap(d, clothes):
    """The shirt's front hem: its middle hangs from the hips instead of from both knees, so that cross-legged it falls into the lap."""
    v = d["v"]; shirt = v[:, 1] < .97; q, _ = cKDTree(np.array([[x, y] for x in (0,) for y in np.linspace(.60, .97, 40)])).query(v[:, :2]); s = (1 - sm(.06, .17, q)) * (v[:, 2] > .02) * shirt * np.where(d["uv"][:, 0] * SIZE < 912 + .58 * 1126, 1.0, sm(.68, .78, v[:, 1])); b = d["b"].copy(); w = d["w"].astype(float) * (1 - s)[:, None]; k = w.argmin(1); r = np.arange(len(v)); w[r, k] = 0; b[r, k] = BONES.index("pelvis"); w[r, k] = s; d["b"] = b; d["w"] = w / w.sum(1, keepdims=True); return d


def normals(p, t):
    n = np.zeros_like(p); f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    for k in range(3): np.add.at(n, t[:, k], f)
    return unit(n)


def grid(p, uv, closed=False):
    """A sheet (rows, columns, 3) as corners and triangles, looking outward by its order."""
    r, c = p.shape[:2]; i, j = np.meshgrid(np.arange(r - 1), np.arange(c - 1), indexing="ij"); a = (i * c + j).ravel(); t = np.concatenate([np.c_[a, a + 1, a + c], np.c_[a + 1, a + c + 1, a + c]]); q = p.reshape(-1, 3); n = normals(q, t)
    if closed: n = n.reshape(r, c, 3); e = unit(n[:, 0] + n[:, -1]); n[:, 0] = n[:, -1] = e; n = n.reshape(-1, 3)
    return dict(v=q, n=n, uv=uv.reshape(-1, 2), i=t)


def rect(r, u, v): return np.stack([(r[0] + 6 + u * (r[2] - 12)) / SIZE, (r[1] + 6 + v * (r[3] - 12)) / SIZE], -1)


# ------------------------------------------------------------------ the long hair
def long_hair(head, clothes, rng):
    """One soft sheet a side, from the parting over the skull and down the back, then locks over it to break its edge"""
    C = V(0, .830, -.040) + LIFT; H = head["v"][head["v"][:, 1] > C[1] - .07]; way = unit(H - C); far = np.linalg.norm(H - C, axis=1); tree = cKDTree(way)
    def skull(d): q, k = tree.query(unit(d), 9); w = 1 / (q + .03) ** 2; return (far[k] * w).sum(-1) / w.sum(-1)
    body = clothes["v"][(clothes["v"][:, 1] > 1.05) & (abs(clothes["v"][:, 0]) < .30)]; bt = cKDTree(body); bn = clothes["n"][(clothes["v"][:, 1] > 1.05) & (abs(clothes["v"][:, 0]) < .30)]
    def clear(p, gap):
        q, k = bt.query(p, 6); w = 1 / (q + .01); w /= w.sum(-1, keepdims=True); c = (body[k] * w[..., None]).sum(-2); n = unit((bn[k] * w[..., None]).sum(-2)); s = ((p - c) * n).sum(-1); near = q[..., 0] < .16; return p + n * (np.maximum(gap - s, 0) * near)[..., None]
    def fall(t, turn, side, length, gap, m):
        """One strand: t along the parting (0 brow .. 1 crown), let go at `turn` degrees from ahead."""
        lift = np.interp(t, (0, .3, 1), (47, 72, 118)); a = V(0, np.sin(np.radians(lift)), np.cos(np.radians(lift))); e = np.radians(np.interp(turn, (70, 80, 100, 180), (14, 8, -4, -20))); b = V(side * np.sin(np.radians(turn)) * np.cos(e), np.sin(e), np.cos(np.radians(turn)) * np.cos(e))
        w = np.arccos(np.clip(unit(a) @ unit(b), -1, 1)); k = int(m * .42); s = np.linspace(0, 1, k)[:, None]; d = (np.sin((1 - s) * w) * a + np.sin(s * w) * b) / np.sin(w); r = skull(d) + gap * sm(-.05, .35, s[:, 0]) * (.35 + .65 * sm(.0, .25, t)) + .003; p = C + unit(d) * r[:, None]
        q = p[-1]; out = [*p]; step = length / (m - k); go = unit(p[-1] - p[-2]); down = V(0, -1, 0)
        for i in range(m - k):
            g = sm(0, .35, (i + 1) / (m - k)); go = unit(go * (1 - .6 * g) + down * (.55 + g) + V(0, 0, -.02) * (1 - g)); q = q + go * step
            q = clear(q[None], gap * .8 + .006)[0]; out.append(q)
        return np.array(out)
    parts = []
    n, m = 17, 22                                # columns from one temple round to the other, rows from the parting down
    turns = np.r_[np.linspace(70, 180, n)]; cols = []
    for side in (1, -1):
        sheet = np.array([fall(np.interp(x, (70, 92, 180), (.0, .05, 1)), x, side, .31 + .04 * np.sin(x * .3) + .19 * sm(95, 145, x), .013, m) for x in turns]); cols.append(sheet)
    p = np.concatenate([cols[0], cols[1][::-1][1:]]).transpose(1, 0, 2)           # rows down, columns round
    p = gaussian_filter1d(p, 1.0, axis=1, mode="nearest"); rows = np.arange(m)[:, None]
    wave = (np.sin(np.arange(p.shape[1]) * 2.1 + np.sin(rows * .35) * .8) * .0045 + rng.normal(0, .0012, p.shape[:2])) * sm(2, 9, rows); q = grid(p, np.zeros(p.shape[:2] + (2,)))["n"].reshape(p.shape); p = p + q * wave[..., None]
    p[-1] += rng.normal(0, .012, p[-1].shape) * V(.6, 2.0, .3)
    u = np.linspace(0, 1, p.shape[1])[None] * np.ones((m, 1)); v = np.linspace(0, .97, m)[:, None] * np.ones((1, p.shape[1])); g = grid(p, rect(HAIR, u, v)); parts.append(g)
    def lock(path, wide, thick, u0):
        """A flat, pointed lock along a path: five corners across its outside."""
        k = len(path); s = np.linspace(0, 1, k); go = unit(np.gradient(path, axis=0)); q, j = bt.query(path); out = unit(np.where((path[:, 1] > 1.60)[:, None], path - C, bn[j])); out = gaussian_filter1d(out, 1.6, axis=0, mode="nearest"); across = unit(np.cross(go, out)); up = unit(np.cross(across, go)); shape = (sm(-.02, .22, s) * (1 - sm(.62, 1.02, s) ** 1.5) + .04)[:, None]
        rowp = [path + across * wide * x * shape + up * (thick * (1 - x * x) - .004) * shape for x in (-1, -.5, 0, .5, 1)]; pp = np.stack(rowp, 1); uu = u0 + np.linspace(0, .13, 5)[None] * np.ones((k, 1)); vv = s[:, None] * .97 * np.ones((1, 5)); return grid(pp[:, ::-1], rect(HAIR, uu, vv))
    for side in (1, -1):
        for x, L, wd in ((103, .27, .018), (112, .33, .022), (124, .50, .024), (137, .43, .023), (150, .53, .026), (163, .46, .024), (175, .55, .026)):
            x = x + rng.uniform(-3, 3); path = fall(np.interp(x, (98, 180), (.10, .95)) + rng.uniform(-.05, .05), x, side, L + rng.uniform(-.03, .03), .022, 16); path[8:, 0] += .010 * np.sin(np.arange(8) * .9 + x); parts.append(lock(path, wd, .012, rng.uniform(0, .86)))
    return parts


# ------------------------------------------------------------------ small things
def tube(path, r, around, box, turns=1.0, flat=1.0):
    k = len(path); go = unit(np.gradient(path, axis=0)); a = unit(np.cross(go, V(0, 0, 1) + V(.01, 0, 0))); b = np.cross(go, a); t = np.linspace(0, 2 * np.pi, around + 1); r = np.broadcast_to(np.asarray(r, float), (k,)) if np.ndim(r) < 2 else r
    p = path[:, None] + (a[:, None] * np.cos(t)[None, :, None] + b[:, None] * np.sin(t)[None, :, None] * flat) * (r[:, None, None] if r.ndim == 1 else r[..., None]); g = grid(p[:, ::-1], rect(box, np.linspace(0, turns, around + 1)[None] * np.ones((k, 1)), np.linspace(0, 1, k)[:, None] * np.ones((1, around + 1))), True)
    if ((g["n"].reshape(k, -1, 3) * (p[:, ::-1] - path[:, None])).sum(-1).mean()) < 0: g["i"] = g["i"][:, ::-1]; g["n"] = -g["n"]
    return g


def stick(rng):
    """One branch, bent as it grew: thicker at the top, knots, a fork cut short. Its foot at the origin."""
    y = np.r_[np.linspace(0, 1.62, 19)]; path = np.c_[.020 * np.sin(y * 3.1) + .012 * np.sin(y * 7.3 + 1), y, .016 * np.sin(y * 2.3 + .6) + .008 * np.sin(y * 8.1)]; path[:, [0, 2]] -= path[0, [0, 2]]; path[-3:] += V(.022, 0, .008) * np.array([[.2], [1.0], [2.1]]); r = np.interp(y, (0, .06, 1.2, 1.5, 1.62), (.0125, .0135, .0165, .021, .013)) * (1 + .10 * np.sin(y * 17) * np.sin(y * 5.1)); r[[6, 12]] *= 1.22
    g = tube(path, r, 7, WOOD); cap = tube(np.array([path[-1], path[-1] + V(.005, .010, .002)]), V(.0125, .001), 7, (WOOD[0], WOOD[1], WOOD[2], 40)); b = path[14] + V(0, .02, 0); twig = tube(np.array([b, b + V(-.028, .034, .012), b + V(-.043, .060, .016), b + V(-.045, .063, .016)]), V(.014, .011, .009, .001), 6, (WOOD[0], WOOD[1], WOOD[2], 200)); return [g, cap, twig], path


def pouch(clothes):
    """A little woven bag for seeds, hung at the left hip on a cord that goes round the waist."""
    k = clothes["v"]; band = k[(abs(k[:, 1] - .985) < .03) & (abs(k[:, 0]) < .30)]; a = np.arctan2(band[:, 0], band[:, 2]); t = np.linspace(0, 2 * np.pi, 41); r = np.array([np.percentile(np.hypot(*band[abs(np.angle(np.exp(1j * (a - x)))) < .16][:, [0, 2]].T), 92) if (abs(np.angle(np.exp(1j * (a - x)))) < .16).any() else np.nan for x in t[:-1]]); r = np.where(np.isnan(r), np.nanmean(r), r); r = gaussian_filter1d(r, 1.4, mode="wrap") + .008; r = np.r_[r, r[0]]
    ring = np.c_[np.sin(t) * r, .985 + .010 * np.cos(t * 2), np.cos(t) * r]; out = [tube(ring, .0075, 5, (SACK[0], SACK[1] + 92, SACK[2], 34))]; w = np.radians(62); c = V(np.sin(w), 0, np.cos(w)); at = c * (np.interp(w, t, r) + .022) + V(0, .985, 0); side = V(c[2], 0, -c[0])
    s = np.linspace(0, 1, 9); th = np.linspace(0, 2 * np.pi, 13); R = np.interp(s, (0, .10, .22, .5, .8, .95, 1), (.030, .020, .032, .052, .046, .024, .001)); p = at + V(0, .012, 0) + np.stack([np.cos(th)[None, :, None] * side * R[:, None, None] + np.sin(th)[None, :, None] * c * R[:, None, None] * .55]).sum(0) + (V(0, -1, 0) * (s * .135)[:, None])[:, None]
    g = grid(p, rect((SACK[0], SACK[1], SACK[2], 90), np.linspace(0, 1, 13)[None] * np.ones((9, 1)), s[:, None] * np.ones((1, 13))), True); mid = p.mean(1, keepdims=True)
    if (g["n"].reshape(9, 13, 3) * (p - mid)).sum() < 0: g["i"] = g["i"][:, ::-1]; g["n"] = -g["n"]
    return out + [g]


# ------------------------------------------------------------------ paint
def streaks(w, h, rng, coarse):
    a = gaussian_filter(rng.normal(size=(h, w)), (90, coarse), mode="wrap"); return a / a.std()


def painting():
    old = {n: [np.asarray(Image.open(P + n + "_%s.png" % k).convert("RGB")).astype(float) for k in ("paint", "form")] for n in ("sage", "hero_cloth", "hero_skin")}; C = np.zeros((SIZE, SIZE, 3)) + (150, 120, 90); N = np.zeros((SIZE, SIZE, 3)) + (128, 128, 255)
    for name, (src, (l, t, w, h), x, y, s) in AT.items():
        c, n = old[src]; a, b = int(round(l * 2048)), int(round(t * 2048)); e, f = int(round(w * 2048)), int(round(h * 2048)); c, n = c[b:b + f, a:a + e], n[b:b + f, a:a + e]; size = (int(round(e * s)), int(round(f * s))); lum = c @ V(.30, .59, .11)
        if name in ("cloth", "scarf"):
            red = sm(38, 80, c[..., 0] - c[..., 1] * 1.02)[..., None]; ivory = lum[..., None] / 188 * V(221, 211, 190); earth = (lum[..., None] / 92) ** .9 * V(139, 101, 60); dark = sm(75, 45, lum)[..., None] * (1 - red); c = (ivory * (1 - red) + earth * red) * (1 - dark) + c * dark
        if name == "skin": c = c * V(.90, .86, .84)
        if name == "face": hairy = sm(46, 30, c[..., 0] - c[..., 2])[..., None] * sm(95, 125, lum)[..., None]; c = c * (1 - hairy) + (c * .25 + V(206, 194, 182) * .75) * hairy
        if name in ("beard", "brows"): c = lum[..., None] / 200 * V(214, 210, 203) + 4
        C[y:y + size[1], x:x + size[0]] = np.asarray(Image.fromarray(np.clip(c, 0, 255).astype("uint8")).resize(size, Image.LANCZOS))[:SIZE - y, :SIZE - x]; q = np.asarray(Image.fromarray(np.clip(n, 0, 255).astype("uint8")).resize(size, Image.LANCZOS)).astype(float); N[y:y + size[1], x:x + size[0]] = q[:SIZE - y, :SIZE - x]
    rng = np.random.default_rng(5)
    def relief(z, k): gy, gx = np.gradient(z); n = unit(np.stack([-gx * k, gy * k, np.ones_like(z)], -1)); return n * 127.5 + 127.5
    x, y, w, h = HAIR; z = streaks(w, h, rng, 7) * .9 + streaks(w, h, rng, 2.2) * .55 + streaks(w, h, rng, .8) * .25; z = z / z.std(); f = np.linspace(0, 1, h)[:, None]; tone = 176 + 20 * np.clip(z, -2.4, 1.8) + 10 * sm(.1, .6, f); C[y:y + h, x:x + w] = tone[..., None] / 200 * V(205, 202, 197); N[y:y + h, x:x + w] = relief(z, .42)
    x, y, w, h = WOOD; z = streaks(w, h, rng, 3) * .8 + streaks(w, h, rng, 1) * .4; hold = np.exp(-((np.linspace(1.62, 0, h) - 1.08) / .10) ** 2)[:, None] * 0; C[y:y + h, x:x + w] = ((78 + 15 * z) / 80)[..., None] * V(88, 62, 42); N[y:y + h, x:x + w] = relief(z, .6)
    x, y, w, h = SACK; j, i = np.mgrid[0:h, 0:w]; weave = np.where(((i // 5) + (j // 5)) % 2, 1.08, .86) * (1 + .05 * rng.normal(size=(h, w))); C[y:y + h, x:x + w] = weave[..., None] * V(126, 96, 58); C[y + 24:y + 30, x:x + w] *= V(.66, .60, .55); C[y + 60:y + 66, x:x + w] *= V(.66, .60, .55); C[y + 92:y + h, x:x + w] = (weave[92:h])[..., None] * V(104, 78, 50); N[y:y + h, x:x + w] = relief(np.sin(i * 1.25) * np.sin(j * 1.25), .5)
    Image.fromarray(np.clip(C, 0, 255).astype("uint8")).save(P + "keeper_paint.png"); Image.fromarray(np.clip(N, 0, 255).astype("uint8")).save(P + "keeper_form.png")


def main():
    rng = np.random.default_rng(11); sage, skin, cloth = load("sage_mesh_0"), load("hero_mesh_0"), load("hero_mesh_1"); part = lambda d: d["part"][d["i"][:, 0]]; parts = []
    size = lambda d, m: np.ptp(d["v"][m], axis=0); inside = lambda d, box: ((d["uv"][d["i"]] >= V(box[0], box[1]) - 1e-4) & (d["uv"][d["i"]] <= V(box[0] + box[2], box[1] + box[3]) + 1e-4)).all((1, 2))
    # the old head, its beard, brows and eyes, onto the hero's neck
    y = sage["v"][sage["i"]][:, :, 1]; x = abs(sage["v"][sage["i"]][:, :, 0])
    for name in ("face", "beard", "brows", "eyes"):
        keep = inside(sage, AT[name][1]) & (y.min(1) > (.595 if name == "face" else .44)) & (x.max(1) < .125); q = moved(cut(sage, keep), name); q["v"] = q["v"] + LIFT; h = q["v"][:, 1]
        if name == "beard": s = .82 * sm(1.38, 1.62, h) + .18; parts.append(bound(q, (("Head", s), ("spine_03", 1 - s))))
        else: s = sm(1.525, 1.615, h); a = sm(1.545, 1.50, h); parts.append(bound(q, (("Head", s), ("neck_01", (1 - s) * (1 - a)), ("spine_03", (1 - s) * a))))
    head = parts[0]
    k = skin["v"][skin["i"]]; q = cut(skin, (k[:, :, 1].max(1) < 1.625) & (k[:, :, 1].min(1) > 1.44) & (abs(k[:, :, 0]).max(1) < .10)); q["v"][:, [0, 2]] = q["v"][:, [0, 2]] * .95 + V(0, .002)
    old = np.asarray(Image.open(P + "sage_paint.png").convert("RGB")).astype(float); side = head["uv"][(head["v"][:, 1] < 1.66) & (abs(head["v"][:, 0]) > .035)]; c = old[np.clip((side[:, 1] * SIZE).astype(int), 0, 901), np.clip((side[:, 0] * SIZE).astype(int), 0, 901)]; q["uv"][:] = side[np.argmin(np.linalg.norm(c - V(150, 94, 62), axis=1))]; parts.append(q)      # what the collar shows of his neck: one colour, from his own cheek
    parts.append(moved(cut(skin, inside(skin, AT["skin"][1]) & (skin["v"][skin["i"]][:, :, 1].max(1) < 1.31)), "skin"))      # arms, legs, bare feet
    wear = [k for k in np.unique(cloth["part"]) if not ((lambda m: (m[:, 1].min() > 1.57) or (m[:, 1].max() < .13) or (abs(m[:, 0]).min() > .46))(cloth["v"][cloth["part"] == k]))]; on = np.isin(part(cloth), wear); low = inside(cloth, AT["scarf"][1]); clothes = cut(cloth, on); q = moved(cut(cloth, on & ~low), "cloth"); parts.append(lap(q, clothes)); parts.append(moved(cut(cloth, on & low), "scarf"))
    for g in long_hair(head, clothes, rng):
        h = g["v"][:, 1]; s = sm(1.42, 1.66, h) * .85 + .15 * sm(1.25, 1.5, h); parts.append(bound(g, (("Head", s), ("spine_03", 1 - s))))
    for g in pouch(cut(cloth, on & ~low)): parts.append(bound(g, (("pelvis", np.full(len(g["v"]), .75)), ("spine_01", np.full(len(g["v"]), .25)))))
    staff, path = stick(rng); painting(); info = {}
    for name, q in (("body", parts), ("staff", staff)):
        o = 0; T = []
        for g in q: T.append(np.asarray(g["i"]) + o); o += len(g["v"])
        A = dict(v=np.concatenate([g["v"] for g in q]), n=unit(np.concatenate([g["n"] for g in q])), uv=np.concatenate([g["uv"] for g in q]), i=np.concatenate(T))
        if name == "body": A["b"] = np.concatenate([g["b"] for g in q]); A["w"] = np.concatenate([g["w"] for g in q])
        blob = b"".join(A[k].astype("<i4" if k in "ib" else "<f4").tobytes() for k in A); open(D + name + ".bin", "wb").write(blob); info[name] = dict(verts=len(A["v"]), tris=len(A["i"]), order=list(A)); print(name, len(A["v"]), "corners", len(A["i"]), "triangles"); np.savez(D + name + ".npz", **A)
    json.dump(info, open(D + "keeper.json", "w"))


if __name__ == "__main__": main()
