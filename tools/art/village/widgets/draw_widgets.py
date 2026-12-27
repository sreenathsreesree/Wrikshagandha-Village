"""The village's buttons: dark wood, a brass rim, cream signs (after the founder's screen picture, 26 December 2026).

All of it drawn here; one picture (atlas) holds every button, sign and frame.   python draw_widgets.py OUT.png [air.png map_out.png]
Places in the atlas are repeated in scripts/village/village_widgets.gd (PLACES)."""
import math, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

Z = 4; ATLAS = Image.new("RGBA", (1024, 1024)); PLACES = {}
CREAM, SHADE, GOLD, PALE, WOOD, WOOD2, EDGE = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in ("fbf0d6", "e2cda0", "c99a5b", "f6dda6", "2b1a10", "3d2719", "1a0f08")]


def put(name, im, x, y): ATLAS.paste(im, (x, y)); PLACES[name] = (x, y, im.width, im.height)
def fit(im, w, h): return im.resize((w, h), Image.LANCZOS)
def grid(w, h): y, x = np.mgrid[0:h, 0:w] + .5; return x, y
def smooth(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def over(base, colour, alpha): a = np.clip(alpha, 0, 1)[..., None]; c = np.asarray(colour, float) / 255; c = np.broadcast_to(c, base.shape[:2] + (3,)) if c.ndim == 1 else c; out = base[..., 3:] * (1 - a) + a; rgb = (base[..., :3] * base[..., 3:] * (1 - a) + c * a) / np.maximum(out, 1e-6); base[..., :3] = rgb; base[..., 3:] = out
def image(a): return Image.fromarray((np.clip(a, 0, 1) * 255).round().astype("u1"), "RGBA")


def wood(w, h, seed=1):
    r = np.random.default_rng(seed); n = np.asarray(Image.fromarray((r.random((max(4, h // 5), max(4, w // 90))) * 255).astype("u1")).resize((w, h), Image.BICUBIC), float) / 255; x, y = grid(w, h); t = np.clip(.30 + .5 * (n - .5) + .35 * (1 - y / h), 0, 1)[..., None]; return (np.array(WOOD) * (1 - t) + np.array(WOOD2) * t)


def skin(w, h, radius, pad, rim=3.4, glow=0.0, fill=.93):
    """A plate w x h with round ends: dark wood, an engraved line, a brass rim lit from above, its shadow."""
    W, H = (w + 2 * pad) * Z, (h + 2 * pad) * Z; x, y = grid(W, H); x, y = x / Z - pad - w / 2, y / Z - pad - h / 2; qx, qy = np.maximum(np.abs(x) - (w / 2 - radius), 0), np.maximum(np.abs(y) - (h / 2 - radius), 0); d = radius - np.hypot(qx, qy) if radius else 0; inner = np.minimum(w / 2 - np.abs(x), h / 2 - np.abs(y)); d = np.minimum(d, inner); a = np.zeros((H, W, 4)); aa = .6
    if glow: over(a, (255, 150, 40), glow * np.exp(-(np.maximum(-d, 0) / 9.0) ** 1.35) * (d < rim)); over(a, (255, 205, 110), glow * .8 * np.exp(-(np.maximum(-d, 0) / 3.4) ** 1.4) * (d < rim))
    else: ds = d + 0; over(a, (10, 5, 2), .50 * smooth(-7, 3, ds + y / h * 2.2))
    over(a, wood(W, H), fill * smooth(-aa, aa, d)); over(a, EDGE, .85 * smooth(-aa, aa, d) * smooth(rim + 3.4, rim + 1.4, d)); lit = (.55 - .55 * (y / (h / 2)))[..., None] * .8 + .1
    brass = np.array((250, 190, 90) if glow else GOLD) * (1 - lit) + np.array((255, 240, 190) if glow else PALE) * lit; over(a, EDGE, smooth(-1.4 - aa, -1.4 + aa, d) * smooth(1.4, .2, d) * (0 if glow else 1)); over(a, brass, smooth(-aa, aa, d) * smooth(rim + aa, rim - aa, d))
    over(a, GOLD, .30 * smooth(1.0, .2, np.abs(d - rim - 4.6))); return fit(image(a), w + 2 * pad, h + 2 * pad)


def sign(size, draw, turn=0.0):
    """A cream sign on a 100 x 100 field, a little shaded below, with a soft dark edge so it reads on anything."""
    k = size * Z / 100; m = Image.new("L", (size * Z,) * 2); d = ImageDraw.Draw(m); P = lambda *q: [(q[i] * k, q[i + 1] * k) for i in range(0, len(q), 2)]
    def line(w, *q): pts = P(*q); d.line(pts, 255, int(w * k), joint="curve"); [d.ellipse((x - w * k / 2, y - w * k / 2, x + w * k / 2, y + w * k / 2), 255) for x, y in pts]
    def poly(*q, c=255): d.polygon(P(*q), c)
    def disc(x, y, r, c=255): d.ellipse(((x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k), c)
    draw(line, poly, disc, d, k)
    if turn: m = m.rotate(-turn, Image.BICUBIC, center=(50 * k, 55 * k))
    M = np.asarray(m, float) / 255; y = np.linspace(0, 1, m.height)[:, None, None]; c = np.array(CREAM) * (1 - y * .75) + np.array(SHADE) * y * .75; a = np.zeros(M.shape + (4,)); dark = np.asarray(m.filter(ImageFilter.GaussianBlur(1.3 * k)), float) / 255; over(a, (12, 6, 2), np.clip(dark * 1.3, 0, 1) * .55); over(a, np.broadcast_to(c, M.shape + (3,)), M); return fit(image(a), size, size)


def hand(line, poly, disc, d, k):
    for x0, x1, y in ((37.5, 32.5, 25), (46.5, 44.5, 16), (55.5, 57, 17.5), (64, 69, 27)): line(8.6, x0, 60, x1, y)
    line(10.0, 41, 80, 27, 66, 17.5, 52); poly(33, 52, 68.5, 52, 67.5, 70, 61, 84, 53, 89, 46, 88.5, 38, 82, 32, 68); disc(52, 74, 15.4); disc(45, 72, 12)
def run(line, poly, disc, d, k):
    line(12.5, 55, 34, 47, 54); line(8.4, 47, 55, 62, 65, 58, 86); line(8.4, 46, 55, 39, 72, 19, 76); line(6.8, 56, 33, 67, 46, 80, 41); line(6.8, 54, 32, 38, 35, 32, 50); disc(63, 17, 9)
def walk(line, poly, disc, d, k):
    line(12.0, 50, 34, 47, 57); line(8.6, 48, 57, 57, 73, 60, 90); line(8.6, 46, 57, 42, 74, 31, 88); line(6.8, 51, 35, 61, 47, 66, 57); line(6.8, 49, 35, 39, 46, 36, 58); disc(52, 17, 9)
def book(line, poly, disc, d, k):
    for s in (-1, 1): X = lambda v: 50 + s * v; poly(X(2), 30, X(10), 25, X(22), 23, X(38), 25, X(38), 70, X(24), 68, X(10), 70, X(2), 75); line(3.0, X(43), 32, X(43), 77, X(24), 75, X(6), 80)
def gear(line, poly, disc, d, k):
    for i in range(8): a = math.tau * i / 8; c, s = math.cos(a), math.sin(a); q = []; [q.extend((50 + c * r - s * w, 50 + s * r + c * w)) for r, w in ((22, -8.4), (38, -6.2), (38, 6.2), (22, 8.4))]; poly(*q)
    disc(50, 50, 28); disc(50, 50, 13, 0)
def chart(line, poly, disc, d, k):
    poly(14, 24, 36, 31, 36, 80, 14, 73); poly(39, 31, 61, 24, 61, 73, 39, 80); poly(64, 24, 86, 31, 86, 80, 64, 73)
    d.line([(20 * k, 60 * k), (30 * k, 50 * k), (44 * k, 56 * k), (56 * k, 40 * k), (70 * k, 50 * k), (80 * k, 44 * k)], 120, int(2.6 * k))
def person(line, poly, disc, d, k): disc(50, 32, 15); d.pieslice((20 * k, 52 * k, 80 * k, 116 * k), 180, 360, 255); d.rectangle((20 * k, 84 * k, 80 * k, 100 * k), 0)
def close(line, poly, disc, d, k): line(9, 27, 27, 73, 73); line(9, 73, 27, 27, 73)


def pouch(size):
    """The bag: red cotton, a woven gold border, tied with a cord."""
    k = size * Z / 100; n = size * Z; im = Image.new("RGBA", (n, n)); d = ImageDraw.Draw(im); P = lambda q: [(x * k, y * k) for x, y in q]; curve = lambda f, a, b, m=60: [f(a + (b - a) * i / m) for i in range(m + 1)]
    side = curve(lambda t: (50 + (8 + 28 * math.sin(t * math.pi * .56) ** .9) , 34 + 52 * t), 0, 1); shape = side + [(100 - x, y) for x, y in side[::-1]]; base = [(50 + 34 * math.cos(a), 84 + 8 * math.sin(a)) for a in np.linspace(0, math.pi, 30)]
    d.polygon(P(side + base[1:] + [(100 - x, y) for x, y in side[::-1]]), (176, 34, 30, 255)); body = im.getchannel("A").copy()
    for i, x in enumerate(np.linspace(-1, 1, 9)): d.line(P([(50 + x * 7, 34), (50 + x * 20, 52), (50 + x * 31, 88)]), (128, 18, 20, 255) if i % 2 else (212, 66, 52, 255), int(1.7 * k))
    band = Image.new("RGBA", (n, n)); b = ImageDraw.Draw(band); b.polygon(P([(10, 66)] + curve(lambda t: (10 + 80 * t, 66 + 5 * math.sin(t * math.pi)), 0, 1) + curve(lambda t: (90 - 80 * t, 84 + 6 * math.sin(t * math.pi)), 0, 1)), (150, 24, 24, 255))
    for y0 in (66, 81.5): b.line(P(curve(lambda t: (10 + 80 * t, y0 + 5.4 * math.sin(t * math.pi)), 0, 1)), (242, 194, 96, 255), int(2.0 * k))
    for i in range(6): t = (i + .5) / 6; x, y = 14 + 72 * t, 74 + 5.4 * math.sin(t * math.pi); [b.polygon(P([(x, y - r), (x + r, y), (x, y + r), (x - r, y)]), c) for r, c in ((4.6, (246, 206, 118, 255)), (2.6, (168, 30, 28, 255)), (1.2, (250, 220, 150, 255)))]
    im.paste(Image.composite(band, im, band.getchannel("A")), (0, 0), Image.fromarray(np.minimum(np.asarray(body), np.asarray(band.getchannel("A"))))); d = ImageDraw.Draw(im)
    frill = [(50 + (13 + 3.2 * math.cos(i * math.pi)) * x, 12 + (3.4 if i % 2 else 0) + 3 * abs(x)) for i, x in enumerate(np.linspace(-1.35, 1.35, 11))]; d.polygon(P(frill + [(60, 32), (40, 32)]), (196, 46, 40, 255)); d.line(P(frill), (242, 194, 96, 255), int(2.0 * k), joint="curve")
    for x in (-6, -2, 2, 6): d.line(P([(50 + x * 1.6, 17), (50 + x * .9, 31)]), (128, 18, 20, 255), int(1.3 * k))
    d.rounded_rectangle((38 * k, 29 * k, 62 * k, 35.5 * k), 3 * k, (244, 200, 108, 255)); d.line(P([(60, 33), (67, 38), (66, 46)]), (244, 200, 108, 255), int(2.2 * k), joint="curve"); d.ellipse((63 * k, 45 * k, 69 * k, 51 * k), (250, 214, 130, 255))
    a = np.asarray(im, float) / 255; x, y = grid(n, n); sh = 1.12 - .42 * smooth(.45, 1.05, np.hypot((x / n - .42) * 1.5, y / n - .50) * 1.5); a = a.copy(); a[..., :3] = np.clip(a[..., :3] * sh[..., None], 0, 1); return fit(image(a), size, size)


def frame(d_):
    """The little map's frame: a dark ring, brass inside and out, small ornaments, N at the top."""
    pad = 22; n = d_ + 2 * pad; W = n * Z; x, y = grid(W, W); x, y = x / Z - n / 2, y / Z - n / 2; r = np.hypot(x, y); R = d_ / 2; a = np.zeros((W, W, 4)); lit = np.clip(.5 - y / d_, 0, 1)[..., None]; brass = np.array(GOLD) * (1 - lit) + np.array(PALE) * lit
    over(a, (10, 5, 2), .5 * smooth(R + 8, R - 2, np.hypot(x, y - 2)) * smooth(R - 13, R - 11, r)); over(a, (0, 0, 0), .45 * smooth(R - 26, R - 11, r) * smooth(R - 10, R - 11, r)); over(a, wood(W, W, 3), smooth(R + .6, R - .6, r) * smooth(R - 12.6, R - 11.4, r))
    for at, w in ((R - 1.6, 1.7), (R - 11.0, 2.2)): over(a, brass, smooth(w + .5, w - .5, np.abs(r - at)))
    im = image(a); d = ImageDraw.Draw(im)
    for t in range(4):
        c, s = math.sin(t * math.pi / 2), -math.cos(t * math.pi / 2); X, Y = (n / 2 + c * (R - 6)) * Z, (n / 2 + s * (R - 6)) * Z
        if t: [d.polygon([(X, Y - q * Z), (X + q * Z, Y), (X, Y + q * Z), (X - q * Z, Y)], f) for q, f in ((9, EDGE + (255,)), (7, GOLD + (255,)), (3.6, WOOD + (255,)))]
    X, Y = n / 2, n / 2 - R + 5; d.rounded_rectangle([q * Z for q in (X - 17, Y - 17, X + 17, Y + 17)], 6 * Z, EDGE + (255,), GOLD + (255,), int(2.0 * Z)); w = 5.0; [d.line([(q[0] * Z, q[1] * Z) for q in seg], CREAM + (255,), int(4.2 * Z)) for seg in (((X - 6.5, Y + 9.5), (X - 6.5, Y - 9.5)), ((X + 6.5, Y + 9.5), (X + 6.5, Y - 9.5)), ((X - 6.5, Y - 8.5), (X + 6.5, Y + 8.5)))]
    return fit(im, n, n)


def arrow(size):
    n = size * Z; k = n / 100; im = Image.new("RGBA", (n, n)); d = ImageDraw.Draw(im)
    for g, c in ((1.0, (28, 15, 8, 235)), (.76, CREAM + (255,))): d.polygon([((50 + x * g) * k, (54 + (y - 4) * g) * k) for x, y in ((0, -46), (34, 38), (0, 22), (-34, 38))], c)
    return fit(im, size, size)


def main(out, air=None, map_out=None):
    put("round", skin(200, 200, 100, 12), 0, 0); put("lit", skin(200, 200, 100, 32, 5.0, 1.0), 232, 0); put("pill", skin(200, 100, 50, 12), 504, 0); put("pill_lit", skin(200, 100, 50, 12, 4.4, .55), 736, 0)
    put("frame", frame(340), 0, 272)
    for i, (n, f, t) in enumerate((("hand", hand, 13), ("run", run, 0), ("walk", walk, 0), ("book", book, 0), ("gear", gear, 0), ("map", chart, 0), ("person", person, 0), ("close", close, 0))): put(n, sign(152, f, t), 400 + (i % 4) * 156, 272 + (i // 4) * 156)
    put("pouch", pouch(200), 0, 668); put("arrow", arrow(96), 210, 668); ATLAS.save(out); print(PLACES)
    if air:                                                    # the village from above, a little warmer, for both maps
        a = np.asarray(Image.open(air).convert("RGB").resize((1024, 1024), Image.LANCZOS), float).copy() / 255; a[:, :22] = a[:, 23:45][:, ::-1]; g = (a @ [.3, .59, .11])[..., None]; a = g + (a - g) * .86; a = a ** .84 * [1.10, 1.0, .82] + [.035, .02, 0]; Image.fromarray((np.clip(a, 0, 1) * 255).round().astype("u1")).save(map_out)


if __name__ == "__main__": main(*sys.argv[1:])
