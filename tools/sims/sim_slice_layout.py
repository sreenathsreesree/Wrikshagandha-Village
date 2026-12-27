#!/usr/bin/env python3
"""Vertical-slice layout (M07.1 plan, M07.2 placement) — a geometry check of
docs/VERTICAL_SLICE_LAYOUT.md against scenes/world/Meadow.tscn. Source only; nothing in the
game is run or changed.
The layout document carries one fenced ```slice-layout block (the machine-readable plan):
  digest <hex>                       the existing Meadow geometry the plan was drawn on
                                     (every node outside VerticalSlice — unchanged by M07.2)
  scene_digest <hex>                 the whole Meadow geometry, VerticalSlice included (M07.2)
  existing <NodeName> <x> <z>        an existing node the plan refers to
  house <cx> <cz> <width_x> <depth_z>   reserved exterior footprint (axis-aligned)
  door <x> <z>                       the house's entry point
  npc <x> <z>                        the reserved NPC spot
  forest <id> <x0> <z0> <x1> <z1>    a forest-edge zone (rectangle)
  trailhead <x> <z>                  where the path meets the forest edge
  path <id> <x>,<z> <x>,<z> ...      a planned path polyline
Checks:
1. Every `existing` coordinate still matches Meadow.tscn (node names are unique there).
2. The existing Meadow's geometry (every node outside `VerticalSlice`: position/rotation/
   scale, the camera bounds, the spawn entry) still hashes to the plan's `digest` — placing
   the slice moved or changed nothing that was there; the whole scene hashes to
   `scene_digest`, so any later scene change updates the plan deliberately.
3. Everything proposed lies inside the Meadow's camera bounds (64×64), 1 m in from the edge.
4. The house and NPC keep clear of existing solid objects (plots, the pond, trees, rocks,
   mounds, spawn points, …) by 1.5 m, of places' trigger zones by 0.5 m, and of small
   decoration by 0.3 m; forest-edge zones contain no existing object; planned paths keep
   0.8 m from solid objects and never enter the pond, a plot or the house (the player spawn is
   kept clear of the house and NPC but, being a point and not an object, not of paths — the
   existing path already starts beside it).
5. Connections: path "to_house" starts on the existing path and ends at the door; path
   "to_forest" starts at the door and ends at the trailhead, which touches a forest zone;
   the NPC stands 1.2–3 m from a planned path and within 4 m of the door; the door is on
   the house's edge.
6. Placement (M07.2) — the `VerticalSlice` node in Meadow.tscn matches the plan:
   - `House` instances HousePlaceholder.tscn at the footprint centre, unrotated, unscaled; its
     collision box and walls are the footprint; its DoorMarker sits on the door and faces out
     along the door's wall normal; the house is a StaticBody3D (so the navigation mesh baked
     from the navigation_source group avoids it) and carries no AreaEntry;
   - M08.1: the house instances one AreaDoor on the door, just outside its wall (ENTER, to
     home/home_door), and the Meadow's `house_door` AreaEntry (VerticalSlice/HouseDoorEntry)
     stands 0.5–1.5 m out from the door along its wall normal, facing out, clear of the house
     and inside the player's 2.2 m interaction range of the door;
   - `NpcSpot` instances NpcSpotPlaceholder.tscn at the NPC spot — a marker only, with no
     collider (it never blocks the player or the navigation mesh); M08.3: the villager (Npc.tscn)
     is its only child, standing exactly at the spot;
   - every forest-edge tree (an existing tree prop) stands in a forest zone, inside the
     bounds, its canopy clear of every existing object, the house, the trailhead and the
     planned paths; along each zone the trees leave no gap wider than 5 m between trunks (ends included);
   - path patches (the existing path's mesh and material) are centred on their planned path
     and cover it end to end with no gap (every 0.25 m of the polyline lies inside a patch,
     the first metres of "to_house" inside the existing path), and none lies in the house.
7. Navigation and bounds (M07.3; the runtime audit's fixes):
   - `WorldRim` (outside the existing-world digest, like VerticalSlice): four walls whose inner faces lie
     exactly on the camera bounds' edges (the 64×64 ground), each spanning the whole side, tall enough to
     stop the player (≥ 1.2 m), at y from 0;
   - the house's NavigationObstacle3D outline is exactly its 6×5 footprint and rises above the walls;
   - the pond's blocked core (O-07B, D-28): collider radius = carve radius, smaller than the water so a
     walkable shallow edge remains inside the water (≥ 0.4 m past the carve; the bank beyond), and every discovery inside the water is
     still within the Player's INTERACTION_RADIUS (with 0.3 m to spare) from the nearest walkable point
     (core radius + the navigation agent radius).
"""
import hashlib, math, os, re

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
def _src(*p): return open(os.path.join(REPO, *p), encoding="utf-8").read()

# ---------------------------------------------------------------- the scene
SCENE = _src("scenes", "world", "Meadow.tscn")
EXT = {i: p.split("/")[-1] for p, i in re.findall(r'\[ext_resource type="PackedScene"[^\]]*path="res://([^"]+)" id="(\w+)"', SCENE)}
SOLID_R = {"TreeRound.tscn": 1.5, "TreeTall.tscn": 1.2, "TreeWide.tscn": 1.8, "Rock.tscn": 0.8, "Bush.tscn": 1.0, "FallenLog.tscn": 1.5,
           "MushroomCluster.tscn": 0.6, "UnusualFlowerPatch.tscn": 0.8, "Reed.tscn": 0.4, "LilyPad.tscn": 0.5, "DiscoverySpawnPoint.tscn": 1.0,
           "FarmPlot.tscn": 0.6, "TerracedMound.tscn": 4.5, "StoneMonolith.tscn": 1.2, "PondWater.tscn": 4.2, "GardenBloomFlowers.tscn": 0.6}
