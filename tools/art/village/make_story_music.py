"""The story's music, from arithmetic like the village's other sounds. Everything grows out
of one old song of twelve notes, the one Ravi hums in his field (VillageRiceWork.SONG): it
goes up and asks. The second half, which comes down and answers, is heard nowhere until a
light answers on Lamp Night (lamps.ogg).
    python make_story_music.py OUT_DIR [name ...]   (theme tale run quiet warm lamps chapter mission lamp drum)"""
import subprocess, sys, tempfile, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve
OUT, WANT, SR, SA = sys.argv[1], sys.argv[2:], 32000, 146.83
low = lambda x, a, o=2: sosfilt(butter(o, a / (SR / 2), "low", output="sos"), x)
band = lambda x, a, b, o=2: sosfilt(butter(o, [a / (SR / 2), b / (SR / 2)], "band", output="sos"), x)
tt = lambda s: np.arange(int(s * SR)) / SR
N = dict(s=1, r=9 / 8, g=5 / 4, k=6 / 5, m=4 / 3, p=3 / 2, d=5 / 3, n=15 / 8, o=9 / 5); N.update({a.upper(): 2 * b for a, b in list(N.items())}); N.update({"_" + a: b / 2 for a, b in list(N.items()) if a.islower()})
ASKS = [("s", 1), ("g", 1), ("p", 2), ("d", 1), ("p", 1), ("g", 2), ("r", 1), ("g", 1), ("p", 2), ("d", 1), ("n", 1), ("S", 4)]
ANSWERS = [("S", 1), ("n", 1), ("d", 2), ("p", 1), ("d", 1), ("p", 2), ("g", 1), ("p", 1), ("g", 2), ("r", 1), ("_n", 1), ("s", 4)]


class Piece:
    def __init__(self, long, seed): self.n = int(long * SR); self.y = np.zeros((self.n, 2)); self.wet = np.zeros((self.n, 2)); self.rng = np.random.default_rng(seed)
    def put(self, b, at, g=1.0, pan=0.0, wet=.5):         # what runs over the end goes on at the beginning
        i = (int(at * SR) + np.arange(len(b))) % self.n; l, r = np.sqrt(.5 - pan / 2) * g, np.sqrt(.5 + pan / 2) * g
        for c, v in ((0, l), (1, r)): np.add.at(self.y[:, c], i, b * v); np.add.at(self.wet[:, c], i, b * v * wet)
    def out(self, name, top=.72, hall=3.2, tone=3200, goes_round=True, drive=1.15):
        m = int(hall * SR); r = np.random.default_rng(5); ir = r.normal(size=(m, 2)) * np.exp(-np.arange(m) / SR * 6.9 / hall)[:, None]; ir = np.stack([low(ir[:, c], tone) for c in (0, 1)], 1); ir /= np.sqrt((ir ** 2).sum(0)); w = []
        for c in (0, 1): x = np.r_[self.wet[-m:, c] if goes_round else np.zeros(m), self.wet[:, c]]; w.append(fftconvolve(x, ir[:, c])[m:m + self.n])
        y = self.y + np.stack(w, 1); y = np.stack([sosfilt(butter(2, 38 / (SR / 2), "high", output="sos"), np.r_[y[-SR:, c], y[:, c]])[SR:] for c in (0, 1)], 1); y = np.tanh(y / np.abs(y).max() * drive) / np.tanh(drive) * top
        with tempfile.NamedTemporaryFile(suffix=".wav") as f: sf.write(f.name, y, SR); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "3", f"{OUT}/{name}.ogg"], check=True)
        print(name, "%.1f s, %.1f dB" % (self.n / SR, 20 * np.log10(np.sqrt((y ** 2).mean()))))


def veena(f, long, bright=1.0, r=np.random.default_rng(1)):
    t = tt(long); w = f * (1 - .03 * np.exp(-t * 16) + .005 * np.clip((t - .4) / .8, 0, 1) * np.sin(2 * np.pi * 4.8 * t) * np.exp(-t * .5)); ph = 2 * np.pi * np.cumsum(w) / SR; y = np.zeros(len(t))
    for k in range(1, 15): y += np.sin(k * ph + k * .7) * np.exp(-t * (.6 + .32 * k / bright)) * np.abs(np.sin(k * np.pi * .17)) / k ** .75
    return (y + .05 * low(r.normal(size=len(t)), 1800) * np.exp(-t * 70)) * np.clip(t / .003, 0, 1) * np.clip((long - t) / .3, 0, 1)
