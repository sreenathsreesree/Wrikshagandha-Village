"""The slice's map, once, as numbers: ground, places, paths, water, trees, people, animals.
Grown the way villages grow, after the founder's reference pictures: a lake waters the fields, the homes stand on the
dry ground under the hill, every path meets at the great tree, and a red road comes in between two waters.
Everything else (the picture, the block level, the lists) is made from this file.
Metres; x east, y north, z up.

    python level_map.py OUT_DIR      writes map.json + map.bin (for generate_blockout.gd) and prints the checks
"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from kit import vn, sstep

HALF = (64.0, 64.0)                                      # the playable ground: 128 x 128 m
EDGE = 8.0                                               # finely drawn beyond it; farther off a coarse land of fields, water and hills
FAR = 240.0; FAR_STEP = 6.0
STEP = 0.5
SQUARE = (0.0, 8.6, 15.0, 0.6)                           # the gathering circle under the great banyan (tools/art/village/banyan): x, y, radius, height
STAIRS = [(-90, 4.0), (142, 3.0), (38, 3.0)]                         # its flights of steps: direction (degrees), width
SHED = (26.8, 14.4, 82.0)                                # the finished cow shed: x, y, turn

# number, id, name, kind of roof, x, y, turn (0 looks south, 90 east), width, depth, wall height, roof height, colour, inside?, what it is
HOUSES = [
    (1, "player_house", "Player's house", "porch", -30.0, -11.0, 5, 8.0, 5.5, 2.5, 2.0, "eadcc0", True, "A home like an island in the rice, with its own trees and garden"),
    (2, "meera_house", "Meera and Anu's house", "hip", -.6, 34.4, 11, 8.0, 5.5, 2.5, 2.1, "ecdfc4", False, "In the bend of the lane, looking down at the great tree"),
    (3, "potter_house", "Kumar's house (potter)", "gable", 31.6, -4.4, -84, 7.5, 5.0, 2.5, 1.9, "e6d3b2", True, "Close to the lake, where the clay is"),
    (4, "farmer_house", "Ravi's house (farmer)", "cross", -19.6, 30.6, 34, 9.5, 6.0, 2.7, 2.2, "eee2ca", False, "The largest: L-shaped, beside the threshing floor and the fields"),
    (5, "long_house", "Malli's house", "gable", 8.4, 47.4, -9, 8.0, 5.0, 2.5, 1.9, "e9dabb", False, "The flower seller's home: the highest, at the edge of the trees"),
    (6, "tall_house", "Neighbour's house B", "gable", 27.2, 34.6, -38, 8.0, 5.0, 2.5, 1.9, "e6d6b6", False, "Under the hill, near the stream"),
    (8, "potter_shed", "Potter's work shed", "shed", 23.4, -1.4, 4, 8.5, 3.6, 2.2, .9, "d8c09a", False, "Open front: shelves of pots, the wheel in the yard"),
    (9, "shelter", "Malli's flower shop", "gable", 16.35, -26.35, -82, 6.6, 3.8, 2.4, 1.3, "e8cb96", False, "FINISHED: flowers, cool water for travellers, the first welcome"),
    (10, "pavilion", "Hilltop pavilion", "octagon", 34.0, 50.0, -135, 5.4, 5.4, 2.3, 1.6, "c9ab7c", False, "Eight posts, open all round: the whole village in one look"),
]
PLACES = [                                               # number, id, name, x, y, note
    (7, "cow_shed", "Cow shed", 26.8, 14.4, "Thatched, four cows, a fenced yard, hay. FINISHED, not blocks"),
    (11, "square", "The great banyan", 0, 8.6, "FINISHED: a stone circle 30 m wide with a seat all round it, where every path meets"),
    (12, "well", "Village well", 19.0, 25.2, "In the middle of the lane, a few steps from every home"),
    (13, "lake", "The lake", 30, -30, "It waters the fields; wide enough to hold the whole sky"),
    (14, "ghat", "Washing steps", 21.0, -20.6, "Stone steps into the lake, washing stones, a small boat"),
    (15, "backwater", "Backwater", 1, -44, "Still water, lotus, ducks, coconut palms on both sides"),
    (16, "lake_road", "Red road between the waters", 14.6, -44, "The way in; the lake on one side, the backwater on the other"),
    (17, "vetiver", "Vetiver bank", 12.4, -21.6, "The plant from the Keeper's talk grows here"),
    (18, "winding_path", "Winding path", -9.6, -13.4, "A raised path through the rice, palms and flowers beside it"),
    (19, "fields", "Rice fields", -46, -20, "Fifteen large fields, green or under water, with mud banks to walk on"),
    (20, "garden", "Garden", -30, -21.6, "Vegetables and a climbing frame, round the Player's house"),
    (21, "threshing", "Threshing floor", -31.4, 25.2, "Beaten earth, sheaves of rice; harvest work and evening games"),
    (22, "grain", "Grain bins", -26.0, 35.6, "Two woven bins under thatch: the year's rice"),
    (23, "cart_road", "Cart road", -47, 14.2, "Two wheel tracks between palmyra palms, to the next village"),
    (24, "play", "Swing", -11.6, 37.6, "Under a tree, near Meera's house"),
    (25, "kiln", "Kiln and drying pots", 28.2, -10.6, "A low clay dome; smoke on some mornings"),
    (26, "bridge", "Little bridge", 38.0, 20.0, "A gentle arch; over to the forest path"),
    (27, "waterfall", "Waterfall", 48.4, 56.0, "Down from the hills in steps"),
    (28, "clearing", "Open ground", -9, 52, "Grass at the forest edge: the Gurukul could stand here later"),
    (29, "viewpoint", "First sight", 14.4, -58.0, "The game begins here"),
]
SECRETS = [("A", "Nest in the old tree", 40.6, 53.0), ("B", "Carved stone in the forest", 52.0, 27.0), ("C", "Beside the waterfall", 53.6, 49.0), ("D", "Gap between the boulders", 40.0, 40.0)]
PATHS = [                                                # name, half width, points, kind (red road, cart road with wheel tracks, or a footpath)
    ("red road", 1.6, [(14.6, -84), (14.4, -62), (15.4, -53.0), (13.4, -43.0), (14.8, -34.6), (11.6, -27.0), (5.4, -22.2)], "red"), ("winding path", 1.3, [(5.4, -22.2), (-3.4, -20.8), (-9.8, -18.0), (-12.4, -14.2), (-8.2, -10.4), (0, -8.7)], "red"),
    ("round the circle, west", 1.2, [(0.0, -8.6), (-4.5, -8.0), (-8.6, -6.3), (-12.2, -3.6), (-14.9, 0.0), (-16.6, 4.1), (-17.2, 8.6), (-16.6, 13.1), (-14.9, 17.2), (-12.2, 20.8), (-8.6, 23.5), (-4.5, 25.2), (-0.0, 25.8)], "foot"), ("round the circle, east", 1.0, [(0.0, -8.4), (4.4, -7.8), (8.5, -6.1), (12.0, -3.4), (14.7, 0.1), (16.4, 4.2), (17.0, 8.6), (16.4, 13.0), (14.7, 17.1), (12.0, 20.6), (8.5, 23.3), (4.4, 25.0), (0.0, 25.6)], "foot"),
    ("to the washing steps", 1.0, [(11.6, -27.0), (12.6, -23.4), (16.6, -20.8), (20.6, -20.4)], "foot"), ("lake shore", .9, [(16.6, -20.8), (17.6, -13.8), (19.8, -8.0), (22.4, -6.6)], "foot"),
    ("upper lane", 1.3, [(11.0, 21.7), (14.2, 26.8), (20.6, 29.6), (27.0, 27.2), (32.8, 21.8), (34.8, 14.0), (33.8, 6.8), (28.4, 4.0), (17.0, 6.6)], "foot"),
    ("lane round Meera's", 1.2, [(-7.8, 23.9), (-11.2, 28.6), (-10.8, 35.6), (-7.0, 41.0), (.6, 42.4), (7.8, 40.8), (12.8, 35.6), (14.4, 27.4)], "foot"), ("to neighbour A", .9, [(4.0, 41.8), (7.6, 43.4)], "foot"), ("to neighbour B", .9, [(20.6, 29.6), (23.4, 31.4)], "foot"),
    ("to Ravi's house", 1.1, [(-11.0, 28.4), (-15.6, 26.6), (-22.6, 22.6), (-28.0, 23.2)], "foot"), ("threshing way", 1.0, [(-28.0, 23.2), (-28.6, 16.0)], "foot"), ("cart road", 1.7, [(-17.0, 10.8), (-22.4, 14.2), (-29.0, 15.8), (-40.0, 14.6), (-50.0, 14.6), (-59.0, 17.0), (-84.0, 20.0)], "cart"),
    ("to player's house", .9, [(-11.8, -14.4), (-17.0, -15.8), (-23.0, -15.6), (-29.4, -15.8)], "foot"), ("field path north", .8, [(-24.0, -15.6), (-23.6, -9.4), (-27.6, -3.0), (-27.4, 4.2), (-25.8, 10.0), (-25.0, 14.6)], "foot"),
    ("to the potter", 1.2, [(15.0, .4), (18.4, -5.4), (24.4, -7.6)], "foot"), ("to the bridge", 1.0, [(33.0, 20.6), (38.0, 20.0), (43.4, 20.8), (47.6, 27.0), (50.0, 35.6), (51.0, 43.6)], "foot"), ("forest shore", .9, [(43.4, 20.8), (45.4, 11.0), (47.4, 2.0), (50.4, -4.0)], "foot"),
    ("to the open ground", 1.0, [(-7.0, 41.0), (-8.0, 45.0), (-9.0, 50.0)], "foot"), ("to the hill", 1.3, [(7.8, 40.8), (14.6, 39.6), (19.4, 42.0), (21.6, 46.6), (25.4, 49.6), (29.6, 50.0)], "foot"),
]
STREAM = [(53, 84), (52.0, 62.6), (51.4, 60.8), (48.4, 53.0), (48.0, 51.4), (44.6, 42.6), (44.2, 41.2), (39.8, 31.0), (38.0, 20.0), (39.4, 9.0), (42.0, -1.0), (43.6, -8.0), (44.4, -14.0)]
STREAM_BED = [15.0, 14.0, 9.8, 8.2, 6.0, 4.3, 3.5, 2.6, 2.0, 1.6, 1.4, 1.05, .1]
CHANNELS = [[(-5.0, -30.2), (-12.0, -28.6), (-20.6, -28.4), (-30.0, -29.4), (-42.0, -29.4), (-62.8, -28.4)], [(-62.8, 72), (-62.8, 24), (-62.4, 12), (-62.8, -20), (-62.8, -72)]]      # the narrow water that feeds the fields, and closes them to the west
WATERS = [(52.0, -36.0, 34.0, 26.5, 1.0), (.4, -47.4, 8.8, 18.6, -6.0)]; WATER = .75       # the lake and the backwater: x, y, radii, turn
BRIDGES = [("Little bridge", 38.0, 20.0, 0, 7.6, 2.2)]   # name, x, y, turn, length, width
FIELDS = [                                               # under water?, corners (x, y)
    (False, [(-61, -63), (-40, -63), (-38.4, -46.4), (-61, -45.0)]), (True, [(-38.6, -63), (-16.0, -63), (-11.6, -51), (-12.4, -40.0), (-37.0, -45.6)]), (False, [(-61, -43.8), (-38.6, -45.2), (-40.4, -30.8), (-61, -29.8)]),
    (False, [(-37.4, -44.2), (-12.6, -38.8), (-10.6, -30.2), (-21.0, -29.8), (-30.0, -30.8), (-39.0, -30.8)]), (False, [(-20.0, -27.0), (-11.0, -27.2), (-3.0, -27.6), (2.4, -25.0), (-4.0, -22.8), (-11.6, -18.4), (-17.0, -18.2)]),
    (False, [(-61, -27.0), (-43.8, -28.0), (-42.2, -16.6), (-43.6, -8.2), (-61, -9.6)]), (False, [(-61, -8.4), (-45.8, -7.4), (-46.2, 11.4), (-61, 13.6)]), (False, [(-44.4, -7.2), (-38.6, -3.2), (-30.0, -2.6), (-29.4, 4.2), (-27.6, 10.0), (-28.6, 12.8), (-39.6, 11.6), (-45.0, 11.4)]),
    (True, [(-25.8, -3.4), (-21.4, -8.0), (-16.6, -10.2), (-16.8, -5.0), (-18.8, .6), (-20.0, 5.6), (-20.6, 9.0), (-24.0, 10.2), (-25.6, 4.0)]), (True, [(-8.6, -14.6), (-6.0, -17.0), (-2.4, -18.6), (6.0, -19.8), (11.4, -19.6), (15.4, -15.6), (16.0, -9.0), (13.2, -7.6), (9.0, -10.0), (2.0, -11.5), (-5.0, -12.6)]),
    (False, [(-61, 20.6), (-50.0, 17.6), (-38.4, 18.0), (-38.8, 30.4), (-61, 33.0)]), (True, [(-61, 34.4), (-38.6, 31.8), (-37.4, 46.0), (-61, 48.0)]), (False, [(-61, 49.4), (-37.4, 47.4), (-38.6, 63), (-61, 63)]), (False, [(-36.0, 44.6), (-24.6, 41.0), (-19.6, 49.0), (-24.4, 62), (-37.0, 63)]),
    (False, [(-37.0, 31.6), (-30.4, 38.6), (-26.4, 39.8), (-36.0, 43.0)]),
]
BEDS = [(-34.0, -18.8, 5.4, 2.6, 10, False), (-34.2, -22.8, 5.0, 2.8, 4, False), (-25.4, -19.0, 4.4, 2.0, -12, True), (-26.6, -22.8, 4.6, 2.6, -6, False)]      # x, y, width, depth, turn, a climbing frame
TREES = dict(                                            # kind: (height, crown width, colour, places): the finished trees
    tree=(7.5, 7, "6f8f4a", [(-38.2, -8.6), (-35.6, -6.0), (-21.8, -12.6), (-38.8, -20.6), (-6.8, 38.2), (7.2, 36.6), (-14.0, 34.4), (-25.0, 28.8), (-13.0, 40.6), (3.2, 47.0), (13.6, 48.6), (15.4, 36.6), (31.8, 31.0), (24.2, 22.6), (36.4, 9.6), (27.0, 1.8), (36.0, -7.4), (18.6, -30.4), (-20.0, 20.6), (-34.6, 20.4), (38.8, 46.6), (45.4, 27.0), (50.2, 12.0), (48.6, 5.6), (54.0, 2.4), (48.4, 16.6), (54.6, 17.4), (53.4, 9.0), (51.0, 23.0), (47.6, 33.6), (55.4, 32.0), (54.0, 39.4), (-20.0, 56.0), (.4, 56.6), (18.0, 55.0), (-22.6, 38.8)]),
    flowering=(7, 6, "e58aa0", [(-23.6, -22.6), (-8.4, 31.6), (35.0, 1.2), (11.8, 53.0)]),
    coconut=(8, 5, "8fae4f", [(17.2, -57.0), (11.4, -55.0), (18.0, -50.0), (10.8, -48.6), (11.6, -46.4), (17.4, -43.4), (17.0, -40.6), (10.6, -38.6), (11.4, -36.0), (17.8, -35.4), (9.4, -31.4), (11.6, -60.6), (17.6, -62.0), (-9.6, -42.0), (-9.8, -52.4), (-8.0, -34.6),      # along the red road and the backwater
        (-1.0, -23.0), (-6.6, -16.0), (-13.6, -15.0), (-15.4, -12.4), (18.6, -9.4), (-39.8, -14.6), (-39.6, -25.0), (-20.2, -20.4), (-20.8, -24.4), (-34.4, -26.2), (19.4, -17.6), (22.8, -15.8), (30.4, -14.2), (4.0, 42.6), (-26.6, 20.0), (33.8, 25.0), (52.6, -2.6), (22.4, -62.4), (26.6, -61.0), (31.0, -63.6), (37.0, -62.6), (20.0, -65.6), (9.0, -65.0)]),
    palmyra=(11, 4, "7d8f45", [(-34.0, 17.8), (-36.6, 12.6), (-44.0, 16.8), (-48.4, 12.4), (-53.6, 17.6), (-57.6, 14.0), (-59.6, 19.4), (-41.8, -5.4), (-41.4, -12.0), (-24.0, 40.4), (-37.6, 30.8), (-45.4, -29.0)]),
    banana=(3, 3, "9fc05a", [(-37.4, -13.0), (-38.0, -16.6), (-22.0, -17.8), (-21.6, -22.4), (-30.6, -26.0), (-25.2, -7.6), (-37.6, -24.0), (5.2, 38.8), (-7.0, 30.0), (-24.4, 33.4), (13.8, 44.0), (32.4, 36.8), (36.2, -1.6), (28.8, 1.0), (12.4, 45.6), (7.0, 31.0), (34.8, -11.6)]),
)
_strip = [(18.6 + .5 * math.sin(k * 1.7), -61 + k * 2.1, .45 + .28 * abs(math.sin(k * 2.3))) for k in range(16)]      # rough red stone that holds the road against the lake
ROCKS = [(30.0, 45.6, 2.0), (33.6, 44.0, 2.4), (37.6, 45.4, 2.0), (39.4, 49.6, 2.4), (37.6, 55.0, 2.6), (31.4, 55.6, 2.2), (26.6, 53.4, 1.7), (24.6, 45.0, 1.2), (38.0, 40.6, 1.5), (41.6, 38.2, 1.4),                 # the hill's rock sides
    (47.6, 60.6, 2.6), (55.4, 59.0, 2.4), (45.0, 54.4, 1.8), (51.6, 50.6, 1.4), (42.0, 44.0, 1.5), (47.4, 40.4, 1.5), (42.6, 34.0, 1.3), (37.0, 29.6, 1.3), (41.0, 25.4, 1.0), (35.6, 14.0, 1.0), (41.8, 13.0, 1.1), (42.8, 5.6, 1.0), (39.0, .8, 1.1), (45.4, -3.6, 1.2), (41.0, -6.4, 1.0),      # along the stream
    (33.6, -13.8, 1.0), (24.6, -17.4, 1.1), (26.6, -16.2, .8), (6.2, -27.4, .8), (-13.6, -18.0, .6), (-10.0, -16.2, .6), (-5.8, 44.6, 1.1), (-15.6, 47.6, 1.4), (-1.6, 47.4, .9), (17.4, 42.6, .9), (-41.6, -12.6, .7)] + _strip
PEOPLE = [                                               # name, height, colour, stops: (x, y, seconds)
    ("Meera", 1.55, "a84a6a", [(-1.6, 30.4, 10), (-3.6, 25.6, 0), (4.6, 25.2, 0), (9.8, 22.6, 0), (13.6, 25.2, 0), (17.0, 24.4, 12), (13.6, 25.2, 0), (9.8, 22.6, 0), (4.6, 25.2, 0), (-3.6, 25.6, 0)]),
    ("Anu", 1.20, "e0a030", [(-10.8, 36.8, 8), (-10.8, 33.0, 0), (-11.2, 28.6, 0), (-7.8, 24.2, 4), (-11.2, 28.6, 0), (-10.8, 33.0, 0)]),
    ("Kumar", 1.70, "7c5a44", [(24.6, -9.6, 16), (23.0, -4.6, 8), (19.0, -6.0, 0), (18.4, -11.0, 0), (17.4, -19.6, 8), (18.4, -11.0, 0), (19.0, -5.6, 0)]),
    ("Ravi", 1.72, "4f7a58", [(-29.4, 24.6, 14), (-28.4, 20.0, 0), (-28.8, 15.8, 0), (-40.0, 14.6, 8), (-28.8, 15.8, 0), (-28.4, 20.0, 0)]),
    ("Villager", 1.62, "b5654a", [(-23.6, 2.0, 20), (-24.0, -1.0, 20), (-23.0, -3.6, 18)]), ("Villager 2", 1.60, "5f7fa0", [(-24.0, -34.0, 20), (-27.4, -36.0, 20)]), ("Villager 3", 1.66, "c9943a", [(-32.6, -20.75, 14), (-35.6, -20.75, 14)]), ("Villager 4", 1.58, "8a5a9a", [(19.4, -20.4, 25), (17.4, -20.6, 10)]), ("Villager 5", 1.70, "b08a3c", [(-33.4, 26.4, 16), (-31.0, 28.4, 14)]),
    ("Villager 6", 1.15, "c98a2a", [(-9.0, 35.0, 5), (-7.4, 31.4, 3), (-4.4, 26.6, 4), (-8.4, 27.6, 0)]), ("Villager 7", 1.05, "5f8f5a", [(-9.8, 34.0, 6), (-8.2, 30.4, 2), (-5.2, 25.6, 5), (-8.8, 28.4, 0)]),
]
ANIMALS = [                                              # name, how many, size (l, h, w), colour, x, y, how far they roam, first
    ("Goat", 3, (1.1, .8, .35), "6b5444", -9.0, 51.0, 5, False), ("Cat", 1, (.45, .28, .15), "e6d7bd", 2.6, 31.2, 1.0, False), ("Butterfly", 8, (.12, .10, .12), "f0c030", -10.0, -14.0, 6, True),
    ("Duck", 5, (.4, .3, .22), "ffffff", 1.0, -42.0, 6, True), ("Peacock", 2, (1.4, .9, .3), "2f6fa8", -4.0, 53.0, 3.0, False), ("Egret", 7, (.5, .8, .2), "ffffff", 11.0, -15.4, 3.0, True), ("Squirrel", 3, (.25, .15, .1), "8a6a48", -20.4, 18.6, 1, False), ("Bullock", 2, (2.2, 1.4, .7), "efe9dc", -35.6, 23.2, .4, True),
]
HENS = [(-27.6, -15.0), (-32.6, -15.6), (-26.0, -14.6), (-2.6, 30.0), (1.6, 30.6), (-17.0, 24.0), (-14.4, 26.8), (24.6, 30.0)]
SEATS = [("LakeSeat", 16.0, -46.8, (1, .1), 0), ("HillSeat", 34.9, 50.9, (-.80, -.60), .35), ("ForestSeat", 51.4, 41.6, (-.80, .60), 0), ("ShoreSeat", 50.2, -5.4, (.1, -1), 0), ("PathSeat", -13.1, -13.4, (.85, .53), 0)]     # .., how high above the ground
PADS = [(0, 8.6, 18.4, 2.2, 3.4), (-30, -16.4, 10.4, 2.3, 2.2), (-.6, 34.4, 4.6, 2.75, 2.6), (-19.6, 30.2, 7.0, 2.6, 3), (8.4, 47.0, 5.4, 4.1, 3.5), (27.2, 34.4, 5.4, 3.6, 3.5), (25.4, -6.6, 7.0, 2.3, 2.5), (31.4, -4.4, 4.6, 2.3, 2.5), (23.4, -1.4, 5.0, 2.3, 2), (27.4, 12.0, 6.8, 2.4, 2.0),
        (34, 50, 5.0, 11.4, 6.0), (19.0, 25.2, 2.4, 2.6, 2.5), (-31.4, 25.2, 5.0, 2.2, 2.0), (-26.0, 35.6, 2.6, 2.5, 2), (-11.6, 37.4, 3.0, 3.0, 2), (-9, 52, 6.0, 3.6, 4), (17.3, -26.4, 6.6, 1.88, 2.0), (50.9, 42.0, 1.9, 5.5, 2.0), (.75, 28.75, 2.4, 2.60, 1.5)]                          # the last: swept earth before Meera's door
# --- small things, all of them blocks: where they stand
WALLS = [([(-5.4, 30.6), (-8.4, 29.4)], .5), ([(5.4, 30.6), (8.4, 29.8)], .5), ([(15.0, 40.4), (18.6, 43.6), (20.4, 47.6)], .5), ([(23.0, 28.4), (26.6, 27.6)], .45), ([(-13.2, 28.0), (-13.0, 31.6)], .45), ([(21.8, 24.6), (25.6, 24.2)], .45), ([(32.4, -8.6), (31.6, -11.6)], .4), ([(3.4, 43.6), (4.0, 46.4)], .45)]
FENCES = [([(-23.6, -24.8), (-28.4, -26.8), (-33.6, -26.8), (-38.0, -23.2)], .9, 1.6), ([(-39.6, -18.6), (-39.8, -12.4)], .9, 1.6), ([(-21.2, -17.6), (-22.0, -21.0)], .9, 1.6), ([(22.0, 17.2), (21.6, 11.6), (22.0, 7.8)], 1.0, 1.6), ([(26.4, 7.4), (31.0, 8.4), (32.6, 12.2), (32.4, 16.4)], 1.0, 1.6),
          ([(-23.0, 17.6), (-27.0, 18.2)], .8, 2.0), ([(-31.0, 17.8), (-40.0, 16.8)], .8, 2.2), ([(-3.6, 38.8), (-6.4, 37.2)], .8, 1.6), ([(3.6, 38.4), (5.6, 34.4)], .8, 1.6), ([(20.0, -10.6), (24.0, -13.4), (28.6, -13.4)], .9, 1.6), ([(12.0, 43.4), (13.4, 40.8)], .8, 1.6)]      # points, height, distance between posts
SLABS = [([(14.6, 38.6), (19.4, 41.8)], 11), ([(19.4, 41.8), (21.6, 46.6)], 11), ([(21.6, 46.6), (25.4, 49.6)], 10), ([(18.4, -20.6), (22.4, -20.6)], 9), ([(15.2, 25.0), (17.2, 25.0)], 4)]                          # flat stones let into a path: along, how many
POTS = [(-26.8, -14.2, .28), (-26.2, -14.8, .22), (3.2, 30.6, .28), (-14.6, 28.0, .30), (19.6, -4.0, .34), (20.4, -3.6, .26), (26.8, -4.0, .30), (27.6, -3.6, .34), (29.0, -7.8, .26), (24.0, 31.6, .28), (6.0, 43.6, .28), (20.0, -19.0, .30), (20.6, -18.6, .24), (-24.0, 26.0, .30)]
FIREWOOD = [(-34.8, -10.6), (4.8, 33.0), (22.6, 33.2), (-15.4, 33.4), (12.8, 46.8)]
WASHING = [((-24.6, -13.2), (-23.4, -10.0)), ((-5.6, 32.0), (-6.6, 35.4)), ((29.0, 29.6), (31.8, 32.2))]
MATS = [(-31.4, -14.6, .1), (-1.4, 30.4, .2), (24.0, -11.6, .0), (11.0, 43.6, .1)]
CARTS = [(-34.4, 20.1, 95.0)]
HAY = [(21.4, 18.8, .72), (-36.0, 27.6, .85), (-33.0, 30.4, .60)]


def inside(x, y, points):
    """How far inside a polygon (m); negative outside."""
    x, y = np.asarray(x, float), np.asarray(y, float); p = np.array(points, float); best = np.full(np.broadcast(x, y).shape, 1e9); odd = np.zeros(best.shape, bool)
    for (ax, ay), (bx, by) in zip(p, np.roll(p, -1, 0)):
        dx, dy = bx - ax, by - ay; t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1); best = np.minimum(best, np.hypot(x - ax - t * dx, y - ay - t * dy))
        c = (ay > y) != (by > y); odd ^= c & (x < (bx - ax) * (y - ay) / np.where(c, by - ay, 1) + ax)
    return np.where(odd, best, -best)


def polyline(x, y, pts):
    """Distance to a line of points, and how far along it (in points)."""
    x, y = np.asarray(x, float), np.asarray(y, float); best = np.full(np.broadcast(x, y).shape, 1e9); at = np.zeros_like(best)
    for i, ((ax, ay), (bx, by)) in enumerate(zip(pts[:-1], pts[1:])):
        dx, dy = bx - ax, by - ay; t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1); d = np.hypot(x - ax - t * dx, y - ay - t * dy); w = d < best; best = np.where(w, d, best); at = np.where(w, i + t, at)
    return best, at


def channel(x, y): return np.min([polyline(x, y, q)[0] for q in CHANNELS], axis=0)


def shore(x, y):
    """How far from the water's edge (m); negative is water. The edge wanders."""
    best = None
    for px, py, rx, ry, t in WATERS:
        c, d = math.cos(math.radians(t)), math.sin(math.radians(t)); u, v = (np.asarray(x, float) - px) * c + (np.asarray(y, float) - py) * d, -(np.asarray(x, float) - px) * d + (np.asarray(y, float) - py) * c; q = (np.hypot(u / rx, v / ry) - 1) * min(rx, ry) - wander(np.arctan2(v / ry, u / rx), rx); best = q if best is None else np.minimum(best, q)
    return best


