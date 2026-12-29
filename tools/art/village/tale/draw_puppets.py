"""The leather puppets of the opening tale (VillageShadowTale), after the shadow plays of
South India: figures cut from hide, dyed, pierced with rows of small holes through which the
lamp behind the cloth shines, each on its stick. Written as vectors here and turned into
pictures by a browser.
    python draw_puppets.py WORK_DIR      writes the .svg files and pages.json; then
    node shoot.js WORK_DIR OUT_DIR       makes the pictures"""
import json, math, os, sys
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
HIDE, RED, GOLD, GREEN, BLUE, SKIN, WHITE = "#1d0c07", "#8f1d12", "#c9781a", "#4c5a1c", "#27456b", "#5a2412", "#d9b27a"
pages = {}


class Sheet:
    """Shapes, and the holes that go through all of them."""
    def __init__(s, w, h): s.w, s.h, s.shapes, s.holes = w, h, [], []
    def path(s, d, fill=HIDE, line=5, edge=HIDE): s.shapes.append(f'<path d="{d}" fill="{fill}" stroke="{edge}" stroke-width="{line}" stroke-linejoin="round" stroke-linecap="round"/>')
    def ball(s, x, y, rx, ry=None, fill=HIDE, line=5): s.shapes.append(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry or rx}" fill="{fill}" stroke="{HIDE}" stroke-width="{line}"/>')
    def stroke(s, d, wide, colour=HIDE): s.shapes.append(f'<path d="{d}" fill="none" stroke="{colour}" stroke-width="{wide}" stroke-linecap="round" stroke-linejoin="round"/>')
    def hole(s, x, y, r=2.6): s.holes.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="black"/>')
    def cut(s, d, wide=3): s.holes.append(f'<path d="{d}" fill="none" stroke="black" stroke-width="{wide}" stroke-linecap="round"/>')
    def row(s, a, b, apart=11, r=2.6, sag=0):
        n = max(1, int(math.dist(a, b) / apart))
        for i in range(n + 1): u = i / n; s.hole(a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u + sag * math.sin(math.pi * u), r)
    def flower(s, x, y, r=8, n=8):
        s.hole(x, y, r * .32)
        for k in range(n): s.hole(x + math.cos(k * math.tau / n) * r, y + math.sin(k * math.tau / n) * r, r * .24)
    def save(s, name):
        pages[name] = [s.w, s.h]
        open(f"{OUT}/{name}.svg", "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{s.w}" height="{s.h}" viewBox="0 0 {s.w} {s.h}"><defs><mask id="m"><rect width="100%" height="100%" fill="white"/>{"".join(s.holes)}</mask></defs><g mask="url(#m)">{"".join(s.shapes)}</g></svg>')


def limb(s, points, wide, skin=SKIN, bangles=True):
    d = "M" + " L".join(f"{x} {y}" for x, y in points); s.stroke(d, wide + 9); s.stroke(d, wide, skin); x, y = points[-1]; s.ball(x, y, wide * .62, fill=skin, line=4)
    if bangles: (ax, ay), (bx, by) = points[-2:]; u = .74; s.row((ax + (bx - ax) * u - 6, ay + (by - ay) * u), (ax + (bx - ax) * u + 6, ay + (by - ay) * u), 6, 1.8)


def head(s, x, y, r, faces=1, hair="bun", skin=SKIN, old=False):
    """In profile, a large eye, as the puppets have it."""
    f = faces; k = r / 40
    P = lambda *q: " ".join(f"{x + f * a * k:.1f} {y + b * k:.1f}" for a, b in q)
    s.path(f"M{P((-30, -14))} C{P((-30, -44), (18, -50), (30, -22))} L{P((33, -10))} L{P((46, 6))} L{P((34, 10))} L{P((38, 17))} L{P((33, 22))} L{P((36, 29))} C{P((30, 42), (8, 44), (0, 38))} C{P((-18, 32), (-32, 12), (-30, -14))} Z", skin)
    dark = HIDE if not old else "#7a6a58"
    if hair == "bun": s.path(f"M{P((28, -26))} C{P((10, -58), (-36, -52), (-38, -12))} C{P((-40, 14), (-30, 26), (-20, 26))} C{P((-22, 4), (-10, -18), (28, -26))} Z", dark); s.ball(x - f * 48 * k, y + 6 * k, 19 * k, fill=dark); s.flower(x - f * 48 * k, y + 6 * k, 11 * k)
    elif hair == "plait": s.path(f"M{P((28, -26))} C{P((10, -58), (-36, -52), (-38, -12))} C{P((-44, 20), (-60, 40), (-52, 78))} C{P((-34, 60), (-26, 20), (-16, 8))} C{P((-12, -10), (0, -22), (28, -26))} Z", dark); s.row((x - f * 40 * k, y + 14 * k), (x - f * 50 * k, y + 64 * k), 11, 2.4)
    elif hair == "turban": s.path(f"M{P((32, -18))} C{P((50, -50), (-30, -78), (-46, -30))} C{P((-50, -8), (-30, -6), (-24, -12))} C{P((-6, -26), (14, -26), (32, -18))} Z", GOLD); s.row((x - f * 36 * k, y - 28 * k), (x + f * 26 * k, y - 34 * k), 10, 2.4, -10 * k); s.cut(f"M{P((-30, -18))} Q{P((0, -44), (30, -26))}", 2.5)
    else: s.path(f"M{P((30, -20))} C{P((22, -56), (-34, -56), (-38, -14))} C{P((-36, 4), (-30, 12), (-24, 12))} C{P((-22, -8), (0, -24), (30, -20))} Z", dark)
    s.cut(f"M{P((8, -4))} Q{P((20, -14), (32, -5))} Q{P((20, 5), (8, -4))}", 2.6); s.ball(x + f * 20 * k, y - 5 * k, 2.6 * k, line=1); s.row((x - f * 10 * k, y + 12 * k), (x - f * 10 * k, y + 24 * k), 6, 2.4)


def woman(name, sari, border, arms, faces=1, hair="bun", old=False, tall=1.0, stick=True):
    s = Sheet(420, 640); f = faces; X = lambda a: 210 + f * a; top = 640 - 560 * tall
    k = tall; Y = lambda b: top + b * k
    if stick: s.stroke(f"M{X(0)} {Y(200)} L{X(0)} 640", 5)
    s.path(f"M{X(-34)} {Y(150)} C{X(-70)} {Y(300)} {X(-104)} {Y(440)} {X(-108)} {Y(520)} L{X(96)} {Y(520)} C{X(84)} {Y(420)} {X(52)} {Y(290)} {X(34)} {Y(150)} Z", sari)
    for b, r in ((500, 3.2), (484, 2.2), (440, 2.4)): s.row((X(-100 + (520 - b) * .1), Y(b)), (X(90 - (520 - b) * .12), Y(b)), 12, r, 4)
    for i in range(4):
        for j in range(3 - (i > 2)): s.flower(X(-50 + 42 * j + (i % 2) * 14 - i * -4), Y(405 - i * 52), 8.5)
    s.path(f"M{X(-40)} {Y(96)} C{X(-46)} {Y(130)} {X(-44)} {Y(170)} {X(-34)} {Y(196)} L{X(36)} {Y(196)} C{X(46)} {Y(160)} {X(44)} {Y(124)} {X(30)} {Y(92)} Z", border)
    s.path(f"M{X(-38)} {Y(96)} C{X(-10)} {Y(120)} {X(30)} {Y(180)} {X(52)} {Y(250)} L{X(20)} {Y(262)} C{X(0)} {Y(200)} {X(-30)} {Y(150)} {X(-46)} {Y(130)} Z", sari); s.row((X(-34), Y(112)), (X(36), Y(244)), 12, 2.4, -8)
    s.path(f"M{X(-104)} {Y(520)} L{X(-20)} {Y(520)} L{X(-24)} {Y(540)} L{X(-78)} {Y(540)} Z", SKIN); s.path(f"M{X(10)} {Y(520)} L{X(84)} {Y(520)} L{X(98)} {Y(540)} L{X(18)} {Y(540)} Z", SKIN)
    s.path(f"M{X(-12)} {Y(70)} L{X(-14)} {Y(100)} L{X(18)} {Y(100)} L{X(14)} {Y(70)} Z", SKIN)
    head(s, X(4), Y(46), 38 * k, f, hair, old=old); s.row((X(-16), Y(100)), (X(24), Y(100)), 8, 2.6, 12)
    for a in arms: limb(s, [(X(x), Y(y)) for x, y in a], 15 * k)
    s.save(name)


def man(name, cloth, wrap, arms, faces=1, hair="short", tall=1.0, old=False, lean=0):
    s = Sheet(420, 640); f = faces; X = lambda a: 210 + f * a; top = 640 - 560 * tall; k = tall; Y = lambda b: top + b * k
    s.stroke(f"M{X(0)} {Y(200)} L{X(0)} 640", 5)
    s.path(f"M{X(-40)} {Y(226)} C{X(-62)} {Y(330)} {X(-70)} {Y(400)} {X(-66)} {Y(452)} L{X(-6)} {Y(456)} L{X(2)} {Y(330)} L{X(16)} {Y(456)} L{X(66)} {Y(448)} C{X(68)} {Y(390)} {X(56)} {Y(310)} {X(40)} {Y(226)} Z", cloth)
    for b in (438, 424): s.row((X(-62), Y(b)), (X(-10), Y(b + 3)), 11, 2.6); s.row((X(18), Y(b + 3)), (X(60), Y(b)), 11, 2.6)
    for q in (-40, -24, 26, 42): s.cut(f"M{X(q)} {Y(270)} Q{X(q * 1.2)} {Y(340)} {X(q * 1.12)} {Y(404)}", 2.4)
    for a, b in ((-52, -22), (22, 52)): s.stroke(f"M{X((a + b) / 2)} {Y(452)} L{X((a + b) / 2 + 2)} {Y(520)}", 27 * k); s.stroke(f"M{X((a + b) / 2)} {Y(452)} L{X((a + b) / 2 + 2)} {Y(520)}", 17 * k, SKIN); s.path(f"M{X(a + 4)} {Y(520)} L{X(b + 26)} {Y(520)} L{X(b + 30)} {Y(538)} L{X(a + 2)} {Y(538)} Z", SKIN)
    s.path(f"M{X(-50)} {Y(100)} C{X(-46)} {Y(150)} {X(-44)} {Y(200)} {X(-40)} {Y(232)} L{X(40)} {Y(232)} C{X(46)} {Y(190)} {X(50)} {Y(140)} {X(42)} {Y(96)} Z", SKIN)
    s.path(f"M{X(-54)} {Y(98)} L{X(-26)} {Y(92)} C{X(0)} {Y(140)} {X(30)} {Y(190)} {X(48)} {Y(238)} L{X(14)} {Y(246)} C{X(-10)} {Y(190)} {X(-40)} {Y(140)} {X(-54)} {Y(98)} Z", wrap); s.row((X(-38), Y(106)), (X(28), Y(234)), 11, 2.5, -4); s.row((X(-40), Y(240)), (X(40), Y(240)), 9, 2.4)
    s.path(f"M{X(-13)} {Y(72)} L{X(-15)} {Y(102)} L{X(17)} {Y(102)} L{X(14)} {Y(72)} Z", SKIN); head(s, X(4), Y(46), 38 * k, f, hair, old=old)
    for a in arms: limb(s, [(X(x), Y(y)) for x, y in a], 16 * k, bangles=False)
    s.save(name)


def lamp(s, x, y, k=1.0, leaf=RED, flower=BLUE):
    s.path(f"M{x - 46 * k} {y - 8 * k} C{x - 30 * k} {y + 26 * k} {x + 30 * k} {y + 26 * k} {x + 50 * k} {y - 12 * k} C{x + 26 * k} {y - 2 * k} {x - 20 * k} {y} {x - 46 * k} {y - 8 * k} Z", leaf, 4); s.row((x - 26 * k, y + 5 * k), (x + 28 * k, y + 4 * k), 9 * k, 2.0 * k, 5 * k)
    if flower: s.ball(x + 26 * k, y - 14 * k, 11 * k, fill=flower, line=3); s.flower(x + 26 * k, y - 14 * k, 6.5 * k, 6)


def house(s, x, y, w, h, roof=RED, wall=SKIN, door=True):
    s.path(f"M{x} {y} L{x} {y - h * .52} L{x + w} {y - h * .52} L{x + w} {y} Z", wall); s.path(f"M{x - w * .13} {y - h * .47} L{x + w * .16} {y - h} L{x + w * .84} {y - h} L{x + w * 1.13} {y - h * .47} Z", roof)
    for i in range(1, 4): u = i / 4; s.row((x - w * .13 + w * .29 * (1 - u) + 6, y - h * (.47 + .53 * (1 - u))), (x + w * 1.13 - w * .29 * (1 - u) - 6, y - h * (.47 + .53 * (1 - u))), 13, 2.4)
    if door:
        s.cut(f"M{x + w * .40} {y - 6} L{x + w * .40} {y - h * .34} Q{x + w * .5} {y - h * .43} {x + w * .60} {y - h * .34} L{x + w * .60} {y - 6}", 3.2); s.row((x + w * .1, y - h * .44), (x + w * .9, y - h * .44), 11, 2.4)
        for q in (.18, .78): s.flower(x + w * q, y - h * .24, 9)


def palm(s, x, y, h, lean=0):
    tx, ty = x + lean, y - h; s.stroke(f"M{x} {y} Q{x + lean * .2} {y - h * .5} {tx} {ty}", 15); s.stroke(f"M{x} {y} Q{x + lean * .2} {y - h * .5} {tx} {ty}", 7, SKIN)
    for k in range(9):
        a = -math.pi * (k + .3) / 8.6; L = h * .40; mx, my = tx + math.cos(a) * L * .62, ty + math.sin(a) * L * .62 - 8; ex, ey = tx + math.cos(a) * L, ty + math.sin(a) * L * .7 + L * .34
        s.path(f"M{tx} {ty} Q{mx} {my - 16} {ex} {ey} Q{mx} {my + 18} {tx} {ty} Z", GREEN, 4); s.cut(f"M{tx + (mx - tx) * .3} {ty + (my - ty) * .3} Q{mx} {my} {tx + (ex - tx) * .86} {ty + (ey - ty) * .82}", 1.8)
    for q in (-9, 9, 0): s.ball(tx + q, ty + 9, 8, fill=GOLD, line=3)


def great_tree(s, x, y, h):
    s.path(f"M{x - 90} {y} C{x - 50} {y - h * .2} {x - 44} {y - h * .34} {x - 64} {y - h * .5} L{x + 60} {y - h * .5} C{x + 44} {y - h * .34} {x + 52} {y - h * .2} {x + 96} {y} C{x + 60} {y - 16} {x + 40} {y - 8} {x + 22} {y - 34} C{x + 8} {y - 6} {x - 14} {y - 6} {x - 26} {y - 36} C{x - 40} {y - 8} {x - 60} {y - 14} {x - 90} {y} Z", SKIN)
    for q in (-30, -8, 14, 34): s.cut(f"M{x + q * 1.3} {y - 30} Q{x + q * .7} {y - h * .25} {x + q} {y - h * .46}", 2.4)
    import random; r = random.Random(4); crown = [(x + math.cos(a) * h * .50, y - h * .68 + math.sin(a) * h * .28) for a in [k * math.tau / 15 for k in range(15)]]
    d = f"M{crown[0][0]} {crown[0][1]} "
    for i in range(15): (ax, ay), (bx, by) = crown[i], crown[(i + 1) % 15]; mx, my = (ax + bx) / 2, (ay + by) / 2; ox, oy = mx - x, my - (y - h * .68); L = math.hypot(ox, oy); d += f"Q{mx + ox / L * 46} {my + oy / L * 46} {bx} {by} "
    s.path(d + "Z", GREEN)
    for i in range(70):
        a, q = r.uniform(0, math.tau), math.sqrt(r.uniform(0, 1)); px, py = x + math.cos(a) * q * h * .48, y - h * .68 + math.sin(a) * q * h * .26; t = r.uniform(0, math.tau); s.holes.append(f'<ellipse cx="{px:.1f}" cy="{py:.1f}" rx="8" ry="3.2" transform="rotate({math.degrees(t):.0f} {px:.1f} {py:.1f})" fill="black"/>')
    for q in (-.36, -.22, .24, .38): s.stroke(f"M{x + h * q} {y - h * .52} L{x + h * q} {y - h * (.16 + abs(q) * .3)}", 5)


# ------------------------------------------------------------------ the two shores
s = Sheet(980, 760); s.path("M0 760 L0 640 C160 600 420 596 640 622 C800 640 900 676 980 730 L980 760 Z", HIDE); s.row((20, 660), (900, 706), 16, 2.6, -36); great_tree(s, 300, 640, 560); house(s, 560, 640, 170, 190); house(s, 40, 640, 120, 150, GOLD); palm(s, 800, 668, 330, 40); s.save("near_shore")
s = Sheet(980, 760); s.path("M980 760 L980 640 C820 600 560 596 340 622 C180 640 80 676 0 730 L0 760 Z", HIDE); s.row((80, 706), (960, 660), 16, 2.6, -36); house(s, 330, 636, 190, 200, BLUE); house(s, 590, 624, 160, 170, RED); house(s, 800, 634, 130, 150, GOLD); palm(s, 230, 652, 350, -46); palm(s, 560, 632, 400, 20); palm(s, 780, 630, 300, 30); s.save("far_shore")
# water: rows of scales
s = Sheet(2048, 420)
for j in range(6):
    y = 40 + j * 64; tint = [BLUE, "#22405f", "#1d3752", "#193047", "#14283c", "#102132"][j]; d = f"M-64 {y + 90} L-64 {y} " + "".join(f"Q{-64 + (i + .5) * 64 + (j % 2) * 32} {y - 34} {-64 + (i + 1) * 64 + (j % 2) * 32} {y} " for i in range(35)) + f"L2200 {y + 90} Z"; s.path(d, tint, 4)
    for i in range(35): cx = -64 + (i + .5) * 64 + (j % 2) * 32; s.cut(f"M{cx - 16} {y + 2} Q{cx} {y - 14} {cx + 16} {y + 2}", 2.4); s.hole(cx, y + 14, 2.6)
s.path("M-10 412 L2060 412 L2060 430 L-10 430 Z", "#102132"); s.save("water")
# people
woman("mother", RED, GOLD, [[(-30, 112), (-66, 180), (-20, 210)], [(28, 110), (74, 164), (118, 140)]])
woman("scolds", GREEN, RED, [[(-30, 112), (-78, 160), (-46, 212)], [(28, 108), (86, 104), (134, 58)]], -1)
woman("girl", GOLD, RED, [[(-30, 112), (-62, 60), (-34, 20)], [(28, 108), (60, 62), (40, 22)]], 1, "plait", tall=.66)
man("boy", WHITE, RED, [[(-40, 112), (-64, 66), (-36, 24)], [(34, 108), (66, 66), (46, 26)]], -1, tall=.68)
man("father", WHITE, BLUE, [[(-40, 112), (-70, 180), (-52, 246)], [(34, 110), (80, 160), (118, 128)]], hair="turban")
woman("waits", BLUE, GOLD, [[(-30, 112), (-60, 186), (-14, 236)], [(28, 110), (58, 184), (26, 236)]], hair="bun")
woman("old", "#7a6a58", RED, [[(-30, 116), (-54, 196), (0, 226)], [(28, 114), (78, 176), (104, 232)]], hair="bun", old=True, tall=.86)
man("finds", WHITE, RED, [[(-40, 112), (-12, 190), (62, 198)], [(34, 110), (62, 172), (92, 196)]], hair="short")
# the boat with those who marry
s = Sheet(760, 460); s.path("M30 330 C140 410 600 410 730 316 C700 420 610 446 380 446 C160 446 60 420 30 330 Z", SKIN); s.row((80, 372), (680, 366), 15, 3, 40); s.row((110, 396), (640, 392), 15, 2.2, 28)
for i in range(13): s.flower(70 + i * 52, 340 + 30 * math.sin(math.pi * i / 12), 11)
s.path("M250 330 L250 130 M520 330 L520 130", HIDE, 8); s.path("M210 140 Q385 20 560 140 Q385 96 210 140 Z", GOLD); s.row((236, 126), (534, 126), 13, 2.6, -52)
for x, f, c, w in ((330, 1, RED, "bun"), (450, -1, WHITE, "turban")): s.path(f"M{x - 34} 350 C{x - 40} 280 {x - 30} 240 {x - 24} 226 L{x + 24} 226 C{x + 32} 250 {x + 40} 290 {x + 36} 350 Z", c); s.row((x - 26, 300), (x + 28, 300), 9, 2.4); s.row((x - 22, 262), (x + 22, 262), 9, 2.4); head(s, x, 192, 30, f, w)
s.save("boat")
s = Sheet(200, 110); lamp(s, 100, 70, 1.5); s.save("leaf_lamp")
s = Sheet(200, 110); lamp(s, 100, 70, 1.3, GREEN, GOLD); s.save("green_lamp")
s = Sheet(560, 260); s.path("M60 200 C-10 190 10 110 80 120 C80 50 190 30 220 90 C260 20 390 30 390 110 C470 80 550 130 500 190 C490 220 440 220 400 206 C330 236 160 236 60 200 Z", BLUE)
for k, (x, y, r) in enumerate(((120, 150, 26), (220, 130, 34), (330, 136, 32), (430, 160, 24))): s.cut(f"M{x - r} {y} A{r} {r} 0 1 1 {x} {y + r * .8} A{r * .55} {r * .55} 0 1 1 {x + r * .2} {y - r * .1}", 3)
s.save("cloud")
s = Sheet(300, 300); s.ball(150, 150, 122, fill="#e9b45a", line=8)
for k in range(28): s.hole(150 + math.cos(k * math.tau / 28) * 104, 150 + math.sin(k * math.tau / 28) * 104, 3)
s.flower(150, 150, 44, 12); s.flower(150, 150, 74, 20); s.save("moon")
json.dump(pages, open(f"{OUT}/pages.json", "w"))
