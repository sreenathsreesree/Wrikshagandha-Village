"""The village's one brush texture: tiling, original, made from filtered noise.
r broad colour shifts, g brush strokes, b a second broad layer."""
import sys, numpy as np
from PIL import Image
N = 512; rng = np.random.default_rng(5); fx, fy = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N); f = np.hypot(fx, fy)


def field(weight):
    x = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * weight)); r = np.argsort(np.argsort(x.ravel())) / (N * N - 1); return r.reshape(N, N)       # an even spread of tones


broad = lambda c: 1 / (1 + (f / c) ** 3)
# strokes: long across, uneven in thickness, pressed harder in places
long_ = 1 / (1 + (np.abs(fx) / 7) ** 2) / (1 + (np.abs(fy) / 60) ** 1.6) * (1 - np.exp(-(f / 7) ** 2)); short = 1 / (1 + (np.abs(fx) / 22) ** 2) / (1 + (np.abs(fy) / 90) ** 1.6) * (1 - np.exp(-(f / 16) ** 2))
press = field(broad(6)); g = .5 + (field(long_) - .5) * (.45 + .5 * press) + (field(short) - .5) * .35; g = np.argsort(np.argsort(g.ravel())).reshape(N, N) / (N * N - 1)
Image.fromarray((np.stack([field(broad(6)), g, field(broad(9))], -1) * 255 + .5).astype(np.uint8)).save(sys.argv[1])