def wander(a, r): return (.045 * r + .3) * (.5 * np.sin(3 * a + 1) + .3 * np.sin(7 * a + 2) + .2 * np.sin(11 * a))


def hills(x, y):
    """The land far off: open to the west, wooded hills to the north and east."""
    o = np.maximum(np.maximum(np.abs(x) - HALF[0], np.abs(y) - HALF[1]), 0); h = 0
    for hx, hy, up, s in ((104, 92, 48, 42), (24, 172, 42, 52), (176, 20, 42, 46), (170, -110, 30, 42), (-70, 215, 36, 48), (-195, 150, 34, 50), (-232, 0, 16, 40), (60, -180, 22, 45), (-130, -190, 22, 50)): h = h + up * np.exp(-((x - hx) / s) ** 2 - ((y - hy) / s) ** 2)
    return h * sstep(0, 55, o)


def raw(x, y):
    """Ground before the paths are eased: the fall of the land, hills, and level places for what is built."""
    x, y = np.asarray(x, float), np.asarray(y, float); e = sstep(-34, 4, x) * sstep(8, 26, y); h = 1.75 + e * (.4 + .040 * np.maximum(y - 14, 0)) + .5 * sstep(14, 30, x) * sstep(-14, 6, y) + (.8 * (vn(x + 200, y + 200, 17) - .5) + .28 * (vn(x + 90, y + 40, 5) - .5)) * (.4 + .7 * e)
    h = h + 1.0 * sstep(-46, -60, y) * np.exp(-((x - 14.4) / 3.2) ** 2) + 4.0 * np.exp(-((x - 33) / 10.0) ** 2 - ((y - 50) / 9.0) ** 2) + 11.5 * np.exp(-((x - 55) / 10.0) ** 2 - ((y - 63) / 14.0) ** 2) + 2.2 * np.exp(-((x - 58) / 8) ** 2 - ((y - 26) / 18) ** 2) + 1.4 * np.exp(-((x + 6) / 12) ** 2 - ((y - 62) / 8) ** 2)
    for px, py, r, t, b in PADS: w = 1 - sstep(r, r + b, np.hypot(x - px, y - py)); h = h * (1 - w) + t * w
    return h