SOFT_R = {"GrassClump.tscn": 0.4, "GlowingMotes.tscn": 0.5, "Footprints.tscn": 0.5, "DriftingLeaf.tscn": 0.3, "Butterfly.tscn": 0.3}
MOVING = ("Wildlife", "Ambient", "EnvironmentalEvents", "WorldSimulation")   # actors that move or carry no footprint
SLICE = "VerticalSlice"
ADDED = (SLICE, "WorldRim", "NpcRoutine", "WeatherEvents", "HiddenPlaces", "EarthPrototype", "PeacefulPlaces", "PondEdge", "VillageSquare")   # M07.2 slice, M07.3 rim, M09.1 routine spots, M09.4 weather events, M10 hidden places, M11.1 Earth prototype, E1 rest spot, W1 pond edge, the Village Square's well and bench (2026-12-03, on the Stage A terrain): outside the existing-world digest
def in_slice(par, name): return any(par == r or par.startswith(r + "/") or (par == "." and name == r) for r in ADDED)
NODES, OBJECTS, PATCHES, GEOM, BASE_GEOM, PLACED = {}, [], [], [], [], []
for m in re.finditer(r'^\[node name="([^"]+)"([^\]]*)\]\n(.*?)(?=^\[|\Z)', SCENE, re.M | re.S):
    name, attrs, body = m.groups()
    par = (re.search(r'parent="([^"]*)"', attrs) or [None, ""])[1]
    props = {k: v.strip() for k, v in re.findall(r"^(position|rotation|scale|size|entry_id|radius) = (.+)$", body, re.M)}
    row = f"{par}/{name}|" + "|".join(f"{k}={props[k]}" for k in sorted(props))
    GEOM.append(row)
    if in_slice(par, name):
        PLACED.append((name, par, attrs, body, props))
        continue
    BASE_GEOM.append(row)
    if "position" not in props:
        continue
    x, _, z = (float(v) for v in re.search(r"Vector3\(([^)]*)\)", props["position"]).group(1).split(","))
    NODES.setdefault(name, []).append((x, z))
    if par.startswith(MOVING):
        continue
    sc = float(re.search(r"Vector3\(([^,]*)", props["scale"]).group(1)) if "scale" in props else 1.0
    inst = re.search(r'instance=ExtResource\("(\w+)"\)', attrs)
    kind = EXT.get(inst.group(1)) if inst else None
    if par == "ExplorationLandmarks":
        OBJECTS.append((name, x, z, float(props["radius"]), "zone"))
    elif kind in SOLID_R:
        OBJECTS.append((name, x, z, SOLID_R[kind] * sc, "solid"))
    elif kind in SOFT_R:
        OBJECTS.append((name, x, z, SOFT_R[kind] * sc, "soft"))
    elif name == "PlayerSpawn":
        OBJECTS.append((name, x, z, 1.5, "spawn"))
    elif par == "Terrain/Path":
        sx, _, sz = (float(v) for v in re.search(r"Vector3\(([^)]*)\)", props["scale"]).group(1).split(","))
        PATCHES.append((name, x, z, sx, sz))
BOUNDS = re.search(r'\[node name="CameraBounds"[^\]]*\]\n(?:[^\[]*?)size = Vector2\(([^,]+), ([^)]+)\)', SCENE)
HALF_X, HALF_Z = float(BOUNDS.group(1)) / 2, float(BOUNDS.group(2)) / 2
# A1 Task 1: the bounds (= the ground plane) are centred on the CameraBounds node, now 16 m west of the origin.
_bpos = re.search(r'\[node name="CameraBounds"[^\]]*\]\n(?:[^\[]*?)position = Vector3\(([^)]*)\)', SCENE)
CX, _, CZ = (float(v) for v in _bpos.group(1).split(",")) if _bpos else (0.0, 0.0, 0.0)
DIGEST = hashlib.sha256("\n".join(BASE_GEOM).encode()).hexdigest()[:16]
SCENE_DIGEST = hashlib.sha256("\n".join(GEOM).encode()).hexdigest()[:16]

# ---------------------------------------------------------------- the plan
DOC = _src("docs", "VERTICAL_SLICE_LAYOUT.md")
BLOCK = re.findall(r"^```slice-layout\n(.*?)^```", DOC, re.M | re.S)
assert len(BLOCK) == 1, "the layout document has exactly one slice-layout block"
plan = {"existing": {}, "forest": {}, "path": {}}
for line in BLOCK[0].splitlines():
    line = line.split("#")[0].split()
    if not line: continue
    k, a = line[0], line[1:]
    if k == "digest": plan["digest"] = a[0]
    elif k == "scene_digest": plan["scene_digest"] = a[0]
    elif k == "existing": plan["existing"][a[0]] = (float(a[1]), float(a[2]))
    elif k in ("house",): plan[k] = tuple(float(v) for v in a)
    elif k in ("door", "npc", "trailhead"): plan[k] = (float(a[0]), float(a[1]))
    elif k == "routine_spot": plan.setdefault("routine", {})[a[0]] = (float(a[1]), float(a[2]))   # M09.1
    elif k == "hidden": plan.setdefault("hidden", []).append((a[0], a[1], float(a[2]), float(a[3])))  # M10 (D-45)
    elif k == "earth": plan.setdefault("earth", []).append((a[0], a[1], float(a[2]), float(a[3])))  # M11.1 (D-47)
    elif k == "rest": plan.setdefault("rest", []).append((a[0], a[1], float(a[2]), float(a[3]), float(a[4])))  # E1 (D-48)
    elif k == "forest": plan["forest"][a[0]] = tuple(float(v) for v in a[1:])
    elif k == "path": plan["path"][a[0]] = [tuple(float(c) for c in p.split(",")) for p in a[1:]]
    else: raise AssertionError(f"unknown layout line: {k}")

# ---------------------------------------------------------------- 1-2. existing world
for name, (x, z) in plan["existing"].items():
    assert len(NODES.get(name, [])) == 1, f"the plan refers to {name}, which is not exactly one node in Meadow.tscn"
    assert NODES[name][0] == (x, z), f"{name} moved: plan {(x, z)} vs scene {NODES[name][0]}"
assert plan["digest"] == DIGEST, f"the existing Meadow geometry changed since the plan was drawn (plan {plan['digest']}, scene {DIGEST})"
assert plan.get("scene_digest") == SCENE_DIGEST, \
    f"Meadow.tscn changed since its placement was recorded (plan {plan.get('scene_digest')}, scene {SCENE_DIGEST}) — update the plan deliberately"

# ---------------------------------------------------------------- geometry helpers
def seg_dist(px, pz, a, b):
    (ax, az), (bx, bz) = a, b
    dx, dz = bx - ax, bz - az
    t = 0.0 if dx == dz == 0 else max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz)))
    return math.hypot(px - (ax + t * dx), pz - (az + t * dz))
def rect_dist(px, pz, cx, cz, w, d):
    return math.hypot(max(abs(px - cx) - w / 2, 0.0), max(abs(pz - cz) - d / 2, 0.0))
def path_dist(px, pz, pts): return min(seg_dist(px, pz, pts[i], pts[i + 1]) for i in range(len(pts) - 1))
def inside(x, z, margin=1.0): return abs(x - CX) <= HALF_X - margin and abs(z - CZ) <= HALF_Z - margin
NEED = {"solid": 1.5, "zone": 0.5, "soft": 0.3, "spawn": 1.5}   # the spawn is a point the player appears at: kept clear, but a path may start beside it
def on_existing_path(x, z): return any(math.hypot((x - px) / sx, (z - pz) / sz) <= 1.0 + 0.5 / min(sx, sz) for _, px, pz, sx, sz in PATCHES)

# ---------------------------------------------------------------- 3. inside the bounds
cx, cz, w, d = plan["house"]
corners = [(cx + sx * w / 2, cz + sz * d / 2) for sx in (-1, 1) for sz in (-1, 1)]
points = corners + [plan["door"], plan["npc"], plan["trailhead"]] + [p for pts in plan["path"].values() for p in pts] \
    + [(f[0], f[1]) for f in plan["forest"].values()] + [(f[2], f[3]) for f in plan["forest"].values()]
