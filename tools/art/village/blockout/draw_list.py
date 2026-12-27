"""Draws the list that goes with the map: everything in the level with its size, for the concept sheets.
    python draw_list.py OUT_DIR"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from PIL import Image, ImageDraw, ImageFont
from level_map import HOUSES, TREES, ANIMALS, PEOPLE, HENS, ROCKS, FIELDS

F = "/usr/share/fonts/opentype/inter/InterDisplay-%s.otf"
font = lambda k, w="SemiBold": ImageFont.truetype(F % w, k)
W, PAD = 1440, 64; INK, SOFT, RED, LINE = "#3b2a1c", "#7a6552", "#7a2f1b", "#e2d3b6"
im = Image.new("RGB", (W, 6000), "#f7efdf"); d = ImageDraw.Draw(im); y = PAD


def head(t, s=""):
    global y
    y += 34; d.text((PAD, y), t, font=font(44, "Bold"), fill=RED); y += 58
    if s: d.text((PAD, y), s, font=font(28, "Medium"), fill=SOFT); y += 46


def row(a, b, c=""):
    global y
    d.line([PAD, y, W - PAD, y], fill=LINE, width=2); y += 11
    d.text((PAD, y), a, font=font(31), fill=INK); d.text((620, y), b, font=font(31, "Medium"), fill=INK); d.text((W - PAD, y), c, font=font(31, "Medium"), fill=SOFT, anchor="ra"); y += 47


num = lambda v: f"{v:.1f}".rstrip("0").rstrip(".")
size = lambda v: f"{num(v)} m" if v >= 1 else f"{v * 100:.0f} cm"
d.text((PAD, y), "Everything in the village slice", font=font(66, "Bold"), fill=INK); y += 84
d.text((PAD, y), "Sizes are the blocks' sizes. Change any of them on this list.", font=font(30, "Medium"), fill=SOFT); y += 40
head("Buildings", "Width × depth, wall height, height to the top of the roof")
for q in HOUSES: row(f"{q[0]}  {q[2]}", f"{q[7]:g} × {q[8]:g} m, walls {q[9]:g} m", f"top {.45 + q[9] + q[10]:.1f} m")
row("7  Cow shed (thatched)", "7.2 × 4.5 m, room for four", "FINISHED")
head("Props, as blocks now", "Each needs your sheet before I make the real one")
for r in [("Banyan platform", "16 m across, 90 cm high, two flights of steps", "1"), ("Lamp pillar with clay lamp", "55 cm wide", "8"), ("Village well", "2.5 m across, wooden frame", "1"), ("Stone bench", "1.5 m long, 42 cm high", "7"), ("Arched wooden bridge", "7.6 × 2.2 m, rises 50 cm", "1"),
          ("Swing", "3 m wide, 2.5 m high", "1"), ("Kiln", "2.5 m across, 1.9 m high", "1"), ("Potter's wheel", "1.2 m across", "1"), ("Pot shelves", "in the work shed", "3"), ("Washing steps and stones", "4.4 m wide, going under the water", "1"), ("Small wooden boat", "4.6 m long", "1"), ("Threshing floor with sheaves", "8 m across", "1"), ("Woven grain bin, straw cap", "2.2 m across, 3.3 m high", "2"), ("Clay pots", "three sizes, 30 to 55 cm", "many"), ("Vegetable beds", "5 m long, inside the garden", "3"), ("Climbing frame", "for beans and gourds, 1.9 m high", "1"),
          ("Washing line", "3 to 4 m long", "3"), ("Firewood stack", "1.2 m wide", "5"), ("Mats for drying food", "1 × 1.3 m", "8"), ("Wooden fence", "1 m high", ""), ("Stone wall and stone steps", "garden walls 40 to 55 cm", "")]: row(*r)
head("Rice fields")
row("Green fields", "mud banks to walk on", str(sum(not w for w, _ in FIELDS))); row("Fields under water", "young rice, egrets", str(sum(w for w, _ in FIELDS)))
head("Finished already", "From the game you have")
for r in [("Cows and calf", "can be fed and stroked", "4"), ("Hens", "", str(len(HENS))), ("Bullock cart, hay stack, water trough", ""), ("Trees, bushes, reeds, rice, grass, lotus", "")]: row(*r)
head("Props I suggest adding later", "Cross out what you do not want")
for r in [("Rope cot", "on verandahs"), ("Tulasi planter", "Player's and Meera's yards"), ("Hanging lamps", "at the doors, for evenings"), ("Baskets, broom, grinding stone", "verandahs"), ("Plough and hand tools", "Ravi's yard"), ("Fishing net and basket", "by the boat")]: row(*r)
head("Trees and plants", "Height, crown width, how many")
row("The banyan", "14 m, crown 27 m", "1")
for k, (h, w, _, at) in TREES.items(): row({"tree": "Shade trees", "flowering": "Flowering trees"}.get(k, k.capitalize()), f"{h:g} m, crown {w:g} m", str(len(at)))
row("Forest trees", "7 to 11 m, north, east and south of the village", "many")
row("Boulders", "from 60 cm to 6 m across", str(len(ROCKS)))
head("People", "Height. Blocks walk their daily round already.")
for n, h, _, _ in PEOPLE:
    if not n.startswith("Villager"): row(n, f"{h:.2f} m")
row("Villagers in the fields, garden, lake", "", "5")
head("Animals and birds", "Length and height, how many")
for n, k, (l, h, _), *_ in ANIMALS: row(n, f"{size(l)} long, {size(h)} high", str(k))
row("Small birds in the trees", "sound and flight only", "")
y += 40; im.crop((0, 0, W, y)).save(os.path.join(sys.argv[1], "list_sheet.png"), optimize=True); print("list", W, y)
