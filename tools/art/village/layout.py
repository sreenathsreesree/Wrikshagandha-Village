"""Where things are in the village slice, and the shape of its ground.
One place, so the art, the collisions and the planting always agree."""
import numpy as np
from kit import vn, sstep

BOUNDS = (-17.6, 22.0, -20.6, 24.0)                      # the first yards: x0, x1, y0, y1
NORTH = 56.0                                             # the walkable ground goes on to here: the village square (square.py)
OPENING = (-6.0, 7.4)                                    # where the old north hedge stands open for the lane to the square
TREE = (1.5, 40.5)                                       # the banyan, the middle of the square
PLATFORM = 3.7                                           # radius of the stone platform round it
HOUSES = dict(                                           # x, y, turn (degrees; 0 looks south), radius kept level
    sheet=(-9.6, 47.6, 48.0, 6.6), midde=(12.6, 48.4, -46.0, 6.4), potter=(15.4, 34.4, -84.0, 5.6), weaver=(-11.6, 33.0, 80.0, 5.6))
CART = (2.6, 51.6, 1.9)
POND = (8.6, -6.2, 4.6, 3.3)                             # centre and radii
HUT = (13.8, 14.5)
WELL = (-3.2, 12.4)
TULASI = (2.75, -3.0)
COT = (-4.6, -2.7, .35)
GOSHALA = (3.4, 7.9, -19.0, -11.8)                       # the cow shed: x0, x1, y0, y1; its open side looks west, to the lane
STALLS = (-12.75, -14.50, -16.25, -17.90)                # the cows, north to south (the last is the calf)
MANGER = (3.98, .58)                                     # its middle (x) and height
GRASS_HEAP = (1.15, -12.1)
WATER_Z = -.30
FIELDS = [(-16.5, -7.0, -9.4, -1.2), (-27.5, -17.6, -9.4, -1.2), (-27.5, -7.4, -19.4, -10.6), (-27.5, -17.8, .2, 12.5)]
PATHS = [                                                # (points, half width)
    ([(-1.0, -26), (-1.6, -19), (-3.2, -13), (-3.3, -8.5), (-1.6, -4.5), (-.4, -2.4)], 1.05),
    ([(-3.6, -1.4), (-5.6, .4), (-5.9, 3.4), (-5.6, 7.4), (-4.4, 10.0)], .72),
    ([(-2.0, 12.2), (3.6, 11.6), (8.4, 12.2), (11.4, 12.0)], .66),
    ([(4.4, -.6), (6.3, .9), (8.0, 3.6), (9.6, 6.6), (12.0, 10.4)], .64),
    ([(1.8, -4.6), (4.4, -4.4)], .70),
    ([(-2.6, -9.2), (.4, -9.5), (3.0, -9.0)], .55),
    ([(-2.8, -14.4), (.2, -14.6), (2.6, -15.0)], .85),
    ([(2.5, -11.7), (2.6, -15.0), (2.5, -18.6)], 1.05),
    ([(.4, -12.3), (2.4, -12.4)], .75),
    ([(-1.0, 12.0), (-1.3, 15.0), (-.9, 19.0), (.2, 24.0), (1.0, 29.0), (1.4, 33.0)], .98),       # to the square
    ([(1.6, 45.0), (2.4, 50.0), (3.4, 60.0)], .95),                                                 # and on to the next village
    ([(-4.0, 43.0), (-6.4, 44.8)], .85), ([(6.4, 43.4), (8.6, 45.0)], .85), ([(7.0, 37.6), (11.4, 35.0)], .80), ([(-4.2, 37.2), (-7.4, 33.8)], .80),
]
SEATS = [                                                # id, x, y, the way the sitter faces, seat height
    ("pond_seat", 2.65, -9.15, (.86, .5), .42),
    ("neem_seat", 1.15, 13.1, (-1.0, -.12), .42),
]


def pond(x, y):
    px, py, rx, ry = POND
    a = np.arctan2((y - py) / ry, (x - px) / rx); r = np.hypot((x - px) / rx, (y - py) / ry); return r - (.07 * np.sin(3 * a + 1) + .05 * np.sin(5 * a))


