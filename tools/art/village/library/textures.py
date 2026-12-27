"""The village library's one texture: a stack of 512 x 512 layers that every modular building part and prop shares.

Everything is painted here from height and colour (nothing photographed, nothing cut from the founder's sheet; the
sheet only gives the colours and shapes). Layers 0-4 repeat both ways; the others are divided into places.
    python textures.py OUT      writes OUT/library.png (all layers, one under the other) and single layers to look at
"""
import math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

N = 512; Q = 2; W = N * Q                                   # painted at twice the size
RNG = np.random.default_rng(7)
LAYERS = ["roof", "plaster", "blocks", "paving", "wood", "joinery", "strips", "heaps", "garlands", "leaves", "greens"]


def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
def blur(a, s, mode="wrap"): return nd.gaussian_filter(a, s, mode=mode)
def noise(scale, seed, shape=(W, W), stretch=(1, 1)):
    """Soft noise that repeats; about -1..1, features `scale` pixels wide."""
    r = np.random.default_rng(seed); a = nd.gaussian_filter(r.standard_normal(shape), (scale * stretch[1] / 2.5, scale * stretch[0] / 2.5), mode="wrap"); return a / (np.abs(a).max() * .55 + 1e-9)
def fbm(scale, seed, shape=(W, W), stretch=(1, 1), octaves=4): return sum(noise(max(scale / 2 ** k, 1.2), seed + 31 * k, shape, stretch) * .55 ** k for k in range(octaves)) / 1.7
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def light(h, ppm, strength=1.0, toward=(-.45, .75), cast=0.0, mode="wrap", soft=3):
    """Shading for a height field (metres): light from the upper left, dirt and shade in the hollows."""
    gy, gx = np.gradient(np.pad(h, 2, mode="edge" if mode == "nearest" else mode)); gx, gy = gx[2:-2, 2:-2] * ppm, gy[2:-2, 2:-2] * ppm
    n = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1); lx, ly = toward; lz = .9; m = math.sqrt(lx * lx + ly * ly + lz * lz)
    d = np.clip((-gx * lx + gy * ly + lz) * n / m, 0, 1.4); s = .50 + .58 * d
    ao = 1.0
    for r in (soft, soft * 3, soft * 8): ao = ao * np.clip(1 - np.maximum(blur(h, r, mode) - h, 0) * ppm / r * .55, .35, 1)
    if cast:
        dark = np.zeros_like(h)
        for k in range(1, 15): t = k * 1.6; dark = np.maximum(dark, smooth(0, .006, np.roll(h, (int(round(t * ly)), int(round(-t * lx))), (0, 1)) - h - t / ppm * cast))
        s = s * (1 - .45 * blur(dark, 1.2, mode))
    return 1 + (s * ao - 1) * strength


def finish(c, seed, strokes=.045):
    """Broken by a dry brush, a little warm and cool."""
    a = fbm(9, seed, c.shape[:2], (2.6, .6)); b = fbm(120, seed + 5, c.shape[:2]); c = c * (1 + strokes * a[..., None]) * (1 + .03 * b[..., None] * np.array([1, .2, -1])); return np.clip(c, 0, 1)
