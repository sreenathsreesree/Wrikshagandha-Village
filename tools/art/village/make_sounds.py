"""The village's sounds, made from nothing but arithmetic: a day of breeze and
birds, a night of crickets, footsteps on earth, the well and poured water.
    python make_sounds.py OUT_DIR
Original and free of any outside recording. They set a mood for the first
playtest; real recordings may replace them file by file."""
import sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve
OUT = sys.argv[1]; SR = 32000; rng = np.random.default_rng(21)
bp = lambda x, a, b, o=2: sosfilt(butter(o, [a / (SR / 2), min(b, SR * .49) / (SR / 2)], "band", output="sos"), x)
lp = lambda x, a, o=2: sosfilt(butter(o, a / (SR / 2), "low", output="sos"), x)
hp = lambda x, a, o=2: sosfilt(butter(o, a / (SR / 2), "high", output="sos"), x)


def save(name, x, peak):
    x = np.asarray(x, float); x = x / (np.abs(x).max() + 1e-9) * peak; x = x if x.ndim == 2 else x[:, None]
    path = f"{OUT}/{name}.{'ogg' if len(x) > SR * 5 else 'wav'}"                       # long loops as Ogg Vorbis, short sounds as plain samples
    if path.endswith("ogg"):
        with sf.SoundFile(path, "w", SR, x.shape[1], format="OGG", subtype="VORBIS") as f:
            for k in range(0, len(x), 4096): f.write(x[k:k + 4096])
    else: sf.write(path, x, SR, subtype="PCM_16")


def loop(x, seam=1.5):
    n = int(seam * SR); a = np.sqrt(np.linspace(0, 1, n))[:, None]; b = np.sqrt(np.linspace(1, 0, n))[:, None]; y = x[:-n].copy(); y[:n] = x[:n] * a + x[-n:] * b; return y


def slow(n, period, lo, hi):
    k = int(n / SR / period) + 4; t = np.linspace(0, k - 3, n); p = rng.uniform(lo, hi, k); i = t.astype(int); f = t - i; f = f * f * (3 - 2 * f); return p[i] * (1 - f) + p[i + 1] * f


def tone(f, amp):
    f = np.asarray(f, float); return np.sin(2 * np.pi * np.cumsum(f) / SR) * amp


def env(n, a=.15, r=.35): t = np.linspace(0, 1, n); return np.clip(t / a, 0, 1) ** 1.5 * np.clip((1 - t) / r, 0, 1) ** 1.5


ir = rng.normal(size=(int(1.1 * SR), 2)) * np.exp(-np.arange(int(1.1 * SR)) / SR * 5.5)[:, None]; ir = np.stack([lp(ir[:, 0], 3800), lp(ir[:, 1], 3800)], 1); ir /= np.sqrt((ir ** 2).sum(0))