assert all(inside(x, z) for x, z in points), "everything proposed lies inside the 64×64 bounds, 1 m in from the edge"

# ---------------------------------------------------------------- 4. no collisions
clear = {}
for n, x, z, r, k in OBJECTS:
    m = rect_dist(x, z, cx, cz, w, d) - r - NEED[k]
    assert m >= 0, f"the house footprint is too close to {n} ({k}, short by {-m:.2f} m)"
    clear.setdefault("house", []).append(m)
    m2 = math.hypot(x - plan["npc"][0], z - plan["npc"][1]) - 0.5 - r - NEED[k]
    assert m2 >= 0, f"the NPC spot is too close to {n} ({k}, short by {-m2:.2f} m)"
    clear.setdefault("npc", []).append(m2)
    for fid, (x0, z0, x1, z1) in plan["forest"].items():
        fx, fz, fw, fd = (x0 + x1) / 2, (z0 + z1) / 2, abs(x1 - x0), abs(z1 - z0)
        assert rect_dist(x, z, fx, fz, fw, fd) - r >= 0.5, f"forest zone {fid} contains or touches {n}"
    if k == "solid":
        for pid, pts in plan["path"].items():
            m3 = path_dist(x, z, pts) - r - 0.8
            assert m3 >= 0, f"path {pid} runs too close to {n} (short by {-m3:.2f} m)"
            clear.setdefault("paths", []).append(m3)
for fid, (x0, z0, x1, z1) in plan["forest"].items():
    fx, fz, fw, fd = (x0 + x1) / 2, (z0 + z1) / 2, abs(x1 - x0), abs(z1 - z0)
    assert all(rect_dist(px, pz, fx, fz, fw, fd) >= 1.0 for px, pz in corners), f"forest zone {fid} overlaps the house"
for pid, pts in plan["path"].items():
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        steps = max(2, int(math.dist(a, b) / 0.25))
        for s in range(steps + 1):
            px, pz = a[0] + (b[0] - a[0]) * s / steps, a[1] + (b[1] - a[1]) * s / steps
            assert rect_dist(px, pz, cx, cz, w, d) >= 0.4 or math.dist((px, pz), plan["door"]) <= 1.2, f"path {pid} cuts through the house"

# ---------------------------------------------------------------- 5. connections
th, tf = plan["path"]["to_house"], plan["path"]["to_forest"]
assert set(plan["path"]) == {"to_house", "to_forest"}, "two planned paths"
assert on_existing_path(*th[0]), "to_house starts on the existing path"
assert math.dist(th[-1], plan["door"]) <= 1.0 and math.dist(tf[0], plan["door"]) <= 1.0, "both paths meet at the door"
assert math.dist(tf[-1], plan["trailhead"]) <= 1.0, "to_forest ends at the trailhead"
assert min(rect_dist(*plan["trailhead"], (f[0] + f[2]) / 2, (f[1] + f[3]) / 2, abs(f[2] - f[0]), abs(f[3] - f[1])) for f in plan["forest"].values()) <= 2.0, \
    "the trailhead touches the forest edge"
npc_path = min(path_dist(*plan["npc"], pts) for pts in plan["path"].values())
assert 1.2 <= npc_path <= 3.0 and math.dist(plan["npc"], plan["door"]) <= 4.0, f"the NPC stands beside the path ({npc_path:.2f} m) near the door"
assert abs(rect_dist(*plan["door"], cx, cz, w, d)) <= 0.05 and (abs(abs(plan["door"][0] - cx) - w / 2) <= 0.05 or abs(abs(plan["door"][1] - cz) - d / 2) <= 0.05), \
    "the door is on the house's edge"
length = sum(math.dist(p[i], p[i + 1]) for p in plan["path"].values() for i in range(len(p) - 1))

# ---------------------------------------------------------------- 6. placement (M07.2)
def vec(props, key, default=(0.0, 0.0, 0.0)):
    return tuple(float(v) for v in re.search(r"Vector3\(([^)]*)\)", props[key]).group(1).split(",")) if key in props else default
def scene_nodes(rel):
    txt = _src(*rel.split("/"))
    return txt, [(m.group(1), (re.search(r'type="(\w+)"', m.group(2)) or [None, None])[1], (re.search(r'parent="([^"]*)"', m.group(2)) or [None, None])[1],
                  {k: v.strip() for k, v in re.findall(r"^(\w[\w/]*) = (.+)$", m.group(3), re.M)})
                 for m in re.finditer(r'^\[node name="([^"]+)"([^\]]*)\]\n(.*?)(?=^\[|\Z)', txt, re.M | re.S)]
def inst_of(attrs):
    m = re.search(r'instance=ExtResource\("(\w+)"\)', attrs); return EXT.get(m.group(1)) if m else None
