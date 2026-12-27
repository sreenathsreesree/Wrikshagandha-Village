"""Music for sitting still under the great tree: a tanpura that never stops, a bamboo
flute that breathes and waits (the five notes of Bhoop), a little wind and a few far
birds. Made from arithmetic like the village's other sounds; it goes round without a
seam. With "waters" it is the boat's music instead: a veena, plucked slowly, and the lake
lapping at the wood.    python make_stillness.py OUT_DIR [waters]"""
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, lfilter
OUT, SR = sys.argv[1], 32000; rng = np.random.default_rng(12); LONG = 112.0; N = int(LONG * SR); WATERS = sys.argv[2:] == ["waters"]; SA = 155.56 if WATERS else 138.59          # the player's own Sa, low and warm
band = lambda x, a, b, o=2: sosfilt(butter(o, [a / (SR / 2), b / (SR / 2)], "band", output="sos"), x)
low = lambda x, a, o=2: sosfilt(butter(o, a / (SR / 2), "low", output="sos"), x)
high = lambda x, a, o=2: sosfilt(butter(o, a / (SR / 2), "high", output="sos"), x)
L = np.zeros((N, 2))
def put(x, at, pan=0.0, gain=1.0):
    """Adds a sound at a time; what runs over the end comes round to the beginning."""
    i = (int(at * SR) + np.arange(len(x))) % N; np.add.at(L[:, 0], i, x * gain * np.sqrt(.5 - pan / 2)); np.add.at(L[:, 1], i, x * gain * np.sqrt(.5 + pan / 2))
