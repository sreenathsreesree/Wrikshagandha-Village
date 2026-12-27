"""Malli's colours: the older woman made for the village (build_people.py) dressed anew, until Malli's own sheet comes.
Green sari -> warm red, its red border -> cream, maroon blouse -> green, glass bangles -> brass. Same body, same relief.
    python paint.py neighbour_paint.png malli_paint.png"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

a = np.asarray(Image.open(sys.argv[1]).convert("RGB"), float) / 255; R, G, B = a[..., 0], a[..., 1], a[..., 2]; hi, lo = a.max(-1), a.min(-1); sat = (hi - lo) / (hi + 1e-6); lum = a @ [.30, .59, .11]
yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]; k = a.shape[0] / 1024; face = (xx > 598 * k) & (xx < 735 * k) & (yy > 500 * k) & (yy < 730 * k) | (xx > 590 * k) & (xx < 755 * k) & (yy > 785 * k)
def dye(where, colour, middle, keep=1.0):
    """The old light and shade, in a new colour; edges soft."""
    global a
    w = nd.gaussian_filter(where.astype(float), .55)[..., None]; c = np.array([int(colour[i:i + 2], 16) for i in (0, 2, 4)]) / 255; t = (lum / middle)[..., None] ** keep; a = a * (1 - w) + np.clip(c * t, 0, 1) * w
teal = (B > G * .70) & (G > R * 1.15) & (sat > .3); green = (G > R * 1.04) & (sat > .22) & ~teal; border = (R > G * 1.75) & (hi > .42) & (sat > .55) & (G > B * 1.16) & ~face; maroon = (R > G * 1.75) & (sat > .5) & ~face & ~border
yellow = (R > .55) & (G > R * .62) & (B < G * .62) & ~green
maroon = nd.binary_opening(maroon, iterations=1); border = nd.binary_opening(border, iterations=1)
dye(green, "93301f", .345, .95); dye(border, "e6cf9c", .355, .8); dye(maroon, "47755f", .225, .8); dye(teal, "d9a441", .33, .8)
dirt = nd.gaussian_filter(np.random.default_rng(3).standard_normal(R.shape), 2.0); cloth = nd.gaussian_filter((green | border).astype(float), 1); a = a * (1 + .10 * (dirt * cloth)[..., None])      # a little weave in the cotton
Image.fromarray((np.clip(a, 0, 1) * 255).round().astype("u1")).save(sys.argv[2])
