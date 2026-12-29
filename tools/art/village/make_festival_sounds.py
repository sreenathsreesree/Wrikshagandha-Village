"""What is heard on Lamp Night, from arithmetic: the crier's flat drum (crier_drum.wav, goes
round), a clap (clap.wav), the wind in a kite (kite_wind.ogg, goes round) and the ring dance
(dance.ogg, 100 beats a minute, 64 beats, goes round).    python make_festival_sounds.py OUT_DIR"""
import subprocess, sys, tempfile, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve
OUT, SR, SA = sys.argv[1], 32000, 155.56
rng = np.random.default_rng(28)
def low(x, a, o=2): return sosfilt(butter(o, a / (SR / 2), "low", output="sos"), x)
def band(x, a, b, o=2): return sosfilt(butter(o, [a / (SR / 2), b / (SR / 2)], "band", output="sos"), x)
def room(long, seed, dull=3000):
    n = int(long * SR); r = np.random.default_rng(seed); ir = low(r.normal(size=n) * np.exp(-np.arange(n) / SR * 6.9 / long), dull); return ir / np.sqrt((ir ** 2).sum())
def tt(s): return np.arange(int(s * SR)) / SR

def dum(f=78, long=.55, hard=1.0):                        # the middle of the skin
    t = tt(long); ph = 2 * np.pi * np.cumsum(f * (1 + .55 * np.exp(-t * 34))) / SR
    y = np.sin(ph) * np.exp(-t * 7.5) + .42 * np.sin(ph * 1.59 + .4) * np.exp(-t * 15) + .22 * np.sin(ph * 2.14) * np.exp(-t * 22)
    return y + .30 * hard * band(rng.normal(size=len(t)), 250, 1500) * np.exp(-t * 60)
def tak(f=330, long=.22, hard=1.0):                       # its edge, with a stick
    t = tt(long); y = np.zeros(len(t))
    for r, a, d in ((1, 1, 24), (1.51, .7, 32), (2.07, .5, 40), (2.71, .35, 52)): y += a * np.sin(2 * np.pi * f * r * t + r) * np.exp(-t * d)
    return .62 * y + .8 * hard * band(rng.normal(size=len(t)), 900, 5200) * np.exp(-t * 95)
def clap(seed, wide=.010):                                # a few hands that are never quite together
    r = np.random.default_rng(seed); y = np.zeros(int(.30 * SR))
    for k in range(4):
        at = int(r.uniform(0, wide) * SR); t = tt(.16); b = band(r.normal(size=len(t)), r.uniform(700, 1000), r.uniform(2200, 3400)) * np.exp(-t * r.uniform(48, 80)); y[at:at + len(b)] += b
    return y
def pluck(f, long, bright=1.0):
    t = tt(long); ph = 2 * np.pi * np.cumsum(f * (1 + .004 * np.exp(-t * 30))) / SR; y = np.zeros(len(t))
    for k in range(1, 14): y += np.sin(k * ph + k * .7) * np.exp(-t * (1.6 + .55 * k / bright)) * np.abs(np.sin(k * np.pi * .19)) / k ** .8
    return y * np.clip(t / .003, 0, 1)
def flute(f, long, seed):                                 # bamboo: a breath, then the tone
    t = tt(long); r = np.random.default_rng(seed); vib = 1 + .006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - .16) / .25, 0, 1) - .035 * np.exp(-t * 26); ph = 2 * np.pi * np.cumsum(f * vib) / SR
    y = np.sin(ph) + .34 * np.sin(2 * ph + .5) + .10 * np.sin(3 * ph + 1.2) + .16 * band(r.normal(size=len(t)), f * .8, min(f * 3, 9000)) * (.35 + np.exp(-t * 14))
    return y * np.clip(t / .045, 0, 1) * np.clip((long - t) / .09, 0, 1)
def put(y, at, b, g=1.0):                                 # what runs over the end goes on at the beginning
    i = int(at * SR) % len(y); idx = (i + np.arange(len(b))) % len(y); np.add.at(y, idx, b * g)
def round_room(y, ir, wet):                               # the room, going round too
    long = np.r_[y, y, y]; w = fftconvolve(long, ir)[:len(long)]; return y + wet * w[len(y):2 * len(y)]
def ogg(name, y, top, q="4"):
    with tempfile.NamedTemporaryFile(suffix=".wav") as w:
        sf.write(w.name, y / np.abs(y).max() * top, SR); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w.name, "-c:a", "libvorbis", "-q:a", q, f"{OUT}/{name}.ogg"], check=True)
    print(name, round(len(y) / SR, 3), "s")

# the crier: tak-a-tak dum, tak-a-tak dum, dum dum tak
b = .27; y = np.zeros(int(16 * b * SR))
for i, k in enumerate("t.ttD...t.ttD.D."):
    if k == "D": put(y, i * b * 1.0, dum(92, .5, 1.3), 1.0)
    if k == "t": put(y, i * b, tak(350 + 12 * (i % 3), .2), .62 if i % 4 else .8)
y = round_room(y, room(.7, 3), .20); sf.write(f"{OUT}/crier_drum.wav", y / np.abs(y).max() * .72, SR, subtype="PCM_16"); print("crier_drum", len(y) / SR)

c = np.r_[clap(5, .003), np.zeros(int(.25 * SR))]; c = c + .22 * fftconvolve(c, room(.45, 4))[:len(c)]; sf.write(f"{OUT}/clap.wav", c / np.abs(c).max() * .7, SR, subtype="PCM_16")

