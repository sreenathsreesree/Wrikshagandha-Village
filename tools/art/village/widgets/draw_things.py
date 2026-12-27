"""Pictures of the things one can carry, 26 of them, painted large with the same brushes as the village library's flowers.
    python draw_things.py OUT.png      a 6 x 5 sheet of 200 px pictures, clear ground; order as in scripts/village/village_goods.gd"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "library"))
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import textures as T
from textures import Canvas, flower, ruffled, bud, leaf, rgb, smooth, WHITE, CREAM, YOLK, ORANGE, DEEP, ROSE, PINK, RED, GREEN, LIGHTG, DARKG

N = 600; M = N / 2; PI = math.pi


def stem(c, x0, y0, x1, y1, w, col, bend=0.0):
    for i in range(60): t = i / 59; x = x0 + (x1 - x0) * t + bend * math.sin(t * PI); y = y0 + (y1 - y0) * t; c.dab(lambda u, v: (smooth(1, .7, np.hypot(u, v)), .95 - .25 * u), x, y, w * (1 - .25 * t), col, .06)
def ball(shine=.45, squash=1.0):
    def f(u, v): r = np.hypot(u, v / squash); n = np.sqrt(np.clip(1 - r * r, 0, 1)); d = np.clip((-u * .5 - v * .65 + n * .7), 0, 1.3); return smooth(1.0, .95, r), .52 + .62 * d + shine * smooth(.93, 1.05, d)
    return f
def jasmine(c):
    for a, s in ((-2.5, 150), (-.7, 160), (2.2, 130)): c.dab(leaf(a, .42), M + math.cos(a) * 130, M + math.sin(a) * 120 + 40, s, GREEN)
    for x, y, s, t in ((-120, 60, 120, 1.0), (125, 75, 115, 2.1), (-70, -110, 118, .4), (85, -105, 112, 1.7), (0, 10, 150, .2)): c.dab(flower(5, t, .26, .8), M + x, M + y, s, WHITE, .4); c.dab(ruffled(0, 2), M + x, M + y, s * .16, YOLK, .2)
    for x, y, t in ((-190, -30, 2.6), (180, -10, .3)): c.dab(bud(t, .34), M + x, M + y, 60, CREAM)
def marigold(c):
    stem(c, M, N - 30, M, M, 13, GREEN); c.dab(leaf(-.4, .30), M + 110, N - 110, 120, GREEN); c.dab(leaf(-2.7, .30), M - 110, N - 90, 120, LIGHTG)
    for k, (s, q) in enumerate(((225, DEEP * 1.05), (195, ORANGE), (162, ORANGE * 1.06), (126, YOLK), (90, ORANGE), (52, DEEP))): c.dab(ruffled(k * .83, 1.1), M, M - 45, s, q, .35)
def rose(c):
    stem(c, M + 20, N - 20, M, M, 13, DARKG * 1.2, 20); c.dab(leaf(-.3, .40), M + 125, N - 130, 120, GREEN); c.dab(leaf(-2.8, .40), M - 120, N - 100, 120, DARKG * 1.3)
    for k, (s, q) in enumerate(((220, ROSE * .86), (185, ROSE), (150, rgb("ea7fa6")), (112, ROSE * 1.08), (76, rgb("f3a6c0")), (40, ROSE * .8))): c.dab(flower(5, k * .75, .72, .5, .02, .12), M, M - 40, s, q, .4)
def lotus(c):
    c.dab(leaf(0, .55), M, M + 150, 270, GREEN * .95)
    for k, (s, q) in enumerate(((265, PINK * .96), (215, rgb("f8bccb")), (155, rgb("fde0e6")))): c.dab(flower(9, k * .35, .40, .8, 0, .1), M, M - 20, s, q, .4)
    c.dab(ruffled(0, 3), M, M - 20, 48, YOLK, .3)
def hibiscus(c):
    for a, s in ((-2.7, 170), (-.5, 170), (1.9, 160)): c.dab(leaf(a, .44), M + math.cos(a) * 150, M + math.sin(a) * 130 + 20, s, GREEN)
    c.dab(flower(5, .3, .46, .5, .02, .3), M, M, 235, RED * 1.12, .45); stem(c, M, M, M + 120, M - 130, 10, rgb("e8527e"), 10)
    for k in range(9): c.dab(ball(.5), M + 92 + 9 * k % 40, M - 100 - 7 * k, 13, YOLK, .2)
def mango(c):
    for a, q, s in ((-1.9, DARKG * 1.35, 240), (-1.2, GREEN, 255), (-1.55, LIGHTG, 265)): c.dab(leaf(a, .20, .06), M + math.cos(a) * 180, N - 60 + math.sin(a) * 235, s, q)
    stem(c, M, N - 20, M, N - 90, 11, rgb("7a5a34"))
def banyan(c): c.dab(leaf(-PI / 2, .60), M, M - 30, 250, rgb("c98a34")); stem(c, M + 14, N - 15, M, N - 90, 10, rgb("8a5a2a"), 8); c.dab(lambda u, v: (smooth(1, .2, np.hypot(u, v)) * .5, .8 + 0 * u), M + 60, M + 40, 110, rgb("7d8a34"), 0)
def feather(c):
    stem(c, M - 130, N - 20, M + 60, 170, 8, rgb("d9d0b0"), 30)
    for i in range(70): t = i / 69; x = M - 110 + 170 * t + 30 * math.sin(t * PI); y = N - 60 - 330 * t; [c.dab(leaf(-1.05 + s * .75, .07), x + s * 34 * (.6 + t), y - 14, 74 * (.55 + .55 * t), (rgb("2f7a5a") if i % 3 else rgb("5aa06a")) * (.8 + .3 * t), .12) for s in (-1, 1)]
    for s, q in ((118, rgb("3f8f56")), (94, rgb("b98a3c")), (70, rgb("2fa3a0")), (44, rgb("1d2f7a"))): c.dab(ball(.25, 1.15), M + 78, 140, s, q, .15)
def stone(c): c.dab(ball(.25, .72), M, M + 40, 230, rgb("8f8f8c")); c.dab(lambda u, v: ((np.abs(v - .25 * np.sin(u * 2.4)) < .06) * smooth(1, .9, np.hypot(u, v / .72)) * .55, 1 + 0 * u), M, M + 40, 228, rgb("d9d6cc"), 0); c.dab(ball(.3, .75), M + 150, M + 150, 80, rgb("a08f7c"))
def rice(c):
    for k in range(4):
        b = (k - 1.5) * 60; stem(c, M + b * .3, N - 15, M + b + 60, 150 + abs(b) * .5, 7, rgb("b9a04a"), 40)
        for i in range(16): t = i / 15; x = M + b * .3 + (b * .7 + 60) * (.45 + .55 * t) + 40 * math.sin((.45 + .55 * t) * PI); y = N - 15 + (165 - N + abs(b) * .5) * (.45 + .55 * t); c.dab(bud(-1.1 + (.7 if i % 2 else -.5), .40), x + (16 if i % 2 else -16), y, 27, rgb("e8c25a") * (.88 + .02 * (i % 6)), .3)
def seeds(col, col2, n=9, fat=.62, size=62):
    def f(c):
        r = np.random.default_rng(n * 7 + size); c.dab(lambda u, v: (smooth(1.0, .97, np.hypot(u, v) * (1 + .03 * np.sin(np.arctan2(v, u) * 9))), .80 + .22 * np.sin((u + v) * 26) * .25 - .15 * v), M, M + 20, 265, rgb("e2cfa4"), .3); c.dab(lambda u, v: ((np.abs(np.hypot(u, v) - .9) < .035) * 1.0, 1 + 0 * u), M, M + 20, 262, rgb("a8443a"), 0)
        for k in range(n): a, d = k * 2.4, 150 * math.sqrt((k + .4) / n); c.dab(bud(r.random() * 6, fat), M + d * math.cos(a), M + 20 + d * math.sin(a), size * r.uniform(.85, 1.1), (col if k % 3 else col2), .5)
    return f
def carrot(c):
    for a in (-2.0, -1.7, -1.4, -1.1): c.dab(leaf(a, .16), M + math.cos(a) * 120 - 60, 210 + math.sin(a) * 110, 130, GREEN if a < -1.5 else LIGHTG)
    for i in range(46): t = i / 45; c.dab(ball(.2), M - 60 + 150 * t, 215 + 310 * t, 88 * (1 - t) ** .75 + 7, rgb("ee7d26") * (1 - .08 * (i % 5 == 0)), .10)
def herb(col=GREEN, col2=LIGHTG, n=9, fat=.36, tip=None):
    def f(c):
        stem(c, M, N - 15, M, 130, 9, col * .8, 10)
        for i in range(n): t = i / (n - 1); s = -1 if i % 2 else 1; a = -PI / 2 + s * (1.05 - .45 * t); L = 150 * (1 - .45 * t); c.dab(leaf(a, fat), M + math.cos(a) * L * .85, N - 90 - 360 * t + math.sin(a) * L * .5, L, col if i % 3 else col2)
        c.dab(leaf(-PI / 2, fat), M, 110, 95, col2)
        if tip is not None: [c.dab(flower(5, k, .4, .7), M + math.cos(k * 2.1) * 70, 130 + math.sin(k * 2.1) * 55 + k * 8, 62, tip, .35) for k in range(6)]
    return f
def sunflower(c):
    stem(c, M, N - 10, M, M, 14, GREEN); c.dab(leaf(-.4, .42), M + 120, N - 110, 125, GREEN)
    for k in range(2): c.dab(flower(17, k * .18, .52, .5), M, M - 50, 240 - k * 26, (YOLK * .97 if k == 0 else rgb("ffd75a")), .35)
    c.dab(ruffled(0, 6), M, M - 50, 100, rgb("6a3c1c"), .4); c.dab(ruffled(1, 4), M, M - 50, 58, rgb("8a5426"), .2)
def elder(c):
    herb(DARKG * 1.4, GREEN, 6, .34)(c)
    for k in range(46): a, d = k * 2.4, 165 * math.sqrt((k + .5) / 46); c.dab(flower(5, k, .4, .7), M + d * math.cos(a), 190 + d * math.sin(a) * .62, 38, rgb("e9dcff") if k % 4 else rgb("c9b2f2"), .35)
def mushroom(cap, gill, n=1):
    def f(c):
        for x, y, s in (((0, 0, 1.0),) if n == 1 else ((-95, 60, .66), (90, 40, .78), (0, 0, .95))):
            for i in range(26): t = i / 25; c.dab(ball(.05), M + x, M + y + (40 + 170 * t) * s, (52 + 14 * t) * s, rgb("efe2c8"), .05)
            c.dab(lambda u, v: (smooth(1, .95, np.hypot(u, (v - .1) / np.where(v < .1, .82, .22))), .66 + .55 * np.clip(-u * .4 - v * .8 + .2, 0, 1)), M + x, M + y, 200 * s, cap, .3)
            for k in range(7): a = k * 2.4; c.dab(ball(.1), M + x + 125 * s * math.cos(a) * math.sqrt(k / 7), M + y - 60 * s + 55 * s * math.sin(a) * math.sqrt(k / 7), 16 * s, gill, .1)
    return f
def gold(c): c.dab(leaf(-PI / 2, .42), M, M - 20, 255, rgb("f2b431")); stem(c, M, N - 10, M, N - 80, 9, rgb("b07a1e"))
def coconut(c): c.dab(ball(.25, 1.0), M, M + 10, 225, rgb("7d9a3e")); c.dab(lambda u, v: (smooth(1, .6, np.hypot(u, v)) * .8, .8 + 0 * u), M - 10, M - 190, 62, rgb("8a6a3a"), .3); [c.dab(leaf(a, .30), M - 10 + 52 * math.cos(a), M - 185 + 30 * math.sin(a), 66, rgb("a88a4e"), .3) for a in (-.3, 1.2, 2.4, 3.6)]


THINGS = [jasmine, marigold, rose, lotus, hibiscus, mango, banyan, feather, stone, rice, coconut,
    seeds(rgb("b98a4a"), rgb("8a5f2c"), 11, .40, 58), seeds(rgb("6f8a3a"), rgb("4f6a2a"), 13, .70, 44), seeds(rgb("2f2a26"), rgb("e8dcc0"), 9, .52, 72), seeds(rgb("6a4a8a"), rgb("9a7ac0"), 10, .74, 50), seeds(rgb("6a4424"), rgb("a8743a"), 5, .66, 96),
    carrot, herb(), sunflower, elder, mushroom(rgb("4a7ad0"), rgb("cfe0ff")), gold, herb(rgb("5a9a52"), rgb("9ac86a"), 8, .42, rgb("fff3d0")), herb(DARKG * 1.5, rgb("7a9a5a"), 11, .26), herb(GREEN, LIGHTG, 5, .34, rgb("f08ab0")), mushroom(rgb("c0683a"), rgb("f3e3c8"), 3), herb(rgb("3f8a5a"), rgb("7ac08a"), 10, .50)]


def main(out):
    from concurrent.futures import ProcessPoolExecutor
    sheet = Image.new("RGBA", (1200, 1000))
    with ProcessPoolExecutor(4) as pool:
        for i, im in enumerate(pool.map(one, range(len(THINGS)))): sheet.paste(im, ((i % 6) * 200, (i // 6) * 200))
    sheet.save(out)
def one(i):
    np.random.seed(i); c = Canvas(N, N); THINGS[i](c); a = np.clip(c.a, 0, 1); col = np.clip(c.c / np.maximum(a, .02)[..., None] if False else c.c, 0, 1); sh = nd.gaussian_filter(np.roll(a, (14, 6), (0, 1)), 12) * .38; A = a + sh * (1 - a); rgb_ = col * (a / np.maximum(A, 1e-4))[..., None] + np.array([.10, .05, .02]) * (1 - a / np.maximum(A, 1e-4))[..., None]
    return Image.fromarray((np.dstack([np.clip(rgb_, 0, 1), np.clip(A, 0, 1)]) * 255).round().astype("u1"), "RGBA").resize((200, 200), Image.LANCZOS)


if __name__ == "__main__": main(sys.argv[1])
