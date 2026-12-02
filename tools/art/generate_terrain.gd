extends SceneTree

## Natural terrain for the Stage A footprint (x -64 … 32, z -32 … 32): builds the
## ground's mesh and its matching height-map collider once, offline — nothing is
## generated at runtime. Deterministic: fixed noise seeds, so a rerun writes the
## same heights.
##   godot --headless --path <project> -s res://tools/art/generate_terrain.gd [-- out=<dir>] [preview=<dir>]
## out defaults to res://assets/organic/meshes (stage_a_terrain.res, the mesh) and
## res://assets/organic/terrain (stage_a_heightmap.res, the collider shape).
## preview=<dir> also writes heights.json (every grid height) for checks.
##
## The landscape (2026-12-02, first natural terrain version):
## - The Meadow (x >= -32) stays exactly flat at y = 0: every gameplay object
##   stands on it. West of it a SEAM strip stays flat too (the two navigation
##   regions meet there), then the landform fades in over BLEND metres, so the
##   join has no step, crease or seam.
## - The village lies in a shallow bowl opening east to the Meadow: a ridge (to
##   be forested) rises along the west edge and a lower one along the north
##   edge, framing the valley. Each has a low natural saddle exactly where a
##   reserved corridor leaves the footprint: C-W (west, z -3 … 1) towards the
##   future Lotus Pond, C-N (north, x -37.5 … -33.5) towards the North Village.
## - A broad, flat-topped hill in the north-west (around (-58.5, -26.5), ~3.2 m)
##   is the valley's raised viewpoint, behind the Great Tree as the camera looks
##   north. A low ridge along the south edge carries the South Ridge resting
##   place (~1.6 m); a small knoll rises in the south-west corner.
## - Level places ease to the ground's own height (no pits, no platforms): the
##   Great Tree's slight knoll (-48, -14) and the Village Square (-41.5, 4). The
##   provisional south house sites are not levelled: their pads follow the
##   terrain when the houses are designed.
## - A shallow swale drains from the Great Tree's south-west side to the C-W
##   saddle (the way water would leave towards the Lotus Pond), and a soft wet
##   hollow lies south-east of the square.
## - Slope relaxation (_relax) caps every slope near MAX_SLOPE_DEG: walkable by
##   the player's capsule everywhere, no cliffs or ledges.
## - The visible mesh continues past the footprint (VX0, VZ0, VZ1) so the ridges
##   run on beyond the walls; vertex colour carries a baked relief cue.

const DEFAULT_MESH_OUT := "res://assets/organic/meshes"
const DEFAULT_SHAPE_OUT := "res://assets/organic/terrain"

const X0 := -64.0
const X1 := 32.0
const Z0 := -32.0
const Z1 := 32.0
const STEP := 1.0                  ## grid spacing (m); the height-map shape's cells are 1 m
## The visible ground reaches past the playable footprint (west, north and south of the new
## terrain only) so the ridges continue beyond the world's walls instead of ending in a cut
## edge against the sky. Visual only: the collider, the navigation and the walls stay on the
## footprint above. Beyond the Meadow's own edges nothing is added.
const VX0 := -78.0
const VZ0 := -52.0
const VZ1 := 42.0
const MEADOW_EDGE := -32.0         ## x >= this is the Meadow: height exactly 0
const SEAM := 2.0                  ## a flat strip (height 0) west of the Meadow edge, where the two navigation regions meet
const BLEND := 9.0                 ## metres over which the landform then fades in
const MAX_SLOPE_DEG := 16.0        ## design limit, reported by the generator
const RELAX_AXIS_DEG := 11.5       ## slope relaxation: no step between grid neighbours steeper than this
const RELAX_PASSES := 400

var mesh_out := DEFAULT_MESH_OUT
var shape_out := DEFAULT_SHAPE_OUT
var preview := ""