FIELD_Z = None
def field_levels():
    """Each field lies level, at about the height of the land there."""
    global FIELD_Z
    if FIELD_Z is None: FIELD_Z = [round(float(np.mean([raw(*(np.array(p) * .7 + np.mean(q, 0) * .3)) for p in q])), 2) for _, q in FIELDS]
    return FIELD_Z


def banked(x, y, h):
    """Fields let into the land: a mud bank round each, its floor a hand lower."""
    for (_, q), e in zip(FIELDS, field_levels()):
        d = inside(x, y, q); w = sstep(-1.7, -.25, d); h = h * (1 - w) + (e + .13) * w; f = sstep(.05, 1.15, d); h = h * (1 - f) + (e - .18) * f
    return h


def eased(points, reach=6.0):
    """The ground along a path, smoothed so that it never climbs steeply."""
    p = np.array(points, float); l = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; s = np.linspace(0, l[-1], max(8, int(l[-1] / .25))); x, y = np.interp(s, l, p[:, 0]), np.interp(s, l, p[:, 1])
    f = np.exp(-(np.arange(-12, 13) / 5.0) ** 2); f /= f.sum(); g = lambda v: np.convolve(np.r_[np.full(12, v[0]), v, np.full(12, v[-1])], f, "valid"); x, y = g(x), g(y); z = banked(x, y, raw(x, y)); n = 60; m = min(n, len(z) - 1); k = np.exp(-(np.arange(-m, m + 1) * .25 / (reach / 2)) ** 2); k /= k.sum()
    q = np.convolve(np.r_[2 * z[0] - z[1:m + 1][::-1], z, 2 * z[-1] - z[-m - 1:-1][::-1]], k, "valid"); return np.c_[x, y], q, s