def place(track, x, at, pan, gain, far):
    """A call somewhere out in the trees: panned, and wetter the further it is."""
    x = lp(x, 9000 - 5500 * far); d = np.stack([x * np.cos(pan * np.pi / 2), x * np.sin(pan * np.pi / 2)], 1); w = np.stack([fftconvolve(x, ir[:, c])[:len(x) + SR // 2] for c in (0, 1)], 1); y = np.zeros((len(w), 2)); y[:len(d)] += d * (1 - .75 * far); y += w * (.25 + .75 * far); i = int(at * SR); e = min(len(track), i + len(y)); track[i:e] += y[:e - i] * gain


def koel():
    """The koel's rising ku-oo, each call a little higher."""
    out = []
    for k in range(int(rng.integers(4, 7))):
        b = 760 * 1.055 ** k; n1, n2 = int(.13 * SR), int(.36 * SR); t = np.linspace(0, 1, n2); out += [tone(np.linspace(b, b * 1.05, n1), env(n1, .2, .3) * .55), np.zeros(int(.03 * SR)), tone(b * (1.12 + .62 * t ** .6 - .10 * t ** 6), env(n2, .12, .25)), np.zeros(int(.42 * SR))]
    x = np.concatenate(out); return x + .12 * np.roll(np.tanh(2 * x), 3)


def bulbul():
    out = []
    for _ in range(int(rng.integers(3, 6))): n = int(rng.uniform(.07, .16) * SR); a, b = rng.uniform(1700, 3000), rng.uniform(1700, 3000); t = np.linspace(0, 1, n); out += [tone(a + (b - a) * t + rng.uniform(150, 420) * np.sin(np.pi * t), env(n)), np.zeros(int(rng.uniform(.02, .07) * SR))]
    return np.concatenate(out)


def sparrow():
    out = []
    for _ in range(int(rng.integers(2, 7))): n = int(rng.uniform(.035, .07) * SR); f = rng.uniform(3900, 5200); t = np.linspace(0, 1, n); out += [tone(f + 900 * np.sin(np.pi * t) * rng.choice([1, -1]), env(n, .2, .4)), np.zeros(int(rng.uniform(.09, .24) * SR))]
    return np.concatenate(out)


def dove():
    out = []
    for d, f in ((.16, 520), (.14, 560), (.46, 540), (.22, 500)): n = int(d * SR); t = np.linspace(0, 1, n); out += [tone(f + 26 * np.sin(np.pi * t), env(n, .3, .4) * (1 + .22 * np.sin(2 * np.pi * 24 * t * d))), np.zeros(int(.09 * SR))]
    return np.concatenate(out)


def day(sec=46):
    n = int(sec * SR); x = np.zeros((n, 2))
    for c in (0, 1): w = rng.normal(size=n); x[:, c] = bp(w, 90, 520) * slow(n, 5, .3, 1.0) * .55 + bp(w, 1500, 5200) * slow(n, 3.5, .02, .30) * .16
    x /= np.abs(x).max(); x *= .17
    for t in (3.0, 24.5): place(x, koel(), t, rng.uniform(.1, .9), .17, .8)
    for t in np.arange(1.5, sec - 4, 4.3): place(x, bulbul(), t + rng.uniform(0, 2.4), rng.uniform(.05, .95), rng.uniform(.05, .13), rng.uniform(.35, .85))
    for t in np.arange(.8, sec - 3, 3.1): place(x, sparrow(), t + rng.uniform(0, 1.8), rng.uniform(.05, .95), rng.uniform(.025, .07), rng.uniform(.3, .75))
    for t in (10.5, 15.0, 34.0, 38.5): place(x, dove(), t, .25 if t < 20 else .75, .11, .6)
    save("day", loop(x), .62)


def night(sec=30):
    n = int(sec * SR); x = np.zeros((n, 2)); t = np.arange(n) / SR
    for c in (0, 1): x[:, c] = bp(rng.normal(size=n), 80, 380) * slow(n, 6, .3, 1)
    x /= np.abs(x).max(); x *= .12
    for f, rate, pan, g, ph in ((4250, 2.6, .25, .075, 0), (4010, 2.1, .8, .055, .4), (4630, 3.3, .55, .030, .7)):
        beat = (t * rate + ph) % 1; chirp = (beat < .45) * (.5 + .5 * np.sin(2 * np.pi * 34 * t - np.pi / 2)) ** 2 * np.sin(np.pi * np.clip(beat / .45, 0, 1)); y = np.sin(2 * np.pi * f * t + .3 * np.sin(2 * np.pi * 7 * t)) * chirp * slow(n, 7, .4, 1); x[:, 0] += y * g * np.cos(pan * np.pi / 2); x[:, 1] += y * g * np.sin(pan * np.pi / 2)
    for a in (4, 6.1, 13, 19.5, 21.2, 25): m = int(.34 * SR); u = np.linspace(0, 1, m); place(x, tone(190 + 40 * u, env(m)) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 38 * u * .34))) + tone(410 + 70 * u, env(m) * .4), a, .85 if a < 15 else .3, .05, .7)
    save("night", loop(x), .5)


