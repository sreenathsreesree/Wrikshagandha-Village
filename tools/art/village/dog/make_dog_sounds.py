"""The dog's voice, made from arithmetic like the village's other sounds: two barks, a
small whine and a happy panting that goes round.    python make_dog_sounds.py OUT_DIR"""
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
OUT, SR = sys.argv[1], 32000; rng = np.random.default_rng(8)
band = lambda x, a, b, o=2: sosfilt(butter(o, [a / (SR / 2), b / (SR / 2)], "band", output="sos"), x)
low = lambda x, a, o=2: sosfilt(butter(o, a / (SR / 2), "low", output="sos"), x)
def save(n, x, peak): x = x / np.abs(x).max() * peak; sf.write(f"{OUT}/{n}.wav", x, SR, subtype="PCM_16")
def bark(long, top, rough):
    n = int(long * SR); t = np.arange(n) / SR; u = t / long; f = np.interp(u, (0, .22, .5, 1), (.62, 1.0, .82, .45)) * top * (1 + .02 * np.sin(2 * np.pi * 47 * t)); ph = np.cumsum(f) / SR
    buzz = sum(np.sin(2 * np.pi * k * ph) / k ** .75 for k in range(1, 16)); buzz = np.tanh(1.6 * buzz) * (1 + rough * low(rng.normal(size=n), 90) * 6); air = rng.normal(size=n)
    y = 1.0 * band(buzz, 480, 1150) + .75 * band(buzz, 1300, 2300) + .28 * band(buzz, 2600, 4200) + .35 * low(buzz, 420) + .16 * band(air, 700, 4500); e = np.clip(u / .07, 0, 1) ** .7 * np.clip((1 - u) / .55, 0, 1) ** 1.6; return y * e
def far(x, tail=.35): n = int(tail * SR); r = rng.normal(size=n) * np.exp(-np.arange(n) / SR * 14); r = low(r, 2600); y = np.convolve(x, r / np.sqrt((r ** 2).sum())); return np.r_[x, np.zeros(n - 1)] + .16 * y
save("bark_1", far(np.r_[np.zeros(200), bark(.17, 470, .10), np.zeros(int(.13 * SR)), bark(.15, 520, .08)]), .80); save("bark_2", far(np.r_[np.zeros(200), bark(.20, 430, .12)]), .80)
n = int(.62 * SR); t = np.arange(n) / SR; u = t / .62; f = np.interp(u, (0, .3, .65, 1), (720, 980, 900, 640)) * (1 + .012 * np.sin(2 * np.pi * 7 * t)); ph = np.cumsum(f) / SR; w = (np.sin(2 * np.pi * ph) + .32 * np.sin(4 * np.pi * ph) + .10 * np.sin(6 * np.pi * ph)) * np.sin(np.pi * u) ** 1.2 + .03 * band(rng.normal(size=n), 900, 3000) * np.sin(np.pi * u); save("whine", far(w, .2), .42)
breaths, one = 10, int(.215 * SR); out = []
for k in range(breaths):
    u = np.arange(one) / one; a = rng.uniform(.85, 1.1); x = rng.normal(size=one); y = band(x, 500, 1900) * np.sin(np.pi * np.clip(u / .46, 0, 1)) ** 1.5 * 1.0 + band(x, 1300, 4200) * np.sin(np.pi * np.clip((u - .50) / .46, 0, 1)) ** 1.5 * .55; out.append(y * a)
save("pant", np.concatenate(out), .34)