placed = {name: (par, attrs, body, props) for name, par, attrs, body, props in PLACED}
assert len(placed) == len(PLACED), "VerticalSlice node names are unique"
root = placed.get(SLICE)
assert root and root[0] == "." and not set(root[3]) & {"position", "rotation", "scale"}, "VerticalSlice sits directly under the Meadow, at the origin, unrotated"
# the house
par, attrs, body, props = placed["House"]
assert par == SLICE and inst_of(attrs) == "HousePlaceholder.tscn", "House instances HousePlaceholder.tscn"
assert vec(props, "position") == (cx, 0.0, cz) and not re.search(r"^(rotation|rotation_degrees|scale|transform) = ", body, re.M), "the house sits on the footprint, unrotated, unscaled"
htxt, hnodes = scene_nodes("scenes/world/props/HousePlaceholder.tscn")
hroot = hnodes[0]
assert hroot[1] == "StaticBody3D" and "script" not in hroot[3], "the house is a plain StaticBody3D (an obstacle the navigation bake sees)"
def sub(id_, key): return re.search(rf'\[sub_resource type="\w+" id="{id_}"\]\n(?:[^\[]*?){key} = Vector3\(([^)]*)\)', htxt).group(1)
hcol = next(n for n in hnodes if n[1] == "CollisionShape3D")
bx, by, bz = (float(v) for v in sub(re.search(r'SubResource\("(\w+)"\)', hcol[3]["shape"]).group(1), "size").split(","))
assert (bx, bz) == (w, d) and vec(hcol[3], "position")[0::2] == (0.0, 0.0), f"the house collider is the footprint ({bx}×{bz})"
walls = next(n for n in hnodes if n[0] == "Walls")
wx, _, wz = (float(v) for v in sub(re.search(r'SubResource\("(\w+)"\)', walls[3]["mesh"]).group(1), "size").split(","))
assert (wx, wz) == (w, d) and vec(walls[3], "position")[0::2] == (0.0, 0.0), "the house walls are the footprint"
dm = next(n for n in hnodes if n[0] == "DoorMarker")
assert dm[1] == "Marker3D" and "script" not in dm[3], "the door is a plain marker (the entry is the Meadow's house_door)"
dx_, _, dz_ = vec(dm[3], "position"); yaw = math.radians(vec(dm[3], "rotation_degrees")[1])
assert math.dist((cx + dx_, cz + dz_), plan["door"]) <= 1e-6, "the DoorMarker sits on the door"
fwd = (-math.sin(yaw), -math.cos(yaw))                                  # a Node3D's forward is -Z
out_n = (1.0, 0.0) if abs(abs(plan["door"][0] - cx) - w / 2) <= 0.05 else (0.0, 1.0)
out_n = tuple(c * (1 if (plan["door"][0] - cx) * out_n[0] + (plan["door"][1] - cz) * out_n[1] > 0 else -1) for c in out_n)
assert fwd[0] * out_n[0] + fwd[1] * out_n[1] > 0.999, f"the door faces out of its wall towards the path ({fwd} vs {out_n})"
assert "area_entry.gd" not in htxt and "ExtResource(\"entry\")" not in placed["House"][2], "the house carries no AreaEntry"
# M08.1: the door's AreaDoor and the Meadow's house_door entry
doors = [n for n in hnodes if n[0] == "AreaDoor"]
assert len(doors) == 1 and 'path="res://scenes/world/props/AreaDoor.tscn"' in htxt, "the house instances one AreaDoor"
ad = doors[0][3]
adx, _, adz = vec(ad, "position")
door_xz = (cx + adx, cz + adz)
assert ad.get("target_area_id") == '"home"' and ad.get("target_entry_id") == '"home_door"' and ad.get("verb") == "8", f"the house door enters home/home_door (ENTER) {ad}"
door_along = (door_xz[0] - plan["door"][0]) * out_n[0] + (door_xz[1] - plan["door"][1]) * out_n[1]
door_across = abs((door_xz[0] - plan["door"][0]) * out_n[1] - (door_xz[1] - plan["door"][1]) * out_n[0])
assert 0.0 < door_along <= 0.5 and door_across <= 0.05, f"the AreaDoor sits on the door, just outside the wall ({door_along:.2f} m out, {door_across:.2f} m off)"
par, attrs, body, props = placed["HouseDoorEntry"]
assert par == SLICE and props.get("entry_id") == '"house_door"' and 'ExtResource("entry")' in body, "VerticalSlice/HouseDoorEntry is the Meadow's house_door AreaEntry"
ex, _, ez = vec(props, "position")
erot = re.search(r"^rotation_degrees = Vector3\(([^)]*)\)", body, re.M)
eyaw = math.radians(float(erot.group(1).split(",")[1]) if erot else 0.0)
e_along = (ex - plan["door"][0]) * out_n[0] + (ez - plan["door"][1]) * out_n[1]
e_across = abs((ex - plan["door"][0]) * out_n[1] - (ez - plan["door"][1]) * out_n[0])
efwd = (-math.sin(eyaw), -math.cos(eyaw))
assert 0.5 <= e_along <= 1.5 and e_across <= 0.05, f"house_door stands 0.5-1.5 m out from the door ({e_along:.2f} m out, {e_across:.2f} m off)"
assert efwd[0] * out_n[0] + efwd[1] * out_n[1] > 0.999, f"house_door faces out of the house ({efwd} vs {out_n})"
assert rect_dist(ex, ez, cx, cz, w, d) >= 0.5 and math.dist((ex, ez), door_xz) <= 2.2, "house_door is clear of the house and within the door's interaction range"
# the NPC spot
par, attrs, body, props = placed["NpcSpot"]
assert par == SLICE and inst_of(attrs) == "NpcSpotPlaceholder.tscn" and vec(props, "position")[0::2] == plan["npc"], "NpcSpot instances NpcSpotPlaceholder.tscn on the NPC spot"
# M08.3: the villager stands at the NPC spot — the only node under it, no transform of its own
under_spot = [(n, a, b) for n, (par, a, b, _) in placed.items() if par == "VerticalSlice/NpcSpot"]
assert [n for n, _, _ in under_spot] == ["Villager"] and inst_of(under_spot[0][1]) == "Npc.tscn" \
    and not re.search(r"^(position|rotation|rotation_degrees|scale|transform) = ", under_spot[0][2], re.M), \
    f"the villager is the NPC spot's only child, at the spot itself ({[n for n, _, _ in under_spot]})"
# M09.1 (D-41): the NPC's routine spots — data-only markers under NpcRoutine, exactly as planned; the home spot is
# the NPC spot itself; every spot keeps the NPC spot's clearance from solid objects, spawns, zones and decoration
spots = {re.search(r'spot_id = "(\w+)"', b).group(1): vec(pr, "position")[0::2] for n, (par, a, b, pr) in placed.items()
         if par == "NpcRoutine" and 'script = ExtResource("routine_spot")' in b}
assert [n for n, (par, *_) in placed.items() if par == "NpcRoutine"] == ["VillagerHome", "VillagerPond"] and spots == plan.get("routine"), \
    f"the routine spots are exactly the planned ones ({spots} vs {plan.get('routine')})"
assert spots["villager_home"] == plan["npc"], "the home routine spot is the NPC spot itself"
for sid, (sx, sz) in spots.items():
    assert inside(sx, sz), f"routine spot {sid} lies inside the bounds"
    for n, x, z, r, k in OBJECTS:
        ms = math.hypot(x - sx, z - sz) - 0.5 - r - NEED[k]
        assert ms >= 0, f"routine spot {sid} is too close to {n} ({k}, short by {-ms:.2f} m)"
        clear.setdefault(sid, []).append(ms)
# M10 (D-45): the Hidden Hollow — its landmark, clue trail and ring of props under HiddenPlaces, exactly as planned, from
# existing prop scenes only (plus the existing landmark script); every node clear of the existing world by the usual
# rules and of each other; the landmark zone clear of every other place's zone and of the new solids; the clue chain
# leads out from the Secluded Pond Nook in order, each clue within 3 m of the next, the motes at the hollow's mouth.
hidden = [(n, "landmark" if 'script = ExtResource("37")' in b else inst_of(a), *vec(pr, "position")[0::2])
          for n, (par, a, b, pr) in placed.items() if par == "HiddenPlaces"]
assert hidden == plan.get("hidden"), f"the hidden places are exactly the planned nodes ({hidden} vs {plan.get('hidden')})"
H_SOLID = {"TreeRound.tscn", "TreeTall.tscn", "MushroomCluster.tscn", "UnusualFlowerPatch.tscn"}
H_SOFT = {"Footprints.tscn", "GlowingMotes.tscn"}
assert {k for _, k, _, _ in hidden} <= H_SOLID | H_SOFT | {"landmark"}, "only existing prop scenes and the landmark"
hl = [(n, x, z) for n, k, x, z in hidden if k == "landmark"]
assert len(hl) == 1, "one landmark for the Hidden Hollow"
hl_name, hx, hz = hl[0]
assert re.search(r'location_id = "hidden_hollow"\nkind = 1\nradius = 3\.0', placed[hl_name][2]), "the landmark is the hidden_hollow secret, radius 3"
HR = 3.0
hclear = []
new_objs = [(n, x, z, SOLID_R[k] if k in H_SOLID else SOFT_R[k], "solid" if k in H_SOLID else "soft") for n, k, x, z in hidden if k != "landmark"]
for n, x, z, r, kind in new_objs:
    assert inside(x, z, 1.0 + r), f"{n} lies inside the bounds"
    for on, ox, oz, orr, ok in OBJECTS:
        need = NEED[ok] if kind == "solid" else 0.3
        m = math.hypot(x - ox, z - oz) - r - orr - need
        assert m >= 0, f"{n} is too close to {on} ({ok}, short by {-m:.2f} m)"
        hclear.append(m)