def polyline(x, y, pts):
    x = np.asarray(x, float); y = np.asarray(y, float); best = np.full(np.broadcast(x, y).shape, 1e9)
    for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
        dx, dy = bx - ax, by - ay; t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1); best = np.minimum(best, np.hypot(x - ax - t * dx, y - ay - t * dy))
    return best


def field(x, y):
    """1 inside a paddy, falling to 0 over its bund."""
    m = np.zeros(np.broadcast(x, y).shape)
    for x0, x1, y0, y1 in FIELDS: m = np.maximum(m, np.minimum(np.minimum(x - x0, x1 - x), np.minimum(y - y0, y1 - y)))
    return sstep(.0, .30, m)


def earth(x, y):
    """Bare swept earth, 0..1: the yards, the well's surround and the paths."""
    n = vn(x, y, 1.1) - .5; m = np.zeros(np.broadcast(x, y).shape)
    for pts, w in PATHS: m = np.maximum(m, sstep(w + .50, w - .18, polyline(x, y, pts) + .75 * n))
    yard = sstep(1.12, .86, np.hypot((x - .2) / 6.0, (y + .6) / 3.6) + .35 * n)
    under = sstep(1.10, .92, np.maximum(np.abs(x) / 4.7, np.abs(y - 3.4) / 3.9))
    hut = sstep(1.14, .84, np.hypot((x - HUT[0] + .9) / 4.1, (y - HUT[1] + 1.9) / 3.9) + .35 * n)
    well = sstep(1.12, .86, np.hypot((x - WELL[0]) / 3.2, (y - WELL[1]) / 2.9) + .35 * n)
    gx0, gx1, gy0, gy1 = GOSHALA; shed = sstep(.45, -.05, np.maximum(np.abs(x - (gx0 + gx1) / 2) - (gx1 - gx0) / 2, np.abs(y - (gy0 + gy1) / 2) - (gy1 - gy0) / 2) + .5 * n)
    square = sstep(1.10, .90, np.hypot((x - TREE[0]) / 8.4, (y - TREE[1] + .6) / 8.0) + .32 * n)
    for hx, hy, turn, r in HOUSES.values(): a = np.radians(turn); fx, fy = np.sin(a), -np.cos(a); square = np.maximum(square, sstep(1.12, .84, np.hypot(x - hx - fx * 1.6, y - hy - fy * 1.6) / (r * .80) + .35 * n))
    return np.maximum.reduce([m, yard, under, hut, well, shed, square])


def height(x, y):
    x = np.asarray(x, float); y = np.asarray(y, float)
    flat = np.minimum.reduce([np.hypot(x - .3, y - 2.2) - 6.2, np.hypot(x - HUT[0], y - HUT[1]) - 4.6, np.hypot(x - WELL[0], y - WELL[1]) - 3.0, np.hypot(x - 5.0, y + 15.4) - 5.4, np.hypot(x - TREE[0], y - TREE[1]) - 7.5] + [np.hypot(x - hx, y - hy) - r for hx, hy, _, r in HOUSES.values()])
    fd = field(x, y); h = .62 * (vn(x, y, 9.0) - .5) * sstep(0, 7, flat) * (1 - fd)
    far = np.hypot(x - 2, y - 1 - np.clip(y - 1, 0, 36)); h = h + sstep(26, 60, far) * (vn(x, y, 26.0) - .35) * 7.0
    p = pond(x, y); h = np.where(p < 1.30, h * sstep(.98, 1.30, p) - 1.05 * sstep(1.10, .55, p), h)
    return h - .10 * fd


def grassy(x, y):
    """Where short grass may stand."""
    return (earth(x, y) < .35) & (pond(x, y) > 1.14) & (field(x, y) < .02) & ~((np.abs(x) < 4.5) & (y > -.7) & (y < 7.1)) & (np.hypot(x - HUT[0], y - HUT[1]) > 2.9) & (np.hypot(x - TREE[0], y - TREE[1]) > PLATFORM + .2) & np.logical_and.reduce([np.hypot(x - hx, y - hy) > r - 1.9 for hx, hy, _, r in HOUSES.values()])
