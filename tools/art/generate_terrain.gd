extends SceneTree

## Stage A terrain from the Village Terrain package (SM_VillageTerrain.glb, 2026-12-02):
## builds the ground's mesh, its height-map collider, the water mesh and the pond's
## blocked core once, offline — nothing is generated at runtime. Deterministic.
##   godot --headless --path <project> -s res://tools/art/generate_terrain.gd [-- out=<dir>] [preview=<dir>]
## Outputs (defaults): res://assets/organic/meshes/stage_a_terrain.res (ground mesh),
## res://assets/organic/meshes/stage_a_water.res (water), res://assets/organic/terrain/
## stage_a_heightmap.res (collider), stage_a_pond_core.res (pond core shape) and
## res://scenes/world/terrain/StageAWater.tscn (water + pond core + navigation carve).
## preview=<dir> also writes heights.json.
##
## The package (tools/art/source/SM_VillageTerrain.glb, kept unimported) is a 94 x 64 m
## terrain centred on its own origin: a 0.5 m height grid (SM_Terrain), a collision mesh
## and a separate water mesh (stream and pond). Its textures live in
## assets/organic/terrain/textures (organic_terrain.gdshader samples them).
##
## Fitting it to Stage A (x -64 … 32, z -32 … 32):
## - The Meadow (x >= -32) is the game's existing, playable ground: every gameplay object
##   stands on it at y = 0, so it stays exactly flat, and so does a SEAM strip west of it
##   (where the two navigation regions meet). Only the west 32 m are new ground.
## - The package is used at its own scale (no stretching), shifted PKG_OFFSET_X metres
##   west: its x -40 … -8 becomes world x -64 … -32 — the north stream, the pond (its deep
##   core kept clear of the seam), the west path towards C-W and the rocky plateaus. Its
##   far-west plateau continues past the wall as scenery. The package's central mound,
##   clearing and farm terraces would land on the Meadow's gameplay and are not used.
## - The package heights fade to the Meadow's level over BLEND metres west of the seam.
## - Local edits (MOUND_*, SQUARE, GREAT_TREE, TRAILS): the half-cut central mound levelled,
##   the Village Square and Great Tree sites levelled where that frees ground, walkable ramps
##   onto the two plateau tops and passages through C-W and C-N; masks in the vertex colour.
## - Water: the package's stream and pond surfaces, WATER_DROP lower. Its pond outflow (a
##   lower water level that would run into the Meadow) is dropped and its channel filled,
##   so the pond is a closed, stream-fed basin. It has no collision; where the pond is deeper than DEEP_WATER
##   a blocked core (collider + matching navigation carve, as the Meadow's own pond, D-28)
##   keeps the player out, leaving a wadeable shallow edge. The stream is shallow (<= 0.5 m).

const DEFAULT_MESH_OUT := "res://assets/organic/meshes"
const DEFAULT_SHAPE_OUT := "res://assets/organic/terrain"
const DEFAULT_SCENE_OUT := "res://scenes/world/terrain"
const SOURCE_GLB := "res://tools/art/source/SM_VillageTerrain.glb"
const WATER_MATERIAL := "res://assets/organic/materials/stage_a_water.tres"

## the playable footprint (camera bounds, collider, walls)
const X0 := -64.0
const X1 := 32.0
const Z0 := -32.0
const Z1 := 32.0
const STEP := 1.0                  ## the height-map collider's cells (m)
const FINE := 0.5                  ## the visible west ground's grid (m): the package's own resolution
const COARSE := 2.0                ## the flat Meadow's visible grid (m)
const MEADOW_EDGE := -32.0         ## x >= this is the Meadow: height exactly 0
const SEAM := 2.0                  ## flat strip west of the Meadow edge (navigation regions meet there)
const BLEND := 6.0                 ## metres over which the package heights fade in west of the seam
const FINE_EAST := -30.0           ## the fine grid ends here; the coarse flat grid continues east
## the visible ground reaches past the walls (west, north, south of the new terrain only)
const VX0 := -72.0
const VZ0 := -44.0
const VZ1 := 38.0