EASED = [eased(p) for _, _, p, _ in PATHS]
_hill = [q[0] for q in PATHS].index("to the hill"); _p, _z, _s = EASED[_hill]; _a = np.argmin(np.abs(_p[:, 0] - 11.0)); _b = _s[-1] - 2.0      # up the hill it climbs evenly, from the foot to the top
_t = np.clip((_s - _s[_a]) / (_b - _s[_a]), 0, 1); EASED[_hill] = (_p, np.where(_s < _s[_a], _z, _z[_a] + (11.4 - _z[_a]) * (.8 * _t + .2 * _t * _t * (3 - 2 * _t))), _s)


def height(x, y):
    """The finished ground. The bank slopes gently to the water, but is short and firm behind the flower shop, whose back steps stand there."""
    from scipy.spatial import cKDTree
    x, y = np.asarray(x, float), np.asarray(y, float); h = banked(x, y, raw(x, y)); shape = h.shape; Q = np.c_[np.ravel(x), np.ravel(y)]; h = np.ravel(h).copy(); num = np.zeros(len(h)); den = np.zeros(len(h)); top = np.zeros(len(h))
    for (_, w, _, _), (p, z, _) in zip(PATHS, EASED): d, i = cKDTree(p).query(Q); k = 1 - sstep(w, w + 2.2, d); num += k ** 2 * z[i]; den += k ** 2; top = np.maximum(top, k)
    h = np.where(den > 1e-9, h * (1 - top) + num / np.maximum(den, 1e-9) * top, h).reshape(shape)
    d, at = polyline(x, y, STREAM); bed = np.interp(at, np.arange(len(STREAM_BED)), STREAM_BED); w = 1 - sstep(1.0, 3.8, d); h = np.where(d < 3.8, h * (1 - w) + np.minimum(h, bed) * w, h)
    d = channel(x, y); h = h - .28 * (1 - sstep(.35, 1.2, d))
    h = h + hills(x, y); b = WATER + .38; p = shore(x, y); near = 2.35 * np.exp(-(((x - 18.8) / 3.2) ** 2 + ((y + 25.6) / 3.6) ** 2) ** 2); w = 1 - sstep(.25, 3.2 - near, p); h = h * (1 - w) + np.minimum(h, b) * w; return np.where(p < .5, np.minimum(h, b - 1.9 * sstep(.5, -3.6, p)), h)


