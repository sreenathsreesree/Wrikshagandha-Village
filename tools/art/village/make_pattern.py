"""The patterns that are ready before the other doors on Lamp Night, as the shader reads
them (red: how much powder lies there, green: its colour, as VillagePattern.TONES):
assets/village/textures/ready_pattern.png

  python make_pattern.py OUT.png
"""
import sys, numpy as np
from PIL import Image
N = 512; SPAN = 2.5; APART = .285; a = np.zeros((N, N, 3), np.uint8); yy, xx = np.mgrid[0:N, 0:N].astype(float)


def eight(p): x, y = p; return [(x, y), (-x, y), (x, -y), (-x, -y), (y, x), (-y, x), (y, -x), (-y, -x)]


def drop(p, wide, much, tone):
    cx, cy = (p[0] / SPAN + .5) * N, (p[1] / SPAN + .5) * N; x0, x1, y0, y1 = [int(np.clip(v, 0, N)) for v in (cx - wide - 1, cx + wide + 2, cy - wide - 1, cy + wide + 2)]
    s = (slice(y0, y1), slice(x0, x1)); d = np.hypot(xx[s] - cx, yy[s] - cy); on = d <= wide; v = (much * np.minimum(1, (wide - d) * .75 + .15)).clip(0, 255); r = a[s + (0,)]; r[on] = np.maximum(r[on], v[on]); g = a[s + (1,)]
    if tone: g[on] = tone


def line(p, q, bend=0.0):
    p, q = np.array(p, float) * APART, np.array(q, float) * APART; side = np.array([-(q - p)[1], (q - p)[0]])
    for t in np.linspace(0, 1, int(np.hypot(*(q - p)) / SPAN * N)):
        for e in eight(p + (q - p) * t + side * bend * 4 * t * (1 - t)): drop(e, 4.0, 235, 0)


for p, q, b in (((0, 0), (1.5, .62), .16), ((1.5, .62), (3, 0), .16), ((1, 1), (2.2, 2.2), 0), ((2, 0), (2.2, 2.2), -.14), ((3, 0), (2.2, 2.2), -.20), ((0, 0), (1, 1), 0)): line(p, q, b)
for dot, tone, wide in (((0, 0), 90, 11), ((1.5, .62), 170, 8), ((3, 0), 255, 9), ((2.2, 2.2), 90, 9), ((1, 1), 255, 8), ((2, 0), 170, 8)):
    for e in eight(np.array(dot) * APART):
        for w in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)): drop((e[0] + w[0] * .058, e[1] + w[1] * .058), wide * .8, 255, tone)
Image.fromarray(a).save(sys.argv[1])
