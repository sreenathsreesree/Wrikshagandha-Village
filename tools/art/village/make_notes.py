"""The village's few notes, from arithmetic: one plucked string (note.wav), one man's hum
(hum.wav), both on the same Sa, played higher and lower by the game; and a soft bloom of
many small bells for when something opens (bloom.wav).    python make_notes.py OUT_DIR"""
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve
OUT, SR, SA = sys.argv[1], 32000, 155.56; rng = np.random.default_rng(8)
def low(x, a, o=2): return sosfilt(butter(o, a / (SR / 2), "low", output="sos"), x)
def hall(x, long, wet, seed):
    n = int(long * SR); r = np.random.default_rng(seed); ir = low(r.normal(size=n) * np.exp(-np.arange(n) / SR * 6.9 / long), 3200); ir /= np.sqrt((ir ** 2).sum()); return np.r_[x, np.zeros(n)] + wet * fftconvolve(np.r_[x, np.zeros(n)], ir)[:len(x) + n]
def save(name, x, top): x = x * np.clip((len(x) - np.arange(len(x))) / (SR * .25), 0, 1); sf.write(f"{OUT}/{name}.wav", x / np.abs(x).max() * top, SR, subtype="PCM_16"); print(name, round(len(x) / SR, 2), "s")
def pluck(f, long, bright=1.0):
    n = int(long * SR); t = np.arange(n) / SR; ph = 2 * np.pi * np.cumsum(f * (1 + .004 * np.exp(-t * 30))) / SR; y = np.zeros(n)
    for k in range(1, 16): y += np.sin(k * ph + k * .7) * np.exp(-t * (1.0 + .42 * k / bright)) * np.abs(np.sin(k * np.pi * .19)) / k ** .8
    return (y + .06 * low(rng.normal(size=n), 2200) * np.exp(-t * 80)) * np.clip(t / .003, 0, 1)
save("note", hall(pluck(SA * 2, 1.9), 1.1, .32, 1), .62)
n = int(1.25 * SR); t = np.arange(n) / SR; f = SA * (1 + .010 * np.clip((t - .25) / .3, 0, 1) * np.sin(2 * np.pi * 5.1 * t) - .03 * np.exp(-t * 16)); ph = 2 * np.pi * np.cumsum(f) / SR; y = np.zeros(n)
for k in range(1, 22):                                    # a closed mouth: the nose's low tones, little above
    fk = k * SA; g = 1.0 / (1 + ((fk - 260) / 150) ** 2) + .22 / (1 + ((fk - 1050) / 160) ** 2) + .10 / (1 + ((fk - 2300) / 240) ** 2); y += g * np.sin(k * ph + rng.uniform(0, 6))
y = (y + .05 * low(rng.normal(size=n), 900)) * np.clip(t / .09, 0, 1) ** 1.3 * np.clip((1.25 - t) / .45, 0, 1); save("hum", hall(y, .8, .18, 2), .5)
n = int(3.4 * SR); y = np.zeros(n + SR); steps = [1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2, 9 / 4, 5 / 2, 3, 10 / 3, 4]
for i, m in enumerate(steps):
    at = int((.02 + .13 * i) * SR); L = 2.0; tt = np.arange(int(L * SR)) / SR; f = SA * 4 * m; b = (np.sin(2 * np.pi * f * tt) + .4 * np.sin(2 * np.pi * f * 2.76 * tt) * np.exp(-tt * 5) + .2 * np.sin(2 * np.pi * f * 5.4 * tt) * np.exp(-tt * 12)) * np.exp(-tt * 2.6) * np.clip(tt / .002, 0, 1); e = min(len(y), at + len(b)); y[at:e] += b[:e - at] * (.55 + .045 * i)
save("bloom", hall(y[:n], 1.8, .45, 3), .5)
