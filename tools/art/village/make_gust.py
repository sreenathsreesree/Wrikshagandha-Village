"""A gust of wind that passes: air through grass and leaves, from arithmetic (gust.ogg).
    python make_gust.py OUT_DIR"""
import subprocess, sys, tempfile, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
OUT, SR, LONG = sys.argv[1], 32000, 4.6; n = int(SR * LONG); t = np.arange(n) / SR; rng = np.random.default_rng(3)
def band(x, a, b): return sosfilt(butter(2, [a / (SR / 2), b / (SR / 2)], "band", output="sos"), x)
swell = lambda c, w, e=2.0: np.exp(-np.abs((t - c) / w) ** e)
L = np.zeros((n, 2))
for lo, hi, c, w, g in ((140, 420, 1.5, .95, 1.0), (380, 1100, 1.6, .75, .62), (900, 2600, 1.75, .60, .30), (2600, 7000, 2.0, .70, .16)):
    for ch in (0, 1):
        x = band(rng.normal(size=n), lo, hi); x /= x.std(); flutter = 1 + .35 * np.sin(2 * np.pi * (2.1 + .4 * ch) * t + 3 * swell(1.8, 1.0)) * swell(1.8, 1.2); L[:, ch] += x * g * swell(c + .22 * (ch - .5) * 1.4, w) * flutter
for k in range(150):                                   # single leaves touching
    at = np.clip(rng.normal(2.1, .6), .4, 3.9); i = int(at * SR); m = int(.03 * SR); x = band(rng.normal(size=m + 200), 2500, 8000)[200:] * np.exp(-np.arange(m) / m * 6); L[i:i + m, rng.integers(2)] += x[:max(0, n - i)] * rng.uniform(.1, .5)
L *= np.clip(t / .3, 0, 1)[:, None] * np.clip((LONG - t) / .8, 0, 1)[:, None]; L *= .55 / np.abs(L).max()
with tempfile.TemporaryDirectory() as d:
    sf.write(d + "/a.wav", L, SR); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", d + "/a.wav", "-c:a", "libvorbis", "-q:a", "3", OUT + "/gust.ogg"], check=True)