## the package: world x = package x + PKG_OFFSET_X, world z = package z
const PKG_OFFSET_X := -24.0
const PKG_X0 := -47.0
const PKG_X1 := 47.0
const PKG_Z0 := -32.0
const PKG_Z1 := 32.0
const WATER_EAST := -33.0          ## world x: no water east of this (the rising ground covers it before then)
const WATER_DROP := 0.06           ## the water sits this much lower than the package's, so every shoreline is the terrain's own contour
const DEEP_WATER := 0.6            ## metres of water over the ground above which the pond is blocked
const CORE_INSET := 0.25           ## the blocked core sits this far inside the deep outline
const OUTFLOW_LEVEL := -0.2        ## package water below this is the pond's outflow (it would run into the Meadow)
const OUTFLOW_FILL := 3.0          ## metres around the outflow where its channel is filled to the banks' level
const OUTFLOW_BANK := 0.02         ## the filled channel's height (the surrounding meadow level)

## Local edits on the package's ground (2026-12-02, developer-requested refinements):
## the package's central mound, half of which fell on the seam, is levelled away (its painted
## rings go with it); the Village Square and the Great Tree take the ground this frees; the two
## plateau tops get walkable ramps and the reserved corridors walkable passages.
const MOUND_CENTRE := Vector2(-32.0, -4.0)   ## the package mound's centre in world space
const MOUND_LEVEL := Vector2(9.0, 14.0)      ## levelled inside the first radius, easing out by the second
## [centre, level radius, ease-out radius, height] — unbuilt planning sites, levelled gently
const SQUARE := [Vector2(-40.5, -4.0), 6.5, 10.0, 0.05]
const GREAT_TREE := [Vector2(-38.5, -15.5), 3.5, 6.5, 0.3]
## walkable trails: [points, width, side ease, outer-end height or NAN (keep the ground's)]
## heights run evenly from the first point's ground to the last's, so each is one gentle grade
const TRAILS := [
	[[Vector2(-53.5, -9.0), Vector2(-54.5, -19.0), Vector2(-58.0, -21.0)], 2.6, 2.5, NAN],   # north-west plateau ramp
	[[Vector2(-50.0, 15.0), Vector2(-54.0, 19.0), Vector2(-56.5, 24.0)], 2.6, 2.5, NAN],     # south-west plateau ramp
	[[Vector2(-56.0, -1.0), Vector2(-64.5, -1.0)], 4.0, 2.5, 0.25],                           # C-W passage through the rim
	[[Vector2(-35.5, -23.0), Vector2(-35.5, -32.5)], 4.0, 2.0, NAN],                          # C-N passage
]

var mesh_out := DEFAULT_MESH_OUT
var shape_out := DEFAULT_SHAPE_OUT
var scene_out := DEFAULT_SCENE_OUT
var preview := ""