for i, (n1, x1, z1, r1, k1) in enumerate(new_objs):
    for n2, x2, z2, r2, k2 in new_objs[i + 1:]:
        assert math.hypot(x1 - x2, z1 - z2) - r1 - r2 >= 0.3 or "soft" in (k1, k2), f"{n1} and {n2} overlap"
    if k1 == "solid":
        assert math.hypot(x1 - hx, z1 - hz) - r1 >= 1.5, f"{n1} crowds the hollow's centre"
assert inside(hx, hz, 1.0 + HR), "the hollow's zone lies inside the bounds"
for on, ox, oz, orr, ok in OBJECTS:
    m = math.hypot(hx - ox, hz - oz) - HR - orr - (0.5 if ok == "zone" else 0.0)
    assert m >= 0, f"the hollow's zone overlaps {on} ({ok})"
nook = next((x, z) for n, x, z, r, k in OBJECTS if n == "SecludedPondNookLandmark")
chain = [next((x, z) for n, k, x, z in hidden if n == m) for m in ("HollowTrailFootprints1", "HollowTrailFootprints2", "HollowTrailFlowers", "HollowTrailMotes")]
dists = [math.hypot(x - nook[0], z - nook[1]) for x, z in chain + [(hx, hz)]]
clue_steps = [math.dist(a, b) for a, b in zip([nook] + chain, chain + [(hx, hz)])]
assert dists == sorted(dists) and dists[0] > 3.0 + 0.5, f"the clue chain leads out from the Nook in order ({[round(d, 1) for d in dists]})"
assert all(d <= 3.0 for d in clue_steps[1:]) and clue_steps[0] <= 5.0, f"each clue is within sight of the next ({[round(d, 1) for d in clue_steps]})"
assert math.hypot(chain[-1][0] - hx, chain[-1][1] - hz) <= HR, "the motes sit at the hollow's mouth, inside its zone"
# M11.1 (D-47): the Earth prototype — exactly one EarthNurture under EarthPrototype, as planned: a 0.5 m plant footprint
# clear of the existing world by the usual rules (solids 1.5 m, places' zones 0.5 m, decoration 0.3 m, the player spawn
# 1.5 m), inside the bounds by 1 m, 0.8 m from every path edge (the existing patches as their true ellipses, the planned
# paths), and associated with the Quiet Garden — the closest compliant ground to it (its centre within 6.5 m).
earth = [(n, inst_of(a), *vec(pr, "position")[0::2]) for n, (par, a, b, pr) in placed.items() if par == "EarthPrototype"]
assert earth == plan.get("earth") and len(earth) == 1 and earth[0][1] == "EarthNurture.tscn", f"the Earth prototype is exactly the planned EarthNurture ({earth} vs {plan.get('earth')})"
_, _, ex, ez = earth[0]
ER = 0.5
assert inside(ex, ez, 1.0 + ER), "the Earth plant lies inside the bounds"
eclear = min(math.hypot(ex - ox, ez - oz) - ER - orr - NEED[ok] for _, ox, oz, orr, ok in OBJECTS)
assert eclear >= 0, f"the Earth plant keeps the clearance rules (short by {-eclear:.2f} m)"
def patch_gap(x, z, r):
    gaps = []
    for pm in re.finditer(r'^\[node name="\w+" type="MeshInstance3D" parent="Terrain/Path"\]\n((?:[^\[\n].*\n)*)', SCENE, re.M):
        body = pm.group(1)
        px, _, pz = (float(v) for v in re.search(r"position = Vector3\(([^)]*)\)", body).group(1).split(","))
        yaw = math.radians(float((re.search(r"rotation_degrees = Vector3\(([^)]*)\)", body) or [None, "0,0,0"])[1].split(",")[1]))
        sx, _, sz = (float(v) for v in (re.search(r"scale = Vector3\(([^)]*)\)", body) or [None, "1,1,1"])[1].split(","))
        edge = min(math.hypot(px + sx * math.cos(t) * math.cos(yaw) + sz * math.sin(t) * math.sin(yaw) - x,
                              pz - sx * math.cos(t) * math.sin(yaw) + sz * math.sin(t) * math.cos(yaw) - z)
                   for t in (2 * math.pi * k / 720 for k in range(720)))
        gaps.append(edge - r)
    return min(gaps)
egap = patch_gap(ex, ez, ER)
assert egap >= 0.8 and all(path_dist(ex, ez, pts) - ER >= 0.8 for pts in plan["path"].values()), f"the Earth plant stays 0.8 m off every path ({egap:.2f} m)"
qx, qz = next((x, z) for n, x, z, r, k in OBJECTS if n == "QuietFarmLandmark")
assert math.hypot(ex - qx, ez - qz) <= 6.5, "the Earth plant stands by the Quiet Garden"
ntxt, nnodes = scene_nodes("scenes/world/props/NpcSpotPlaceholder.tscn")
assert nnodes[0][1] == "Marker3D" and not re.search(r"Body3D|CollisionShape3D|Area3D|script = ", ntxt), "the NPC spot is a marker only — no collider, no behaviour"
# the forest edge
TREES = {"TreeRound.tscn", "TreeTall.tscn", "TreeWide.tscn"}
zones = {fid: ((x0 + x1) / 2, (z0 + z1) / 2, abs(x1 - x0), abs(z1 - z0)) for fid, (x0, z0, x1, z1) in plan["forest"].items()}
trees, tclear = [], []
for name, (par, attrs, body, props) in placed.items():
    kind = inst_of(attrs)
    if kind not in TREES or par == "HiddenPlaces": continue     # the Hollow's ring is checked node by node above (M10)
    assert par == SLICE, f"{name}: forest trees sit directly under VerticalSlice"
    x, _, z = vec(props, "position"); r = SOLID_R[kind] * vec(props, "scale", (1.0, 1.0, 1.0))[0]
    zs = [fid for fid, zz in zones.items() if rect_dist(x, z, *zz) == 0.0]
    assert zs, f"{name} ({x}, {z}) stands outside the forest-edge zones"
    assert inside(x, z), f"{name} lies outside the bounds"
    for n, ox, oz, orr, k in OBJECTS:
        if k in ("solid", "spawn", "zone"):
            assert math.hypot(x - ox, z - oz) - r - orr >= 0, f"{name} overlaps {n}"
            tclear.append(math.hypot(x - ox, z - oz) - r - orr)
    assert rect_dist(x, z, cx, cz, w, d) - r >= 0.3, f"{name} crowds the house"
    assert math.dist((x, z), plan["trailhead"]) - r >= 1.0, f"{name} blocks the trailhead"
    for pid, pts in plan["path"].items():
        assert path_dist(x, z, pts) - r >= 0.8, f"{name} stands on path {pid}"
    trees.append((name, x, z, r, zs))
