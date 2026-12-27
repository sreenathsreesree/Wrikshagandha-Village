"""Draws the slice's map from level_map.py: the plain map for the game, and the sheet with its key.
    python draw_map.py OUT_DIR"""
import math, sys, os
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from level_map import *

S = 16; M = 26; W, H = int(HALF[0] * 2 * S), int(HALF[1] * 2 * S); OUT = sys.argv[1]
F = "/usr/share/fonts/opentype/inter/InterDisplay-%s.otf"
font = lambda k, w="SemiBold": ImageFont.truetype(F % w, k)
hx = lambda c: tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
px = lambda x, y: ((x + HALF[0]) * S, (HALF[1] - y) * S)


def ground():
    k = 3; x = (np.arange(W // k) + .5) * k / S - HALF[0]; y = HALF[1] - (np.arange(H // k) + .5) * k / S; X, Y = np.meshgrid(x, y); Z = height(X, Y); K = kinds(X, Y)
    pal = np.array([hx(c) for c in ("a9bf72", "dcbd8c", "8a6a48", "d8c79a", "7f9d57", "d9b98a", "9dbb4c", "a39b8b", "8fa39a", "a9ad68", "acc85e", "cf8f62")], float); C = pal[K]; C = C * (.92 + .16 * vn(X, Y, 5.0))[..., None]
    g = np.gradient(Z, k / S); sh = (-g[1] * .6 + g[0] * -.8); C = C * (1 + np.clip(sh, -.55, .55) * .55)[..., None]; C = C * (1 + .012 * (Z - 4))[..., None]
    f = np.abs(((Z / 1.0 + .5) % 1) - .5) / (np.hypot(*g) + 1e-3) * 1.0; C = np.where((f < .16)[..., None] & (K != 2)[..., None], C * .88, C)
    w = (shore(X, Y) < -.7) | (polyline(X, Y, STREAM)[0] < 1.5) | (channel(X, Y) < .6); C = np.where(w[..., None], np.array(hx("6fa9b5")) * (1 + .10 * vn(X, Y, 3)[..., None]), C)
    rows = np.isin(K, (8,)) & (((X * .35 + Y) % 1.1) < .42); C = np.where(rows[..., None], C * np.where((K == 8)[..., None], np.array([.92, 1.03, .80]), .90), C)
    return Image.fromarray(np.clip(C, 0, 255).astype("uint8")).resize((W, H), Image.LANCZOS)


def turned(x, y, a, pts): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return [px(x + u * c - v * s, y + u * s + v * c) for u, v in pts]


def draw(im):
    d = ImageDraw.Draw(im, "RGBA"); sh = Image.new("RGBA", im.size, (0, 0, 0, 0)); ds = ImageDraw.Draw(sh); trees = []; G = scatter(); hd = lambda c, k: tuple(int(v * k) for v in hx(c))
    def tree(x, y, r, c):
        X, Y = px(x, y); r *= S * .5; ds.ellipse([X - r + 9, Y - r + 12, X + r + 9, Y + r + 12], fill=(40, 40, 20, 80)); trees.append((X, Y, r, hx(c)))
    for x, y, _, _, s in G["neem_far"]: tree(x, y, 5.4 * s * .8, "5f8443")
    for k, (h, w, c, P) in TREES.items(): [tree(x, y, w * .82, c) for x, y in P]
    im.paste(Image.alpha_composite(im.convert("RGBA"), sh.filter(ImageFilter.GaussianBlur(4))).convert("RGB")); d = ImageDraw.Draw(im, "RGBA")
    for x, y, w, h, t, _ in BEDS: d.polygon(turned(x, y, t, [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]), fill=hx("7a5a3c"), outline=hx("5a3d24"), width=3); [d.ellipse([c[0] - 5, c[1] - 5, c[0] + 5, c[1] + 5], fill=hx("7fb04a")) for u in np.arange(-w / 2 + .4, w / 2, .6) for v in np.arange(-h / 2 + .4, h / 2, .75) for c in turned(x, y, t, [(u, v)])]
    for q, _, _ in FENCES: d.line([px(*p) for p in q], fill=hx("7a5230"), width=4)
    for q, _ in WALLS: d.line([px(*p) for p in q], fill=hx("8f8778"), width=9)
    for (u, v), n in SLABS: [d.line(turned(u[0] + (v[0] - u[0]) * (k + .5) / n, u[1] + (v[1] - u[1]) * (k + .5) / n, math.degrees(math.atan2(v[1] - u[1], v[0] - u[0])), [(0, -.9), (0, .9)]), fill=hx("b8ad9a"), width=6) for k in range(n)]
    for n, c in (("shrub_green", "6a9440"), ("shrub_pink", "d9779a"), ("shrub_yellow", "e3b83c"), ("shrub_red", "cf5236"), ("marigold", "e89a2e")):
        for x, y, _, _, s in G[n]:
            if abs(x) < 50 and abs(y) < 50: X, Y = px(x, y); r = (.5 if n != "marigold" else .16) * s * S; d.ellipse([X - r, Y - r, X + r, Y + r], fill=hx("55803a")); q = r * .55; d.ellipse([X - q, Y - q, X + q, Y + q], fill=hx(c))
    for x, y, r in ROCKS: X, Y = px(x, y); r *= S * .95; d.ellipse([X - r + 5, Y - r * .85 + 8, X + r + 5, Y + r * .85 + 8], fill=(40, 40, 20, 90)); d.ellipse([X - r, Y - r * .85, X + r, Y + r * .85], fill=hx("8f8778"), outline=hx("6f685b"), width=2); d.ellipse([X - r * .6, Y - r * .6, X + r * .35, Y + r * .2], fill=hx("a39b8b"))
    for n, x, y, a, l, w in BRIDGES: d.polygon(turned(x, y, a, [(-l / 2, -w / 2), (l / 2, -w / 2), (l / 2, w / 2), (-l / 2, w / 2)]), fill=hx("9a7048"), outline=hx("5a3d24"), width=3)
    [d.line([px(*STREAM[i]), px(*STREAM[i + 1])], fill=hx("eaf4f4"), width=48) for i in range(1, len(STREAM) - 2) if STREAM_BED[i] - STREAM_BED[i + 1] > .5 and math.dist(STREAM[i], STREAM[i + 1]) < 2.2]
    for q in HOUSES + [(7, "", "", "thatch", SHED[0], SHED[1], SHED[2] - 90, 8.6, 5.0)]:
        x, y, t, w, dd, kind = q[4], q[5], q[6], q[7], q[8], q[3]; e = .6; a, b = w / 2 + e, dd / 2 + e; c1, c2 = ("d6b56c", "bf9b54") if kind == "thatch" else ("b9603c", "a04f30"); R, R2 = hx(c1), hx(c2); O = hx("6e331f") if kind != "thatch" else hx("7a5a2a")
        if kind == "octagon": box = [(a * 1.05 * math.cos(k * math.pi / 4 + .39), a * 1.05 * math.sin(k * math.pi / 4 + .39)) for k in range(8)]
        else: box = [(-a, -b), (a, -b), (a, b), (-a, b)]
        d.polygon([(p[0] + 10, p[1] + 13) for p in turned(x, y, t, box)], fill=(40, 30, 15, 90)); d.polygon(turned(x, y, t, box), fill=R, outline=O, width=3)
        if kind == "octagon": [d.polygon(turned(x, y, t, [box[k], box[(k + 1) % 8], (0, 0)]), fill=R2) for k in range(0, 8, 2)]
        elif kind == "hip": c = a - b * .8; d.polygon(turned(x, y, t, [(-a, b), (a, b), (c, 0), (-c, 0)]), fill=R2); d.line(turned(x, y, t, [(-c, 0), (c, 0)]), fill=O, width=4); [d.line(turned(x, y, t, [(s * c, 0), (s * a, v)]), fill=O, width=3) for s in (-1, 1) for v in (-b, b)]
        else: d.polygon(turned(x, y, t, [(-a, 0), (a, 0), (a, b), (-a, b)]), fill=R2); d.line(turned(x, y, t, [(-a, 0), (a, 0)]), fill=O, width=4)
        if kind == "cross": d.polygon(turned(x, y, t, [(-w / 2 - .6, -b - 2.6), (-w / 2 + 4.0, -b - 2.6), (-w / 2 + 4.0, 0), (-w / 2 - .6, 0)]), fill=R, outline=O, width=3); d.line(turned(x, y, t, [(-w / 2 + 1.7, -b - 2.6), (-w / 2 + 1.7, 0)]), fill=O, width=4)
        if kind == "porch": d.polygon(turned(x, y, t, [(-1.9, -b - 1.0), (1.9, -b - 1.0), (1.9, -b + .2), (-1.9, -b + .2)]), fill=R, outline=O, width=3)
        if kind != "octagon": f = -b - (1.1 if kind == "porch" else .15); d.line(turned(x, y, t, [(-1.0, f), (1.0, f)]), fill=(255, 246, 220), width=9)
    cx, cy, r, _ = SQUARE; X, Y = px(cx, cy); r *= S; d.ellipse([X - r, Y - r, X + r, Y + r], fill=hx("cfc4b0"), outline=hx("8a7f70"), width=9)
    for a, w in STAIRS: R_ = r / S; [d.polygon([px(cx + u * math.cos(math.radians(a)) - v * math.sin(math.radians(a)), cy + u * math.sin(math.radians(a)) + v * math.cos(math.radians(a))) for u, v in ((R_ + k * .5, -w / 2), (R_ + k * .5 + .5, -w / 2), (R_ + k * .5 + .5, w / 2), (R_ + k * .5, w / 2))], fill=hx("ddd3c2"), outline=hx("8a7f70"), width=2) for k in range(4)]
    for X, Y, r, c in sorted(trees, key=lambda q: q[2]): d.ellipse([X - r, Y - r, X + r, Y + r], fill=tuple(int(v * .80) for v in c) + (255,)); d.ellipse([X - r * .82, Y - r * .92, X + r * .62, Y + r * .55], fill=c + (255,)); d.ellipse([X - r * .55, Y - r * .7, X + r * .1, Y - r * .05], fill=tuple(min(255, int(v * 1.12)) for v in c) + (255,))
    for q in ((-26.0, 35.6, 1.5), (-23.5, 34.9, 1.3)): X, Y = px(*q[:2]); r = q[2] * S; d.ellipse([X - r, Y - r, X + r, Y + r], fill=hx("c9a55a"), outline=hx("8a6a30"), width=3)
    X, Y = px(-31.4, 25.2); r = 4 * S; d.ellipse([X - r, Y - r, X + r, Y + r], outline=hx("b98f55"), width=4); d.polygon(turned(26.2, -25.8, 70, [(-2.3, 0), (-1.3, -.7), (1.3, -.7), (2.3, 0), (1.3, .7), (-1.3, .7)]), fill=hx("7a4f2e")); d.polygon(turned(21.8, -20.6, 0, [(-1.4, -2.2), (2.0, -2.2), (2.0, 2.2), (-1.4, 2.2)]), fill=hx("cfc4b0"), outline=hx("8a7f70"), width=2)
    for i in range(22): a = i * 2 * math.pi / 22; X, Y = px(cx + 10.0 * math.cos(a), cy + 10.0 * math.sin(a)); r = 3.6 * S; d.ellipse([X - r, Y - r, X + r, Y + r], fill=hx("47733a") + (70,))
    X, Y = px(15.6, 22.0); d.ellipse([X - 23, Y - 23, X + 23, Y + 23], fill=hx("3f6f78"), outline=hx("a59884"), width=9); X, Y = px(28.2, -10.6); d.ellipse([X - 23, Y - 23, X + 23, Y + 23], fill=hx("a5764f"), outline=hx("5d3d26"), width=4)
    d.line([px(-13.0, 37.6), px(-10.2, 37.6)], fill=hx("6a4326"), width=8); [d.ellipse([px(x, y)[0] - 40 * k, px(x, y)[1] - 40 * k, px(x, y)[0] + 40 * k, px(x, y)[1] + 40 * k], fill=hx("d9b45e"), outline=hx("a88338"), width=3) for x, y, k in HAY]
    for nm, n, s, c, x, y, r, f in [q for q in ANIMALS if q[0] != "Butterfly"] + [("Cow", 4, 0, "", 22.0, 11.0, 0, 0), ("Hen", 8, 0, "", -16.0, 23.4, 0, 0)]: X, Y = px(x, y); t = f"{nm} ×{n}"; w = d.textlength(t, font=font(19)); d.rounded_rectangle([X - w / 2 - 7, Y - 15, X + w / 2 + 7, Y + 15], 10, fill=(255, 255, 255, 215)); d.text((X, Y), t, font=font(19), fill=hx("4a3a2a"), anchor="mm")


SPOT = {7: (21.8, 14.4), 11: (0, 10), 12: (17.8, 21.6), 13: (42, -32), 14: (22.6, -18.0), 15: (0.4, -49.0), 16: (14.4, -47.5), 17: (9.4, -23.8), 18: (-9.4, -14.6), 19: (-50, -18), 20: (-30.2, -20.8), 21: (-31.4, 25.2), 22: (-27.6, 37.4), 23: (-47, 14.6), 24: (-8.8, 38.4), 25: (28.4, -12.6), 26: (38.0, 22.6), 27: (45.4, 56.6), 28: (-11.5, 49.0), 29: (14.6, -58.0)}


def marks(im):
    d = ImageDraw.Draw(im, "RGBA")
    def pin(x, y, t, c, r=21): X, Y = px(x, y); d.ellipse([X - r - 3, Y - r - 3, X + r + 3, Y + r + 3], fill=(255, 255, 255)); d.ellipse([X - r, Y - r, X + r, Y + r], fill=c); d.text((X, Y), str(t), font=font(26, "Bold"), fill="white", anchor="mm")
    for q in HOUSES: pin(q[4], q[5], q[0], hx("7a2f1b"))
    for n, *_ in PLACES: pin(*SPOT[n], n, hx("2f5f3a" if n != 7 else "b08a3c"))
    for n, _, x, y in SECRETS: pin(x, y, n, hx("6a4a8a"), 18)
    for i in range(0, 129, 10): X = i * S; d.line([X, H - 12, X, H], fill=(60, 45, 30), width=3)
    X, Y = 46, H - 56; d.rounded_rectangle([X - 18, Y - 34, X + 10 * S + 24, Y + 30], 12, fill=(255, 250, 238, 225)); d.line([X, Y + 14, X + 10 * S, Y + 14], fill=(60, 45, 30), width=6); d.text((X + 5 * S, Y - 10), "10 m", font=font(26), fill=(60, 45, 30), anchor="mm")
    X, Y = W - 60, 78; d.ellipse([X - 40, Y - 46, X + 40, Y + 46], fill=(255, 250, 238, 225)); d.polygon([(X, Y - 36), (X - 13, Y + 6), (X + 13, Y + 6)], fill=hx("7a2f1b")); d.text((X, Y + 24), "N", font=font(28, "Bold"), fill=(60, 45, 30), anchor="mm")


im = ground(); draw(im); marks(im); im.resize((1400, 1400), Image.LANCZOS).save(OUT + "/map.png", optimize=True)
# the sheet: the map and its key
L = 980; pad = 60; sheet = Image.new("RGB", (W + L + pad * 3, H + pad * 2 + 130), hx("f7efdf")); sheet.paste(im, (pad, pad + 130)); d = ImageDraw.Draw(sheet); ink = hx("3b2a1c"); d.text((pad, pad - 6), "Wrikshagandha: village slice map", font=font(66, "Bold"), fill=ink); d.text((pad, pad + 76), "128 × 128 metres, grown around water, shade and walking feet. White line on a roof: its front.", font=font(32, "Medium"), fill=hx("7a6552"))
x, y = W + pad * 2, pad + 130
def head(t): global y; y += 8; d.text((x, y), t, font=font(36, "Bold"), fill=hx("7a2f1b")); y += 48
def row(n, t, s, c): global y; d.ellipse([x, y, x + 40, y + 40], fill=c); d.text((x + 20, y + 20), str(n), font=font(22, "Bold"), fill="white", anchor="mm"); d.text((x + 56, y - 2), t, font=font(27, "SemiBold"), fill=ink); d.text((x + 56, y + 28), s, font=font(20, "Medium"), fill=hx("7a6552")); y += 54
head("Buildings (tiled; the cow shed thatched)")
for q in HOUSES:
    if q[0] == 8: row(7, "Cow shed", "Thatched, four cows, fenced yard, hay, cart. FINISHED, not blocks", hx("b08a3c"))
    row(q[0], q[2], f"{q[7]:g} × {q[8]:g} m. {q[13]}" + (". Walk inside" if q[12] else ""), hx("7a2f1b"))
head("Places")
for n, _, t, _, _, s in PLACES[1:]: row(n, t, s, hx("2f5f3a"))
head("Small secrets")
for n, t, _, _ in SECRETS: row(n, t, "Found by wandering; no marker in the game", hx("6a4a8a"))
print("key ends at", y, "of", sheet.height); sheet.save(OUT + "/map_sheet.png", optimize=True)