var _n_broad: FastNoiseLite
var _n_detail: FastNoiseLite
var _n_ridge: FastNoiseLite
var _n_warp: FastNoiseLite

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			mesh_out = arg.substr(4)
			shape_out = arg.substr(4)
		elif arg.begins_with("preview="):
			preview = arg.substr(8)
	for d in [mesh_out, shape_out, preview]:
		if d != "" and not d.begins_with("res://"):
			DirAccess.make_dir_recursive_absolute(d)
		elif d.begins_with("res://"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	_n_broad = _noise(7101, 0.018)
	_n_detail = _noise(7102, 0.06)
	_n_ridge = _noise(7103, 0.05)
	_n_warp = _noise(7104, 0.04)

	# the visible grid (footprint and skirt), relaxed as one landscape
	var vw := int(round((X1 - VX0) / STEP)) + 1
	var vd := int(round((VZ1 - VZ0) / STEP)) + 1
	var vis := PackedFloat32Array()
	vis.resize(vw * vd)
	for zi in vd:
		for xi in vw:
			vis[zi * vw + xi] = height(VX0 + xi * STEP, VZ0 + zi * STEP)
	_relax(vis, vw, vd, VX0)
	# the playable footprint: the same heights, cut out
	var w := int(round((X1 - X0) / STEP)) + 1
	var d := int(round((Z1 - Z0) / STEP)) + 1
	var ox := int(round((X0 - VX0) / STEP))
	var oz := int(round((Z0 - VZ0) / STEP))
	var heights := PackedFloat32Array()
	heights.resize(w * d)
	for zi in d:
		for xi in w:
			heights[zi * w + xi] = vis[(zi + oz) * vw + xi + ox]

	var failed := 0
	var mesh := _mesh(vis, vw, vd)
	mesh.resource_name = "stage_a_terrain"
	mesh.resource_scene_unique_id = "stage_a_terrain"
	failed += _save(mesh, mesh_out.path_join("stage_a_terrain.res"), "%d vertices, %d triangles" % [vw * vd, mesh.surface_get_array_index_len(0) / 3])

	var shape := HeightMapShape3D.new()
	shape.map_width = w
	shape.map_depth = d
	shape.map_data = heights
	shape.resource_name = "stage_a_heightmap"
	shape.resource_scene_unique_id = "stage_a_heightmap"
	failed += _save(shape, shape_out.path_join("stage_a_heightmap.res"), "%d x %d cells of %s m" % [w - 1, d - 1, STEP])

	_report(heights, w, d)
	if preview != "":
		var f := FileAccess.open(preview.path_join("heights.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"x0": X0, "z0": Z0, "step": STEP, "w": w, "d": d, "h": Array(heights)}))
		f.close()
	print("TERRAIN_GEN %s" % ("OK" if failed == 0 else "FAILED"))
	quit(0 if failed == 0 else 1)

# ---------------------------------------------------------------- the landform

## Terrain height (m) at world (x, z). Exactly 0 on the Meadow.
func height(x: float, z: float) -> float:
	if x >= MEADOW_EDGE:
		return 0.0
	var h := _raw(x, z)
	# level places (future village features) ease towards the ground's own height at
	# their centre: no pit, no platform — the slope simply calms there
	for lp in LEVEL_PLACES:
		var c: Vector2 = lp[0]
		h = lerp(h, _raw(c.x, c.y) + lp[3], lp[4] * _disc(x, z, c, lp[1], lp[2]))
	return h * _ss(MEADOW_EDGE - SEAM, MEADOW_EDGE - SEAM - BLEND, x)

## [centre, level radius, ease-out radius, lift above the natural height, strength]
const LEVEL_PLACES := [
	[Vector2(-48.0, -14.0), 4.5, 9.0, 0.2, 0.9],    # the Great Tree: a slight level knoll (keep-clear r 10)
	[Vector2(-41.5, 4.0), 8.0, 12.0, 0.0, 0.92],     # the Village Square (r 8)
]

## The landform before the level places.
func _raw(x: float, z: float) -> float:
	# a gentle domain warp so no form is a clean circle or straight line
	var wx := x + 2.0 * _n_warp.get_noise_2d(x, z)
	var wz := z + 2.0 * _n_warp.get_noise_2d(x + 91.0, z - 37.0)
	# west ridge, with the C-W saddle (z -3 … 1)
	var west := _ss(-47.0, -63.8, wx) * (2.2 + 0.5 * _n_ridge.get_noise_2d(0.0, wz))
	west *= 1.0 - 0.85 * _gauss(z, -1.0, 5.0)
	# north ridge, with the C-N saddle (x -37.5 … -33.5)
	var north := _ss(-17.0, -31.8, wz) * (1.7 + 0.4 * _n_ridge.get_noise_2d(wx, 50.0))
	north *= 1.0 - 0.85 * _gauss(x, -35.5, 4.0)
	# south rise along the edge
	var south := _ss(19.0, 31.8, wz) * (0.9 + 0.25 * _n_ridge.get_noise_2d(wx, -50.0))
	var h: float = max(west, max(north, south)) + 0.25 * min(west, north) + 0.25 * min(west, south)
	# north-west viewpoint hill: broad, elongated, flat-topped, behind the Great Tree
	h += 1.4 * _blob(wx, wz, Vector2(-58.5, -26.5), Vector2(12.0, 8.5), 0.45, 0.25)
	# the south ridge (the South Ridge resting place near (-44, 26.5))
	h += 1.0 * _blob(wx, wz, Vector2(-45.5, 26.8), Vector2(16.0, 8.0), -0.1, 0.25)
	# south-west knoll, merging into the corner of the west and south rises
	h += 0.9 * _blob(wx, wz, Vector2(-60.5, 25.5), Vector2(9.0, 7.5), 0.6, 0.2)
	# the swale from the Great Tree's south-west towards the C-W saddle
	h -= 0.4 * _along(x, z, [Vector2(-44.0, -6.0), Vector2(-51.0, -3.0), Vector2(-58.0, -1.5), Vector2(-64.0, -1.0)], 4.5)
	# a soft wet hollow south-east of the square
	h -= 0.35 * _blob(wx, wz, Vector2(-37.5, 15.5), Vector2(6.0, 4.5), 0.3, 0.0)
	# rolling ground everywhere
	h += 0.4 * _n_broad.get_noise_2d(x, z) + 0.1 * _n_detail.get_noise_2d(x, z)
	return h

## Slope relaxation (a simple "thermal erosion"): wherever two grid neighbours differ
## by more than the RELAX_AXIS_DEG slope, earth slides from the higher to the lower
## until they don't. The result is soft, natural talus instead of cut-off forms, and
## every slope stays walkable. The Meadow's cells (x >= MEADOW_EDGE) never move.
func _relax(hs: PackedFloat32Array, w: int, d: int, x0: float) -> void:
	var limit := tan(deg_to_rad(RELAX_AXIS_DEG)) * STEP
	var meadow_col := int(round((MEADOW_EDGE - SEAM - x0) / STEP))
	for _pass in RELAX_PASSES:
		var moved := 0.0
		for zi in d:
			for xi in w:
				var i := zi * w + xi
				for nb in [[xi + 1, zi], [xi, zi + 1]]:
					var nx: int = nb[0]
					var nz: int = nb[1]
					if nx >= w or nz >= d:
						continue
					var j := nz * w + nx
					var diff := hs[i] - hs[j]
					if absf(diff) <= limit:
						continue
					var excess := (absf(diff) - limit) * 0.5 * signf(diff)
					var fix_i := xi >= meadow_col
					var fix_j := nx >= meadow_col
					if fix_i and fix_j:
						continue
					if fix_i:
						hs[j] += excess * 2.0
					elif fix_j:
						hs[i] -= excess * 2.0
					else:
						hs[i] -= excess
						hs[j] += excess
					moved += absf(excess)
		if moved < 1e-4:
			break

# ---------------------------------------------------------------- shapes

func _ss(a: float, b: float, v: float) -> float:
	var t: float = clamp((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _gauss(v: float, c: float, width: float) -> float:
	return exp(-pow((v - c) / width, 2.0))

## An elongated, softly irregular rise: 1 at its centre (flat for d < flat), 0 beyond its radii.
func _blob(x: float, z: float, c: Vector2, r: Vector2, angle: float, flat: float) -> float:
	var p := Vector2(x, z) - c
	p = p.rotated(-angle)
	var dist := Vector2(p.x / r.x, p.y / r.y).length()
	return 1.0 - _ss(flat, 1.0, dist)

## A level disc: 1 inside r_in, easing to 0 at r_out.
func _disc(x: float, z: float, c: Vector2, r_in: float, r_out: float) -> float:
	return 1.0 - _ss(r_in, r_out, Vector2(x, z).distance_to(c))

## 1 on a polyline, easing to 0 at `width` metres from it.
func _along(x: float, z: float, pts: Array, width: float) -> float:
	var p := Vector2(x, z)
	var best := INF
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var t: float = clamp((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = min(best, p.distance_to(a + (b - a) * t))
	return 1.0 - _ss(0.0, width, best)

func _noise(seed_value: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	return n

# ---------------------------------------------------------------- mesh

## One surface on the same 1 m grid as the height-map shape, split along the same
## diagonal, so over the footprint the visible ground and the collider are the
## same triangles. Smooth normals from the neighbouring heights; UVs are the
## world x/z. Cells beyond the Meadow's own north and south edges are left out.
## Vertex colour carries a baked, painterly relief cue (organic_terrain.gdshader):
## r = how far the ground lies below its surroundings (hollows), g = how far above
## (crests), both 0 … 1 over CAVITY_RANGE metres; exactly 0 on the Meadow.
const CAVITY_RADIUS := 3          ## cells
const CAVITY_RANGE := 0.35        ## metres below/above the local mean for full effect

func _mesh(hs: PackedFloat32Array, w: int, d: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for zi in d:
		for xi in w:
			var h := hs[zi * w + xi]
			verts.append(Vector3(VX0 + xi * STEP, h, VZ0 + zi * STEP))
			var hl := hs[zi * w + max(xi - 1, 0)]
			var hr := hs[zi * w + min(xi + 1, w - 1)]
			var hu := hs[max(zi - 1, 0) * w + xi]
			var hd := hs[min(zi + 1, d - 1) * w + xi]
			normals.append(Vector3(hl - hr, 2.0 * STEP, hu - hd).normalized())
			uvs.append(Vector2(VX0 + xi * STEP, VZ0 + zi * STEP))
			var cav := 0.0
			if VX0 + xi * STEP < MEADOW_EDGE:
				var sum := 0.0
				var n := 0
				for dz in range(-CAVITY_RADIUS, CAVITY_RADIUS + 1):
					for dx in range(-CAVITY_RADIUS, CAVITY_RADIUS + 1):
						var sx := clampi(xi + dx, 0, w - 1)
						var sz := clampi(zi + dz, 0, d - 1)
						sum += hs[sz * w + sx]
						n += 1
				cav = sum / n - h
			colors.append(Color(clampf(cav / CAVITY_RANGE, 0.0, 1.0), clampf(-cav / CAVITY_RANGE, 0.0, 1.0), 0.0, 1.0))
	for zi in d - 1:
		for xi in w - 1:
			var cx := VX0 + (xi + 0.5) * STEP
			var cz := VZ0 + (zi + 0.5) * STEP
			if cx > MEADOW_EDGE and (cz < Z0 or cz > Z1):
				continue
			var a := zi * w + xi
			var b := a + 1
			var c := a + w
			var e := c + 1
			# diagonal from (x+1, z) to (x, z+1); counter-clockwise from above
			idx.append_array([a, b, c, b, e, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m

func _save(res: Resource, path: String, info: String) -> int:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		print("TERRAIN_GEN FAIL %s (error %d)" % [path, err])
		return 1
	print("TERRAIN_GEN %s %s" % [path.get_file(), info])
	return 0

func _report(hs: PackedFloat32Array, w: int, d: int) -> void:
	var lo := INF
	var hi := -INF
	var max_slope := 0.0
	var steep := 0
	for zi in d:
		for xi in w:
			var h := hs[zi * w + xi]
			lo = min(lo, h)
			hi = max(hi, h)
			if xi < w - 1 and zi < d - 1:
				var gx := (hs[zi * w + xi + 1] - h) / STEP
				var gz := (hs[(zi + 1) * w + xi] - h) / STEP
				var s := rad_to_deg(atan(Vector2(gx, gz).length()))
				max_slope = max(max_slope, s)
				if s > MAX_SLOPE_DEG:
					steep += 1
	print("TERRAIN_GEN heights %.2f … %.2f m; steepest cell %.1f°; cells over %s°: %d" % [lo, hi, max_slope, MAX_SLOPE_DEG, steep])
	for p in [["great_tree", -48, -14], ["square", -41.5, 4], ["c_w", -62, -1], ["c_n", -35.5, -30], ["viewpoint", -58.5, -26.5], ["south_ridge", -44, 26.5], ["meadow_edge", -32, 0]]:
		var gi := int(round((p[2] - Z0) / STEP)) * w + int(round((p[1] - X0) / STEP))
		print("TERRAIN_GEN at %s (%s, %s): %.2f m" % [p[0], p[1], p[2], hs[gi]])