def kinds(x, y):
    """What the ground is: 0 grass, 1 path, 2 garden soil, 3 bank, 4 forest floor, 5 yard, 6 rice, 7 rock, 8 field under water, 9 mud bank, 10 rice (the other strip), 11 red road."""
    j = .55 * (vn(x + 11, y + 17, 1.3) - .5) + .35 * (vn(x + 51, y + 7, .6) - .5); k = np.zeros(np.broadcast(x, y).shape, int); k[wooded(x, y) & (np.maximum(np.abs(x) - HALF[0], np.abs(y) - HALF[1]) > -3 + 3 * j)] = 4
    for wet, q in FIELDS: d = inside(x, y, q) + .3 * j; k[d > -.45] = 9; t = .35 + .5 * math.sin(q[0][0]); strip = np.floor((x * math.sin(t) + y * math.cos(t)) / 2.4) % 2 == 0; k[d > .26] = 8 if wet else 6; k[(d > .26) & strip & (not wet)] = 10
    for q in HOUSES: k[np.hypot(x - q[4], y - q[5]) < max(q[7], q[8]) * .5 + 1.5 + 2 * j] = 5
    for cx, cy, r in ((0, 8.6, 16.6), (25.0, -7.0, 6.0), (26.8, 11.8, 5.2), (19.0, 25.2, 2.8), (-31.4, 25.2, 5.0), (-30.0, -15.6, 3.4), (-11.6, 37.4, 2.4), (-.9, 30.4, 2.2), (.75, 28.9, 2.0), (16.0, -24.0, 1.8), (-26.0, 35.0, 2.6)): k[np.hypot(x - cx, y - cy) < r + j] = 5
    for _, w, p, c in PATHS:
        d = polyline(x, y, p)[0]; k[d < w * .92 + j] = 11 if c in ("red", "cart") else 1
        if c == "cart": k[d < .30 + .5 * np.abs(j)] = 0                       # grass between the wheel tracks
    for bx, by, w, d, t, _ in BEDS: a = math.radians(t); u, v = (x - bx) * math.cos(a) + (y - by) * math.sin(a), -(x - bx) * math.sin(a) + (y - by) * math.cos(a); k[(np.abs(u) < w / 2 + .2) & (np.abs(v) < d / 2 + .2)] = 2
    k[shore(x, y) < .9 + j] = 3; k[polyline(x, y, STREAM)[0] < 1.9 + j] = 3; k[channel(x, y) < .9 + .5 * j] = 9; return k


