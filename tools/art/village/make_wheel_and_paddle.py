"""Two small sounds, from arithmetic like the village's others: a potter's stone wheel
going round (wheel.wav, without a seam) and a paddle taking the water (paddle.wav).
    python make_wheel_and_paddle.py OUT_DIR"""
import sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
OUT, SR = sys.argv[1], 24000
def band(x, a, b, o=2): return sosfilt(butter(o, [a / (SR / 2), b / (SR / 2)], "band", output="sos"), x)
rng = np.random.default_rng(5)
# the wheel: once round in 0.84 s, four rounds; stone on its pin, a wet hand on clay
ROUND, N = .8377, int(.8377 * 4 * SR); t = np.arange(N) / SR
X = SR // 2; fade = np.linspace(0, 1, X)


def round_and_round(lo, hi):
    """Noise whose end runs into its beginning."""
    y = band(rng.normal(size=N + X + SR), lo, hi)[SR:]; y[:X] = y[:X] * np.sqrt(fade) + y[N:N + X] * np.sqrt(1 - fade); return y[:N] / y[:N].std()


turn = 1 + .35 * np.sin(2 * np.pi * t / ROUND) + .16 * np.sin(4 * np.pi * t / ROUND + 1); hum = .10 * np.sin(2 * np.pi * round(62 * N / SR) * SR / N * t) * turn
w = round_and_round(70, 260) * .10 * turn + round_and_round(900, 3600) * .018 * (1 + .5 * np.sin(2 * np.pi * t / ROUND + 2)) + hum
sf.write(OUT + "/wheel.wav", np.clip(w, -1, 1) * .9, SR, subtype="PCM_16")
# the paddle: a soft hollow gulp, then small drops
N = int(1.3 * SR); t = np.arange(N) / SR; y = np.zeros(N)
f = 210 + 330 * np.clip(t / .16, 0, 1) ** 1.6; y += .35 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-((t - .10) / .055) ** 2)
y += band(rng.normal(size=N), 380, 2600) * (.9 * np.exp(-((t - .09) / .06) ** 2) + .5 * np.clip((t - .1) / .1, 0, 1) * np.exp(-(t - .1).clip(0) * 5.5))
for k in range(9):
    at = .42 + .75 * rng.random(); f0 = rng.uniform(700, 1700); u = (t - at).clip(0); y += (t > at) * rng.uniform(.03, .09) * np.sin(2 * np.pi * (f0 * u + f0 * 3 * u * u)) * np.exp(-u * 38)
y *= np.clip((1.3 - t) / .2, 0, 1); sf.write(OUT + "/paddle.wav", y / np.abs(y).max() * .7, SR, subtype="PCM_16"); print("wheel and paddle")