def tanpura(f, long=7.0, r=np.random.default_rng(2)):
    t = tt(long); y = np.zeros(len(t))
    for k in range(1, 22):
        if f * k > 8000: break
        a = (1 / k ** (.6 if k > 3 else .85)) * np.exp(-t * (.42 + .06 * k)) * (1 + .25 * np.sin(2 * np.pi * (.7 + .13 * k) * t + k)); y += a * (np.clip(t / (.10 + .055 * k), 0, 1) if k > 2 else np.clip(t / .012, 0, 1)) * np.sin(2 * np.pi * f * k * t + r.uniform(0, 6)) * (.5 if k > 6 else 1)
    return y * np.clip((long - t) / .8, 0, 1) * .5
def flute(notes, seed, breath=1.0):
    """One breath of notes (ratio to Sa, seconds), joined by glides."""
    r = np.random.default_rng(seed); total = sum(d for _, d in notes); n = int((total + .4) * SR); t = np.arange(n) / SR; f = np.zeros(n); shake = np.zeros(n); at = 0
    for k, (m, d) in enumerate(notes): a, b = int(at * SR), int((at + d) * SR) if k < len(notes) - 1 else n; f[a:b] = np.log2(m * SA * 2); shake[a:b] = np.clip((np.arange(b - a) / SR - .5) / .9, 0, 1) * (d > .9); at += d
    w = int(.07 * SR); h = np.hanning(2 * w + 1); f = np.convolve(np.pad(f, w, mode="edge"), h / h.sum(), "valid")[:n] + shake * .010 * np.sin(2 * np.pi * 4.8 * t); ph = 2 * np.pi * np.cumsum(2 ** f) / SR
    e = np.clip(t / .16, 0, 1) ** 1.3 * np.clip((total + .34 - t) / .5, 0, 1) ** 1.4 * (1 + .10 * shake * np.sin(2 * np.pi * 4.8 * t)); y = np.sin(ph) + .30 * np.sin(2 * ph + .4) + .13 * np.sin(3 * ph + 1.1) + .035 * np.sin(4 * ph)
    return (y * .42 + breath * (band(r.normal(size=n), 900, 5200) * .05 + band(r.normal(size=n), 500, 1200) * .03) * (1 + .5 * np.exp(-t * 6))) * e
def bows(f, long, soft=1400, seed=3):                     # several bowed strings, never quite together
    r = np.random.default_rng(seed); t = tt(long); y = np.zeros(len(t))
    for k in range(5): ph = np.cumsum(f * 2 ** (r.normal(0, 5) / 1200) * (1 + .0035 * np.sin(2 * np.pi * r.uniform(4.4, 5.6) * t + r.uniform(0, 6)))) / SR + r.uniform(); y += 2 * (ph % 1) - 1
    e = np.clip(t / min(1.4, long * .4), 0, 1) ** 1.4 * np.clip((long - t) / min(1.6, long * .4), 0, 1) ** 1.2; return low(low(y, soft), soft * 1.6) * e * .2
def hum(f, long, seed, who=1.0):                          # people who hum, lips closed, then a little open
    r = np.random.default_rng(seed); y = np.zeros(int(long * SR))
    for v in range(4):
        d = r.uniform(0, .05); t = tt(long); vib = 1 + .008 * np.sin(2 * np.pi * r.uniform(4.6, 5.8) * t + r.uniform(0, 6)) * np.clip((t - .3) / .5, 0, 1); ph = 2 * np.pi * np.cumsum(f * 2 ** (r.normal(0, 9) / 1200) * vib * (1 - .04 * np.exp(-np.maximum(t - d, 0) * 14))) / SR
        for k in range(1, 26):
            fk = f * k
            if fk > 4200: break
            form = 1.0 * np.exp(-((fk - 330 * who) / 170) ** 2) + .55 * np.exp(-((fk - 850 * who) / 220) ** 2) + .22 * np.exp(-((fk - 2500 * who) / 420) ** 2) + .05; y += np.sin(k * ph + v) * form / k ** .35 * np.clip((t - d) / .22, 0, 1) * np.clip((long - t) / .35, 0, 1)
    return y * .08