# wind: slow swells, a paper flutter in it
n = int(14.0 * SR); t = np.arange(n) / SR; f = np.fft.rfftfreq(n, 1 / SR); spec = np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))) / np.maximum(f, 40) ** .75 * (f > 90) / (1 + (f / 1500) ** 3); w = np.fft.irfft(spec, n); w /= w.std()
swell = .62 + .25 * np.sin(2 * np.pi * t * 2 / 14) + .18 * np.sin(2 * np.pi * t * 5 / 14 + 1); spec2 = np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))) * np.exp(-((f - 1700) / 700) ** 2); p = np.fft.irfft(spec2, n); p /= p.std()
y = w * swell + .30 * p * np.clip(np.sin(2 * np.pi * t * 154 / 14), 0, 1) ** 2 * np.clip(np.sin(2 * np.pi * t * 3 / 14 + .6), 0, 1); ogg("kite_wind", y, .5, "3")

# the ring dance. Sa Re Ga Pa Dha; four lines of sixteen beats: ask, ask again, higher, home
BEAT = .6; N = int(64 * BEAT * SR); drum = np.zeros(N); tune = np.zeros(N); hands = np.zeros(N); pipe = np.zeros(N)
S = {"s": 1, "r": 9 / 8, "g": 5 / 4, "p": 3 / 2, "d": 5 / 3, "S": 2, "R": 9 / 4, "G": 5 / 2, "P": 3, ".": 0, "-": 0}
for bar in range(16):
    o = bar * 4 * BEAT; full = bar % 8 != 7
    for at, what, g in ((0, "D", 1.0), (.5, "t", .30), (1, "t", .55), (1.5, "d", .55), (2, "D", .80), (2.5, "t", .34), (2.75, "t", .28), (3, "t", .62), (3.5, "d", .60)) if full else ((0, "D", 1), (.5, "t", .5), (1, "D", .8), (1.5, "t", .5), (2, "D", 1), (2.5, "t", .55), (2.75, "t", .45), (3, "t", .7), (3.25, "t", .5), (3.5, "t", .7), (3.75, "t", .5)):
        late = rng.normal(0, .004) + (.012 if at % 1 else 0); put(drum, o + at * BEAT + .01 + late, dum(74, .6, .7) if what == "D" else dum(104, .34, .8) if what == "d" else tak(300 + 20 * rng.uniform(), .2, .8), g * rng.uniform(.9, 1.05))
    for at in (0, 2): put(hands, o + at * BEAT, clap(bar * 4 + at + 50), .9 if at else 1.0)
lines = ["s.gp.pd.p.g.r.g.s.gp.pd.pgr.s...", "s.gp.pd.p.g.r.g.r.gr.sr.s...s...", "S.Sd.dp.d.dp.gp.S.SR.Sd.dpd.p...", "p.dp.gr.g.pg.rs.s.gp.pd.pgr.s..."]
for L, l in enumerate(lines):
    for i, k in enumerate(l):
        if S[k]:
            at = (L * 16 + i * .5) * BEAT; put(tune, at + rng.normal(0, .005), pluck(SA * 2 * S[k], 1.1, 1.1), .60 if i % 4 else .78); put(tune, at + .008, pluck(SA * S[k], 1.0, .8), .28)
    if L in (1, 2, 3):                                    # the flute joins in the second line, and answers in long notes
        for at, k, long in {1: ((8, "S", 1.8), (10, "d", .9), (11, "p", .9), (12, "g", 1.8), (14, "s", 1.8)), 2: ((0, "P", 2.8), (3, "G", .9), (4, "R", 1.8), (6, "S", 1.8), (8, "G", 1.8), (10, "R", .9), (11, "S", .9), (12, "d", 1.8), (14, "p", 1.8)), 3: ((0, "p", 1.8), (2, "g", 1.8), (4, "r", .9), (5, "g", .9), (6, "p", 1.8), (12, "S", 3.2))}[L]:
            put(pipe, (L * 16 + at) * BEAT + .012, flute(SA * 4 * S[k] / (2 if S[k] >= 2 else 1), long * BEAT, L * 40 + int(at)), .34)
drone = np.zeros(N); t = np.arange(N) / SR
for m, a in ((1, .5), (1.5, .28), (2, .30)):
    f0 = round(SA * m * N / SR) / (N / SR)
    for k in range(1, 6): drone += a * np.sin(2 * np.pi * f0 * k * t + k) / k ** 1.5 * (.8 + .2 * np.sin(2 * np.pi * t * (k + 2) / (N / SR)))
y = 1.05 * drum + .55 * tune + .85 * pipe + .40 * hands / np.abs(hands).max() * 1.5 + .055 * drone; y = round_room(y, room(1.1, 9), .16); y = np.tanh(y / np.abs(y).max() * 1.7); ogg("dance", y, .82, "5")

# parrots passing: short bright calls, one bird answering another
n = int(9.0 * SR); y = np.zeros(n); r = np.random.default_rng(77)
for k in range(34):
    at = r.uniform(.1, 8.2); long = r.uniform(.07, .15); t = tt(long); f = r.uniform(2300, 3100); bend = f * (1 + .22 * np.sin(np.pi * t / long) - .10 * t / long); ph = 2 * np.pi * np.cumsum(bend) / SR
    b = (np.sin(ph + 2.2 * np.sin(2 * np.pi * r.uniform(70, 110) * t)) + .35 * np.sin(2 * ph)) * np.sin(np.pi * t / long) ** .7; g = r.uniform(.3, 1.0) * np.sin(np.pi * at / 9.0)
    for j in range(r.integers(1, 4)):
        i = int((at + j * long * 1.7) * SR); e = min(n, i + len(b)); y[i:e] += b[:e - i] * g * (.8 ** j)
y = y + .35 * fftconvolve(y, room(1.0, 12, 5000))[:n]; sf.write(f"{OUT}/parrots.wav", y / np.abs(y).max() * .42, SR, subtype="PCM_16"); print("parrots")