def string(f, long, bright=.5):
    """A tanpura string: many partials that bloom one after another, as the thread under it lets them."""
    n = int(long * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for k in range(1, 26):
        fk = f * k * (1 + .00004 * k * k)
        if fk > 9000: break
        bloom = .10 + .055 * k; rise = np.clip(t / bloom, 0, 1) ** 1.3 if k > 2 else np.clip(t / .012, 0, 1); a = (1 / k ** (.55 if k > 3 else .8)) * np.exp(-t * (.42 + .055 * k)) * (1 + .25 * np.sin(2 * np.pi * (.7 + .13 * k) * t + k)); y += a * rise * np.sin(2 * np.pi * fk * t + rng.uniform(0, 6)) * (bright if k > 6 else 1)
    return y * np.clip((long - t) / .8, 0, 1) * .5 + 0 * t
PLUCK = 1.75; ROUND = PLUCK * 4 + 1.0
for r in range(int(LONG / ROUND)):
    for j, (m, g, p) in enumerate(((.75, .85, -.35), (1.0, .95, .2), (1.0, .9, .35), (.5, 1.1, -.1))): put(string(SA * m, 7.5, .55), r * ROUND + j * PLUCK + rng.normal(0, .012), p, (.045 if WATERS else .085) * g)
ROUND_END = int(LONG / ROUND) * ROUND
# ------------------------------------------------------------------ the flute
NOTE = dict(P_=.75, D_=5 / 6, S=1.0, R=9 / 8, G=5 / 4, P=1.5, D=5 / 3, S2=2.0, R2=9 / 4)
def flute(notes, seed):
    """One breath: notes (name, seconds) joined by glides, with a slow shake on the long ones and the air heard round them."""
    r = np.random.default_rng(seed); total = sum(d for _, d in notes); n = int((total + .5) * SR); t = np.arange(n) / SR; f = np.zeros(n); at = 0; shake = np.zeros(n)
    for k, (m, d) in enumerate(notes):
        a, b = int(at * SR), int((at + d) * SR) if k < len(notes) - 1 else n; f[a:b] = np.log2(NOTE[m] * SA * 2); u = (np.arange(b - a) / SR); shake[a:b] = np.clip((u - .7) / 1.1, 0, 1) * (d > 1.3); at += d
    w = int(.16 * SR); f = np.convolve(np.pad(f, w, mode="edge"), np.hanning(2 * w + 1) / np.hanning(2 * w + 1).sum(), "valid")[:n]; f = f + shake * .0105 * np.sin(2 * np.pi * np.cumsum(4.6 + .3 * np.sin(t * .9)) / SR) + .002 * low(r.normal(size=n), 6) * 30
    ph = 2 * np.pi * np.cumsum(2 ** f) / SR; e = np.clip(t / .30, 0, 1) ** 1.4 * np.clip((total + .42 - t) / .75, 0, 1) ** 1.5 * (1 + .10 * shake * np.sin(2 * np.pi * 4.6 * t)) * (.86 + .14 * np.sin(np.pi * np.clip(t / total, 0, 1)))
    y = np.sin(ph) + .30 * np.sin(2 * ph + .4) + .13 * np.sin(3 * ph + 1.1) + .035 * np.sin(4 * ph); air = band(r.normal(size=n), 900, 5200) * .055 + band(r.normal(size=n), 500, 1200) * .035; return (y * .42 + air * (1 + .5 * np.exp(-t * 6))) * e
PHRASES = [(6.0, [("S", 3.4)]), (13.0, [("D_", 1.0), ("S", 1.2), ("R", 3.2)]), (22.5, [("R", .8), ("G", 3.6), ("R", 1.0), ("S", 2.6)]), (35.5, [("G", 1.2), ("P", 3.8)]), (44.0, [("P", .8), ("D", 1.6), ("P", 1.0), ("G", 3.4)]), (55.5, [("G", .8), ("P", 1.0), ("D", 1.2), ("S2", 4.2)]), (67.5, [("S2", 1.0), ("D", 1.4), ("P", 3.4)]), (77.0, [("D", .9), ("P", .9), ("G", 1.2), ("R", 3.4)]), (87.5, [("G", 1.0), ("R", 1.0), ("S", 1.2), ("D_", 2.6)]), (97.0, [("P_", 1.2), ("D_", 1.2), ("S", 4.4)])]
def veena(m, long, slide=0):
    """One plucked note of a veena: a round body, the pull of the finger behind the fret, a long end."""
    n = int(long * SR); t = np.arange(n) / SR; f = NOTE[m] * SA * (1 + slide * np.exp(-t * 14) + .006 * np.clip((t - .5) / .8, 0, 1) * np.sin(2 * np.pi * 4.8 * t) * np.exp(-t * .5)); ph = 2 * np.pi * np.cumsum(f) / SR; y = np.zeros(n)
    for k in range(1, 15): y += np.sin(k * ph + k * .7) * np.exp(-t * (.55 + .30 * k)) * np.abs(np.sin(k * np.pi * .17)) / k ** .75
    y += .05 * low(rng.normal(size=n), 1800) * np.exp(-t * 70); return y * np.clip(t / .003, 0, 1) * np.clip((long - t) / .5, 0, 1)
TUNE = [(3, "S G P"), (10, "D P G"), (17, "S2"), (22, "R2 S2 D"), (31, "P D S2 D P"), (42, "G R S"), (50, "P_ D_ S R G"), (61, "P G R"), (68, "S2 D P G"), (79, "D S2 R2 S2"), (90, "D P G R"), (101, "D_ S")]
F = np.zeros((N, 2)); keep, L = L, F
if WATERS:
    for i, (at, q) in enumerate(TUNE):
        for j, m in enumerate(q.split()): put(veena(m, 6.0, -.055 if (i + j) % 3 == 0 else 0), at + j * 1.55 + rng.normal(0, .03), .18 * (-1) ** (i + j), .115 * (1.0 if j == 0 else .82)); put(veena("P_" if j % 2 else "S", 5.0), at + j * 1.55 + .02, -.25, .028)
    PHRASES = [(26.5, [("D", 1.2), ("P", 3.4)]), (57.0, [("G", 1.0), ("P", 3.8)]), (86.0, [("S2", 1.2), ("D", 3.2)])]
for i, (at, q) in enumerate(PHRASES): put(flute(q, 40 + i), at, .08 * (-1) ** i, .30)
F, L = L, keep
def hall(x, long, tone, seed):
    r = np.random.default_rng(seed); n = int(long * SR); ir = r.normal(size=(n, 2)) * np.exp(-np.arange(n) / SR * 6.9 / long)[:, None]; ir = np.stack([low(ir[:, c], tone) for c in (0, 1)], 1); ir /= np.sqrt((ir ** 2).sum(0)); w = np.stack([fftconvolve(np.r_[x[-n:, c], x[:, c]], ir[:, c])[n:n + N] for c in (0, 1)], 1); return w
mix = L + .35 * hall(L, 2.6, 3000, 1) + F + .75 * hall(F, 4.2, 3400, 2)
# ------------------------------------------------------------------ the air of the place
def slow(period, lo, hi, seed): r = np.random.default_rng(seed); k = int(round(LONG / period)); p = r.uniform(lo, hi, k); i = np.linspace(0, k, N, endpoint=False); a = i.astype(int); u = i - a; u = u * u * (3 - 2 * u); return p[a % k] * (1 - u) + p[(a + 1) % k] * u
wind = rng.normal(size=(N + SR, 2)); wind = np.stack([band(wind[:, c], 180, 1500) for c in (0, 1)], 1)[SR:]; fade = np.linspace(0, 1, SR)[:, None]; wind[:SR] = wind[:SR] * np.sqrt(fade) + wind[-SR:] * np.sqrt(1 - fade); mix += wind * slow(9, .15, 1.0, 5)[:, None] * (.012 if WATERS else .022)
if WATERS:                                               # small waves under the boat, each its own
    for k in range(150):
        at = rng.uniform(0, LONG); n = int(rng.uniform(.35, .8) * SR); t = np.arange(n) / n; f0 = rng.uniform(260, 620); y = band(rng.normal(size=n), f0, f0 * 3.2) * np.sin(np.pi * t) ** 2 * (1 - .5 * t) + .15 * np.sin(2 * np.pi * np.cumsum(f0 * (1 + .9 * t)) / SR) * np.exp(-((t - .3) / .12) ** 2)
        b = np.zeros((N, 2)); keep, L = L, b; put(y, at, rng.uniform(-.7, .7), rng.uniform(.015, .06)); b, L = L, keep; mix += b
for k in range(7 if WATERS else 17):
    at = rng.uniform(0, LONG); kind = rng.integers(3); n = int((.5 if kind else .9) * SR); t = np.arange(n) / SR
    if kind == 0: f = 950 + 260 * np.clip((t - .3) / .25, 0, 1); y = np.sin(2 * np.pi * np.cumsum(f) / SR) * (np.exp(-((t - .13) / .07) ** 2) + np.exp(-((t - .58) / .13) ** 2))
    else: f = rng.uniform(2400, 3300) + 420 * np.sin(2 * np.pi * rng.uniform(6, 11) * t); y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-((t - .22) / .12) ** 2) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 9 * t)))
    b = np.zeros((N, 2)); keep, L = L, b; put(low(y, 5200), at, rng.uniform(-.8, .8), rng.uniform(.010, .026)); b, L = L, keep; mix += b * .5 + 1.1 * hall(b, 2.4, 3600, 9 + k)
mix = np.stack([high(np.r_[mix[-SR:, c], mix[:, c]], 45)[SR:] for c in (0, 1)], 1); mix = np.tanh(mix / np.abs(mix).max() * 1.15) * .62
with sf.SoundFile(OUT + ("/waters.ogg" if WATERS else "/stillness.ogg"), "w", SR, 2, format="OGG", subtype="VORBIS") as f:
    for k in range(0, N, 4096): f.write(mix[k:k + 4096])
print(("waters" if WATERS else "stillness") + " %.0f s, loudness %.1f dB" % (LONG, 20 * np.log10(np.sqrt((mix ** 2).mean()))))