def bell(f, long=3.5):
    t = tt(long); return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * d) for m, a, d in ((1, 1, 1.5), (2.01, .45, 2.4), (2.99, .25, 3.6), (4.2, .12, 5.5), (5.4, .07, 8))) * np.clip(t / .004, 0, 1)
def dum(f=74, long=.7, hard=.7, r=np.random.default_rng(4)):
    t = tt(long); ph = 2 * np.pi * np.cumsum(f * (1 + .5 * np.exp(-t * 34))) / SR; return np.sin(ph) * np.exp(-t * 6.5) + .4 * np.sin(ph * 1.59 + .4) * np.exp(-t * 14) + .3 * hard * band(r.normal(size=len(t)), 250, 1500) * np.exp(-t * 60)
def tak(f=320, long=.2, hard=.8, r=np.random.default_rng(6)):
    t = tt(long); return .6 * sum(a * np.sin(2 * np.pi * f * m * t + m) * np.exp(-t * d) for m, a, d in ((1, 1, 24), (1.51, .7, 32), (2.07, .5, 40), (2.71, .35, 52))) + .7 * hard * band(r.normal(size=len(t)), 900, 5200) * np.exp(-t * 95)
def song(notes, beat): at = 0; return [(N[m], (at := at + d) * beat - d * beat, d * beat) for m, d in notes]
def drone(P, to, g=.05):
    k = 0; at = 0.0
    while at < to - 1.5:
        for m, p in ((.75, -.35), (1, .2), (1.002, .35), (.5, -.1)): P.put(tanpura(SA * m), at, g, p, .4); at += 1.6
        k += 1


def theme():                                              # the title: the question, asked by one after another
    b = .75; P = Piece(16 * b * 6, 1); drone(P, 16 * b * 6)
    for i, c in enumerate((("s", "p"), ("_d", "s"), ("_p", "r"), ("s", "g"), ("_d", "s"), ("_p", "s"))):
        for m in c: P.put(bows(SA * N[m], 16 * b * 1.08, 1100, 10 + i), i * 16 * b, .34, -.3 if m == c[0] else .3, .8)
    for i in (0, 2, 4):
        for m, at, d in song(ASKS, b): P.put(veena(SA * 2 * m, 3.4), i * 16 * b + at, .20, -.15, .6); P.put(veena(SA * m, 3.0, .8), i * 16 * b + at + .01, .07, .2, .5)
    for i, part in ((1, ASKS[:3]), (1.5, ASKS[3:6]), (3, ASKS[:6]), (3.5, ASKS[6:]), (5, ASKS[6:9]), (5.4, ASKS[9:])): P.put(flute([(N[m], d * b * 1.05) for m, d in part], int(i * 10)), i * 16 * b + .4, .34, .12, 1.0)
    for i in range(12): P.put(dum(66, 1.1, .2), i * 8 * b, .22, 0, .5)
    P.out("theme", .7, 4.0)
def tale():                                               # the shadows on the cloth: a heart, a string, far voices
    P = Piece(86, 2); drone(P, 86, .055); b = .82
    for i in range(int(86 / 3.28)): P.put(dum(62, 1.1, .25), i * 3.28, .30, 0, .6); P.put(dum(62, .8, .15), i * 3.28 + .42, .16, 0, .6)
    for i, (at, c) in enumerate(((0, "sp"), (13, "sg"), (26, "rp"), (38, "km"), (50, "kp"), (62, "_op"), (72, "sp"))):
        for m in (c[:2], c[2:]) if c[0] == "_" else (c[0], c[1]): P.put(bows(SA * N[m], 14.5, 900, 30 + i), at, .34, -.25 if m == c[0] else .3, .9)
    for at, q in ((2, "sgp"), (8, "dpg"), (15, "rgp"), (21, "dnS"), (29, "pmr"), (35, "kro"[:2]), (42, "SDP".lower()), (53, "pkr"), (59, "krs")):
        for j, m in enumerate(q): P.put(veena(SA * 2 * N[m], 4.0), at + j * b, .19, .15 * (-1) ** j, .7)
    for at, part in ((44, [("p", 1), ("k", 1), ("r", 2.4)]), (64, [("k", 1), ("r", 1), ("s", 3)]), (75, ASKS[:3])): P.put(flute([(N[m], d * b) for m, d in part], int(at)), at, .30, .1, 1.1)
    for m, at, d in song(ASKS[:3], b): P.put(hum(SA * m, d + .8, int(at * 9) + 3), 79.5 + at, .5, 0, 1.2)
    P.out("tale", .72, 4.4, goes_round=False)