for fid, (fx, fz, fw, fd) in zones.items():
    along = 0 if fw >= fd else 1
    lo, hi = (fx - fw / 2, fx + fw / 2) if along == 0 else (fz - fd / 2, fz + fd / 2)
    for oid, (ox, oz, ow, od) in zones.items():                         # an end another band already covers (the shared corner)
        o_lo, o_hi = (ox - ow / 2, ox + ow / 2) if along == 0 else (oz - od / 2, oz + od / 2)
        if oid != fid and o_lo <= lo < o_hi and (ow < od if along == 0 else ow > od):
            lo = o_hi
    pos = sorted([(t[1], t[2])[along] for t in trees if fid in t[4]])
    assert pos, f"forest zone {fid} has trees"
    gaps = [b - a for a, b in zip([lo] + pos, pos + [hi])]
    assert max(gaps) <= 5.0, f"forest zone {fid} has a {max(gaps):.2f} m gap (ends included)"
# the path patches
def in_patch(px, pz, x, z, sx, sz, yaw_deg):
    t = math.radians(yaw_deg); dx, dz = px - x, pz - z
    lx, lz = dx * math.cos(t) - dz * math.sin(t), dx * math.sin(t) + dz * math.cos(t)
    return (lx / sx) ** 2 + (lz / sz) ** 2 <= 1.0
PATCH_OF = {"HousePath": "to_house", "ForestPath": "to_forest"}
new_patches = []
for name, (par, attrs, body, props) in placed.items():
    if par != SLICE + "/Path": continue
    assert 'mesh = SubResource("CylinderMesh_path")' in body and 'surface_material_override/0 = SubResource("Material_path")' in body, f"{name} uses the existing path mesh"
    pid = PATCH_OF[re.match(r"[A-Za-z]+", name).group(0)]
    x, y, z = vec(props, "position"); sx, _, sz = vec(props, "scale"); yd = vec(props, "rotation_degrees")[1]
    assert y == 0.015 and path_dist(x, z, plan["path"][pid]) <= 0.1, f"{name} is centred on path {pid}"
    assert rect_dist(x, z, cx, cz, w, d) >= 0.4 or math.dist((x, z), plan["door"]) <= 1.2, f"{name} lies in the house"
    new_patches.append((pid, x, z, sx, sz, yd))
for pid, pts in plan["path"].items():
    covered_from = 0
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        steps = max(2, int(math.dist(a, b) / 0.25))
        for s_ in range(steps + 1):
            px, pz = a[0] + (b[0] - a[0]) * s_ / steps, a[1] + (b[1] - a[1]) * s_ / steps
            ok = any(in_patch(px, pz, x, z, sx, sz, yd) for q, x, z, sx, sz, yd in new_patches if q == pid) or on_existing_path(px, pz) \
                or math.dist((px, pz), plan["door"]) <= 1.2
            assert ok, f"path {pid} has a gap at ({px:.2f}, {pz:.2f})"
n_patches = {pid: sum(1 for p in new_patches if p[0] == pid) for pid in plan["path"]}

# ---------------------------------------------------------------- 7. navigation and bounds (M07.3)
SUBS = dict(re.findall(r'\[sub_resource type="BoxShape3D" id="(\w+)"\]\nsize = Vector3\(([^)]*)\)', SCENE))
rim = {name: (vec(props, "position"), tuple(float(v) for v in SUBS[re.search(r'SubResource\("(\w+)"\)', body).group(1)].split(",")))
       for name, (par, attrs, body, props) in placed.items() if par == "WorldRim"}
assert sorted(rim) == ["East", "North", "South", "West"], f"four rim walls ({sorted(rim)})"
for name, ((px, py, pz), (sx, sy, sz)) in rim.items():
    assert sy >= 1.2 and abs(py - sy / 2) < 1e-6, f"rim {name}: from the ground up, tall enough to stop the player"
    if name in ("North", "South"):
        inner = abs(pz - CZ) - sz / 2
        assert math.isclose(inner, HALF_Z) and sx / 2 >= HALF_X and px == CX, f"rim {name}: inner face on the bounds edge, spanning the side"
    else:
        inner = abs(px - CX) - sx / 2
        assert math.isclose(inner, HALF_X) and sz / 2 >= HALF_Z and pz == CZ, f"rim {name}: inner face on the bounds edge, spanning the side"
ob = re.search(r'\[node name="NavigationObstacle3D"[^\]]*\]\nheight = ([0-9.]+)\nvertices = PackedVector3Array\(([^)]*)\)', htxt)
hv = [float(v) for v in ob.group(2).split(",")]
outline = sorted({(hv[i], hv[i + 2]) for i in range(0, len(hv), 3)})
assert outline == sorted({(sx_ * w / 2, sz_ * d / 2) for sx_ in (-1, 1) for sz_ in (-1, 1)}) and float(ob.group(1)) > 3.0 + 1.5 - 1e-6, \
    f"the house carve is its footprint and rises above the house ({outline}, {ob.group(1)})"
PT = _src("scenes", "world", "props", "PondWater.tscn")
water_r = float(re.search(r'\[sub_resource type="CylinderMesh" id="CylinderMesh_water"\]\ntop_radius = ([0-9.]+)', PT).group(1))
core_r = float(re.search(r'\[sub_resource type="CylinderShape3D" id="CylinderShape3D_core"\]\nradius = ([0-9.]+)', PT).group(1))
pv = [float(v) for v in re.search(r'\[node name="NavigationObstacle3D"[^\]]*\]\nheight = [0-9.]+\nvertices = PackedVector3Array\(([^)]*)\)', PT).group(1).split(",")]
carve_r = [math.hypot(pv[i], pv[i + 2]) for i in range(0, len(pv), 3)]
assert all(math.isclose(r, core_r, abs_tol=0.01) for r in carve_r), "the pond carve is the core's outline"
AGENT_R = float(re.search(r"^agent_radius = ([0-9.]+)", SCENE, re.M).group(1))
REACH = float(re.search(r"^const INTERACTION_RADIUS := ([0-9.]+)", _src("scripts", "player", "player.gd"), re.M).group(1))
assert water_r - (core_r + AGENT_R) >= 0.4, f"a walkable shallow edge remains ({water_r} water, {core_r} core)"
pond_x, pond_z = NODES["Pond"][0]
in_pond = [(n, x, z) for n, x, z, r, k in OBJECTS if k == "solid" and n.endswith("Spawn") and math.hypot(x - pond_x, z - pond_z) < water_r]
assert in_pond, "the pond holds discoveries"
reach = {}
for n, x, z in in_pond:
    gap = max(core_r + AGENT_R - math.hypot(x - pond_x, z - pond_z), 0.0)
    assert gap <= REACH - 0.3, f"{n} stays in reach from the pond edge ({gap:.2f} m > {REACH - 0.3:.2f})"
    reach[n] = round(gap, 2)

