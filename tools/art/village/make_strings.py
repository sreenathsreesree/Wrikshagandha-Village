"""Soft strings for the village, made here note by note: a plucked string is a short burst of noise going round a loop that dulls it a little
each time (Karplus and Strong). strings.wav is a quiet drone with a slow tune over it, 32 s, that goes round without a seam; hung.wav is a few rising
notes for when the garland is hung.   python make_strings.py OUT_DIR"""
import sys, wave
import numpy as np
from scipy.signal import lfilter
R = 32000; rng = np.random.default_rng(11); SA = 130.81
def pluck(f, sec, dull=.5, keep=.9972, soft=.35):
    n = int(R * sec); p = R / f - dull; k = int(p); a = p - k; x = np.zeros(n); b = rng.uniform(-1, 1, k); b = lfilter([1 - soft], [1, -soft], b); b -= b.mean(); x[:k] = b * np.hanning(k * 2)[:k] ** .1
    den = np.zeros(k + 3); den[0] = 1; g = keep; den[k] -= g * (1 - dull) * (1 - a); den[k + 1] -= g * (dull * (1 - a) + (1 - dull) * a); den[k + 2] -= g * dull * a
    y = lfilter([1], den, x); t = np.arange(n) / R; return y * np.minimum(t / .006, 1) * np.minimum((sec - t) / .4, 1) / (np.abs(y).max() + 1e-9)
def body(x):                                               # the wooden bowl it stands on
    y = x.copy()
    for f, q, g in ((190, 5, .35), (410, 7, .25), (760, 8, .16)): w = 2 * np.pi * f / R; r = 1 - w / (2 * q); y += g * lfilter([1 - r], [1, -2 * r * np.cos(w), r * r], x)
    return lfilter([.55], [1, -.45], y)
def room(x, sec=1.5, wet=.26):
    n = int(R * sec); ir = rng.standard_normal(n) * np.exp(-np.arange(n) / R * 4.2); ir = lfilter([.25], [1, -.75], ir); L = len(x) + n; w = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L); w *= np.abs(x).max() / (np.abs(w).max() + 1e-9); return np.pad(x, (0, n)) * (1 - wet) + w * wet
def out(name, x, peak): x = x / np.abs(x).max() * peak; w = wave.open(f"{sys.argv[1]}/{name}", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close(); print(name, round(len(x) / R, 1), "s")
S = dict(S=1, R=9 / 8, G=5 / 4, P=3 / 2, D=5 / 3)
L = 32; mix = np.zeros(int(R * (L + 9)))
def put(at, y, g): i = max(0, int(at * R)); mix[i:i + len(y)] += y[:len(mix) - i] * g
for bar in range(8):                                       # the drone: fifth, octave, octave, ground
    for k, (f, g) in enumerate(((SA * .75, .30), (SA, .26), (SA * 1.002, .24), (SA * .5, .34))): put(bar * 4 + k * .92 + rng.uniform(-.02, .02), pluck(f, 6.5, .5, .9988, .75), g)
for at, n, o, g in ((1.2, "G", 2, .42), (2.6, "P", 2, .36), (3.4, "D", 2, .30), (4.6, "P", 2, .40), (8.8, "G", 2, .36), (9.6, "R", 2, .32), (10.6, "S", 2, .42), (14.2, "R", 2, .30), (15.0, "G", 2, .36), (17.0, "P", 2, .40), (18.6, "D", 2, .34), (19.6, "S", 4, .32), (21.6, "D", 2, .34), (22.6, "P", 2, .36), (25.0, "G", 2, .36), (25.8, "P", 2, .28), (26.6, "G", 2, .32), (27.6, "R", 2, .30), (29.0, "S", 2, .42)): put(at, body(pluck(SA * o * S[n], 5, .5, .9965, .5)), g)
x = room(mix); n = R * L; loop = x[:n].copy(); tail = x[n:2 * n]; loop[:len(tail)] += tail; out("strings.wav", loop, .5)
mix = np.zeros(int(R * 8)); [put(i * .34, body(pluck(SA * 2 * f, 5, .5, .997, .45)), .4 + .05 * i) for i, f in enumerate((1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2))]; put(2.3, pluck(SA, 5.5, .5, .9988, .7), .4); out("hung.wav", room(mix)[:R * 8] * np.minimum(1, (8 - np.arange(R * 8) / R) / 2), .55)
