"""The three things that open: a carved board (settings), a book (journal), a cloth laid open (bag); and their small signs.
    python draw_pages.py OUT_DIR"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "library")); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
from textures import Canvas, leaf, rgb, smooth, ruffled, flower, fbm, noise
import draw_widgets as W_

W, H = 1640, 944; PI = math.pi; Y, X = np.mgrid[0:H, 0:W].astype(float)
def soft(scale, seed, stretch=(1, 1), octaves=3): return sum(nd.gaussian_filter(np.random.default_rng(seed + k).standard_normal((H, W)), (scale * stretch[1] / 2 ** k, scale * stretch[0] / 2 ** k)) * scale / 2 ** k * math.sqrt(stretch[0] * stretch[1]) * 3.2 * .55 ** k for k in range(octaves))
def box(x0, y0, x1, y1, r=0):
    """How far inside a rounded rectangle (px); negative outside."""
    cx, cy, w, h = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2; qx, qy = np.abs(X - cx) - (w - r), np.abs(Y - cy) - (h - r); return r - np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - np.minimum(np.maximum(qx, qy), 0) * (1 if True else 0)
def mix(a, b, t): return a + (np.asarray(b) - a) * np.clip(np.asarray(t), 0, 1)[..., None]
def shade(h, k=1.0): gy, gx = np.gradient(h); return np.clip(1 + k * (-gx * .7 + -gy * -1.0 * -1), .3, 1.7)
def save(c, a, path): Image.fromarray((np.dstack([np.clip(c, 0, 1), np.clip(a, 0, 1)]) * 255).round().astype("u1"), "RGBA").save(path)
def ink(size, draw, blur=.7):
    im = Image.new("L", (size[0] * 3, size[1] * 3)); draw(ImageDraw.Draw(im), 3); return np.asarray(im.resize(size, Image.LANCZOS).filter(ImageFilter.GaussianBlur(blur)), float) / 255


def corner(d, z, ox, oy, sx, sy, s):
    """A quarter of a lotus and a curling stem, as drawn on a threshold."""
    P = lambda x, y: ((ox + sx * x * s) * z, (oy + sy * y * s) * z); w = max(2, int(2.2 * z))
    for a in np.linspace(.08, PI / 2 - .08, 5): c, n = math.cos(a), math.sin(a); pts = [P(18 * c, 18 * n)] + [P((18 + 50 * t) * c - math.sin(t * PI) * 11 * n * q, (18 + 50 * t) * n + math.sin(t * PI) * 11 * c * q) for q, T in ((1, np.linspace(0, 1, 14)), (-1, np.linspace(1, 0, 14))) for t in T]; d.line(pts, 255, w, joint="curve")
    d.arc([*sorted((P(-18, -18)[0], P(18, 18)[0])), 0, 0][:0] or (min(P(-18, 0)[0], P(18, 0)[0]), min(P(0, -18)[1], P(0, 18)[1]), max(P(-18, 0)[0], P(18, 0)[0]), max(P(0, -18)[1], P(0, 18)[1])), 0, 360, 255, w)
    for u, v in ((1, 0), (0, 1)):
        pts = []
        for i in range(70): t = i / 69; r = 82 + 150 * t; q = 9 * math.sin(t * PI * 3); pts.append(P(r * u + q * v + 6 * u, r * v + q * u + 6 * v))
        d.line(pts, 255, w, joint="curve"); [d.ellipse((*[k - 4.2 * z for k in P((92 + 46 * i) * u + (12 if i % 2 else -12) * v + 8 * v, (92 + 46 * i) * v + (12 if i % 2 else -12) * u + 8 * u)], *[k + 4.2 * z for k in P((92 + 46 * i) * u + (12 if i % 2 else -12) * v + 8 * v, (92 + 46 * i) * v + (12 if i % 2 else -12) * u + 8 * u)]), 255) for i in range(4)]


def book(path):
    """An old notebook lying open: cloth cover, thick handmade paper, ink ornaments in the corners."""
    c = np.zeros((H, W, 3)); a = np.zeros((H, W)); cover = box(14, 22, W - 14, H - 14, 26); a = np.maximum(a, .55 * smooth(-12, 6, box(20, 34, W - 8, H - 2, 30))); cc = mix(np.broadcast_to(rgb("6e2a22"), (H, W, 3)), rgb("8a3a2c"), .5 + .5 * soft(3, 1, (3, .6))); cc = cc * (1 + .10 * np.sin(X * 1.4) * np.sin(Y * 1.4))[..., None]; m = smooth(-1, 1, cover); c = mix(c, cc, m); a = np.maximum(a, m); rim = smooth(3.0, 1.5, np.abs(cover - 9)); c = mix(c, rgb("d9ae6a"), rim * .8 * m)
    for k in range(5): d = box(40 - k * 3.2, 40, W - 40 + k * 3.2, H - 40 + (4 - k) * 1.0, 8); m = smooth(-1, 1, d); c = mix(c, rgb("d8c39a") * (.80 + .05 * k), m * .9)      # the edges of the leaves below
    d = box(44, 38, W - 44, H - 44, 8); m = smooth(-1, 1, d); f = soft(60, 11); g = soft(2.0, 13, (4, .8), 2); paper = mix(np.broadcast_to(rgb("f4e7c6"), (H, W, 3)), rgb("e3cd9e"), np.clip(.22 + .30 * f, 0, .8)); paper = paper * (1 + .020 * g + .012 * soft(1.2, 15, octaves=1))[..., None]
    paper = mix(paper, rgb("b98f55"), .50 * smooth(60, 0, d) ** 2); r = np.abs(X - W / 2); paper = paper * (1 - .52 * np.exp(-(r / 14) ** 1.2) - .22 * np.exp(-(r / 70) ** 1.4) + .035 * np.exp(-((r - 150) / 70) ** 2))[..., None]
    c = mix(c, paper, m)
    def lines(q, z):
        for x0, x1 in ((66, W / 2 - 30), (W / 2 + 30, W - 66)): q.rounded_rectangle((x0 * z, 60 * z, x1 * z, (H - 66) * z), 6 * z, None, 255, int(1.6 * z))
        for ox, oy, sx, sy in ((66, 60, 1, 1), (66, H - 66, 1, -1), (W - 66, 60, -1, 1), (W - 66, H - 66, -1, -1)): corner(q, z, ox, oy, sx, sy, .62)
    c = mix(c, rgb("9a5a34"), ink((W, H), lines) * .55 * m); thread = smooth(2.2, 1.0, np.abs(X - W / 2)) * (np.abs((Y % 118) - 59) < 34) * m; c = mix(c, rgb("a8443a"), thread * .8); save(c, a, path)


def board(path):
    """Dark wood with a carved vine round it and brass at the corners; a sunken field for the choices."""
    c = np.zeros((H, W, 3)); a = .60 * smooth(-14, 8, box(20, 26, W - 14, H - 6, 34)); out_ = box(12, 12, W - 12, H - 18, 30); m = smooth(-1, 1, out_); f = soft(5, 21, (16, .5)); g = soft(1.6, 24, (20, .6), 2); wood = mix(np.broadcast_to(rgb("4a2c19"), (H, W, 3)), rgb("2c190e"), np.clip(.45 + .34 * f, 0, 1)) * (1 + .06 * g)[..., None]; h = np.zeros((H, W)); frame = smooth(0, 9, out_) * smooth(66, 58, out_); h += 6 * frame
    vine = ink((W, H), lambda q, z: [(q.line([(x * z, (y0 + 10 * math.sin(x / 34)) * z) for x in range(100, W - 100, 4)], 255, int(5 * z), joint="curve"), [q.ellipse(((x - 9) * z, (y0 - s * 10 - 6) * z, (x + 9) * z, (y0 - s * 10 + 6) * z), 255) for x, s in ((53 * k + 118, 1 if k % 2 else -1) for k in range(27))]) for y0 in (42, H - 48)] + [(q.line([((x0 + 10 * math.sin(y / 34)) * z, y * z) for y in range(100, H - 100, 4)], 255, int(5 * z), joint="curve"), [q.ellipse(((x0 - s * 10 - 6) * z, (y - 9) * z, (x0 - s * 10 + 6) * z, (y + 9) * z), 255) for y, s in ((53 * k + 118, 1 if k % 2 else -1) for k in range(14))]) for x0 in (42, W - 42)], 1.4)
    h += 5 * nd.gaussian_filter(vine, 1.2); inner = box(76, 76, W - 76, H - 82, 14); field = smooth(-1, 1, inner); gy, gx = np.gradient(nd.gaussian_filter(h, .8)); lit = np.clip(1 + (-gx * .5 - gy * .9) * .55, .45, 1.9); c = mix(c, wood * 1.18 * lit[..., None], m); dark = mix(np.broadcast_to(rgb("24140b"), (H, W, 3)), rgb("331d10"), np.clip(.5 + .4 * f, 0, 1)); dark = dark * (1 - .45 * smooth(26, 0, inner) * smooth(60, 0, Y - 76 + 10 * 0) - .16 * smooth(20, 0, inner))[..., None]; c = mix(c, dark, field)
    for d in (np.abs(out_ - 2.4), np.abs(inner + 2.0)): c = mix(c, mix(np.broadcast_to(rgb("b98648"), (H, W, 3)), rgb("f6dda6"), np.clip(1.1 - Y / H * 1.3, 0, 1)), smooth(2.6, 1.2, d))
    for ox, oy, sx, sy in ((12, 12, 1, 1), (W - 12, 12, -1, 1), (12, H - 18, 1, -1), (W - 12, H - 18, -1, -1)):
        u, v = (X - ox) * sx, (Y - oy) * sy; q = smooth(-1, 1, 132 - (u + v)) * m; dd = np.hypot(u - 46, v - 46); bh = 5 * smooth(0, 6, 132 - (u + v)) + 5 * np.exp(-((dd - 20) / 5) ** 2) + 5 * np.exp(-(dd / 8) ** 2) + 3 * np.exp(-((dd - 32) / 3) ** 2) * np.abs(np.cos(np.arctan2(v - 46, u - 46) * 4)); gy, gx = np.gradient(bh); lit = np.clip(1 + (-gx * .5 - gy * .9) * .6, .35, 2.1); brass = mix(np.broadcast_to(rgb("b07c34"), (H, W, 3)), rgb("e9c06a"), np.clip(.45 + .25 * soft(9, 31), 0, 1)) * lit[..., None]; c = mix(c, brass, q); c = mix(c, rgb("1a0f08"), smooth(2.2, .8, np.abs(132 - (u + v))) * m * .8)
    save(c, np.maximum(a, m), path)


def cloth(path):
    """The bag laid open: red handloom cotton with a gold border, a banana leaf on the right for the thing one looks at."""
    r = np.random.default_rng(5); wob = 5 * np.sin(X / 73) + 4 * np.sin(X / 31 + 1) + 3 * np.sin(Y / 47) + 4 * np.sin(Y / 83 + 2); d = box(26, 24, W - 26, H - 34, 34) + wob * .7; c = np.zeros((H, W, 3)); a = .58 * smooth(-16, 8, box(30, 40, W - 20, H - 10, 40) + wob * .6); m = smooth(-1, 1, d)
    fold = np.zeros((H, W))
    for k in range(9): ang = r.uniform(-.5, .5) + (PI / 2 if k % 3 == 0 else 0); off = r.uniform(-700, 700); t = (X - W / 2) * math.sin(ang) + (Y - H / 2) * math.cos(ang) - off * (.6 if k % 3 else 1.0); fold += r.uniform(.5, 1) * np.exp(-(t / r.uniform(18, 46)) ** 2) * np.sin(t / 22)
    weave = .5 + .25 * np.sin(X * 2.1) + .25 * np.sin(Y * 2.1); base = mix(np.broadcast_to(rgb("9c2a22"), (H, W, 3)), rgb("7a1c1a"), np.clip(.40 + .35 * soft(70, 41), 0, 1)) * (.93 + .12 * weave + .10 * fold + .03 * soft(2, 43, (6, .5), 2))[..., None]; c = mix(c, base, m)
    s = np.minimum(np.minimum(X - 26, W - 26 - X), np.minimum(Y - 24, H - 34 - Y)); along = np.where(np.minimum(X - 26, W - 26 - X) < np.minimum(Y - 24, H - 34 - Y), Y - H / 2, X - W / 2); band = smooth(16, 18, s) * smooth(82, 80, s); gold = rgb("e3b04a"); gg = np.zeros((H, W)); u = (along + 5000) % 52 - 26; v = s - 49
    for at in (18, 25, 73, 80): gg = np.maximum(gg, smooth(2.2, 1.2, np.abs(s - at)))
    q = np.abs(u) + np.abs(v); gg = np.maximum(gg, smooth(19.5, 18, q) * smooth(12.5, 14, q)); gg = np.maximum(gg, smooth(8, 6.5, q)); w_ = (along + 5026) % 52 - 26; gg = np.maximum(gg, smooth(4.6, 3.4, np.hypot(w_, v - 12))); gg = np.maximum(gg, smooth(4.6, 3.4, np.hypot(w_, v + 12))); c = mix(c, rgb("5e1414") * (.9 + .15 * weave)[..., None], band * .75 * m); c = mix(c, (gold * (.72 + .42 * weave + .12 * fold)[..., None]), gg * m)
    cv = Canvas(W, H); cv.c = c; cv.a = m.copy(); cv.dab(lambda p, t: leaf(0, .46)(p, t), 1290, 330, 236, rgb("4f8a30"), .55, (.03, .06)); xx, yy = X - 1290, Y - 330; ins = np.clip(leaf(0, .46)(xx / 236, yy / 236)[0], 0, 1); cv.c = cv.c * (1 + ins * .11 * np.sin((xx + np.abs(yy) * .55) / 7.5))[..., None]; rib = smooth(4.5, 2.4, np.abs(yy)) * ins; cv.c = mix(cv.c, rgb("cfd66e"), rib); save(cv.c, np.maximum(a, m), path)


def signs(path):
    """Small signs for the pages' tabs, a brass bowl, a ribbon, a petal."""
    im = Image.new("RGBA", (1024, 512))
    def star(line, poly, disc, d, k): disc(50, 50, 17); [line(5.4, 50 + 27 * math.cos(a), 50 + 27 * math.sin(a), 50 + 37 * math.cos(a), 50 + 37 * math.sin(a)) for a in np.linspace(0, 2 * PI, 9)[:-1]]
    def picture(line, poly, disc, d, k): d.rounded_rectangle((14 * k, 24 * k, 86 * k, 78 * k), 7 * k, 0, 255, int(6 * k)); poly(22, 71, 41, 46, 53, 60, 62, 50, 78, 71); disc(65, 39, 6)
    def sound(line, poly, disc, d, k): poly(16, 40, 30, 40, 48, 24, 48, 78, 30, 62, 16, 62); [d.arc(((50 - r) * k, (51 - r) * k, (50 + r) * k, (51 + r) * k), -48, 48, 255, int(6 * k)) for r in (15, 27, 39)]
    def stick(line, poly, disc, d, k): d.ellipse((14 * k, 14 * k, 86 * k, 86 * k), None, 255, int(6 * k)); disc(50, 50, 16); [poly(*[50 + q for q in t]) for t in ((-7, -23, 7, -23, 0, -31), (-7, 23, 7, 23, 0, 31), (-23, -7, -23, 7, -31, 0), (23, -7, 23, 7, 31, 0))]
    def eye(line, poly, disc, d, k): pts = [(50 + 38 * math.cos(a), 51 + 25 * math.sin(a) * (1 - .25 * math.cos(a) ** 4)) for a in np.linspace(0, 2 * PI, 60)]; d.line([(x * k, y * k) for x, y in pts], 255, int(6 * k), joint="curve"); disc(50, 51, 14); disc(55, 46, 4, 0)
    def lotus(line, poly, disc, d, k):
        for a, L, w in ((-PI / 2, 50, 13), (-PI / 2 - .55, 46, 11), (-PI / 2 + .55, 46, 11), (-PI / 2 - 1.1, 42, 9), (-PI / 2 + 1.1, 42, 9)): c, n = math.cos(a), math.sin(a); d.polygon([((50 + c * L * t - n * w * math.sin(t * PI) * q) * k, (76 + n * L * t + c * w * math.sin(t * PI) * q) * k) for q, T in ((1, np.linspace(0, 1, 16)), (-1, np.linspace(1, 0, 16))) for t in T], 255); d.line([((50 + c * 12) * k, (76 + n * 12) * k), ((50 + c * L * .72) * k, (76 + n * L * .72) * k)], 90, int(2 * k))
    def pin(line, poly, disc, d, k): disc(50, 38, 24); poly(28.5, 48, 71.5, 48, 50, 88); disc(50, 38, 10, 0)
    def leaf_(line, poly, disc, d, k): a = -.75; c, n = math.cos(a), math.sin(a); d.polygon([((26 + c * 74 * t - n * 24 * math.sin(t * PI) ** .8 * q) * k, (78 + n * 74 * t + c * 24 * math.sin(t * PI) ** .8 * q) * k) for q, T in ((1, np.linspace(0, 1, 24)), (-1, np.linspace(1, 0, 24))) for t in T], 255); d.line([(18 * k, 86 * k), (66 * k, 40 * k)], 60, int(4 * k)); line(5, 14, 90, 27, 77)
    def paw(line, poly, disc, d, k): [d.ellipse(((x - r) * k, (y - r * 1.25) * k, (x + r) * k, (y + r * 1.25) * k), 255) for x, y, r in ((22, 46, 8.5), (39, 27, 9), (61, 27, 9), (78, 46, 8.5))]; d.ellipse((29 * k, 47 * k, 71 * k, 84 * k), 255)
    def sprout(line, poly, disc, d, k): line(6, 50, 88, 50, 48); [d.polygon([((50 + s * (c_ * 40 * t - n_ * 13 * math.sin(t * PI) * q)) * k, (52 + (n_ * 40 * t + c_ * 13 * math.sin(t * PI) * q)) * k) for q, T in ((1, np.linspace(0, 1, 16)), (-1, np.linspace(1, 0, 16))) for t in T], 255) for s, a in ((1, -.75), (-1, -.55)) for c_, n_ in ((math.cos(a), math.sin(a)),)]
    def seed(line, poly, disc, d, k): [d.ellipse(((x - 11) * k, (y - 16) * k, (x + 11) * k, (y + 16) * k), 255) for x, y in ((32, 60), (54, 38), (70, 66))]
    def basket(line, poly, disc, d, k): poly(16, 48, 84, 48, 74, 84, 26, 84); d.arc((26 * k, 14 * k, 74 * k, 82 * k), 180, 360, 255, int(6 * k)); [line(2.5, 24, y, 76, y) for y in ()]
    def grid_(line, poly, disc, d, k): [d.rounded_rectangle((x * k, y * k, (x + 28) * k, (y + 28) * k), 6 * k, 255) for x in (19, 53) for y in (19, 53)]
    def nose(line, poly, disc, d, k):
        for x in (32, 50, 68): d.line([((x + 7 * math.sin(t * 6)) * k, (82 - 62 * t) * k) for t in np.linspace(0, 1, 30)], 255, int(6 * k), joint="curve")
    def back(line, poly, disc, d, k): line(9, 60, 24, 34, 50, 60, 76)
    def about(line, poly, disc, d, k): disc(51, 21, 9.5); poly(36, 40, 59, 40, 59, 76, 67, 79, 67, 85, 35, 85, 35, 79, 43, 76, 43, 48, 36, 45.5)
    for i, f in enumerate((star, picture, sound, stick, eye, lotus, pin, leaf_, paw, sprout, seed, basket, grid_, nose, back, about)): im.paste(W_.sign(120, f), ((i % 8) * 124, (i // 8) * 124))
    n = 232 * 3; y, x = np.mgrid[0:n, 0:n] / 3.0 + .17; x, y = x - 116, y - 116; r = np.hypot(x, y); t = np.arctan2(y, x); q = np.zeros((n, n, 4)); W_.over(q, (30, 5, 3), .55 * smooth(112, 92, np.hypot(x - 2, y - 8))); lit = np.clip(.55 - .62 * (np.cos(t + .9)) * -1 * .9, 0, 1.25); rimc = (np.array(rgb("8a5a1c")) * (1 - np.clip(lit, 0, 1))[..., None] + np.array(rgb("ffe39a")) * np.clip(lit, 0, 1)[..., None]) * 255; W_.over(q, rimc, smooth(98.5, 97.5, r)); inn = np.clip(.40 + .42 * np.cos(t + .9 + PI) * smooth(20, 86, r), 0, 1); W_.over(q, (np.array(rgb("5a3410")) * (1 - inn)[..., None] + np.array(rgb("c9913a")) * inn[..., None]) * 255, smooth(88.5, 87.5, r)); W_.over(q, (60, 34, 10), .5 * smooth(1.6, .6, np.abs(r - 88))); W_.over(q, (60, 34, 10), .25 * smooth(1.4, .6, np.abs(r - 93)))
    im.paste(W_.fit(W_.image(q), 232, 232), (0, 256)); z = 4; rb = Image.new("RGBA", (112 * z, 132 * z)); d = ImageDraw.Draw(rb); d.polygon([(6 * z, 8 * z), (106 * z, 8 * z), (106 * z, 116 * z), (56 * z, 98 * z), (6 * z, 116 * z)], (255, 255, 255, 255)); d.line([(14 * z, 8 * z), (14 * z, 108 * z)], (200, 200, 200, 255), 2 * z); d.line([(98 * z, 8 * z), (98 * z, 108 * z)], (200, 200, 200, 255), 2 * z); im.paste(rb.resize((112, 132), Image.LANCZOS), (244, 256)); im.save(path)


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    o = sys.argv[1]
    with ProcessPoolExecutor(4) as p: [f.result() for f in [p.submit(book, o + "/book.png"), p.submit(board, o + "/board.png"), p.submit(cloth, o + "/cloth.png"), p.submit(signs, o + "/signs.png")]]