def wooded(x, y):
    """Where the forest comes down to the village: north, east and south; the fields of the west lie open."""
    return ((x > 56 - 4 * vn(x + 3, y + 8, 9)) & (y > -4)) | ((y > 58 - 3 * vn(x + 3, y + 8, 9)) & (x > -23)) | ((y > 46) & (x > 40)) | ((x > 53) & (y > 6))


def clear(x, y, gap=0.0):
    """How far (m) from everything a plant must not stand on; negative is on it."""
    x, y = np.asarray(x, float), np.asarray(y, float); d = np.min([polyline(x, y, p)[0] - w for _, w, p, _ in PATHS], axis=0); d = np.minimum(d, polyline(x, y, STREAM)[0] - 2.0); d = np.minimum(d, channel(x, y) - .8); d = np.minimum(d, shore(x, y) - .8)
    for q in HOUSES: a = math.radians(q[6]); u, v = (x - q[4]) * math.cos(a) + (y - q[5]) * math.sin(a), -(x - q[4]) * math.sin(a) + (y - q[5]) * math.cos(a); front = 3.6; d = np.minimum(d, np.maximum(np.abs(u) - q[7] / 2 - .5, np.maximum(v - q[8] / 2 - .5, -v - q[8] / 2 - front)))
    for cx, cy, r in ((0, 8.6, 16.9), (-13.1, 18.8, 2.8), (13.1, 18.8, 2.8), (0, -8.4, 2.6), (26.8, 12.0, 7.0), (25.0, -7.0, 6.0), (19.0, 25.2, 2.2), (-31.4, 25.2, 5.0), (-9, 52, 5.0), (14.4, -58, 1.6), (16.4, -30.2, 2.4), (13.6, -26.4, 2.8), (19.6, -25.6, 1.6), (34, 50, 4.2), (29.8, 50, 2.4), (-11.6, 37.4, 2.4), (-26, 35.6, 2.4), (-30, -15.6, 3.0), *[(q[1] + .5 * q[3][0], q[2] + .5 * q[3][1], 2.0) for q in SEATS]): d = np.minimum(d, np.hypot(x - cx, y - cy) - r)
    for bx, by, w, h, t, _ in BEDS: a = math.radians(t); u, v = (x - bx) * math.cos(a) + (y - by) * math.sin(a), -(x - bx) * math.sin(a) + (y - by) * math.cos(a); d = np.minimum(d, np.maximum(np.abs(u) - w / 2, np.abs(v) - h / 2) - .3)
    for _, q in FIELDS: d = np.minimum(d, -inside(x, y, q) - .6)
    for rx, ry, r in ROCKS + [(a, b, 1.6) for a, b, _ in HAY + CARTS]: d = np.minimum(d, np.hypot(x - rx, y - ry) - r * .95)
    return d - gap