var _pkg := {}                      ## Vector2i(package x*2, z*2) -> height, the package's 0.5 m ground grid
var _fill := {}                     ## Vector2i(package x*2, z*2) -> 0 … 1, how far the outflow channel is filled
var _pkg_w := 0
var _pkg_d := 0
var _count := 0
var _trail_ends := {}               ## trail -> Vector2(height at its first point, at its last)

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			mesh_out = arg.substr(4)
			shape_out = arg.substr(4)
			scene_out = arg.substr(4)
		elif arg.begins_with("preview="):
			preview = arg.substr(8)
	for d in [mesh_out, shape_out, scene_out, preview]:
		if d != "":
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d) if d.begins_with("res://") else d)

	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	if gltf.append_from_file(ProjectSettings.globalize_path(SOURCE_GLB), state) != OK:
		print("TERRAIN_GEN FAIL cannot read %s" % SOURCE_GLB)
		quit(1)
		return
	var ground_arrays: Array = []
	var water_arrays: Array = []
	for m: GLTFMesh in state.get_meshes():
		var im: ImporterMesh = m.mesh
		var nm := str(m.resource_name) + "|" + str(im.resource_name)
		if nm.contains("SM_Terrain_Water"):
			water_arrays = im.get_surface_arrays(0)
		elif nm.contains("SM_Terrain") and not nm.contains("Collision"):
			ground_arrays = im.get_surface_arrays(0)        # surface 1 is the package's slab sides: not used
	if ground_arrays.is_empty() or water_arrays.is_empty():
		print("TERRAIN_GEN FAIL the package has no SM_Terrain / SM_Terrain_Water mesh")
		quit(1)
		return
	for v: Vector3 in ground_arrays[Mesh.ARRAY_VERTEX]:
		_pkg[Vector2i(roundi(v.x * 2.0), roundi(v.z * 2.0))] = v.y
	_pkg_w = roundi((PKG_X1 - PKG_X0) / FINE) + 1
	_pkg_d = roundi((PKG_Z1 - PKG_Z0) / FINE) + 1
	if _pkg.size() != _pkg_w * _pkg_d:
		print("TERRAIN_GEN FAIL the package ground is not a complete %d x %d grid (%d points)" % [_pkg_w, _pkg_d, _pkg.size()])
		quit(1)
		return

	_outflow_fill(water_arrays)
	var failed := 0
	var mesh := _ground_mesh()
	mesh.resource_name = "stage_a_terrain"
	mesh.resource_scene_unique_id = "stage_a_terrain"
	failed += _save(mesh, mesh_out.path_join("stage_a_terrain.res"), "%d vertices, %d triangles" % [mesh.surface_get_array_len(0), mesh.surface_get_array_index_len(0) / 3])

	# the collider: the footprint on the 1 m grid (its points are exactly mesh vertices)
	var w := roundi((X1 - X0) / STEP) + 1
	var d := roundi((Z1 - Z0) / STEP) + 1
	var heights := PackedFloat32Array()
	heights.resize(w * d)
	for zi in d:
		for xi in w:
			heights[zi * w + xi] = height(X0 + xi * STEP, Z0 + zi * STEP)
	var shape := HeightMapShape3D.new()
	shape.map_width = w
	shape.map_depth = d
	shape.map_data = heights
	shape.resource_name = "stage_a_heightmap"
	shape.resource_scene_unique_id = "stage_a_heightmap"
	failed += _save(shape, shape_out.path_join("stage_a_heightmap.res"), "%d x %d cells of %s m" % [w - 1, d - 1, STEP])

	failed += _water(water_arrays)
	_report(heights)
	if preview != "":
		var f := FileAccess.open(preview.path_join("heights.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"x0": X0, "z0": Z0, "step": STEP, "w": w, "d": d, "h": Array(heights)}))
		f.close()
	print("TERRAIN_GEN %s" % ("OK" if failed == 0 else "FAILED"))
	quit(0 if failed == 0 else 1)

# ---------------------------------------------------------------- heights

## The package's ground height at package (px, pz): bilinear on its 0.5 m grid, clamped
## to its edges (beyond them the land simply carries on, for the scenery past the walls).
func _pkg_height(px: float, pz: float) -> float:
	var gx := clampf((px - PKG_X0) / FINE, 0.0, _pkg_w - 1.0)
	var gz := clampf((pz - PKG_Z0) / FINE, 0.0, _pkg_d - 1.0)
	var ix := mini(floori(gx), _pkg_w - 2)
	var iz := mini(floori(gz), _pkg_d - 2)
	var fx := gx - ix
	var fz := gz - iz
	var k0 := roundi(PKG_X0 * 2.0)
	var j0 := roundi(PKG_Z0 * 2.0)
	var a: float = _pkg[Vector2i(k0 + ix, j0 + iz)]
	var b: float = _pkg[Vector2i(k0 + ix + 1, j0 + iz)]
	var c: float = _pkg[Vector2i(k0 + ix, j0 + iz + 1)]
	var e: float = _pkg[Vector2i(k0 + ix + 1, j0 + iz + 1)]
	return lerpf(lerpf(a, b, fx), lerpf(c, e, fx), fz)

## Terrain height (m) at world (x, z). Exactly 0 on the Meadow and its seam strip.
func height(x: float, z: float) -> float:
	if x >= MEADOW_EDGE - SEAM:
		return 0.0
	var h := _base(x, z)
	for tr in TRAILS:
		var m := _trail(tr, x, z)
		if m.y > 0.0:
			h = lerpf(h, m.x, m.y)
	return h * _ss(MEADOW_EDGE - SEAM, MEADOW_EDGE - SEAM - BLEND, x)

## The package's ground with the outflow filled, the mound levelled and the two sites
## levelled — everything but the trails (whose grades are taken from this).
func _base(x: float, z: float) -> float:
	var px := x - PKG_OFFSET_X
	var h := _pkg_height(px, z)
	var f: float = _fill.get(Vector2i(roundi(px * 2.0), roundi(z * 2.0)), 0.0)
	if f > 0.0:
		h = lerpf(h, maxf(h, OUTFLOW_BANK), f)
	h = lerpf(h, 0.0, 1.0 - _ss(MOUND_LEVEL.x, MOUND_LEVEL.y, Vector2(x, z).distance_to(MOUND_CENTRE)))
	for s in [SQUARE, GREAT_TREE]:
		h = lerpf(h, s[3], 1.0 - _ss(s[1], s[2], Vector2(x, z).distance_to(s[0])))
	return h

## A trail at (x, z): Vector2(its height there, its weight 0 … 1).
func _trail(tr: Array, x: float, z: float) -> Vector2:
	var pts: Array = tr[0]
	var p := Vector2(x, z)
	var best := INF
	var along := 0.0
	var total := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var t: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var dist := p.distance_to(a + (b - a) * t)
		if dist < best:
			best = dist
			along = total + t * a.distance_to(b)
		total += a.distance_to(b)
	var w: float = 1.0 - _ss(tr[1] * 0.5, tr[1] * 0.5 + tr[2], best)
	if w <= 0.0:
		return Vector2.ZERO
	if not _trail_ends.has(tr):
		var first: Vector2 = pts[0]
		var last: Vector2 = pts[pts.size() - 1]
		_trail_ends[tr] = Vector2(_base(first.x, first.y), tr[3] if not is_nan(tr[3]) else _base(last.x, last.y))
	var ends: Vector2 = _trail_ends[tr]
	return Vector2(lerpf(ends.x, ends.y, along / total), w)

## Ground colour masks for organic_terrain.gdshader (vertex colour):
## r = where the package's painting gives way to the Meadow's grass (the levelled mound and
## the filled outflow channel, whose painted rings and channel no longer have any ground),
## g = a worn-earth trail (the ramps and passages). Both exactly 0 on the Meadow.
func _masks(x: float, z: float) -> Color:
	if x >= MEADOW_EDGE:
		return Color(0, 0, 0, 1)
	var px := x - PKG_OFFSET_X
	var r := 1.0 - _ss(MOUND_LEVEL.x - 1.0, MOUND_LEVEL.y, Vector2(x, z).distance_to(MOUND_CENTRE))
	r = maxf(r, _fill.get(Vector2i(roundi(px * 2.0), roundi(z * 2.0)), 0.0))
	var g := 0.0
	for tr in TRAILS:
		var m := _trail(tr, x, z)
		g = maxf(g, 1.0 - _ss(0.0, 1.0, (1.0 - m.y) * 3.0))
	return Color(r, g, 0, 1)

## The pond's outflow (the package's lower water, which would run on into the Meadow)
## is not kept: its channel is filled to the banks' level, so the pond becomes a closed,
## stream-fed basin. The fill eases out over OUTFLOW_FILL metres around the outflow.
func _outflow_fill(arrays: Array) -> void:
	var r := roundi(OUTFLOW_FILL * 2.0)
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		if v.y >= OUTFLOW_LEVEL:
			continue
		var c := Vector2i(roundi(v.x * 2.0), roundi(v.z * 2.0))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := c + Vector2i(dx, dz)
				var d := Vector2(dx, dz).length() / 2.0
				var f := 1.0 - _ss(OUTFLOW_FILL * 0.5, OUTFLOW_FILL, d)
				if f > _fill.get(k, 0.0):
					_fill[k] = f

func _ss(a: float, b: float, v: float) -> float:
	var t: float = clamp((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _pkg_uv(x: float, z: float) -> Vector2:
	return Vector2((x - PKG_OFFSET_X - PKG_X0) / (PKG_X1 - PKG_X0), (z - PKG_Z0) / (PKG_Z1 - PKG_Z0))

# ---------------------------------------------------------------- ground mesh

## One surface: the new ground on the package's 0.5 m grid (west of FINE_EAST, with
## the scenery past the walls), then the flat Meadow on a 2 m grid. They meet on flat
## ground at y 0, so the extra vertices along the join leave no crack. Smooth normals;
## UVs are the package's texture coordinates; tangents for its normal map.
func _ground_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_count = 0
	_grid(st, VX0, FINE_EAST, VZ0, VZ1, FINE, true)
	_grid(st, FINE_EAST, X1, Z0, Z1, COARSE, false)
	st.generate_tangents()
	return st.commit()

func _grid(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, step: float, fine: bool) -> void:
	var w := roundi((x1 - x0) / step) + 1
	var d := roundi((z1 - z0) / step) + 1
	var base := _count
	for zi in d:
		for xi in w:
			var x := x0 + xi * step
			var z := z0 + zi * step
			var e := FINE
			var n := Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()
			st.set_normal(n)
			st.set_uv(_pkg_uv(x, z))
			st.set_color(_masks(x, z))
			st.add_vertex(Vector3(x, height(x, z), z))
			_count += 1
	for zi in d - 1:
		for xi in w - 1:
			var cx := x0 + (xi + 0.5) * step
			var cz := z0 + (zi + 0.5) * step
			if fine and cx > MEADOW_EDGE and (cz < Z0 or cz > Z1):
				continue                                 # nothing beyond the Meadow's own edges
			var a := base + zi * w + xi
			var b := a + 1
			var c := a + w
			var f := c + 1
			# diagonal from (x+1, z) to (x, z+1), as the height-map collider; counter-clockwise from above
			for i in [a, b, c, b, f, c]:
				st.add_index(i)

# ---------------------------------------------------------------- water

func _water(arrays: Array) -> int:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kept := 0
	for t in range(0, idx.size(), 3):
		var east := -INF
		var low := INF
		var filled := 0.0
		for k in 3:
			var pv: Vector3 = verts[idx[t + k]]
			east = maxf(east, pv.x + PKG_OFFSET_X)
			low = minf(low, pv.y)
			filled = maxf(filled, _fill.get(Vector2i(roundi(pv.x * 2.0), roundi(pv.z * 2.0)), 0.0))
		if east > WATER_EAST or low < OUTFLOW_LEVEL or filled > 0.3:
			continue                                     # past the seam, the outflow, or over its filled channel
		for k in 3:
			var v: Vector3 = verts[idx[t + k]]
			var wx: float = v.x + PKG_OFFSET_X
			var depth := clampf((v.y - WATER_DROP - height(wx, v.z)) / 1.2, 0.0, 1.0)
			var flow := clampf((v.y + 0.03) / 0.3, 0.0, 1.0)   # the pond (package level -0.04) is still
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[idx[t + k]])
			st.set_color(Color(depth, flow, 0.0, 1.0))
			st.add_vertex(Vector3(wx, v.y - WATER_DROP, v.z))
		kept += 1
	st.index()
	var water := st.commit()
	water.resource_name = "stage_a_water"
	water.resource_scene_unique_id = "stage_a_water"
	var failed := _save(water, mesh_out.path_join("stage_a_water.res"), "%d triangles" % kept)

	# the pond's deep core: water vertices more than DEEP_WATER over the ground; its
	# outline is their convex hull, pulled in by CORE_INSET
	var deep := PackedVector2Array()
	var surface := -INF
	for v in verts:
		var wx: float = v.x + PKG_OFFSET_X
		if wx > WATER_EAST or v.y < OUTFLOW_LEVEL:
			continue
		if v.y - WATER_DROP - height(wx, v.z) > DEEP_WATER:
			deep.append(Vector2(wx, v.z))
			surface = maxf(surface, v.y - WATER_DROP)
	var hull := Geometry2D.convex_hull(deep)
	var inset := Geometry2D.offset_polygon(hull, -CORE_INSET)
	var outline: PackedVector2Array = inset[0] if inset.size() > 0 else hull
	if outline.size() < 3:
		print("TERRAIN_GEN FAIL no deep pond outline")
		return failed + 1
	var lo := INF
	for p in outline:
		lo = minf(lo, height(p.x, p.y))
	var top := surface + 1.0
	var bottom := lo - 1.5
	var pts := PackedVector3Array()
	for p in outline:
		pts.append(Vector3(p.x, bottom, p.y))
		pts.append(Vector3(p.x, top, p.y))
	var core := ConvexPolygonShape3D.new()
	core.points = pts
	core.resource_name = "stage_a_pond_core"
	core.resource_scene_unique_id = "stage_a_pond_core"
	failed += _save(core, shape_out.path_join("stage_a_pond_core.res"), "%d outline points, water %.2f m, core %.2f … %.2f m" % [outline.size(), surface, bottom, top])

	# the scene: water surface, the blocked core and its navigation carve
	var root := Node3D.new()
	root.name = "StageAWater"
	var water_mi := MeshInstance3D.new()
	water_mi.name = "Water"
	water_mi.mesh = load(mesh_out.path_join("stage_a_water.res")) if mesh_out.begins_with("res://") else water
	water_mi.material_override = load(WATER_MATERIAL)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water_mi)
	water_mi.owner = root
	var body := StaticBody3D.new()
	body.name = "PondCore"
	root.add_child(body)
	body.owner = root
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	cs.shape = load(shape_out.path_join("stage_a_pond_core.res")) if shape_out.begins_with("res://") else core
	body.add_child(cs)
	cs.owner = root
	var ob := NavigationObstacle3D.new()
	ob.name = "NavigationObstacle3D"
	var ov := PackedVector3Array()
	for p in outline:
		ov.append(Vector3(snappedf(p.x, 0.001), 0.0, snappedf(p.y, 0.001)))
	ob.vertices = ov
	ob.position = Vector3(0, bottom, 0)
	ob.height = top - bottom
	ob.affect_navigation_mesh = true
	ob.carve_navigation_mesh = true
	ob.avoidance_enabled = false
	root.add_child(ob)
	ob.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	failed += _save(packed, scene_out.path_join("StageAWater.tscn"), "water + pond core + carve")
	root.free()
	return failed

func _save(res: Resource, path: String, info: String) -> int:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		print("TERRAIN_GEN FAIL %s (error %d)" % [path, err])
		return 1
	print("TERRAIN_GEN %s %s" % [path.get_file(), info])
	return 0

func _report(hs: PackedFloat32Array) -> void:
	var lo := INF
	var hi := -INF
	for h in hs:
		lo = minf(lo, h)
		hi = maxf(hi, h)
	print("TERRAIN_GEN footprint heights %.2f … %.2f m" % [lo, hi])
	for p in [["meadow_edge", -32, 0], ["seam", -34, 0], ["c_w", -62, -1], ["c_n", -35.5, -30], ["great_tree_site", -38.5, -15.5], ["square_site", -40.5, -4], ["pond", -45, 10], ["nw_ramp_top", -58, -21], ["sw_ramp_top", -56.5, 24]]:
		print("TERRAIN_GEN at %s (%s, %s): %.2f m" % [p[0], p[1], p[2], height(p[1], p[2])])