def run():                                                # bare feet through the whole village
    b = 60 / 138; P = Piece(b * 64, 3); r = P.rng
    for bar in range(16):
        o = bar * 4 * b
        for at, w, g in ((0, "D", 1), (.5, "t", .4), (.75, "t", .3), (1, "t", .7), (1.5, "D", .6), (2, "D", .8), (2.5, "t", .5), (3, "t", .8), (3.25, "t", .4), (3.5, "t", .6), (3.75, "t", .4 if bar % 2 else .7)): P.put(dum(82, .5, .9) if w == "D" else tak(300 + 40 * r.uniform()), o + at * b + r.normal(0, .003), g * .42, -.1 if w == "D" else .15, .22)
    for L, l in enumerate(("s.gpg.p.d.p.g.r.", "s.gpg.p.S.d.p...", "S.dpd.S.d.p.g.p.", "g.rsr.g.p.g.s...") * 2):
        for i, k in enumerate(l):
            if k != ".": P.put(veena(SA * 2 * N[k], .8, 1.4), (L * 16 + i) * b / 2 + (L >= 4) * 0, .20 if i % 4 else .27, -.2, .3); P.put(veena(SA * N[k], .6, 1.0), (L * 16 + i) * b / 2, .08, .2, .3)
    for L, l in ((2, "S-d-p-d-"), (3, "g-p-g-s-"), (4, "g-p-d-p-"), (5, "g-p-S---"), (6, "R-S-d-S-"), (7, "p-d-p-s-")):
        notes = [];
        for k in l:
            if k == "-": notes[-1][1] += b
            else: notes.append([N[k], b])
        P.put(flute([tuple(q) for q in notes], 60 + L, .7), L * 8 * b + 0, .30, .25, .45)
    P.out("run", .74, 1.3, goes_round=True, drive=1.5)
def quiet():                                              # what one does not like to speak of
    P = Piece(56, 4); drone(P, 56, .045)
    for i, c in enumerate(("sp", "sm", "ro", "sp")):
        for j, m in enumerate(c): P.put(bows(SA * N[m] / (2 if m == "o" else 1), 15.5, 800, 50 + i), i * 14, .36, .3 * (-1) ** j, .9)
    for at, part in ((3, [("p", .9), ("m", .9), ("r", 3)]), (17, [("r", .8), ("m", .8), ("p", 3.2)]), (31, [("o", 1), ("p", 1), ("m", 3)]), (44, [("m", .8), ("r", .8), ("s", 3.8)])): P.put(flute([(N[m] / (2 if m == "o" else 1), d) for m, d in part], int(at)), at, .26, .08, 1.2)
    for at, m in ((8.5, "s"), (10, "p"), (22.5, "m"), (24, "p"), (36, "r"), (37.5, "m"), (50, "p"), (51.5, "s")): P.put(veena(SA * 2 * N[m], 4.5), at, .13, -.2, .9)
    P.out("quiet", .6, 4.6)
def warm():                                               # a village that hums while it works
    b = .56; P = Piece(b * 96, 5); drone(P, b * 96, .035); r = P.rng
    for bar in range(24):
        for at, w, g in ((0, "D", .8), (1, "t", .3), (1.5, "t", .25), (2, "D", .45), (3, "t", .4), (3.5, "t", .22)): P.put(dum(76, .5, .3) if w == "D" else tak(280 + 30 * r.uniform(), .15, .4), (bar * 4 + at) * b + r.normal(0, .004), g * .26, -.05, .3)
    for i in (0, 2, 4):
        for m, at, d in song(ASKS, b): P.put(veena(SA * 2 * m, 2.6), i * 16 * b + at, .19 if i != 2 else .10, -.18, .4)
    for i, part in ((1, ASKS[:6]), (1.5, ASKS[6:]), (3, ASKS[:6]), (3.5, ASKS[6:])): P.put(flute([(N[m], d * b) for m, d in part], 70 + int(i * 2)), i * 16 * b, .26, .15, .7)
    for i in (2, 5):
        for m, at, d in song(ASKS, b): P.put(hum(SA * m, d * 1.02 + .25, int(at * 7) + i, .95), i * 16 * b + at, .34, .1, .6)
    P.out("warm", .62, 2.6)