def steps():
    for k in range(4):
        n = int(.17 * SR); t = np.arange(n) / SR; x = lp(rng.normal(size=n), rng.uniform(260, 420)) * np.exp(-t * 46) * 3.0 + bp(rng.normal(size=n), 900, 3600) * np.exp(-((t - .035) / .022) ** 2) * .35 + np.sin(2 * np.pi * rng.uniform(68, 92) * t) * np.exp(-t * 55) * .5
        x[:60] *= np.linspace(0, 1, 60); save(f"step_{k + 1}", x, .30)


def water():
    def bubbles(n, count, lo, hi, dur, spread):
        x = np.zeros(n)
        for _ in range(count): m = int(rng.uniform(*dur) * SR); a = int(np.clip(rng.beta(1.3, spread) * n, 0, n - m - 1)); f = rng.uniform(lo, hi); u = np.linspace(0, 1, m); x[a:a + m] += tone(f * (1 + .55 * u), np.exp(-u * 5) * np.clip(u * 14, 0, 1)) * rng.uniform(.2, 1)
        return x
    n = int(1.7 * SR); t = np.arange(n) / SR; s = lp(rng.normal(size=n), 900) * np.exp(-t * 9) * 2.2 + bubbles(n, 46, 260, 900, (.03, .10), 5); s = s + .55 * fftconvolve(s, ir[:, 0])[:n]; save("splash", s, .55)
    n = int(1.9 * SR); t = np.arange(n) / SR; p = bp(rng.normal(size=n), 700, 4200) * .22 * env(n, .12, .35) + bubbles(n, 150, 700, 2600, (.012, .045), 1.4) * env(n, .05, .3); save("pour", p, .40)
    n = int(9 * SR); y = np.zeros((n, 2))
    for c in (0, 1): y[:, c] = bp(rng.normal(size=n), 220, 900) * slow(n, 1.7, .05, .8) * .35 + bubbles(n, 34, 320, 950, (.04, .12), 1.0) * .30
    save("pond", loop(y, 1.0), .34)
    n = int(2.3 * SR); t = np.arange(n) / SR; c = np.zeros(n)
    for a in np.arange(.05, 2.1, .19): m = int(.13 * SR); i = int((a + rng.uniform(-.03, .03)) * SR); u = np.linspace(0, 1, m); g = np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(70, 110, m) * rng.uniform(.9, 1.2)) / SR)) * env(m); e = min(n, i + m); c[i:e] += g[:e - i] * rng.uniform(.4, 1)
    save("creak", bp(c, 320, 1500) + .3 * bp(c, 180, 420), .22)


day(); night(); steps(); water()

# the goshala: a small bronze bell, and grass being chewed
rng = np.random.default_rng(77); t = np.arange(int(1.6 * SR)) / SR
save("cowbell", sum(a * np.exp(-t * d) * np.sin(2 * np.pi * f * t) for f, a, d in ((742, 1, 4.5), (1128, .75, 6), (1876, .45, 9), (2540, .3, 13), (3390, .16, 19))) * np.clip(t / .002, 0, 1) + .35 * np.r_[np.zeros(int(.21 * SR)), (np.exp(-t * 7) * np.sin(2 * np.pi * 748 * t))[:-int(.21 * SR)]], .45)
n = int(3.72 * SR); m = np.zeros(n)
for k in range(5):
    for off, L, g in ((0, .24, 1.0), (.33, .16, .55)):
        i = int((k * .73 + off + rng.uniform(-.015, .015) + .02) * SR); q = int(L * SR); grain = (rng.random(q) < .035) * rng.normal(size=q); m[i:i + q] += g * (bp(rng.normal(size=q), 900, 3800) * .35 + bp(grain, 1200, 6000) * 2.2) * np.sin(np.linspace(0, np.pi, q)) ** 1.4
save("munch", m, .5)