print(f"slice layout: {len(plan['existing'])} existing coordinates match Meadow.tscn; existing geometry digest {DIGEST} unchanged; scene digest {SCENE_DIGEST}; "
      f"bounds x {CX - HALF_X:g} … {CX + HALF_X:g}, z {CZ - HALF_Z:g} … {CZ + HALF_Z:g}; house {w:g}×{d:g} m at ({cx:g}, {cz:g}) clear by ≥{min(clear['house']):.2f} m, "
      f"NPC by ≥{min(clear['npc']):.2f} m, paths by ≥{min(clear['paths']):.2f} m; {len(plan['forest'])} forest zones empty; "
      f"{length:.1f} m of planned path from the existing path to the door and the trailhead; NPC {npc_path:.2f} m off the path")
print(f"placement: house {w:g}×{d:g} m StaticBody3D on the footprint, door marker on the door facing out, AreaDoor {door_along:.2f} m out, "
      f"house_door entry {e_along:.2f} m out facing out; NPC marker without collider; "
      f"{len(trees)} forest-edge trees in their zones (canopies clear of existing objects by ≥{min(tclear):.2f} m, no gap > 5 m); "
      f"path patches {n_patches} cover both paths end to end")
print(f"navigation and bounds: rim walls on the bounds edges (x {CX - HALF_X:g}/{CX + HALF_X:g}, z {CZ - HALF_Z:g}/{CZ + HALF_Z:g}; 1.6 m); house carve = footprint; pond core {core_r:g} m in {water_r:g} m water "
      f"(shallow edge {water_r - core_r - AGENT_R:.2f} m), in-pond discoveries within reach {reach} (≤ {REACH - 0.3:.1f} m)")
print(f"routine spots (M09.1): {spots}; home = the NPC spot; clearance {', '.join(f'{k} {min(clear[k]):.2f} m' for k in spots)}")
print(f"hidden places (M10): Hidden Hollow at ({hx}, {hz}), {math.dist(nook, (hx, hz)):.1f} m from the Nook; clue chain {[round(d, 1) for d in clue_steps]} m apart; "
      f"{len(new_objs)} props, clearance >= {min(hclear):.2f} m")
print(f"earth prototype (M11.1): EarthNurture at ({ex}, {ez}), {math.hypot(ex - qx, ez - qz):.2f} m from the Quiet Garden; "
      f"clearance >= {eclear:.2f} m beyond the rules; path edge {egap:.2f} m")
# E1 (D-48–D-57): the Pond Rest Spot — exactly one RestSpot under PeacefulPlaces, as planned, on the pond's west side
# (no layout exception: the camera-facing south side has no compliant cell): a 0.5 m footprint clear of the existing
# world by the usual rules (and of the Earth plant), inside the bounds by 1.5 m, 0.8 m from every path edge, 6.2–7.0 m
# from the pond centre, west of the water, and facing the pond (its yaw within 5° of the pond centre).
def _yaw(body):
    m = re.search(r"^rotation_degrees = Vector3\(([^)]*)\)$", body, re.M)
    return float(m.group(1).split(",")[1]) if m else 0.0
rest = [(n, inst_of(a), *vec(pr, "position")[0::2], _yaw(b)) for n, (par, a, b, pr) in placed.items() if par == "PeacefulPlaces"]
assert rest == plan.get("rest") and len(rest) == 1 and rest[0][1] == "RestSpot.tscn", f"the Pond Rest Spot is exactly the planned RestSpot ({rest} vs {plan.get('rest')})"
_, _, rx, rz, ryaw = rest[0]
assert not re.search(r"^(scale|transform) = ", placed[rest[0][0]][2], re.M), "the rest spot is placed by position and yaw only"
assert inside(rx, rz, 1.5), "the rest spot lies inside the bounds"
rclear = min(math.hypot(rx - ox, rz - oz) - ER - orr - NEED[ok] for _, ox, oz, orr, ok in OBJECTS + [("EarthNurtureSpot", ex, ez, ER, "solid")])
assert rclear >= 0, f"the rest spot keeps the clearance rules (short by {-rclear:.2f} m) — no layout exception"
rgap = patch_gap(rx, rz, ER)
assert rgap >= 0.8 and all(path_dist(rx, rz, pts) - ER >= 0.8 for pts in plan["path"].values()), f"the rest spot stays 0.8 m off every path ({rgap:.2f} m)"
rdist = math.hypot(rx - pond_x, rz - pond_z)
assert 6.2 <= rdist <= 7.0 and rx < pond_x - water_r, f"the rest spot is the pond's west-side spot ({rdist:.2f} m from the centre, x {rx})"
fwd = (-math.sin(math.radians(ryaw)), -math.cos(math.radians(ryaw)))          # a Node3D's forward (-Z) after its yaw
to_pond = ((pond_x - rx) / rdist, (pond_z - rz) / rdist)
rface = math.degrees(math.acos(max(-1.0, min(1.0, fwd[0] * to_pond[0] + fwd[1] * to_pond[1]))))
assert rface <= 5.0, f"the rest spot faces the pond (off by {rface:.1f}°)"
print(f"rest spot (E1): RestSpot at ({rx}, {rz}), yaw {ryaw}°, {rdist:.2f} m from the pond centre (west side), facing it within "
      f"{rface:.1f}°; clearance >= {rclear:.2f} m beyond the rules; path edge {rgap:.2f} m")
# W1 (D-63): the Living Pond Edge — one PondEdge instance exactly on the pond, visual only (its scene's contracts are
# in check_project.py). Its dressing, in the pond's frame (the shore stones and ground-cover tufts from the generator's
# STONES/TUFTS, the reeds and lily pads from PondEdge.tscn), keeps the seated Rest Mode view and the southern side open:
# - the shore's inner line stays inside the water's rim (it covers the hard edge) and well outside the in-pond
#   discoveries; the lip reaches past the rim; the whole ring stays clear of the rest spot and the villager's pond spot;
# - anything taller than 0.12 m (reeds, tufts, the larger stones) stands on the north half (pond z < -0.5) and 1.4 m
#   from the line between the Pond Rest Spot and the pond centre; the southern stones stay at or under 0.12 m;
# - stones, reeds and tufts stay off every path patch (0.2 m outside its ellipse) and 0.5 m from every existing
#   object, 0.8 m from discoveries and clues; lily pads float wholly inside the shore's inner line, 0.8 m from the
#   in-pond discoveries and 0.5 m from the existing pads.
GEN = _src("tools", "art", "generate_pond_edge.gd")
def gconst(name): return float(re.search(r"^const %s := ([-0-9.]+)" % name, GEN, re.M).group(1))
def garray(name):
    import json
    return json.loads(re.search(r"^const %s := (\[.*?\])\n(?=\S)" % name, GEN, re.M | re.S).group(1))