def lamps():                                              # the question, and then the answer
    b = .84; P = Piece(16 * b * 6, 6); drone(P, 16 * b * 6)
    for i, c in enumerate((("s", "p", "g"), ("_d", "s", "g"), ("_p", "r", "p"), ("s", "g", "p"), ("m", "d", "s"), ("_p", "s", "g"))):
        for j, m in enumerate(c): P.put(bows(SA * N[m], 16 * b * 1.08, 1500, 80 + i * 3 + j), i * 16 * b, .30, (j - 1) * .5, .9)
    for i, half in enumerate((ASKS, ANSWERS, ASKS, ANSWERS, ASKS, ANSWERS)):
        for m, at, d in song(half, b):
            o = i * 16 * b + at
            if i in (0, 2, 3, 4, 5): P.put(hum(SA * m, d * b / b + .3, int(o * 5), .95), o, .42, -.2, .8); P.put(hum(SA * 2 * m, d + .3, int(o * 5) + 1, 1.15), o + .03, .26 if i > 1 else .0, .25, .9)
            if i in (0, 2, 4): P.put(veena(SA * 2 * m, 3.6), o, .15, -.1, .6)
            if i in (1, 3, 5): P.put(bell(SA * 4 * m), o, .07, .3, .9)
    for i, half in ((1, ANSWERS), (3, ANSWERS), (5, ANSWERS)):
        for k, part in ((0, half[:6]), (.5, half[6:])): P.put(flute([(N[m], d * b) for m, d in part], 90 + i * 2 + int(k * 2)), (i + k) * 16 * b, .36, .12, 1.0)
    for i in range(12): P.put(dum(64, 1.2, .25), i * 8 * b, .34, 0, .5); P.put(dum(64, .9, .2), i * 8 * b + 4 * b, .18, 0, .5)
    P.out("lamps", .78, 4.2)
def chapter():
    P = Piece(7, 7); P.put(dum(58, 1.8, .4), 0, .8, 0, .9); P.put(dum(58, 1.2, .3), .42, .4, 0, .9); P.put(tanpura(SA * .5, 6.5), .05, .22, -.2, .6); P.put(tanpura(SA, 6.0), .4, .16, .2, .6)
    for i, m in enumerate("sgp"): P.put(veena(SA * 2 * N[m], 4.5), .9 + i * .52, .30, -.1, .8)
    P.put(flute([(N["d"], .5), (N["p"], 2.0)], 7), 2.6, .34, .1, 1.1); P.put(bows(SA, 6, 900, 7), .5, .3, 0, .8); P.y *= np.clip((7 - np.arange(P.n) / SR) / 1.6, 0, 1)[:, None]; P.out("chapter", .7, 3.4, goes_round=False)
def mission():
    P = Piece(3.6, 8); P.put(dum(70, 1.0, .5), 0, .6, 0, .6); P.put(tak(300), .22, .22, .1, .5); P.put(tak(330), .44, .28, .1, .5)
    for i, m in enumerate("pdS"): P.put(veena(SA * 2 * N[m], 2.8), .02 + i * .22, .34, .1 * i, .7)
    P.put(bell(SA * 8, 2.6), .46, .10, .2, .8); P.y *= np.clip((3.6 - np.arange(P.n) / SR) / 1.0, 0, 1)[:, None]; P.out("mission", .62, 2.2, goes_round=False)
def lamp():
    P = Piece(5, 9)
    for i, m in enumerate("spSGP"): P.put(bell(SA * 2 * N[m], 3.6), .05 + i * .13, .26, -.3 + .15 * i, .9)
    P.put(bows(SA, 4.6, 1200, 9), 0, .4, -.2, .8); P.put(bows(SA * 1.5, 4.6, 1200, 12), 0, .32, .2, .8); P.put(hum(SA * 2, 3.4, 9, 1.1), .3, .30, 0, 1.0); P.y *= np.clip((5 - np.arange(P.n) / SR) / 1.4, 0, 1)[:, None]; P.out("lamp", .66, 3.6, goes_round=False)


def drum():                                               # the crier's drum under one's own hands
    for name, y in (("drum_dum", dum(84, .7, 1.2)), ("drum_tak", tak(330, .3, 1.0))): sf.write(f"{OUT}/{name}.wav", y / np.abs(y).max() * .8, SR, subtype="PCM_16")


for what in WANT or ["theme", "tale", "run", "quiet", "warm", "lamps", "chapter", "mission", "lamp", "drum"]: globals()[what]()