def mix(a, b, t): return a + (b - a) * np.asarray(t)[..., None]
def down(a): a = np.asarray(a); return a.reshape(a.shape[0] // Q, Q, a.shape[1] // Q, Q, -1).mean((1, 3))
YY, XX = np.mgrid[0:W, 0:W]


# ------------------------------------------------------------------ layers that repeat
def roof():
    """1.92 x 1.80 m: 8 pan tiles across, 7 rows; the lower lip of each rides over the next."""
    nx, ny = 8, 7; ppm = W / 1.92; u = XX / W * nx; v = YY / W * ny; h = np.full((W, W), -1.0); tone = np.zeros((W, W)); who = np.zeros((W, W))
    for j in range(-1, ny + 1):
        for i in range(-1, nx + 1):
            r = np.random.default_rng((i % nx) * 97 + (j % ny) * 13 + 5); du, dv = r.normal(0, .025), r.normal(0, .035); lean = r.normal(0, .05); a = u - i - du - lean * (v - j - .5) * .5; b = (v - j - dv) ; end = 1.10 + .05 * math.sin(i * 2.1) + .035 * np.cos((a - .5) * 6.3)
            on = (a > 0) & (a < 1) & (b > -.12) & (b < end)
            roll = np.exp(-((a - .80) / .155) ** 2) * .044 + np.exp(-((a - .10) / .10) ** 2) * .014 - .010 * np.exp(-((a - .42) / .20) ** 2)
            up = roll + .030 * np.clip(b, 0, 1.2) + r.normal(0, .003) - .02 * smooth(end - .07, end, b) ** 3 - .010 * smooth(.04, 0, a) - .010 * smooth(.96, 1, a)
            take = on & (up > h); h[take] = up[take]; tone[take] = r.normal(0, 1); who[take] = r.random()
    h = np.where(h < -.5, 0, h); h = blur(h, 1.0)
    base = mix(np.broadcast_to(rgb("c4613a"), (W, W, 3)), np.broadcast_to(rgb("8e3a24"), (W, W, 3)), np.clip(.42 + .30 * tone, 0, 1)); base = mix(base, np.broadcast_to(rgb("dd8a55"), (W, W, 3)), np.clip(who - .74, 0, 1) * 2.2)
    old = smooth(.15, .8, fbm(150, 3) + .5 * fbm(30, 4)); base = mix(base, np.broadcast_to(rgb("6a3a2a"), (W, W, 3)), old * .38); base = mix(base, np.broadcast_to(rgb("7d7450"), (W, W, 3)), smooth(.45, 1, fbm(60, 9)) * .22)
    return finish(base * (1 + .10 * fbm(14, 6, stretch=(.6, 2.2)))[..., None] * light(h, ppm, 1.05, (-.35, 1.0), cast=.85)[..., None] * 1.05, 1), None


def plaster():
    """2.4 m of lime-washed mud: hand-smoothed, a little stained."""
    h = .010 * fbm(130, 11) + .0035 * fbm(26, 12) + .0014 * fbm(7, 13); c = mix(np.broadcast_to(rgb("f3d29c"), (W, W, 3)), np.broadcast_to(rgb("dfb57c"), (W, W, 3)), smooth(-.5, .9, fbm(190, 14) + .4 * fbm(40, 15)))
    c = mix(c, np.broadcast_to(rgb("f8e2b6"), (W, W, 3)), smooth(.2, .9, fbm(70, 16)) * .5); cr = np.abs(fbm(110, 17, octaves=3)); c = c * (1 - .10 * smooth(.02, 0, cr) * smooth(0, .5, fbm(160, 18)))[..., None]
    return finish(c * light(h, W / 2.4, .8)[..., None] * 1.03, 2, .035), None


def _stones(rows, tall, wide, seed, gap, bulge, rough):
    """Rows of dressed blocks as a height field; returns height, a number per stone, and the joints."""
    r = np.random.default_rng(seed); h = np.zeros((W, W)); who = np.zeros((W, W)); joint = np.ones((W, W)); y0 = 0; ppm = W / wide
    wob = 3.2 * fbm(40, seed + 1); wob2 = 3.2 * fbm(40, seed + 2)
    for j in range(rows):
        y1 = W * (j + 1) / rows if j < rows - 1 else W; cuts = [0.0]; k = 0
        while cuts[-1] < 1 - 1.3 * tall: cuts.append(min(cuts[-1] + r.uniform(.8, 1.7) * tall, 1)); k += 1
        cuts = np.array(cuts[1:]) ; cuts = cuts / cuts[-1] if cuts[-1] < 1 else cuts; off = r.random(); edges = np.concatenate([[0], cuts])
        x = ((XX + wob) / W + off) % 1; y = YY + wob2
        for a, b in zip(edges[:-1], edges[1:]):
            d = np.minimum(np.minimum((x - a) * W, (b - x) * W), np.minimum(y - y0, y1 - y)); on = (x >= a) & (x < b) & (y >= y0 - 8) & (y < y1 + 8) & (d > -6); e = smooth(gap * .3, gap * 2.6, d); lift = r.uniform(.75, 1.15); n_ = r.random(); on = on & (d > 0)
            h[on] = (bulge * (e * lift + .35 * smooth(0, 40, d)))[on]; who[on] = n_; joint[on] = (1 - smooth(gap * .2, gap * 1.1, d))[on]
        y0 = y1
    return h + rough * (fbm(46, seed + 3) + .16 * fbm(12, seed + 4)) * (1 - joint), who, joint


def blocks():
    """1.8 m wide, 1.2 m high: four courses of weathered grey stone."""
    h, who, joint = _stones(4, .22, 1.8, 41, 5, .018, .010); c = mix(np.broadcast_to(rgb("ae9b84"), (W, W, 3)), np.broadcast_to(rgb("857566"), (W, W, 3)), np.clip(who * 1.1, 0, 1)); c = mix(c, np.broadcast_to(rgb("b39a7c"), (W, W, 3)), smooth(.1, .9, fbm(120, 43)) * .45)
    c = mix(c, np.broadcast_to(rgb("4d443d"), (W, W, 3)), joint * .85); c = mix(c, np.broadcast_to(rgb("77774f"), (W, W, 3)), smooth(.42, 1, fbm(70, 44)) * .35); return finish(c * light(h, W / 1.8, 1.1, cast=.8)[..., None] * 1.08, 3), None


def paving():
    """1.8 m of worn slabs: floors, step tops, the ledge."""
    h, who, joint = _stones(3, .36, 1.8, 51, 3.2, .008, .0045); c = mix(np.broadcast_to(rgb("b5a999"), (W, W, 3)), np.broadcast_to(rgb("948a7f"), (W, W, 3)), who); c = mix(c, np.broadcast_to(rgb("c4ac8a"), (W, W, 3)), smooth(0, .9, fbm(150, 53)) * .5)
    c = mix(c, np.broadcast_to(rgb("5b5047"), (W, W, 3)), joint * .75); return finish(c * light(h, W / 1.8, .95)[..., None] * 1.05, 4), None


def grain(shape, seed, along=0):
    """Wood: long fibres along x (or y), a few knots."""
    st = (14, .55) if along == 0 else (.55, 14); st = st; a = fbm(16, seed, shape, st, 3); b = fbm(5, seed + 3, shape, (st[0] * 1.6, st[1] * .8), 2); return a, b


def wood():
    """1.6 x 0.8 m of dark timber, the grain along x, in four boards."""
    a, b = grain((W, W), 61); board = np.floor(YY / (W / 4)); edge = np.abs((YY % (W / 4)) - 0); d = np.minimum(YY % (W / 4), W / 4 - YY % (W / 4)); tone = np.array([.1, .55, .3, .8])[board.astype(int)]
    c = mix(np.broadcast_to(rgb("7a4a2c"), (W, W, 3)), np.broadcast_to(rgb("4f2d1c"), (W, W, 3)), np.clip(.45 + .55 * a + .3 * (tone - .4), 0, 1)); c = mix(c, np.broadcast_to(rgb("a06a40"), (W, W, 3)), smooth(.35, 1, b) * .45); h = .004 * a + .002 * b + .006 * smooth(0, 7, d)
    return finish(c * light(h, W / 1.6, 1.0)[..., None] * 1.05, 5, .03), None


# ------------------------------------------------------------------ joinery: the door, a post, a shutter, a counter's front
def _wood_piece(h, ppm, seed, along=1, light_=1.0, dark="4c2b1b", mid="764628", pale="a2683c"):
    a, b = grain(h.shape, seed, along); c = mix(np.broadcast_to(rgb(mid), h.shape + (3,)), np.broadcast_to(rgb(dark), h.shape + (3,)), np.clip(.42 + .50 * a, 0, 1)); hi = np.clip((h - blur(h, 9, "nearest")) * 260, 0, 1); c = mix(c, np.broadcast_to(rgb(pale), h.shape + (3,)), np.clip(smooth(.4, 1, b) * .35 + hi * .5, 0, 1))
    return c * light(h + .0022 * a, ppm, 1.05, mode="nearest", cast=0)[..., None] * light_
def _panel(h, x0, y0, x1, y1, depth, bevel):
    y, x = np.mgrid[0:h.shape[0], 0:h.shape[1]]; d = np.minimum(np.minimum(x - x0, x1 - x), np.minimum(y - y0, y1 - y)); return h + depth * smooth(0, bevel, d)


JOIN = dict(door=(0, 0, 208, 512), post=(208, 0, 128, 512), shutter=(336, 0, 176, 256), counter=(336, 256, 176, 256))      # x, y, w, h in the layer


def joinery():
    out = np.zeros((W, W, 3))
    def put(n, c): x, y, w, h = [q * Q for q in JOIN[n]]; out[y:y + h, x:x + w] = np.clip(c, 0, 1)
    x, y, w, h_ = [q * Q for q in JOIN["door"]]; h = np.zeros((h_, w)); s = w / 208                                      # two tall plank panels, a rail in the middle, iron nails and a ring
    for a, b in ((.06, .60), (.67, .96)):
        for k in range(2): h = _panel(h, w * (.10 + .42 * k), h_ * a, w * (.48 + .42 * k), h_ * b, -.018, 9 * s); h = _panel(h, w * (.155 + .42 * k), h_ * (a + .028), w * (.425 + .42 * k), h_ * (b - .028), .010, 9 * s)
    h = h - .020 * smooth(2.5, 0, np.abs(np.arange(w) - w / 2))[None, :]; c = _wood_piece(h, 270 * Q, 71, 1, 1.02); yy, xx = np.mgrid[0:h_, 0:w]
    for ny in (.035, .635, .975):
        for nx in (.07, .30, .70, .93): d = np.hypot(xx - nx * w, yy - ny * h_); c = mix(c, np.broadcast_to(rgb("2a1d17"), c.shape), smooth(7, 4, d) * .9); c = c + (.30 * smooth(3.5, 0, np.hypot(xx - nx * w + 2, yy - ny * h_ + 2)))[..., None]
    d = np.abs(np.hypot(xx - .56 * w, yy - .63 * h_) - 11); c = mix(c, np.broadcast_to(rgb("b98a3a"), c.shape), smooth(4, 2, d)); put("door", c)
    x, y, w, h_ = [q * Q for q in JOIN["post"]]; yy, xx = np.mgrid[0:h_, 0:w]; v = 1 - yy / h_; t = xx / w                   # one face of the carved post from foot (v = 0) to head; repeats round it
    h = np.zeros((h_, w))
    def ring(at, r, a): return a * np.sqrt(np.clip(1 - ((v - at) / r) ** 2, 0, 1))
    for at, r, a in ((.035, .030, .012), (.262, .018, .012), (.300, .015, .010), (.335, .012, .008), (.400, .016, .012), (.835, .016, .012), (.872, .014, .010), (.915, .022, .010), (.975, .022, .012)): h = np.maximum(h, ring(at, r, a))
    fl = .008 * np.abs(np.sin(t * math.pi * 4)) ** .6; h = np.where((v > .425) & (v < .81), h + fl * smooth(.425, .45, v) * smooth(.81, .78, v), h)      # fluted shaft
    q = np.maximum(np.abs(t - .5) / .34, np.abs(v - .155) / .075); h = np.where((v > .07) & (v < .24), .010 * smooth(1.0, .86, q) * (1 - smooth(.80, .66, q)) + .004, h); a = np.arctan2((v - .155) * 3.6, t - .5); rr = np.hypot((v - .155) * 3.6, t - .5); h = np.where((v > .07) & (v < .24), h + .010 * smooth(.02, 0, np.abs(rr - .19 * np.abs(np.cos(a * 2)) - .02) - .01), h)
    for at in (.365, .945): h = h + np.where(np.abs(v - at) < .02, .009 * np.abs(np.sin(t * math.pi * 6)) * smooth(.02, .008, np.abs(v - at)), 0)
    put("post", _wood_piece(blur(h, 1.2, "nearest"), 230 * Q, 73, 1, 1.12, "4a2918", "7d4726", "b87845"))
    x, y, w, h_ = [q * Q for q in JOIN["shutter"]]; h = np.zeros((h_, w))
    for k in range(2):
        for j in range(2): h = _panel(h, w * (.09 + .44 * k), h_ * (.07 + .46 * j), w * (.47 + .44 * k), h_ * (.47 + .46 * j), -.016, 9 * Q / 2); h = _panel(h, w * (.14 + .44 * k), h_ * (.12 + .46 * j), w * (.42 + .44 * k), h_ * (.42 + .46 * j), .009, 9 * Q / 2)
    put("shutter", _wood_piece(h - .018 * smooth(2.5, 0, np.abs(np.arange(w) - w / 2))[None, :], 270 * Q, 75, 1, .98))
    x, y, w, h_ = [q * Q for q in JOIN["counter"]]; h = np.zeros((h_, w)); h = _panel(h, w * .10, h_ * .12, w * .90, h_ * .92, -.016, 9 * Q / 2); g = np.arange(w) % (w // 5); h = h - .006 * smooth(3, 0, np.minimum(g, w // 5 - g))[None, :] ; put("counter", _wood_piece(h, 270 * Q, 77, 1, 1.05))
    return finish(out, 6, .02), None


# ------------------------------------------------------------------ strips that repeat along x: (top, height) in the layer
STRIPS = dict(band=(0, 152), cane=(160, 92), mat=(260, 60), cloth=(328, 56), clay=(392, 56), brass=(456, 24), rope=(488, 16))


def strips():
    out = np.zeros((W, W, 3)); H = lambda n: STRIPS[n][1] * Q
    def put(n, c):
        y, h = [q * Q for q in STRIPS[n]]; c = np.clip(c, 0, 1); out[y:y + h] = c; p = 4 * Q; out[max(0, y - p):y] = c[:1]; out[y + h:y + h + p] = c[-1:][: max(0, W - y - h)]
    h = H("band"); yy, xx = np.mgrid[0:h, 0:W]; v = yy / h; c = mix(np.broadcast_to(rgb("9c3b24"), (h, W, 3)), np.broadcast_to(rgb("7c2c1c"), (h, W, 3)), smooth(-.5, .8, fbm(90, 81, (h, W)))) * (1 + .06 * fbm(10, 82, (h, W)))[..., None]; white = np.zeros((h, W))      # 1.6 m long, 0.48 m high: oxide red, rice-flour flowers drawn by hand
    dry = .62 + .5 * fbm(8, 83, (h, W)); wob = 1.6 * fbm(60, 84, (h, W))
    for at in (.075, .135, .62): white = np.maximum(white, smooth(3.1, 1.6, np.abs(yy + wob - at * h)))
    n = 5; cell = W / n; cy = .375 * h
    for k in range(n):
        dx = (xx - (k + .5) * cell + W / 2) % W - W / 2; dy = yy - cy; a = np.arctan2(dy, dx); r = np.hypot(dx, dy); R = .185 * h
        if k % 2 == 0: petal = R * (.30 + .70 * np.abs(np.cos(a * 2 + .4)) ** .8); white = np.maximum(white, smooth(3.0, 1.5, np.abs(r - petal)) * (r > R * .18)); white = np.maximum(white, smooth(5, 3, np.abs(r - 0)))
        else:
            for s in (1, .52): white = np.maximum(white, smooth(3.0, 1.5, np.abs((np.abs(dx) + np.abs(dy)) - R * 1.12 * s) / 1.25))
            white = np.maximum(white, smooth(5, 3, r))
        dx = (xx - k * cell + W / 2) % W - W / 2; 
        for q in (-.10, 0, .10): white = np.maximum(white, smooth(5, 2.8, np.hypot(dx, yy - cy - q * h)))
    c = mix(c, np.broadcast_to(rgb("f3e6cf"), (h, W, 3)), white * np.clip(dry, .35, 1)); c = c * (1 - .22 * smooth(.80, 1, v))[..., None]; put("band", c * light(.003 * fbm(60, 85, (h, W)), 320 * Q, .7, mode="nearest")[..., None])
    h = H("cane"); yy, xx = np.mgrid[0:h, 0:W]; nw = 32; rows = 9; u = xx / W * nw; v = yy / h * rows; i = np.floor(u); j = np.floor(v); fu, fv = u - i, v - j; over = ((i + j) % 2 == 0); hh = np.where(over, np.sin(fu * math.pi) ** .7 * np.sin(fv * math.pi) ** .5, .55 * np.sin(fv * math.pi) ** .5 * (1 - .5 * np.sin(fu * math.pi)))      # basket sides
    each = np.random.default_rng(3).random((rows, nw))[j.astype(int) % rows, i.astype(int) % nw]; c = mix(np.broadcast_to(rgb("c99654"), (h, W, 3)), np.broadcast_to(rgb("8f5f2d"), (h, W, 3)), np.clip(each * .7 + .1, 0, 1)); c = mix(c, np.broadcast_to(rgb("e6be7c"), (h, W, 3)), hh * .5); put("cane", c * (.60 + .56 * hh)[..., None])
    h = H("mat"); yy, xx = np.mgrid[0:h, 0:W]; u = xx / W * 40; v = yy / h * 6; s = np.floor(v); k = (np.floor(u + s) % 4 < 2); hh = np.sin((v % 1) * math.pi) ** .5; c = np.where(k[..., None], rgb("d9b878"), rgb("c49a58")) * (.72 + .32 * hh)[..., None]; e = np.minimum(yy, h - yy); c = mix(c, np.broadcast_to(rgb("9a3a2a"), c.shape), smooth(9 * Q, 8 * Q, e)); put("mat", c)
    h = H("cloth"); a = fbm(5, 91, (h, W), (.4, 5)); yy, xx = np.mgrid[0:h, 0:W]; fold = .5 + .5 * np.sin(xx / W * math.tau * 9 + .8 * np.sin(xx / W * math.tau * 2)); c = mix(np.broadcast_to(rgb("efe3cd"), (h, W, 3)), np.broadcast_to(rgb("c6b293"), (h, W, 3)), np.clip(fold * .75 + .12 * a, 0, 1)); put("cloth", c)
    h = H("clay"); yy, xx = np.mgrid[0:h, 0:W]; a = fbm(9, 93, (h, W), (9, .5)); c = mix(np.broadcast_to(rgb("bd6440"), (h, W, 3)), np.broadcast_to(rgb("8d4028"), (h, W, 3)), np.clip(.40 + .35 * a + .5 * smooth(.62, 1, yy / h), 0, 1)); c = mix(c, np.broadcast_to(rgb("dc9468"), (h, W, 3)), .55 * np.exp(-((yy / h - .30) / .12) ** 2)); put("clay", c)
    h = H("brass"); yy, xx = np.mgrid[0:h, 0:W]; v = yy / h; g = .30 + .62 * np.exp(-((v - .28) / .13) ** 2) + .30 * np.exp(-((v - .75) / .10) ** 2) + .07 * fbm(12, 95, (h, W), (4, .5)); c = mix(np.broadcast_to(rgb("6e430f"), (h, W, 3)), np.broadcast_to(rgb("ffd768"), (h, W, 3)), np.clip(g, 0, 1)); put("brass", c)
    h = H("rope"); yy, xx = np.mgrid[0:h, 0:W]; t = .5 + .5 * np.sin((xx + yy * 1.4) / W * math.tau * 48); put("rope", mix(np.broadcast_to(rgb("8a6a3c"), (h, W, 3)), np.broadcast_to(rgb("d8b87c"), (h, W, 3)), t)); return out, None


# ------------------------------------------------------------------ flowers and leaves, stamped one over another
class Canvas:
    """Paint in layers, each dab with its own soft shadow on what is under it."""
    def __init__(s, w, h, ground=None, wrap=False): s.c = np.zeros((h, w, 3)); s.a = np.zeros((h, w)); s.wrap = wrap; s.w = w; s.h = h; (s.c.__setitem__(slice(None), ground), s.a.fill(1)) if ground is not None else None
    def dab(s, shape, x, y, size, colour, shadow=.45, off=(.10, .14)):
        """shape(u, v) -> (coverage, shade) on -1..1; colour is an rgb."""
        r = int(size * 1.45) + 3; X0, Y0 = int(x) - r, int(y) - r; yy, xx = np.mgrid[Y0:Y0 + 2 * r, X0:X0 + 2 * r]
        def at(dx, dy): return shape((xx - x - dx) / size, (yy - y - dy) / size)
        ix = xx % s.w if s.wrap else xx; ok = (yy >= 0) & (yy < s.h) & (ix >= 0) & (ix < s.w); iy = np.clip(yy, 0, s.h - 1); ix = np.clip(ix, 0, s.w - 1)
        if shadow: sh, _ = at(size * off[0], size * off[1]); sh = nd.gaussian_filter(np.where(ok, sh, 0), size * .10) * shadow; cc = s.c[iy, ix] * (1 - sh)[..., None]; s.c[iy[ok], ix[ok]] = cc[ok]
        m, t = at(0, 0); m = np.where(ok, m, 0); cc = mix(s.c[iy, ix], np.clip(np.asarray(colour) * t[..., None], 0, 1.05), m); s.c[iy[ok], ix[ok]] = cc[ok]; aa = np.maximum(s.a[iy, ix], m); s.a[iy[ok], ix[ok]] = aa[ok]


def flower(petals, turn, inner=.25, pointed=1.0, ruffle=0.0, cup=.35):
    def f(u, v):
        a = np.arctan2(v, u) + turn; r = np.hypot(u, v); k = np.abs(np.cos(a * petals / 2)) ** pointed; edge = inner + (1 - inner) * k + ruffle * np.sin(a * petals * 3); m = smooth(1.0, .93, r / np.maximum(edge, .05)); t = .70 + .42 * smooth(0, .9, r) - .20 * (1 - k) + .10 * (-u - v) * .6 - cup * smooth(.35, 0, r); return m, t
    return f
def ruffled(turn, rings=4):
    def f(u, v): a = np.arctan2(v, u) + turn; r = np.hypot(u, v) * (1 + .05 * np.sin(a * 11)); m = smooth(1.0, .92, r); w = .5 + .5 * np.cos(r * rings * math.tau + .7 * np.sin(a * 9)); return m, .66 + .30 * w + .18 * (-u - v) * .6 - .18 * smooth(.25, 0, r)
    return f
def bud(turn, fat=.42):
    def f(u, v): c, s = math.cos(turn), math.sin(turn); a, b = u * c + v * s, -u * s + v * c; w = fat * np.sqrt(np.clip(1 - a * a, 0, 1)) * (1 - .30 * a); return smooth(1.0, .85, np.abs(b) / np.maximum(w, .02)) * (np.abs(a) < 1), .82 + .28 * (-b / np.maximum(w, .05)) * .5 + .12 * a
    return f
def leaf(turn, fat=.36, droop=0.0):
    def f(u, v):
        c, s = math.cos(turn), math.sin(turn); a, b = u * c + v * s, -u * s + v * c; b = b - droop * (a * a - .3); w = fat * np.clip(1 - a * a, 0, 1) ** .8 * (1.12 - .35 * a); m = smooth(1.0, .88, np.abs(b) / np.maximum(w, .015)) * (np.abs(a) < 1); mid = smooth(.05, .015, np.abs(b)); vein = .5 + .5 * np.cos((a * 9 - np.abs(b) * 9) * math.pi); return m, .80 + .24 * np.sign(-b) * .5 + .10 * vein * smooth(.0, .1, np.abs(b)) + .28 * mid + .08 * a
    return f


WHITE, CREAM, YOLK, ORANGE, DEEP, ROSE, PINK, RED, GREEN, LIGHTG, DARKG = [rgb(q) for q in ("fffaee", "f3e6c6", "f5c64a", "f79a1e", "e06a10", "d8467c", "f3a0b4", "c8231f", "4f8a2f", "86b544", "2c5a24")]
def petal_ball(k, r): return ruffled(r.random() * 6)


HEAPS = dict(jasmine=(0, 0), marigold=(1, 0), rose=(0, 1), lotus=(1, 1))
def heaps():
    """Four baskets' worth of flowers seen from above, each in its quarter."""
    out = np.zeros((W, W, 3)); half = W // 2
    for n, (cx, cy) in HEAPS.items():
        r = np.random.default_rng(100 + cx + 2 * cy); g = dict(jasmine="8f9a6a", marigold="d06a10", rose="7e2450", lotus="a85a72")[n]; c = Canvas(half, half, rgb(g) * .62); count, size = dict(jasmine=(330, 37), marigold=(230, 40), rose=(260, 38), lotus=(150, 50))[n]
        for k in range(count):
            x, y = r.uniform(-10, half + 10, 2); s = size * r.uniform(.8, 1.15); t = r.random() * 6.28; b = .80 + .22 * k / count
            if n == "jasmine":
                if r.random() < .30: c.dab(bud(t), x, y, s * .8, CREAM * b)
                else: c.dab(flower(5, t, .22, .9), x, y, s, WHITE * b); c.dab(flower(3, t, .6), x, y, s * .15, YOLK, 0)
            elif n == "marigold": c.dab(ruffled(t, 3.5), x, y, s, (ORANGE if r.random() < .7 else YOLK * .97 if r.random() < .5 else DEEP * 1.05) * b, .6)
            elif n == "rose": c.dab(ruffled(t, 2.5), x, y, s, (ROSE if r.random() < .65 else rgb("e87aa6")) * b, .55)
            else: c.dab(flower(8, t, .35, .8), x, y, s, PINK * b, .5); c.dab(flower(6, t + .3, .35, .8), x, y, s * .66, rgb("fbd3da") * b, .35); c.dab(ruffled(t, 2), x, y, s * .2, YOLK, .2)
        out[cy * half:(cy + 1) * half, cx * half:(cx + 1) * half] = np.clip(c.c, 0, 1) ** .72
    return finish(out, 7, .015), None


GARLANDS = dict(jasmine=0, marigold=1, mixed=2, drape=3)      # columns 128 wide: round the string (x) and down its length
def garlands():
    out = np.zeros((W, W, 3)); col = W // 4
    for n, i in GARLANDS.items():
        r = np.random.default_rng(140 + i); c = Canvas(col, W, rgb("c9c79a" if i != 1 else "c45f10") * .82, wrap=True); step = 27 if i != 1 else 28
        for y in np.arange(-10, W + 20, step):
            v = y / W; tail = v > (.86 if n != "drape" else 2); red = n == "mixed" and (int(v * 9) % 3 == 1) or tail and n != "marigold"
            for k in range(5):
                x = (k + .5 * (int(y / step) % 2)) * col / 5 + r.normal(0, 2.5); t = r.random() * 6; b = r.uniform(.88, 1.05)
                if n == "marigold": c.dab(ruffled(t, 3.2), x, y, 30, (ORANGE if r.random() < .75 else YOLK) * b, .38)
                elif red: c.dab(ruffled(t, 2.4), x, y, 29, RED * b * 1.05, .5)
                else: c.dab(flower(5, t, .3, .8), x, y, 32, WHITE * b, .30)
        out[:, i * col:(i + 1) * col] = np.clip(c.c, 0, 1) ** .85
    return finish(out, 8, .012), None


def _bleed(c, a):
    """Colour carried out past the cut edge, so nothing dark shows round a leaf from far off."""
    m = a > .5; i = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); return c[i[0], i[1]]


LEAVES = dict(vine_a=(0, 0), vine_b=(1, 0), hibiscus=(0, 1), croton=(1, 1))
def leaves():
    """Four clusters with cut edges: jasmine climber twice, a hibiscus, a leafy pot plant (grown from the bottom middle)."""
    C = np.zeros((W, W, 3)); A = np.zeros((W, W)); half = W // 2
    for n, (cx, cy) in LEAVES.items():
        r = np.random.default_rng(170 + cx + 2 * cy); c = Canvas(half, half); m = half / 2
        def green(k): return (DARKG * 1.15 if k < .30 else GREEN if k < .72 else LIGHTG) * r.uniform(.88, 1.10)
        if n.startswith("vine"):
            for k in range(118): a = r.random() * 6.28; d = m * .74 * math.sqrt(r.random()); s = r.uniform(34, 56); c.dab(leaf(r.random() * 6.28, .40), m + d * math.cos(a), m + d * math.sin(a), s, green(k / 118), .45)
            for k in range(9 if n == "vine_a" else 5): a = k * 2.4 + r.random(); d = m * .62 * math.sqrt((k + .5) / 9); x, y = m + d * math.cos(a), m + d * math.sin(a); t = r.random() * 6; s = r.uniform(38, 54); c.dab(flower(5, t, .24, .75), x, y, s, WHITE, .5); c.dab(flower(5, t, .3), x, y, s * .22, YOLK, 0)
        elif n == "hibiscus":
            for k in range(100): a = r.uniform(-1.5, 1.5); d = half * .80 * math.sqrt(r.uniform(.02, 1)); x, y = m + d * math.sin(a) * .56, half * .98 - d * math.cos(a) * .92; c.dab(leaf(-math.pi / 2 + a + r.normal(0, .5), .36), x, y, r.uniform(36, 58), green(k / 100), .45)
            for k in range(7): a = -1.15 + k * .38 + r.normal(0, .08); d = half * r.uniform(.42, .80); x, y = m + d * math.sin(a) * .54, half * .96 - d * math.cos(a) * .90; t = r.random() * 6; q = RED * 1.12 if k % 3 else rgb("e8527e"); c.dab(flower(5, t, .42, .55), x, y, 44, q, .5); c.dab(bud(t + 1, .3), x, y, 17, YOLK, .2)
        else:
            for k in range(26): a = np.linspace(-1.25, 1.25, 13)[(k * 5) % 13] + r.normal(0, .06); long = half * r.uniform(.34, .47) * (1.0 if k < 14 else .82); long *= 1 - .30 * abs(math.sin(a)); x, y = m + math.sin(a) * long * .95, half * .97 - math.cos(a) * long * .98; c.dab(leaf(-math.pi / 2 + a, .15, .10 * np.sign(a)), x, y, long, green(.2 + .8 * k / 26), .45)
        s_ = np.s_[cy * half:(cy + 1) * half, cx * half:(cx + 1) * half]; C[s_] = _bleed(c.c, c.a); A[s_] = c.a
    return finish(C, 9, .015), A


GREENS = dict(toran=(0, 0, 512, 128), eave=(0, 136, 512, 40), banana=(0, 184, 256, 120), lotus=(264, 184, 120, 120), spray=(392, 184, 120, 120), chain=(0, 312, 32, 192), grass=(40, 312, 472, 96), one_jasmine=(40, 412, 96, 96), one_marigold=(140, 412, 96, 96), one_rose=(240, 412, 96, 96), one_lotus=(340, 412, 96, 96))
def greens():
    """Cut things: mango leaves on their cord, the tiles' lower lips, a banana leaf, an open lotus, a spray of leaves, the lamp's chains, grass at a wall's foot."""
    C = np.zeros((W, W, 3)); A = np.zeros((W, W)); r = np.random.default_rng(190)
    def put(n, c, a): x, y, w, h = [q * Q for q in GREENS[n]]; C[y:y + h, x:x + w] = _bleed(c, a); A[y:y + h, x:x + w] = a
    x, y, w, h = [q * Q for q in GREENS["toran"]]; c = Canvas(w, h, wrap=True); n = 15
    for k in range(n * 2): i = k % n; q = (i + .5) * w / n + r.normal(0, 4); c.dab(leaf(math.pi / 2 + r.normal(0, .10) + (.22 if k < n else -.10), .21), q + (12 if k < n else -8), h * (.52 + r.uniform(-.02, .05)), h * .44, (GREEN if k < n else LIGHTG * .95) * r.uniform(.85, 1.1), .5)
    yy, xx = np.mgrid[0:h, 0:w]; cord = smooth(6, 4, np.abs(yy - 9)); c.c = mix(c.c, np.broadcast_to(rgb("b08a4a"), c.c.shape), cord); c.a = np.maximum(c.a, cord); put("toran", c.c, c.a)
    x, y, w, h = [q * Q for q in GREENS["eave"]]; yy, xx = np.mgrid[0:h, 0:w]; u = xx / w * 8; i = np.floor(u); f = u - i; each = np.random.default_rng(5).random(8)[i.astype(int) % 8]; drop = .50 + .38 * np.exp(-((f - .80) / .16) ** 2) - .10 * np.exp(-((f - .42) / .2) ** 2) + .10 * (each - .5); a = smooth(drop + .03, drop - .03, yy / h); face = smooth(drop - .34, drop - .26, yy / h); q = mix(np.broadcast_to(rgb("c05e38"), (h, w, 3)), np.broadcast_to(rgb("83361f"), (h, w, 3)), each); q = q * (1.0 - .35 * smooth(.10, .02, np.minimum(f, 1 - f)) + .16 * face)[..., None]; put("eave", np.clip(q, 0, 1), a)
    x, y, w, h = [q * Q for q in GREENS["banana"]]; c = Canvas(w, h); c.dab(lambda u, v: leaf(0, .41)(u, v), w / 2, h / 2, w * .485, rgb("5b9a34"), 0); yy, xx = np.mgrid[0:h, 0:w]; c.c = c.c * (1 + .13 * np.sin((xx + np.abs(yy - h / 2) * .5) / w * 150))[..., None]; rib = smooth(5, 3, np.abs(yy - h / 2)) * (c.a > .5); c.c = mix(c.c, np.broadcast_to(rgb("d5d977"), c.c.shape), rib); put("banana", np.clip(c.c, 0, 1), c.a)
    x, y, w, h = [q * Q for q in GREENS["lotus"]]; c = Canvas(w, h)
    for s, t, q in ((.95, 0, PINK), (.76, .3, rgb("f8c0cc")), (.54, .1, rgb("fde3e6"))): c.dab(flower(9, t, .40, .75, 0, .1), w / 2, h / 2, w * .5 * s, q, .45)
    c.dab(ruffled(0, 3), w / 2, h / 2, w * .10, YOLK, .3); put("lotus", c.c, c.a)
    x, y, w, h = [q * Q for q in GREENS["spray"]]; c = Canvas(w, h)
    for k in range(17): a = (k - 8) * .19; c.dab(leaf(-math.pi / 2 + a * 1.25, .30), w / 2 + math.sin(a) * w * .30, h * .93 - math.cos(a) * h * (.30 + .22 * (k % 2)), w * .20, (GREEN if k % 2 else LIGHTG) * r.uniform(.85, 1.1), .45)
    put("spray", c.c, c.a)
    x, y, w, h = [q * Q for q in GREENS["chain"]]; yy, xx = np.mgrid[0:h, 0:w]; v = (yy % 32) / 32; e = np.hypot((xx - w / 2) / (w * .30), (v - .5) / .46); a = smooth(.34, .22, np.abs(e - .74)); put("chain", np.broadcast_to(rgb("d9a640"), (h, w, 3)) * (.7 + .5 * smooth(w * .6, w * .3, xx))[..., None], a)
    x, y, w, h = [q * Q for q in GREENS["grass"]]; c = Canvas(w, h)
    for k in range(230): q = r.uniform(0, w); t = r.normal(0, .35); L = h * r.uniform(.22, .47) * (.55 + .45 * abs(math.sin(q / w * 9))); c.dab(leaf(-math.pi / 2 + t, .09, .1 * np.sign(t)), q + math.sin(t) * L, h - math.cos(t) * L * .98, L, (GREEN if k % 3 else LIGHTG) * r.uniform(.8, 1.12), .25)
    put("grass", c.c, c.a)
    for n in HEAPS:                                                                                                  # single flowers, laid loose on the heaps
        x, y, w, h = [q * Q for q in GREENS["one_" + n]]; c = Canvas(w, h); m = w / 2
        if n == "jasmine":
            for dx, dy, s_, t in ((-.42, .36, .50, 1.0), (.44, .30, .48, 2.0), (-.02, -.34, .56, .3), (.02, .10, .52, 1.6)): c.dab(flower(5, t, .24, .8), m + dx * m, m + dy * m, m * s_, WHITE, .30); c.dab(flower(5, t, .4), m + dx * m, m + dy * m, m * s_ * .16, YOLK, 0)
        elif n == "marigold":
            for k, (s_, q) in enumerate(((.96, DEEP * 1.08), (.80, ORANGE), (.62, ORANGE * 1.05), (.42, YOLK), (.22, ORANGE))): c.dab(ruffled(k * .8, 1.2), m, m, m * s_, q, .34)
        elif n == "rose":
            for k, (s_, q) in enumerate(((.96, ROSE * .92), (.76, ROSE * 1.06), (.56, rgb("ea7fa6")), (.34, ROSE), (.16, ROSE * .8))): c.dab(flower(5, k * .7, .70, .5, .02, .12), m, m, m * s_, q, .36)
        else:
            for k, (s_, q) in enumerate(((.98, PINK * .98), (.78, rgb("f8bccb")), (.54, rgb("fde0e6")))): c.dab(flower(8, k * .4, .42, .75, 0, .1), m, m, m * s_, q, .34)
            c.dab(ruffled(0, 2), m, m, m * .17, YOLK, .2)
        put("one_" + n, np.clip(c.c, 0, 1), c.a)
    return finish(C, 10, .012), A


def main(out):
    from concurrent.futures import ProcessPoolExecutor
    os.makedirs(out, exist_ok=True); sheet = Image.new("RGBA", (N, N * len(LAYERS)))
    with ProcessPoolExecutor(4) as pool: done = list(pool.map(_one, LAYERS))
    for i, im in enumerate(done): sheet.paste(im, (0, N * i)); im.save(os.path.join(out, "layer_%s.png" % LAYERS[i]))
    sheet.save(os.path.join(out, "library.png"))
def _one(n):
    c, a = globals()[n](); c = down(c); a = np.ones((N, N)) if a is None else down(a)[..., 0]; return Image.fromarray(np.dstack([np.clip(c, 0, 1), np.clip(a, 0, 1)]).__mul__(255).round().astype("u1"), "RGBA")


if __name__ == "__main__": main(sys.argv[1])
