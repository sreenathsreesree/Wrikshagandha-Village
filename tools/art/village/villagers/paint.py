"""The village's people, for now: the older woman, the hero and the young woman made for the
village, each dressed and coloured anew (as Malli was, malli/paint.py), on small paintings of
512 px. To be replaced one by one when their own sheets come.
    python paint.py assets/village/people"""
import sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
P = sys.argv[1].rstrip("/") + "/"
def load(n): a = np.asarray(Image.open(P + n + ".png").convert("RGB"), float) / 255; return a if len(a) <= 1024 else np.asarray(Image.open(P + n + ".png").convert("RGB").resize((1024, 1024), Image.LANCZOS), float) / 255
def parts(a): hi, lo = a.max(-1), a.min(-1); return a[..., 0], a[..., 1], a[..., 2], hi, (hi - lo) / (hi + 1e-6), a @ [.30, .59, .11]
def dye(a, where, colour, middle, keep=.95):
    w = nd.gaussian_filter(where.astype(float), .55)[..., None]; c = np.array([int(colour[i:i + 2], 16) for i in (0, 2, 4)]) / 255; t = (parts(a)[5] / middle)[..., None] ** keep; return a * (1 - w) + np.clip(c * t, 0, 1) * w
def save(a, n): a = a * .97; g = (a @ [.30, .59, .11])[..., None]; s = (a.max(-1) - a.min(-1))[..., None]; a = a + (g - a) * np.clip((s - .30) * .55, 0, .22); Image.fromarray((np.clip(a, 0, 1) * 255).round().astype("u1")).resize((512, 512), Image.LANCZOS).save(P + n + ".png")
def sari(name, cloth, edge, blouse, hair=None, skin=1.0):
    a = load("neighbour_paint"); R, G, B, hi, sat, lum = parts(a); yy, xx = np.mgrid[0:1024, 0:1024]; face = (xx > 598) & (xx < 735) & (yy > 500) & (yy < 730) | (xx > 590) & (xx < 755) & (yy > 785)
    teal = (B > G * .70) & (G > R * 1.15) & (sat > .3); green = (G > R * 1.04) & (sat > .22) & ~teal; border = (R > G * 1.75) & (hi > .42) & (sat > .55) & (G > B * 1.16) & ~face; maroon = (R > G * 1.75) & (hi <= .50) & (sat > .5) & ~face & ~border
    grey = (sat < .16) & (lum > .28) & ~face; border = nd.binary_opening(border); maroon = nd.binary_opening(maroon); out = dye(dye(dye(a, green, cloth, .345), border, edge, .355, .8), maroon, blouse, .225, .8)
    if hair: out = dye(out, nd.binary_opening(grey), hair, .62, 1.1)
    body = ~(green | border | maroon | teal | grey); out = np.where(body[..., None] & (sat > .2)[..., None], out * skin, out); save(out, name)
def man(name, cloth, wear, hair=None):
    a = load("hero_cloth_paint"); R, G, B, hi, sat, lum = parts(a); yy, xx = np.mgrid[0:1024, 0:1024]; dark = (yy > .578 * 1024) & (xx > .265 * 1024) & (lum < .30) & (xx < .70 * 1024); red = (R - G * 1.02 > .18) & ~dark; cream = ~red & ~dark & (lum > .32)
    out = dye(a, red, cloth, .36, .9); out = dye(out, cream, wear, .74, 1.0)
    if hair: out = dye(out, dark, hair, .12, .75)
    save(out, name)
def girl(name, dress, legs, cloth):
    a = load("woman_paint"); R, G, B, hi, sat, lum = parts(a); blue = (B > R * 1.12) & (sat > .22); maroon = (R > G * 1.9) & (hi < .52) & (sat > .5); gold = (R > .55) & (G > R * .55) & (B < G * .60) & (sat > .5)
    save(dye(dye(dye(a, nd.binary_closing(blue), dress, .36), nd.binary_opening(maroon), legs, .20, .8), nd.binary_opening(gold), cloth, .62, .9), name)
sari("folk_meera", "a13a62", "e0b04a", "3d6f73", "1d1512"); sari("folk_blue", "2f5f8c", "e6cf9c", "a8402c", "231a15", .92); sari("folk_ochre", "c08a2e", "8f2f26", "5a3a5c", "1d1512"); sari("folk_granny", "7d6a8c", "d9c08c", "8c4a3c")
man("folk_kumar", "6b4a33", "d2c0a0"); man("folk_ravi", "3f6e4a", "e6dcc4"); man("folk_blue_man", "3a5a86", "cfd2cc", "5a5652"); man("folk_boy", "c98a2a", "b9cbb6")
girl("folk_anu", "d99a2b", "7c3b2c", "c2452f"); girl("folk_girl", "5f8f5a", "8a3a52", "e6d3a0")
a = load("hero_skin_paint"); save(a, "folk_skin_man")
yy, xx = np.mgrid[0:1024, 0:1024]; R, G, B, hi, sat, lum = parts(a); beard = nd.gaussian_filter(((lum < .50) & (R - B < .27) & (yy < .77 * 1024) & (xx < .69 * 1024) & (yy > .22 * 1024) & (lum > .20) & (R > G * 1.12)).astype(float), 5)[..., None]      # a boy has no beard yet
a = a * (1 - np.clip(beard * 1.5, 0, 1)) + np.array([.74, .47, .30]) * np.clip(beard * 1.5, 0, 1); save(a, "folk_skin_boy"); print("villagers painted")