def scatter():
    """Everything planted by the hundred: name -> rows of x, y, z, turn, size."""
    r = np.random.default_rng(12); out = {}; X = lambda n, a=HALF[0]: r.uniform(-a, a, n)
    def keep(name, x, y, lo, hi, sink=.03): out.setdefault(name, []).extend(np.c_[x, y, height(x, y) - sink, r.uniform(0, 6.283, len(x)), r.uniform(lo, hi, len(x))].round(3).tolist())
    def spaced(x, y, gap):
        kept = []; cell = {}
        for i in range(len(x)):
            a, b = int(x[i] // gap), int(y[i] // gap)
            if all((x[i] - x[j]) ** 2 + (y[i] - y[j]) ** 2 > gap * gap for u in (-1, 0, 1) for v in (-1, 0, 1) for j in cell.get((a + u, b + v), ())): kept.append(i); cell.setdefault((a, b), []).append(i)
        return np.array(kept, int)
    # the forest that comes down to the village, thinning into the plain shapes beyond; undergrowth in thickets at its feet
    x, y = r.uniform(-78, 78, 14000), r.uniform(-78, 78, 14000); o = np.maximum(np.abs(x) - HALF[0], np.abs(y) - HALF[1]); m = wooded(x, y) & (o > .4) & (o < 12) & (shore(x, y) > 1) & (polyline(x, y, STREAM)[0] > 3.2); x, y, o = x[m], y[m], o[m]
    i = np.concatenate([np.flatnonzero(o < 6)[spaced(x[o < 6], y[o < 6], 3.7)], np.flatnonzero(o >= 6)[spaced(x[o >= 6], y[o >= 6], 5.0)]]); keep("neem_far", x[i], y[i], 1.0, 1.7, .1)
    x, y = r.uniform(-67, 67, 9000), r.uniform(-67, 67, 9000); o = np.maximum(np.abs(x) - HALF[0], np.abs(y) - HALF[1]); m = wooded(x, y) & (o > -5) & (o < 3) & (clear(x, y) > .5) & (vn(x + 9, y + 4, 6) > .38); x, y = x[m], y[m]; i = spaced(x, y, 1.6); keep("shrub_green", x[i], y[i], 1.2, 2.5)
    # bushes in groups: against walls, rocks, fences and trees, never one by one over the grass
    seeds = [(a, b) for a, b, _ in ROCKS] + [(q[4] + s * (q[7] / 2 + 1.4) * math.cos(math.radians(q[6])), q[5] + s * (q[7] / 2 + 1.4) * math.sin(math.radians(q[6]))) for q in HOUSES for s in (-1, 1)] + [p for k in ("tree", "flowering") for p in TREES[k][3]] + [p for f, _, g in FENCES if g < 2.5 for p in f] + [p for k in ("banana", "coconut") for p in TREES[k][3]] + [(12.0, -40.0), (16.6, -38.0), (12.2, -52.0), (16.8, -55.0), (-15.0, -10.6), (-9.4, -10.6), (-4.0, -18.0), (1.0, -23.4), (-21.0, -7.6), (-36.0, -26.6), (49.6, 13.6), (52.4, 21.0), (54.0, 35.0), (47.0, 9.0), (24.0, -61.8), (33.0, -62.8), (-57.6, 16.0), (-44.0, 18.0), (-36.0, 13.6)]
    pts = [(a + r.normal(0, 1.5), b + r.normal(0, 1.5), n) for n, (a, b) in enumerate(seeds) for _ in range(14)]; x, y, n = np.array(pts).T; m = (clear(x, y) > .30) & (np.abs(x) < 62) & (np.abs(y) < 62); x, y, n = x[m], y[m], n[m].astype(int); i = spaced(x, y, 1.3); u, t = x[i], y[i]; colour = (n[i] * 7 + (r.random(len(i)) < .25) * 3) % 8
    for name, a in (("shrub_green", (0, 1, 2, 5)), ("shrub_pink", (3, 6)), ("shrub_red", (4,)), ("shrub_yellow", (7,))): q = np.isin(colour, a); keep(name, u[q], t[q], .75, 1.5)
    x, y = X(9000), X(9000); c = clear(x, y); m = (c > .05) & (c < .6) & (vn(x + 3, y + 1, 5) > .60); x, y = x[m], y[m]; i = spaced(x, y, .5)[:220]; keep("marigold", x[i], y[i], .8, 1.4)
    # water's edge
    for px, py, rx, ry, t in WATERS:
        n = int(90 * (rx + ry)); a = r.uniform(0, 6.283, n); q = 1 + r.uniform(-1.6, 1.8, n) / min(rx, ry); c, d = math.cos(math.radians(t)), math.sin(math.radians(t)); u, v = rx * q * np.cos(a), ry * q * np.sin(a); x, y = px + u * c - v * d, py + u * d + v * c; p = shore(x, y); m = (p > -.9) & (p < .7) & (vn(x + 7, y + 2, 3.6) > .50) & (np.hypot(x - 21, y + 20.6) > 3.4) & (np.abs(x) < 64) & (np.abs(y) < 66); keep("reed", x[m][:700], y[m][:700], .9, 1.6)
    x, y = r.uniform(33, 50, 7000), r.uniform(-9, 44, 7000); d = polyline(x, y, STREAM)[0]; m = (d > 1.7) & (d < 2.7) & (vn(x + 7, y + 2, 3) > .56) & (np.abs(y - 20) > 2); keep("reed", x[m][:340], y[m][:340], .6, 1.1)
    x, y = X(9000), X(9000); d = channel(x, y); m = (d > .75) & (d < 1.25) & (vn(x + 7, y + 2, 2.4) > .5) & (np.abs(x) < 44); keep("reed", x[m][:260], y[m][:260], .45, .8)
    for (wet, q), e in zip(FIELDS, field_levels()):                                                                 # rice in rows: thick and tall, or young shoots standing in water
        g = .62 if wet else .47; a, b = np.min(q, 0), np.max(q, 0); x, y = np.meshgrid(np.arange(a[0], b[0], g), np.arange(a[1], b[1], g)); x, y = x.ravel(), y.ravel(); x, y = x + r.normal(0, .06, len(x)), y + r.normal(0, .06, len(y)); m = inside(x, y, q) > .55; m &= (vn(x + 40, y + 60, 3) > (.36 if wet else .10)); keep("paddy", x[m], y[m], *((.72, .95) if wet else (.80, 1.15)))
    x, y = X(150000), X(150000); c = clear(x, y); m = (c > -.02) & (vn(x + 31, y + 12, 4) + .5 * vn(x + 3, y + 77, 1.2) > .46); keep("grass", x[m][:36000], y[m][:36000], .8, 1.7)
    return out


def far():
    """The coarse land beyond: heights, a colour for every square, and trees that are only shapes."""
    n = int(2 * FAR / FAR_STEP) + 1; X = np.linspace(-FAR, FAR, n); gx, gy = np.meshgrid(X, X); Z = height(gx, gy); near = np.maximum(np.abs(gx), np.abs(gy)) < HALF[0] + EDGE + 1; Z = np.where(near, Z - .8, Z)
    r = np.random.default_rng(3); cx, cy = gx[:-1, :-1] + 3, gy[:-1, :-1] + 3; up = hills(cx, cy); green = np.array([(154, 172, 78), (134, 160, 72), (172, 178, 88), (126, 156, 72), (150, 176, 92), (142, 170, 88)]); a = .32; u, v = cx * math.cos(a) + cy * math.sin(a), -cx * math.sin(a) + cy * math.cos(a)
    patch = (np.floor(u / 21) * 7 + np.floor(v / 15 + .5 * (np.floor(u / 21) % 2)) * 13).astype(int) % 6; c = green[patch] * (1 + .05 * r.standard_normal(patch.shape))[..., None]; wood = np.array((92, 116, 62)) * (1 + .10 * r.standard_normal(patch.shape))[..., None]
    is_wood = (up > 5) | ((cx > 58) & (cy > 0)) | ((cy > 62) & (cx > -24)); c = np.where(is_wood[..., None], wood, c); skip = np.maximum(np.abs(cx), np.abs(cy)) + 3 < HALF[0] + EDGE - 1
    x, y = r.uniform(-190, 190, 16000), r.uniform(-140, 190, 16000); o = np.maximum(np.abs(x) - HALF[0], np.abs(y) - HALF[1]); w = (hills(x, y) > 5) | ((x > 58) & (y > 0)) | ((y > 62) & (x > -24)); m = (o > 10) & w & (shore(x, y) > 2); x, y = x[m], y[m]; kept = []; cell = {}
    for i in range(len(x)):
        g = 6.4 + .035 * math.hypot(x[i], y[i]); a_, b_ = int(x[i] // 13), int(y[i] // 13)
        if all(math.hypot(x[i] - x[j], y[i] - y[j]) > g for s in (-1, 0, 1) for t in (-1, 0, 1) for j in cell.get((a_ + s, b_ + t), ())): kept.append(i); cell.setdefault((a_, b_), []).append(i)
    k = np.array(kept); T = np.c_[x[k], y[k], height(x[k], y[k]) - .4, r.uniform(0, 6.28, len(k)), r.uniform(.9, 1.6, len(k))]
    x, y = r.uniform(-190, 60, 520), r.uniform(-150, 170, 520); m = (np.maximum(np.abs(x) - 66, np.abs(y) - 66) > 0) & (shore(x, y) > 2) & (np.abs(x - 14.5) > 4) & (vn(x + 500, y + 500, 24) > .52) & (hills(x, y) < 5); x, y = x[m], y[m]; T = np.r_[T, np.c_[x, y, height(x, y) - .3, r.uniform(0, 6.28, len(x)), r.uniform(.6, 1.0, len(x))]]
    return dict(n=n, step=FAR_STEP, from_=-FAR, z=Z.round(2).ravel().tolist(), colour=np.clip(c, 0, 255).astype(int).reshape(-1, 3).tolist(), skip=skip.ravel().astype(int).tolist(), trees=T.round(2).tolist())


def main(out):
    os.makedirs(out, exist_ok=True); X = np.arange(-HALF[0] - EDGE, HALF[0] + EDGE + .01, STEP); Y = np.arange(-HALF[1] - EDGE, HALF[1] + EDGE + .01, STEP); gx, gy = np.meshgrid(X, Y); Z = height(gx, gy); K = kinds(gx, gy); steep = np.degrees(np.arctan(np.hypot(*np.gradient(Z, STEP)))); K[(steep > 38) & np.isin(K, (0, 4)) & (gy > 36)] = 7
    g = lambda x, y: round(float(height(x, y)), 3); D = lambda q: [dict(x=x, y=y) for x, y in q]; b = bytearray(Z.astype("<f4").tobytes()); o = len(b); b.extend(K.astype("u1").tobytes()); G = scatter(); c, s = math.cos, math.sin
    d = dict(half=HALF, edge=EDGE, step=STEP, nx=len(X), ny=len(Y), kinds=o, water=WATER, shores=[[(round(px + (rx * q * math.cos(a)) * math.cos(math.radians(t)) - (ry * q * math.sin(a)) * math.sin(math.radians(t)), 2), round(py + (rx * q * math.cos(a)) * math.sin(math.radians(t)) + (ry * q * math.sin(a)) * math.cos(math.radians(t)), 2)) for a in np.linspace(0, 2 * math.pi, 2 * int(rx + ry) + 1) for q in [1 + (float(wander(a, rx)) - 1.5) / min(rx, ry)]] for px, py, rx, ry, t in WATERS], waters=WATERS, square=[*SQUARE, g(*SQUARE[:2])], stairs=STAIRS, shed=[*SHED, g(*SHED[:2])],
        houses=[dict(n=q[0], id=q[1], name=q[2], roof=q[3], x=q[4], y=q[5], z=g(q[4], q[5]), turn=q[6], w=q[7], d=q[8], wall=q[9], top=q[10], colour=q[11], inside=q[12], note=q[13]) for q in HOUSES],
        places=[dict(n=n, id=i, name=m, x=x, y=y, z=g(x, y), note=t) for n, i, m, x, y, t in PLACES], secrets=[dict(n=n, name=m, x=x, y=y, z=g(x, y)) for n, m, x, y in SECRETS],
        stream=[dict(x=float(np.interp(i, range(len(STREAM)), [p[0] for p in STREAM])), y=float(np.interp(i, range(len(STREAM)), [p[1] for p in STREAM])), z=float(np.interp(i, np.arange(len(STREAM_BED)), STREAM_BED)) + .30) for i in np.linspace(0, len(STREAM) - 1, 14 * (len(STREAM) - 1) + 1)],
        fields=[dict(wet=w, z=e, at=q) for (w, q), e in zip(FIELDS, field_levels())], channels=[[(float(np.interp(i, range(len(q)), [p[0] for p in q])), float(np.interp(i, range(len(q)), [p[1] for p in q]))) for i in np.linspace(0, len(q) - 1, 12 * (len(q) - 1) + 1)] for q in CHANNELS], far=far(),
        falls=[dict(a=(*STREAM[i], STREAM_BED[i]), b=(*STREAM[i + 1], STREAM_BED[i + 1])) for i in range(1, len(STREAM) - 2) if STREAM_BED[i] - STREAM_BED[i + 1] > .5 and math.dist(STREAM[i], STREAM[i + 1]) < 2.2], walls=WALLS, fences=FENCES, slabs=SLABS, pots=POTS, firewood=FIREWOOD, washing=WASHING, mats=MATS, carts=CARTS, hay=HAY,
        beds=[dict(x=x, y=y, w=w, d=h, turn=t, climb=q, z=g(x, y)) for x, y, w, h, t, q in BEDS], rocks=[(x, y, r, g(x, y)) for x, y, r in ROCKS],
        trees=[dict(kind=k, h=h, w=w, colour=c_, at=[(x, y, g(x, y)) for x, y in p]) for k, (h, w, c_, p) in TREES.items()], scatter=G,
        people=[dict(name=n, h=h, colour=c_, stops=[(x, y, t) for x, y, t in q]) for n, h, c_, q in PEOPLE], animals=[dict(name=n, count=k, size=q, colour=c_, x=x, y=y, roam=r, first=f) for n, k, q, c_, x, y, r, f in ANIMALS], hens=[(x, y, g(x, y)) for x, y in HENS],
        bridges=[dict(name=n, x=x, y=y, z=max(g(x + c(math.radians(a)) * l * .5, y + s(math.radians(a)) * l * .5), g(x - c(math.radians(a)) * l * .5, y - s(math.radians(a)) * l * .5)), turn=a, l=l, w=w) for n, x, y, a, l, w in BRIDGES],
        seats=[dict(id=i, x=x, y=y, z=g(x, y), face=f, up=u) for i, x, y, f, u in SEATS])
    open(os.path.join(out, "map.bin"), "wb").write(b); json.dump(d, open(os.path.join(out, "map.json"), "w"))
    inside = (np.abs(gx) <= HALF[0]) & (np.abs(gy) <= HALF[1]); print(f"ground {Z[inside].min():.1f} to {Z[inside].max():.1f} m; steeper than 35 degrees: {100 * (steep[inside] > 35).mean():.1f}% of it; planted", {k: len(v) for k, v in G.items()})
    for (n, w, p, _), (q, _, l) in zip(PATHS, EASED): z = height(q[:, 0], q[:, 1]); a = np.degrees(np.arctan(np.abs(np.diff(z) / .25))); print(f"  {n:20s} {l[-1]:5.0f} m, climbs {z.max() - z.min():4.1f} m, steepest {a.max():4.1f} deg")
    for q in HOUSES: a = np.linspace(0, 6.28, 24); r = max(q[7], q[8]) * .55; z = height(q[4] + r * np.cos(a), q[5] + r * np.sin(a)); print(f"  {q[2]:26s} ground under it varies {np.ptp(z):.2f} m")
    return d


if __name__ == "__main__": main(sys.argv[1])