edge = [(n, par, a, pr) for n, (par, a, b, pr) in placed.items() if par == "." and n == "PondEdge"]
assert [(n, inst_of(a)) for n, _, a, _ in edge] == [("PondEdge", "PondEdge.tscn")], f"one PondEdge instance directly under the Meadow ({edge})"
assert vec(edge[0][3], "position")[0::2] == (pond_x, pond_z) and vec(edge[0][3], "position")[1] == 0.0 and not {"rotation", "scale"} & set(edge[0][3]), \
    "the pond edge sits exactly on the pond, unrotated and unscaled"
assert not [n for n, (par, *_) in placed.items() if par.startswith("PondEdge")], "the pond edge's dressing lives in its own scene"
inner_min, inner_max = gconst("INNER_MEAN") - gconst("INNER_SWING"), gconst("INNER_MEAN") + gconst("INNER_SWING")
in_pond_r = max(math.hypot(x - pond_x, z - pond_z) for _, x, z in in_pond)
assert inner_min >= in_pond_r + 0.8 and inner_max <= water_r - 0.05 and gconst("LIP_OUT") >= water_r + 0.1, \
    f"the shore's inner line {inner_min:.2f}–{inner_max:.2f} m lies inside the water's rim {water_r} and clear of the in-pond discoveries ({in_pond_r:.2f} m)"
villager = next(xz for n, (par, a, b, pr) in placed.items() if n == "VillagerPond" for xz in [vec(pr, "position")[0::2]])
assert math.hypot(rx - pond_x, rz - pond_z) - gconst("OUTER") >= 0.5 + ER and math.hypot(villager[0] - pond_x, villager[1] - pond_z) - gconst("OUTER") >= 0.5, \
    "the shore ring stays clear of the rest spot and the villager's pond spot"
ROCK_H = {"a": 0.52, "b": 0.34}           # rock_a / rock_b height at scale 1 (B0.1 measured bounds)
REED_H, TUFT_H, LILY_R = 0.55, 0.40, 0.22  # Reed.tscn's stalk, grass_tuft_a's height, LilyPad.tscn's radius
pt, pnodes = scene_nodes("scenes/world/PondEdge.tscn")
def local(props): return vec(props, "position")
def uscale(props): return vec(props, "scale", (1.0, 1.0, 1.0))[0]
items = [("stone%d" % i, x, z, ROCK_H[k] * sc + y) for i, (k, x, y, z, _, sc) in enumerate(garray("STONES"))]
items += [("tuft%d" % i, x, z, TUFT_H * sc) for i, (x, z, _, sc, _) in enumerate(garray("TUFTS"))]
items += [(n, local(pr)[0], local(pr)[2], REED_H * uscale(pr)) for n, _, par, pr in pnodes if par == "Reeds"]
lilies = [(n, local(pr)[0], local(pr)[2], LILY_R * uscale(pr)) for n, _, par, pr in pnodes if par == "LilyPads"]
assert len(items) == 7 + 16 + 3 and len(lilies) == 3, f"the planned dressing: 7 stones, 16 tufts, 3 reeds, 3 lily pads ({len(items)}, {len(lilies)})"
seat = (rx - pond_x, rz - pond_z)
def seat_dist(x, z):
    t = max(0.0, min(1.0, (x * seat[0] + z * seat[1]) / (seat[0] ** 2 + seat[1] ** 2)))
    return math.hypot(x - seat[0] * t, z - seat[1] * t)
def patch_yaw(name):
    body = re.search(r'^\[node name="%s" type="MeshInstance3D" parent="Terrain/Path"\]\n((?:[^\[\n].*\n)*)' % name, SCENE, re.M).group(1)
    return math.radians(float((re.search(r"rotation_degrees = Vector3\(([^)]*)\)", body) or [None, "0,0,0"])[1].split(",")[1]))
PATCH_LIST = [(px, pz, sx, sz, patch_yaw(n)) for n, px, pz, sx, sz in PATCHES]
def off_paths(wx, wz, margin):
    # into each patch's frame (undo its yaw), then outside its ellipse grown by the margin
    def outside(px, pz, sx, sz, yaw):
        dx, dz = wx - px, wz - pz
        lx, lz = dx * math.cos(yaw) - dz * math.sin(yaw), dx * math.sin(yaw) + dz * math.cos(yaw)
        return math.hypot(lx / (sx + margin), lz / (sz + margin)) >= 1.0
    return all(outside(*p) for p in PATCH_LIST)
near_objs = [(n, ox, oz, k) for n, ox, oz, orr, k in OBJECTS if k != "zone" and math.hypot(ox - pond_x, oz - pond_z) < gconst("OUTER") + 1.0]
clues = [(n, x, z) for n, x, z, r, k in OBJECTS if n.endswith("Spawn")] + [(n, x, z) for n, (x, z) in ((n, v[0]) for n, v in NODES.items() if n.startswith("Footprints"))]
tall_n, low_max, edge_gap = 0, 0.0, 9.0
for n, x, z, top in items:
    wx, wz = pond_x + x, pond_z + z
    if top > 0.12:
        tall_n += 1
        assert z < -0.5 and seat_dist(x, z) >= 1.4, f"{n} ({top:.2f} m tall) stands on the north half, clear of the rest spot's view ({z:.2f}, {seat_dist(x, z):.2f} m)"
    else:
        low_max = max(low_max, top)
    assert off_paths(wx, wz, 0.2), f"{n} stays off the path patches"
    for on, ox, oz, k in near_objs:
        assert math.hypot(wx - ox, wz - oz) >= 0.5, f"{n} keeps 0.5 m from {on}"
    for cn, cx, cz in clues:
        assert math.hypot(wx - cx, wz - cz) >= 0.8, f"{n} keeps 0.8 m from {cn}"
    edge_gap = min(edge_gap, seat_dist(x, z) if top > 0.12 else 9.0)
for n, x, z, r in lilies:
    assert math.hypot(x, z) + r <= inner_min - 0.1, f"{n} floats inside the shore's inner line"
    for cn, cx, cz in in_pond:
        assert math.hypot(pond_x + x - cx, pond_z + z - cz) >= 0.8, f"{n} keeps 0.8 m from {cn}"
    for on, ox, oz, k in near_objs:
        if on.startswith("LilyPad"):
            assert math.hypot(pond_x + x - ox, pond_z + z - oz) >= 0.5, f"{n} keeps 0.5 m from {on}"
print(f"pond edge (W1): PondEdge on the pond ({pond_x:g}, {pond_z:g}); shore inner line {inner_min:.2f}–{inner_max:.2f} m inside the {water_r:g} m rim; "
      f"{tall_n} taller items on the north half, >= {edge_gap:.2f} m from the rest spot's view; southern items <= {low_max:.2f} m; {len(lilies)} lily pads")
print("ALL SLICE LAYOUT SIMULATIONS PASSED")
