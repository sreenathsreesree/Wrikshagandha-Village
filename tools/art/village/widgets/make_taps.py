"""Three small sounds of the screen, made here: a soft wooden tap, a page turned, a stem picked.   python make_taps.py OUT_DIR"""
import sys, wave
import numpy as np
R = 32000; r = np.random.default_rng(4)
def out(n, x): x = np.clip(x / (np.abs(x).max() + 1e-9) * .55, -1, 1); w = wave.open(sys.argv[1] + "/" + n, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32000).astype("<i2").tobytes()); w.close()
def low(x, k): y = np.copy(x); [y.__setitem__(slice(None), np.convolve(y, np.ones(k) / k, "same")) for _ in range(2)]; return y
t = np.arange(int(R * .11)) / R; out("tap.wav", (np.sin(2 * np.pi * 410 * t) + .5 * np.sin(2 * np.pi * 930 * t) + .25 * np.sin(2 * np.pi * 1720 * t)) * np.exp(-t * 62) + low(r.standard_normal(len(t)), 5) * np.exp(-t * 260) * .8)
t = np.arange(int(R * .42)) / R; n = low(r.standard_normal(len(t)), 4) - low(r.standard_normal(len(t)), 22); out("page.wav", n * (np.exp(-((t - .10) / .055) ** 2) + .55 * np.exp(-((t - .27) / .07) ** 2)) * (1 + .5 * np.sin(2 * np.pi * 31 * t)))
t = np.arange(int(R * .20)) / R; n = low(r.standard_normal(len(t)), 3); out("pick.wav", n * np.exp(-((t - .03) / .012) ** 2) + .8 * low(n, 9) * np.exp(-((t - .09) / .035) ** 2) + .18 * np.sin(2 * np.pi * 260 * t) * np.exp(-t * 45))
