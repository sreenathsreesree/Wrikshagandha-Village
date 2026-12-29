extends SceneTree

## Turns the slice's map (level_map.py: map.json, map.bin) into the block level.
##   godot --path <project> -s res://tools/art/village/blockout/generate_blockout.gd -- in=<OUT_DIR>     (needs a real renderer)
## Writes assets/village/blockout/*.res and scenes/village/blockout/Blockout.tscn.
## Buildings and props are blocks; the trees, plants, water, hens and the cow
## shed are the finished ones the game already has.

const TO := "res://assets/village/blockout/"
const NAV_GROUP := &"village_navigation_source"
const GROUND := ["8ba653", "c99565", "7d5d3f", "b08f62", "6f8a44", "c59b68", "86a540", "8f8774", "7f7350", "8f9850", "98b548", "bd7d50"]
const MESHES := "res://assets/village/meshes/"
const CHUNKS := 6

var _d: Dictionary
var _z: PackedFloat32Array
var _k: PackedByteArray
var _top: Node3D
var _block: ShaderMaterial
var _solid: StaticBody3D
var _flames: Array[Vector3] = []

func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			from = a.trim_prefix("in=")
	_d = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("map.json")))
	var bin := FileAccess.get_file_as_bytes(from.path_join("map.bin"))
	_z = bin.slice(0, int(_d.kinds)).to_float32_array()
	_k = bin.slice(int(_d.kinds))
	DirAccess.make_dir_recursive_absolute(TO)
	_block = ShaderMaterial.new()
	_block.shader = load("res://shaders/village/blockout_block.gdshader")
	_block.set_shader_parameter("brush", load("res://assets/village/textures/brush.png"))
	_keep(_block, "block.tres")
	_top = Node3D.new()
	_top.name = "Blockout"
	_top.set_script(load("res://scripts/village/blockout_area.gd"))
	_top.set("area_id", "village")
	_borrow()
	_ground()
	_solid = _body("Solids")
	_far()
	_water()
	_fields()
	_houses()
	_square()
	_cows()
	_props()
	_rocks()
	_trees()
	_planted()
	_edge()
	_life()
	_seats()
	_welcome()
	_last_garland()
	_still_places()
	_boat()
	_potters_wheel()
	_seed_bed()
	_the_day()
	_gathering()
	_lamps()
	_navigation()
	_places()
	for node in _top.find_children("*", "", true, false):
		if node.owner == null and not _inside_instance(node):
			node.owner = _top
	var scene := PackedScene.new()
	print("BLOCKOUT pack ", error_string(scene.pack(_top)))
	ResourceSaver.save(scene, "res://scenes/village/blockout/Blockout.tscn")
	print("BLOCKOUT saved: %d nodes" % _top.find_children("*", "", true, false).size())
	_top.free()
	_bake.call_deferred()

## The walkable mesh is baked from the saved scene, with nothing in it alive.
func _bake() -> void:
	await process_frame
	var level := (load("res://scenes/village/blockout/Blockout.tscn") as PackedScene).instantiate()
	level.set_script(null)
	for n in ["Life", "Welcome", "WorldSimulation", "Light", "Sound", "Goshala"]:
		level.get_node(n).free()
	root.add_child(level)
	await process_frame
	var nav := (level.get_node("NavigationRegion3D") as NavigationRegion3D).navigation_mesh
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, source, level)
	NavigationServer3D.bake_from_source_geometry_data(nav, source)
	var corners := nav.get_vertices()                    # nobody is ever set down in the deep of the pond
	var all: Array[PackedInt32Array] = []
	for i in nav.get_polygon_count():
		all.append(nav.get_polygon(i))
	nav.clear_polygons()
	var shores := []
	for line: Array in _d.shores:
		shores.append(PackedVector2Array(line.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))))
	for polygon in all:
		var mid := Vector3.ZERO
		for i in polygon:
			mid += corners[i] / polygon.size()
		var dry := true
		for shore: PackedVector2Array in shores:
			dry = dry and not Geometry2D.is_point_in_polygon(Vector2(mid.x, -mid.z), shore)
		if dry:
			nav.add_polygon(polygon)
	_keep(nav, "navigation.res")
	print("BLOCKOUT walkable mesh: %d polygons" % nav.get_polygon_count())
	quit()

func _inside_instance(node: Node) -> bool:
	var at := node.get_parent()
	while at != null and at != _top:
		if at.scene_file_path != "":
			return true
		at = at.get_parent()
	return false

func _keep(resource: Resource, file: String) -> void:
	var err := ResourceSaver.save(resource, TO + file, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("BLOCKOUT could not save " + file)
	resource.take_over_path(TO + file)

## The light, sky, clock, weather and sounds are the village's own.
func _borrow() -> void:
	var village := (load("res://scenes/village/Village.tscn") as PackedScene).instantiate()
	for n in ["WorldEnvironment", "Sun", "Light", "WorldSimulation", "Sound", "PondSound"]:
		var node := village.get_node(n)
		village.remove_child(node)
		node.owner = null
		_top.add_child(node)
	village.free()
	_top.get_node("Light").set("lamps", [] as Array[Node3D])
	var pond := (load("res://assets/village/materials/village_water.tres") as ShaderMaterial).duplicate() as ShaderMaterial
	pond.set_shader_parameter("centre", Vector2(float(_d.waters[0][0]), -float(_d.waters[0][1])))
	pond.set_shader_parameter("radii", Vector2(float(_d.waters[0][2]), float(_d.waters[0][3])))
	_keep(pond, "water.tres")
	_top.get_node("Light").set("water", pond)
	var fields := ShaderMaterial.new()
	fields.shader = load("res://shaders/village/blockout_field_water.gdshader")
	fields.set_shader_parameter("brush", load("res://assets/village/textures/brush.png"))
	_keep(fields, "field_water.tres")
	_top.set("field_water", fields)
	var world := _top.get_node("WorldEnvironment") as WorldEnvironment      # open land: the haze begins farther off
	world.environment = world.environment.duplicate() as Environment
	world.environment.fog_depth_begin = 38.0
	world.environment.fog_depth_end = 250.0
	world.environment.fog_depth_curve = 0.75
	(_top.get_node("PondSound") as Node3D).position = Vector3(19.0, 0.5, 26.0)
	var sun := _top.get_node("Sun") as DirectionalLight3D
	sun.directional_shadow_max_distance = 60.0

func at(x: float, y: float) -> float:
	var u := clampf((x + float(_d.half[0]) + float(_d.edge)) / float(_d.step), 0.0, float(_d.nx) - 1.001)
	var v := clampf((y + float(_d.half[1]) + float(_d.edge)) / float(_d.step), 0.0, float(_d.ny) - 1.001)
	var i := int(u)
	var j := int(v)
	var n := int(_d.nx)
	return lerpf(lerpf(_z[j * n + i], _z[j * n + i + 1], u - i), lerpf(_z[(j + 1) * n + i], _z[(j + 1) * n + i + 1], u - i), v - j)

func _body(n: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = n
	body.collision_layer = PhysicsLayers.WORLD
	body.add_to_group(NAV_GROUP, true)
	_top.add_child(body)
	return body

func _shape(shape: Shape3D, place: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = place
	_solid.add_child(c, true)

## How high the washing steps are to walk on, or -INF where there are none.
func _ghat(x: float, z: float) -> float:
	return 1.38 - (x - 21.6) * 0.20 / 0.62 if x > 21.27 and x < 25.1 and z > 18.4 and z < 22.1 else -INF

func _box_solid(place: Transform3D, size: Vector3) -> void:
	var b := BoxShape3D.new()
	b.size = size
	_shape(b, place)

func _round_solid(x: float, y: float, r: float, h: float) -> void:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	_shape(c, Transform3D(Basis(), Vector3(x, at(x, y) + h * 0.5 - 0.3, -y)))

# --- ground ------------------------------------------------------------------------

func _ground() -> void:
	var nx := int(_d.nx)
	var ny := int(_d.ny)
	var step := float(_d.step)
	var x0 := -float(_d.half[0]) - float(_d.edge)
	var y0 := -float(_d.half[1]) - float(_d.edge)
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/village/blockout_ground.gdshader")
	material.set_shader_parameter("brush", load("res://assets/village/textures/brush.png"))
	_keep(material, "ground.tres")
	var group := _group("Ground")
	for cj in CHUNKS:
		for ci in CHUNKS:
			var i0 := ci * (nx - 1) / CHUNKS
			var i1 := (ci + 1) * (nx - 1) / CHUNKS
			var j0 := cj * (ny - 1) / CHUNKS
			var j1 := (cj + 1) * (ny - 1) / CHUNKS
			var w := i1 - i0 + 1
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var cols := PackedColorArray()
			var idx := PackedInt32Array()
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					verts.append(Vector3(x0 + i * step, _z[j * nx + i], -(y0 + j * step)))
					var dx := _z[j * nx + mini(i + 1, nx - 1)] - _z[j * nx + maxi(i - 1, 0)]
					var dy := _z[mini(j + 1, ny - 1) * nx + i] - _z[maxi(j - 1, 0) * nx + i]
					norms.append(Vector3(-dx, 2.0 * step, dy).normalized())
					cols.append(Color(GROUND[_k[j * nx + i]]))
			for j in j1 - j0:
				for i in i1 - i0:
					var a := j * w + i
					idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			arrays[Mesh.ARRAY_COLOR] = cols
			arrays[Mesh.ARRAY_INDEX] = idx
			var shape := ImporterMesh.new()              # with lighter versions of itself for far off
			shape.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material)
			shape.generate_lods(25.0, 60.0, [])
			var mesh := shape.get_mesh()
			_keep(mesh, "ground_%d_%d.res" % [ci, cj])
			var m := MeshInstance3D.new()
			m.name = "Ground_%d_%d" % [ci, cj]
			m.mesh = mesh
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.add_child(m)
	var height := HeightMapShape3D.new()
	height.map_width = nx
	height.map_depth = ny
	var data := PackedFloat32Array()
	data.resize(nx * ny)
	for j in ny:                                  # its rows run from north to south
		for i in nx:
			data[j * nx + i] = _z[(ny - 1 - j) * nx + i] / step   # the shape's cells are 1 m: made to size below
	height.map_data = data
	_keep(height, "ground_shape.res")
	var body := _body("GroundBody")
	var c := CollisionShape3D.new()
	c.name = "Ground"
	c.shape = height
	c.scale = Vector3.ONE * step
	body.add_child(c)

func _group(n: String) -> Node3D:
	var g := Node3D.new()
	g.name = n
	_top.add_child(g)
	return g

# --- blocks: every face its own corners, colour in the vertices ----------------------

class Blocks:
	var tool := SurfaceTool.new()
	func _init() -> void:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	func face(points: Array, colour: Color) -> void:
		var o: Vector3 = points[0]
		var u: Vector3 = points[1]
		var v: Vector3 = points[2]
		var n := (v - o).cross(u - o).normalized()
		for i in range(1, points.size() - 1):
			for p: Vector3 in [points[0], points[i], points[i + 1]]:
				tool.set_color(colour)
				tool.set_normal(n)
				tool.add_vertex(p)
	func box(c: Vector3, s: Vector3, colour: Color, turn := 0.0) -> void:
		var b := Basis(Vector3.UP, turn)
		var p := []
		for k in 8:
			p.append(c + b * (Vector3((k & 1) * 2 - 1, ((k >> 1) & 1) * 2 - 1, ((k >> 2) & 1) * 2 - 1) * s * 0.5))
		for f: Array in [[4, 6, 7, 5], [1, 3, 2, 0], [0, 2, 6, 4], [5, 7, 3, 1], [2, 3, 7, 6], [0, 4, 5, 1]]:
			face([p[f[0]], p[f[1]], p[f[2]], p[f[3]]], colour)
	func face_box(place: Transform3D, c: Vector3, s: Vector3, colour: Color) -> void:
		var p := []
		for k in 8:
			p.append(place * (c + Vector3((k & 1) * 2 - 1, ((k >> 1) & 1) * 2 - 1, ((k >> 2) & 1) * 2 - 1) * s * 0.5))
		for f: Array in [[4, 6, 7, 5], [1, 3, 2, 0], [0, 2, 6, 4], [5, 7, 3, 1], [2, 3, 7, 6], [0, 4, 5, 1]]:
			face([p[f[0]], p[f[1]], p[f[2]], p[f[3]]], colour)
	func rail(p: Vector3, q: Vector3, thick: float, colour: Color) -> void:
		var along := (q - p).normalized()
		var side := along.cross(Vector3.UP).normalized() * thick * 0.5
		var up := side.cross(along).normalized() * thick * 0.5
		var c := [side + up, side - up, -side - up, -side + up]
		for i in 4:
			face([p + c[i], q + c[i], q + c[(i + 1) % 4], p + c[(i + 1) % 4]], colour)
	func drum(c: Vector3, r0: float, r1: float, h: float, colour: Color, sides := 10) -> void:
		for i in sides:
			var a := Vector2.from_angle(TAU * i / sides)
			var b := Vector2.from_angle(TAU * (i + 1) / sides)
			face([c + Vector3(b.x * r0, 0, b.y * r0), c + Vector3(b.x * r1, h, b.y * r1), c + Vector3(a.x * r1, h, a.y * r1), c + Vector3(a.x * r0, 0, a.y * r0)], colour)
			if r1 > 0.01:
				face([c + Vector3(b.x * r1, h, b.y * r1), c + Vector3(0, h, 0), c + Vector3(a.x * r1, h, a.y * r1)], colour)
	func mesh(material: Material) -> ArrayMesh:
		tool.index()
		var m := tool.commit()
		m.surface_set_material(0, material)
		return m

func _put(parent: Node, n: String, blocks: Blocks, place: Transform3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = blocks.mesh(_block)
	_keep(m.mesh, "%s.res" % n.to_snake_case())
	m.transform = place
	parent.add_child(m)
	return m

## The land beyond the village, coarse and only looked at: open fields to the
## west, wooded hills to the north and east, trees that are only shapes.
func _far() -> void:
	var g := _group("Far")
	var f: Dictionary = _d.far
	var n := int(f.n)
	var step := float(f.step)
	var from := float(f["from_"])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner := func(i: int, j: int) -> Vector3: return Vector3(from + i * step, float(f.z[j * n + i]), -(from + j * step))
	for j in n - 1:
		for i in n - 1:
			var k := j * (n - 1) + i
			if int(f.skip[k]) == 1:
				continue
			var c: Array = f.colour[k]
			tool.set_color(Color8(int(c[0]), int(c[1]), int(c[2])))
			var q: Array[Vector3] = [corner.call(i, j), corner.call(i, j + 1), corner.call(i + 1, j), corner.call(i + 1, j + 1)]
			for t in [0, 1, 2, 2, 1, 3]:
				tool.set_normal((q[2] - q[0]).cross(q[1] - q[0]).normalized())
				tool.add_vertex(q[t])
	tool.index()
	var mesh := tool.commit()
	mesh.surface_set_material(0, load(TO + "ground.tres"))
	_keep(mesh, "far_land.res")
	var m := MeshInstance3D.new()
	m.name = "Land"
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(m)
	var shape := SurfaceTool.new()                     # one tree for all of them: a trunk and round lumps of green
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lump: Array in [[0.0, 1.2, 0.0, 0.3, 2.2, 0.0], [0.0, 4.2, 0.0, 2.7, 1.95, 0.1], [1.5, 3.5, 0.9, 1.9, 1.5, 0.0], [-1.4, 3.7, -1.0, 2.0, 1.6, 0.08]]:
		var ball := SphereMesh.new()                 # few faces: nobody comes nearer than a hillside away
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 4 if float(lump[3]) < 0.5 else 7
		ball.rings = 1 if float(lump[3]) < 0.5 else 2
		var arrays := ball.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ups: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t in range(0, order.size(), 3):
			var u := points[order[t]]
			var v := points[order[t + 1]]
			var w := points[order[t + 2]]
			if (v - u).cross(w - u).length() < 0.001:    # nothing but a line, at the poles
				continue
			for k in 3:
				var p := points[order[t + k]]
				shape.set_normal(ups[order[t + k]])
				shape.set_color(Color("6d5238") if float(lump[3]) < 0.5 else Color("56752f").lerp(Color("a3bf5c"), clampf(p.y * 0.45 + 0.42 + float(lump[5]), 0.0, 1.0)))
				shape.add_vertex(Vector3(lump[0], lump[1], lump[2]) + Vector3(p.x * float(lump[3]), p.y * float(lump[4]), p.z * float(lump[3])))
	shape.index()
	var tree := shape.commit()
	tree.surface_set_material(0, load(TO + "ground.tres"))
	_keep(tree, "far_tree.res")
	var cells := {}
	for t: Array in f.trees:
		var c := Vector2i(floori(float(t[0]) / 70.0), floori(float(t[1]) / 70.0))
		if not cells.has(c):
			cells[c] = []
		(cells[c] as Array).append(t)
	for c: Vector2i in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tree
		mm.instance_count = (cells[c] as Array).size()
		for i in mm.instance_count:
			var t: Array = cells[c][i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3(1.0, 1.15, 1.0) * float(t[4])), Vector3(t[0], t[2], -float(t[1]))))
		_keep(mm, "far_trees_%d_%d.res" % [c.x, c.y])
		var node := MultiMeshInstance3D.new()
		node.name = "FarTrees_%d_%d" % [c.x, c.y]
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(node)

## Water standing in the fields that are under water, and in the narrow channel that feeds them.
func _fields() -> void:
	var g := _group("Fields")
	var material := load(TO + "field_water.tres")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for f: Dictionary in _d.fields:
		if not f.wet:
			continue
		var line := PackedVector2Array()
		for q: Array in f.at:
			line.append(Vector2(q[0], -float(q[1])))
		var inner := Geometry2D.offset_polygon(line, -0.16)[0]
		for i in Geometry2D.triangulate_polygon(inner):
			tool.add_vertex(Vector3(inner[i].x, float(f.z) - 0.06, inner[i].y))
	for c: Array in _d.channels:
		for i in c.size() - 1:
			var p := Vector2(c[i][0], c[i][1])
			var q := Vector2(c[i + 1][0], c[i + 1][1])
			var before := Vector2(c[maxi(i - 1, 0)][0], c[maxi(i - 1, 0)][1])
			var after := Vector2(c[mini(i + 2, c.size() - 1)][0], c[mini(i + 2, c.size() - 1)][1])
			var u := (q - before).normalized().orthogonal() * 0.62
			var v := (after - p).normalized().orthogonal() * 0.62
			var a := [Vector3(p.x + u.x, at(p.x, p.y) + 0.17, -(p.y + u.y)), Vector3(p.x - u.x, at(p.x, p.y) + 0.17, -(p.y - u.y)), Vector3(q.x + v.x, at(q.x, q.y) + 0.17, -(q.y + v.y)), Vector3(q.x - v.x, at(q.x, q.y) + 0.17, -(q.y - v.y))]
			for t in [0, 1, 2, 2, 1, 3]:
				tool.add_vertex(a[t])
	tool.index()
	var mesh := tool.commit()
	mesh.surface_set_material(0, material)
	_keep(mesh, "field_water.res")
	var m := MeshInstance3D.new()
	m.name = "FieldWater"
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(m)

# --- what stands on it -----------------------------------------------------------------

const ROOF := Color("b9603a")
const ROOF_SIDE := Color("a9542f")
const WOOD_ := Color("7a4a2a")
const STONE_ := Color("a59884")
const BAND := Color("a4512f")
const THATCHED := Color("c2a05c")
const TILED := 0.5          # a roof plane's alpha: the shader paints rows of tiles on it (the plane stays flat)
const FLOOR := 0.45

func _houses() -> void:
	var group := _group("Houses")
	for h: Dictionary in _d.houses:
		var b := Blocks.new()
		var w := float(h.w)
		var d := float(h.d)
		var wall := float(h.wall)
		var up := float(h.top)
		var c := Color(str(h.colour))
		var kind := str(h.roof)
		if h.id == "shelter":                          # finished: from the village library
			var shop := (load(SHOP) as PackedScene).instantiate() as Node3D
			shop.name = "FlowerShop"
			shop.transform = _shop_place()
			shop.add_to_group(NAV_GROUP, true)
			group.add_child(shop)
			continue
		var place := Transform3D(Basis(Vector3.UP, deg_to_rad(float(h.turn))), Vector3(float(h.x), float(h.z), -float(h.y)))
		var open: bool = h.id in ["potter_shed", "shelter", "pavilion"]
		var y := FLOOR + wall
		if kind == "octagon":
			_pavilion(b, place, w * 0.5, wall, up)
		else:
			b.box(Vector3(0, FLOOR * 0.5 - 0.5, 0), Vector3(w + 0.6, FLOOR + 1.0, d + 0.6), STONE_)
			_box_solid(place * Transform3D(Basis(), Vector3(0, FLOOR * 0.5 - 0.5, 0)), Vector3(w + 0.6, FLOOR + 1.0, d + 0.6))
			_stairs(b, place, 2.4, FLOOR, 1.0, d * 0.5 + 0.3)
			var porch := 0.0 if open else 1.5          # the front of the house, under the same roof, is its verandah
			var posts: Array[float] = [-1.0, 1.0]
			if w > 5.5:
				posts = [-1.0, -0.36, 0.36, 1.0]
			for x in posts:
				b.box(Vector3(x * (w * 0.5 - 0.15), FLOOR + wall * 0.5, d * 0.5 - 0.15), Vector3(0.20, wall, 0.20), WOOD_)
				b.box(Vector3(x * (w * 0.5 - 0.15), FLOOR + 0.12, d * 0.5 - 0.15), Vector3(0.34, 0.24, 0.34), STONE_)
				_box_solid(place * Transform3D(Basis(), Vector3(x * (w * 0.5 - 0.15), 1.6, d * 0.5 - 0.15)), Vector3(0.26, 3.2, 0.26))
			if open:
				b.box(Vector3(0, FLOOR + wall * 0.5, -d * 0.5 + 0.1), Vector3(w, wall, 0.2), c)
				_box_solid(place * Transform3D(Basis(), Vector3(0, FLOOR + wall * 0.5, -d * 0.5 + 0.1)), Vector3(w, wall, 0.24))
				if h.id == "potter_shed":
					for row in 3:                     # shelves of pots along the back wall
						b.box(Vector3(0, FLOOR + 0.35 + row * 0.62, -d * 0.5 + 0.45), Vector3(w - 0.6, 0.06, 0.5), WOOD_)
						for k in 13:
							b.drum(Vector3(-w * 0.5 + 0.7 + k * (w - 1.4) / 12.0, FLOOR + 0.38 + row * 0.62, -d * 0.5 + 0.45), 0.13, 0.15, 0.30, Color("b8633c").darkened(0.08 * ((k * 7 + row) % 3)), 7)
			else:
				b.box(Vector3(0, FLOOR + wall * 0.5, -porch * 0.5), Vector3(w, wall, d - porch), c)
				b.box(Vector3(0, FLOOR + 0.32, -porch * 0.5), Vector3(w + 0.05, 0.64, d - porch + 0.05), BAND)
				var front := d * 0.5 - porch
				b.box(Vector3(0, FLOOR + 1.0, front + 0.02), Vector3(1.25, 2.1, 0.10), WOOD_)
				b.box(Vector3(0, FLOOR + 0.97, front + 0.05), Vector3(1.0, 1.94, 0.08), Color("8a5a34") if not h.inside else Color("4f8f8a"))
				for x: float in [-0.32, 0.32]:
					b.box(Vector3(x * w, FLOOR + 1.45, front + 0.02), Vector3(0.95, 0.95, 0.08), WOOD_)
					b.box(Vector3(x * w, FLOOR + 1.45, front + 0.05), Vector3(0.75, 0.75, 0.06), Color("3a281c"))
				for s: float in [-1.0, 1.0]:
					b.box(Vector3(s * (w * 0.5 + 0.01), FLOOR + 1.45, -porch * 0.5), Vector3(0.08, 0.9, 0.9), WOOD_)
					b.box(Vector3(s * (w * 0.5 + 0.03), FLOOR + 1.45, -porch * 0.5), Vector3(0.06, 0.7, 0.7), Color("3a281c"))
				_box_solid(place * Transform3D(Basis(), Vector3(0, FLOOR + wall * 0.5, -porch * 0.5)), Vector3(w, wall, d - porch))
			_roof(b, "gable" if kind in ["porch", "cross"] else kind, w * 0.5 + 0.65, d * 0.5 + 0.75, y - 0.10, up, c)
			if kind == "porch":                       # a second small roof reaching out over the steps
				b.face([Vector3(-1.9, y - 0.35, d * 0.5 + 1.75), Vector3(-1.9, y + 0.35, d * 0.5 + 0.1), Vector3(1.9, y + 0.35, d * 0.5 + 0.1), Vector3(1.9, y - 0.35, d * 0.5 + 1.75)], _tiled(ROOF))
				for x: float in [-1.7, 1.7]:
					b.box(Vector3(x, (y - 0.45) * 0.5, d * 0.5 + 1.6), Vector3(0.16, y - 0.4, 0.16), WOOD_)
					_box_solid(place * Transform3D(Basis(), Vector3(x, 1.2, d * 0.5 + 1.6)), Vector3(0.2, 2.8, 0.2))
			if kind == "cross":                       # the wing that makes it an L, on its front left
				var wing := Vector3(-w * 0.5 + 1.5, 0, d * 0.5 + 1.5)
				b.box(wing + Vector3(0, (FLOOR + wall) * 0.5 - 0.25, 0), Vector3(3.4, FLOOR + wall + 0.5, 3.0), c)
				b.box(wing + Vector3(0, FLOOR * 0.5 + 0.1, 0), Vector3(3.45, FLOOR + 0.8, 3.05), BAND)
				b.box(wing + Vector3(0, FLOOR + 1.45, 1.51), Vector3(0.95, 0.95, 0.08), WOOD_)
				b.box(wing + Vector3(0, FLOOR + 1.45, 1.54), Vector3(0.75, 0.75, 0.06), Color("3a281c"))
				var q := [wing + Vector3(-2.35, y - 0.10, 2.1), wing + Vector3(2.35, y - 0.10, 2.1), wing + Vector3(2.35, y - 0.10, -3.0), wing + Vector3(-2.35, y - 0.10, -3.0), wing + Vector3(0, y + 1.55, 2.1), wing + Vector3(0, y + 1.55, -3.4)]
				b.face([q[0], q[3], q[5], q[4]], _tiled(ROOF))
				b.face([q[4], q[5], q[2], q[1]], _tiled(ROOF_SIDE))
				b.face([q[0], q[4], q[1]], c)
				_box_solid(place * Transform3D(Basis(), wing + Vector3(0, 1.4, 0)), Vector3(3.4, 3.4, 3.0))
		var m := _put(group, str(h.name).replace("'", "").to_pascal_case(), b, place)
		m.set_meta("number", int(h.n))

const SHOP := "res://scenes/village/library/FlowerShop.tscn"

func _shop_place() -> Transform3D:
	var h: Dictionary = (_d.houses as Array).filter(func(q: Dictionary) -> bool: return q.id == "shelter")[0]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(h.turn))), Vector3(float(h.x), float(h.z), -float(h.y)))

func _tiled(c: Color) -> Color:
	return Color(c.r, c.g, c.b, TILED)

func _short(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v

## Flat planes only: the tiles are painted on them by the shader, as a texture
## will be in the finished houses.
func _roof(b: Blocks, kind: String, a: float, d: float, y: float, up: float, gable: Color) -> void:
	var p := [Vector3(-a, y, d), Vector3(a, y, d), Vector3(a, y, -d), Vector3(-a, y, -d)]
	match kind:
		"gable":
			var l := Vector3(-a, y + up, 0)
			var r := Vector3(a, y + up, 0)
			b.face([p[0], l, r, p[1]], _tiled(ROOF))
			b.face([p[2], r, l, p[3]], _tiled(ROOF_SIDE))
			for s: float in [-1.0, 1.0]:              # the wall goes up into the gable, a little inside the roof's edge
				var x := s * (a - 0.65)
				var f := [Vector3(x, y, d - 0.75), Vector3(x, y + up * 0.93, 0), Vector3(x, y, -d + 0.75)]
				b.face(f if s > 0.0 else [f[2], f[1], f[0]], gable)
			b.box(Vector3(0, y + up + 0.03, 0), Vector3(a * 2.0, 0.14, 0.26), ROOF_SIDE.darkened(0.15))
		"shed":
			b.face([p[0], Vector3(-a, y + up, -d), Vector3(a, y + up, -d), p[1]], _tiled(ROOF))
		_:
			var half := maxf(0.0, a - d * 0.85)
			var l := Vector3(-half, y + up, 0)
			var r := Vector3(half, y + up, 0)
			b.face([p[0], l, r, p[1]], _tiled(ROOF))
			b.face([p[2], r, l, p[3]], _tiled(ROOF))
			b.face([p[1], r, p[2]], _tiled(ROOF_SIDE))
			b.face([p[3], l, p[0]], _tiled(ROOF_SIDE))
			b.box(Vector3(0, y + up + 0.03, 0), Vector3(half * 2.0 + 0.3, 0.14, 0.26), ROOF_SIDE.darkened(0.15))
	if kind != "shed":
		b.face([p[0], p[1], p[2], p[3]], Color("5e3a26"))

func _pavilion(b: Blocks, place: Transform3D, r: float, wall: float, up: float) -> void:
	b.drum(Vector3(0, -0.6, 0), r + 0.6, r + 0.6, 0.95, STONE_, 16)
	_shape(_cylinder(r + 0.6, 0.95), place * Transform3D(Basis(), Vector3(0, -0.125, 0)))
	_stairs(b, place * Transform3D(Basis(Vector3.UP, deg_to_rad(45.0)), Vector3.ZERO), 2.4, 0.35, 0.9, r + 0.55, 0.12, deg_to_rad(45.0))
	var top := 0.35 + wall
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		b.box(Vector3(cos(a) * r, 0.35 + wall * 0.5, sin(a) * r), Vector3(0.18, wall, 0.18), WOOD_, -a)
		_box_solid(place * Transform3D(Basis(), Vector3(cos(a) * r, 1.5, sin(a) * r)), Vector3(0.12, 2.6, 0.12))
		var p := Vector3(cos(a) * (r + 0.8), top - 0.1, sin(a) * (r + 0.8))
		var n := TAU * (k + 1.5) / 8.0
		var q := Vector3(cos(n) * (r + 0.8), top - 0.1, sin(n) * (r + 0.8))
		b.face([q, Vector3(0, top + up, 0), p], _tiled(ROOF if k % 2 == 0 else ROOF_SIDE))
		b.face([p, Vector3(0, top - 0.1, 0), q], Color("5e3a26"))
	b.drum(Vector3(0, top + up - 0.1, 0), 0.16, 0.05, 0.4, ROOF_SIDE.darkened(0.2), 8)

## Steps to see, a slope to walk on, and a low wall on either side so that nobody
## is led over the edge. `edge` is where the raised floor ends, towards +z.
func _stairs(b: Blocks, place: Transform3D, width: float, rise: float, run: float, edge: float, wall := 0.12, turn := 0.0) -> void:
	var n := maxi(2, roundi(rise / 0.17))
	var spin := Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
	for k in n:
		var top := rise * (n - k) / (n + 1.0)
		b.box(spin * Vector3(0, top * 0.5 - 0.15, edge + run * (k + 0.5) / n), Vector3(width, top + 0.3, run / n), STONE_.lightened(0.06 if k % 2 == 0 else 0.0), turn)
	var c := ConvexPolygonShape3D.new()
	var low := -0.3
	var far := edge + run * (rise - low) / rise
	c.points = PackedVector3Array([Vector3(-width * 0.5, rise, edge), Vector3(width * 0.5, rise, edge), Vector3(-width * 0.5, low, far), Vector3(width * 0.5, low, far), Vector3(-width * 0.5, low, edge - 0.35), Vector3(width * 0.5, low, edge - 0.35), Vector3(-width * 0.5, rise, edge - 0.35), Vector3(width * 0.5, rise, edge - 0.35)])
	_shape(c, place)
	for s: float in [-1.0, 1.0]:
		var at_ := Vector3(s * (width * 0.5 + 0.17), (rise + wall) * 0.5 - 0.15, edge + run * 0.5)
		b.box(spin * at_, Vector3(0.34, rise + wall + 0.3, run), STONE_.darkened(0.08), turn)
		_box_solid(place * Transform3D(Basis(), at_), Vector3(0.34, rise + wall + 0.3, run))

## The heart of the village, finished: the great banyan and the stone circle
## under it (tools/art/village/banyan), set down whole.
func _square() -> void:
	var heart := (load("res://scenes/village/banyan/HeartOfTheVillage.tscn") as PackedScene).instantiate() as Node3D
	heart.name = "Square"
	heart.position = Vector3(float(_d.square[0]), float(_d.square[4]), -float(_d.square[1]))
	heart.add_to_group(NAV_GROUP, true)
	_top.add_child(heart)

func _model(parent: Node, n: String, place: Transform3D, file := "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n.to_pascal_case()
	m.mesh = load(MESHES + (file if file != "" else n) + ".res")
	m.transform = place
	parent.add_child(m, true)
	return m

## The finished cow shed, whole: thatch, manger, cows that can be fed and
## stroked, its water trough and heap of grass; and the finished cart and hay.
func _cows() -> void:
	var g := _group("CowYard")
	var x := float(_d.shed[0])
	var y := float(_d.shed[1])
	var base := Vector3(x, float(_d.shed[3]) + 0.03, -y)
	var turn := Basis(Vector3.UP, deg_to_rad(float(_d.shed[2])))
	var place := Transform3D(turn, base - turn * Vector3(6.1, 0, 15.4))
	_model(g, "goshala", place)
	_model(g, "goshala_roof", place)
	var goshala := (load("res://scenes/village/Goshala.tscn") as PackedScene).instantiate() as Node3D
	goshala.transform = place
	_top.add_child(goshala)
	for q: Array in [[3.98, 0.5, 15.4, 0.68, 1.4, 7.4], [7.82, 0.6, 15.4, 0.30, 2.0, 7.6], [6.2, 0.7, 11.8, 3.3, 1.8, 0.16], [6.2, 0.7, 19.0, 3.3, 1.8, 0.16], [1.5, 0.4, 18.3, 0.8, 1.0, 1.34]]:
		_box_solid(place * Transform3D(Basis(), Vector3(q[0], q[1], q[2])), Vector3(q[3], q[4], q[5]))
	_shape(_cylinder(0.55, 0.8), place * Transform3D(Basis(), Vector3(1.15, 0.3, 12.1)))
	_shape(_cylinder(0.28, 0.8), place * Transform3D(Basis(), Vector3(1.25, 0.3, 17.25)))
	for q: Array in _d.carts:                          # cut out of the mesh it shares with other things
		var m := MeshInstance3D.new()
		m.name = "Cart"
		m.mesh = _cut("square_things", Vector3(2.6, 0, -51.6), 3.9, -55.2)
		_keep(m.mesh, "cart.res")
		m.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[2]))), Vector3(q[0], at(q[0], q[1]) + 0.03, -float(q[1])))
		g.add_child(m)
		_box_solid(m.transform * Transform3D(Basis(Vector3.UP, 1.9), Vector3(0, 0.9, 0)), Vector3(1.9, 1.9, 2.5))
		_box_solid(m.transform * Transform3D(Basis(Vector3.UP, 1.9), Vector3(0, 0.4, 2.45)), Vector3(0.9, 1.0, 2.4))
	for q: Array in _d.hay:
		var k := float(q[2])
		_model(g, "straw", Transform3D(Basis().scaled(Vector3.ONE * k), Vector3(q[0], at(q[0], q[1]) - 0.02, -float(q[1])) - Vector3(-12.4, -0.05, -6.4) * k))
		_round_solid(q[0], q[1], 1.9 * k, 2.6)

func _cut(n: String, about: Vector3, within: float, not_before: float) -> ArrayMesh:
	var from := load(MESHES + n + ".res") as ArrayMesh
	var a := from.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var c := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
		if Vector2(c.x - about.x, c.z - about.z).length() < within and c.z > not_before:
			kept.append_array([idx[t], idx[t + 1], idx[t + 2]])
	for i in v.size():
		v[i] -= about
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = kept
	var whole := ArrayMesh.new()
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var tool := SurfaceTool.new()                      # drops the corners no triangle uses any more
	tool.create_from(whole, 0)
	tool.deindex()
	tool.index()
	var out := tool.commit()
	out.surface_set_material(0, from.surface_get_material(0))
	return out

## A country fence along a line of points (x, y): posts and two rails.
func _fence(b: Blocks, points: Array, tall := 1.0, apart := 1.6) -> void:
	for i in points.size() - 1:
		var p: Vector2 = points[i]
		var q: Vector2 = points[i + 1]
		var n := maxi(1, roundi(p.distance_to(q) / apart))
		for k in n:
			var a := p.lerp(q, float(k) / n)
			var c := p.lerp(q, float(k + 1) / n)
			var u := Vector3(a.x, at(a.x, a.y), -a.y)
			var v := Vector3(c.x, at(c.x, c.y), -c.y)
			for e: Vector3 in ([u, v] if k == n - 1 and i == points.size() - 2 else [u]):
				b.drum(e + Vector3(0, -0.2, 0), 0.06, 0.05, tall + 0.3, WOOD_, 6)
			for h: float in [0.45, 0.85]:
				b.rail(u + Vector3(0, h * tall, 0), v + Vector3(0, h * tall, 0), 0.075, Color("9a7142"))
			var mid := (u + v) * 0.5
			_box_solid(Transform3D(Basis(Vector3.UP, atan2(-(v.z - u.z), v.x - u.x)), mid + Vector3(0, 0.6, 0)), Vector3(u.distance_to(v), 1.6, 0.14))

## A wall of loose stones along a line of points (x, y), seen; solid when asked.
func _stones(b: Blocks, points: Array, tall: float, solid := true, foot := NAN) -> void:
	var k := 0
	for i in points.size() - 1:
		var p: Vector2 = points[i]
		var q: Vector2 = points[i + 1]
		var n := maxi(1, roundi(p.distance_to(q) / 0.55))
		var turn := atan2(q.y - p.y, q.x - p.x)
		for j in n:
			k += 1
			var c := p.lerp(q, (j + 0.5) / n)
			var r := fposmod(sin(k * 78.2 + p.x) * 437.5, 1.0)
			var z := foot if not is_nan(foot) else at(c.x, c.y)
			b.box(Vector3(c.x, z + tall * 0.5 - 0.2, -c.y), Vector3(0.52 + 0.12 * r, tall + 0.4 + 0.14 * r, 0.42 + 0.14 * r), STONE_.darkened(0.02 + 0.20 * r), turn + 0.25 * (r - 0.5))
		if solid:
			var m := p.lerp(q, 0.5)
			_box_solid(Transform3D(Basis(Vector3.UP, turn), Vector3(m.x, (foot if not is_nan(foot) else at(m.x, m.y)) + 0.4, -m.y)), Vector3(p.distance_to(q) + 0.1, tall + 1.4, 0.5))

func _cylinder(r: float, h: float) -> CylinderShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return c

func _props() -> void:
	var g := _group("Props")
	for p: Dictionary in _d.places:
		if str(p.id) in ["square", "cow_shed"]:
			continue
		var x := float(p.x)
		var y := float(p.y)
		var here := Vector3(x, float(p.z), -y)
		var b := Blocks.new()
		var made := true
		match str(p.id):
			"well":
				b.drum(Vector3(0, -0.2, 0), 1.25, 1.2, 1.05, STONE_, 16)
				b.drum(Vector3(0, 0.80, 0), 1.32, 1.32, 0.14, STONE_.lightened(0.1), 16)
				b.drum(Vector3(0, 0.90, 0), 0.95, 0.95, 0.05, Color("2c3a3a"), 16)
				for s: float in [-1.0, 1.0]:
					b.box(Vector3(s * 1.45, 1.3, 0), Vector3(0.18, 2.8, 0.18), WOOD_)
				b.box(Vector3(0, 2.6, 0), Vector3(3.5, 0.18, 0.18), WOOD_)
				b.drum(Vector3(0, 2.1, 0), 0.16, 0.16, 0.12, Color("5a3a22"), 10)
				b.box(Vector3(0, 1.6, 0), Vector3(0.03, 1.4, 0.03), Color("c9b07a"))
				for q: Array in [[-1.9, 0.9, 0.30], [-2.3, 0.3, 0.24], [1.95, 0.6, 0.28]]:
					b.drum(Vector3(q[0], 0, q[1]), q[2] * 0.7, q[2], q[2] * 1.4, Color("b8633c"), 9)
				_round_solid(x, y, 1.55, 2.0)
				_round_solid(x - 2.0, y - 0.6, 0.4, 1.0)
			"kiln":
				b.drum(Vector3.ZERO, 1.25, 1.15, 0.8, Color("a8653f"), 14)
				b.drum(Vector3(0, 0.8, 0), 1.15, 0.7, 0.7, Color("a8653f"), 14)
				b.drum(Vector3(0, 1.5, 0), 0.7, 0.28, 0.35, Color("99583a"), 14)
				b.box(Vector3(-0.85, 0.35, 0.85), Vector3(0.7, 0.7, 0.3), Color("2a1a12"), PI * -0.25)
				_round_solid(x, y, 1.35, 1.8)
				for k in 15:                              # pots drying in rows, and the mat beside them
					b.drum(Vector3(-4.0 + (k % 5) * 0.55, 0, 1.3 + (k / 5) * 0.55), 0.17, 0.20, 0.36, Color("b8633c").darkened(0.05 * (k % 3)), 8)
				b.box(Vector3(-5.6, 0.02, -0.6), Vector3(1.9, 0.04, 1.3), Color("d3b374"))
				b.drum(Vector3(-4.2, 0, -2.4), 0.30, 0.22, 0.20, Color("8f8170"), 12)      # the stone the wheel turns on, before the shed
				_round_solid(x - 4.2, y + 2.4, 0.42, 1.0)
			"play":
				for s: float in [-1.0, 1.0]:
					b.rail(Vector3(s * 1.5, -0.2, 0.7), Vector3(s * 1.4, 2.5, 0), 0.13, WOOD_)
					b.rail(Vector3(s * 1.5, -0.2, -0.7), Vector3(s * 1.4, 2.5, 0), 0.13, WOOD_)
					_round_solid(x + s * 1.45, y, 0.5, 2.0)
				b.rail(Vector3(-1.7, 2.5, 0), Vector3(1.7, 2.5, 0), 0.14, WOOD_)
				_swing(here)
				for k in 16:                              # the pattern drawn on the ground beside it
					var a := TAU * k / 16.0
					var o := Vector3(-5.2 + cos(a) * (0.95 if k % 2 == 0 else 0.55), 0.03, 2.4 + sin(a) * (0.95 if k % 2 == 0 else 0.55))
					b.box(o, Vector3(0.55 if k % 2 == 0 else 0.34, 0.02, 0.08), Color("f6f0e2"), -a)
			"garden":
				_garden(b, here)
			"ghat":                                       # broad steps going under the water, stones to wash on, a boat
				for k in 6:
					b.box(Vector3(0.6 + k * 0.62, _ghat(21.6 + k * 0.62, 20.6) - 0.25 - here.y, -0.25), Vector3(0.66, 0.5, 3.9), STONE_.lightened(0.05 * (k % 2)))
				for q: Array in [[21.4, 1.4445, 24.6, 0.0], [20.7, 1.25, 21.42, 0.5]]:      # what is stood on: down over the steps, and up onto the first
					var a_ := Vector3(q[0], q[1], here.z - 0.45 - float(q[3]))
					var b_ := Vector3(q[2], _ghat(q[2], 20.6), here.z - 0.45 - float(q[3]))
					var lean := Basis(Vector3.BACK, atan2(b_.y - a_.y, b_.x - a_.x))
					_box_solid(Transform3D(lean, (a_ + b_) * 0.5 - lean.y * 0.15), Vector3(a_.distance_to(b_), 0.3, 3.5 - float(q[3])))
				for q: Array in [[0.2, -3.0, 0.9], [2.0, -2.9, 0.7]]:
					b.box(Vector3(q[0], 0.22, q[1]), Vector3(q[2], 0.42, 0.6), STONE_.darkened(0.12), q[2])
			"threshing":                                  # a round of beaten earth, its post, and sheaves standing about it
				b.drum(Vector3(0, -0.25, 0), 4.0, 3.9, 0.30, Color("c9a16c"), 26)
				b.drum(Vector3(0, 0, 0), 0.12, 0.09, 1.9, WOOD_, 7)
				_round_solid(x, y, 0.2, 2.0)
				for k in 11:
					var a := TAU * k / 14.0 + 0.7
					var o := Vector3(cos(a) * 3.5, 0.05, sin(a) * 3.5)
					b.drum(o, 0.30, 0.13, 0.52, Color("d8b75e").darkened(0.05 * (k % 3)), 7)
					b.drum(o + Vector3(0, 0.52, 0), 0.13, 0.34, 0.40, Color("e2c46c").darkened(0.05 * (k % 3)), 7)
				b.drum(Vector3(0.9, 0.05, -0.8), 1.0, 0.0, 0.55, Color("dcb95c"), 12)
			"grain":                                      # two woven bins on stones, a straw cap on each
				for q: Array in [[0.0, 0.0, 1.0], [2.5, 0.7, 0.85]]:
					var k: float = q[2]
					var o := Vector3(q[0], 0, q[1])
					for e in 4:
						b.box(o + Basis(Vector3.UP, e * PI * 0.5 + 0.6) * Vector3(0.62 * k, 0.12, 0), Vector3(0.34, 0.5, 0.34), STONE_)
					b.drum(o + Vector3(0, 0.36, 0), 0.92 * k, 1.12 * k, 1.0 * k, Color("b08a55"), 16)
					b.drum(o + Vector3(0, 0.36 + 1.0 * k, 0), 1.12 * k, 0.95 * k, 0.8 * k, Color("a9824e"), 16)
					b.drum(o + Vector3(0, 0.30 + 1.8 * k, 0), 1.5 * k, 0.08, 1.2 * k, THATCHED, 16)
					_round_solid(x + q[0], y - q[1], 1.1 * k, 2.4)
			_:
				made = false
		if made:
			_put(g, "Place" + str(p.id).to_pascal_case(), b, Transform3D(Basis(), here))
	for s: Dictionary in _d.secrets:
		var b := Blocks.new()
		b.box(Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.5), Color("8a6ab0"))
		var here := Vector3(float(s.x), float(s.z), -float(s.y))
		_put(g, "Secret" + str(s.n), b, Transform3D(Basis(), here))
	for r: Dictionary in _d.bridges:
		var b := Blocks.new()
		var place := Transform3D(Basis(Vector3.UP, deg_to_rad(float(r.turn))), Vector3(float(r.x), float(r.z), -float(r.y)))
		var l := float(r.l)
		var w := float(r.w)
		const RISE := 0.5
		var arch := func(t: float) -> Vector3: return Vector3((t - 0.5) * l, RISE * (1.0 - (2.0 * t - 1.0) * (2.0 * t - 1.0)), 0)
		for k in 22:
			var p: Vector3 = arch.call(k / 22.0)
			var q: Vector3 = arch.call((k + 1) / 22.0)
			var turned := Transform3D(Basis(Vector3.BACK, atan2(q.y - p.y, q.x - p.x)), (p + q) * 0.5 - Vector3(0, 0.05, 0))
			b.face_box(turned, Vector3.ZERO, Vector3(p.distance_to(q) - 0.035, 0.11, w), Color("94683e").darkened(0.10 * fposmod(k * 0.37, 1.0)))
			if k % 2 == 0:
				var e: Vector3 = arch.call((k + 2) / 22.0)
				var under := Transform3D(Basis(Vector3.BACK, atan2(e.y - p.y, e.x - p.x)), (p + e) * 0.5)
				for s: float in [-1.0, 1.0]:
					b.face_box(under, Vector3(0, -0.2, s * w * 0.40), Vector3(p.distance_to(e) + 0.03, 0.22, 0.18), WOOD_)
					b.rail(p + Vector3(0, 0.88, s * w * 0.47), e + Vector3(0, 0.88, s * w * 0.47), 0.09, Color("9a7142"))
					b.box(p + Vector3(0, 0.42, s * w * 0.47), Vector3(0.09, 0.95, 0.09), WOOD_)
					_box_solid(place * under * Transform3D(Basis(), Vector3(0, 0.6, s * w * 0.47)), Vector3(p.distance_to(e), 1.2, 0.12))
				_box_solid(place * under * Transform3D(Basis(), Vector3(0, -0.10, 0)), Vector3(p.distance_to(e) + 0.02, 0.2, w))
		for s: float in [-1.0, 1.0]:                  # sloping ends, down into the path, so that nobody stops at the first plank
			var out := place.basis.x * s
			var top := place.origin + out * l * 0.5 + Vector3(0, 0.02, 0)
			var run := 0.8                              # far enough out to meet the ground at a gentle slope
			while run < 4.0 and top.y - at(top.x + out.x * run, -(top.z + out.z * run)) > run * 0.36 - 0.12:
				run += 0.1
			var foot := top + out * run - Vector3(0, run * 0.36, 0)
			var along := (foot - top).normalized() * s
			var slope := Transform3D(Basis(along, Vector3.UP, place.basis.z), (top + foot) * 0.5)
			slope.basis.y = place.basis.z.cross(along).normalized()
			slope.origin -= slope.basis.y * 0.06
			var length := top.distance_to(foot)
			var local := place.affine_inverse() * slope
			var n := roundi(length / 0.35)
			for k in n:
				b.face_box(local, Vector3((k + 0.5) * length / n - length * 0.5, 0, 0), Vector3(length / n - 0.03, 0.12, w), Color("94683e").darkened(0.05 * (k % 3)))
			_box_solid(slope, Vector3(length, 0.12, w))
		_put(g, str(r.name).to_pascal_case(), b, place)
	_small_things(g)

func _garden(b: Blocks, here: Vector3) -> void:
	for q: Dictionary in _d.beds:
		var w := float(q.w)
		var d := float(q.d)
		var place := Transform3D(Basis(Vector3.UP, deg_to_rad(float(q.turn))), Vector3(float(q.x), float(q.z), -float(q.y)) - here)
		b.box(place * Vector3(0, 0.05, 0), Vector3(w, 0.3, d), Color("6d4b30"), deg_to_rad(float(q.turn)))
		var rows := maxi(1, roundi(d / 0.75))
		for j in rows:
			for i in roundi(w / 0.6):
				var r := fposmod(sin(i * 12.9 + j * 78.2 + w) * 437.5, 1.0)
				b.drum(place * Vector3(-w * 0.5 + 0.3 + i * 0.6, 0.18, (j + 0.5 - rows * 0.5) * 0.75), 0.10, 0.26 + 0.08 * r, 0.26 + 0.14 * r, Color("5f9038").lightened(0.16 * r), 7)
		if q.climb:                                  # a frame for beans and gourds
			for i in 4:
				for s: float in [-1.0, 1.0]:
					b.rail(place * Vector3(-w * 0.5 + 0.3 + i * (w - 0.6) / 3.0, 0, s * d * 0.42), place * Vector3(-w * 0.5 + 0.3 + i * (w - 0.6) / 3.0, 1.9, s * d * 0.12), 0.06, Color("9a7142"))
			for s: float in [-1.0, 1.0]:
				b.rail(place * Vector3(-w * 0.5, 1.88, s * d * 0.12), place * Vector3(w * 0.5, 1.88, s * d * 0.12), 0.06, Color("9a7142"))
				for k in 16:
					var r := fposmod(sin(k * 45.1 + s) * 437.5, 1.0)
					b.box(place * Vector3(-w * 0.5 + 0.3 + k * (w - 0.6) / 15.0, 0.7 + r * 0.9, s * d * (0.32 - 0.12 * r)), Vector3(0.42, 0.42, 0.18), Color("5b8a36").lightened(0.14 * r), r)
			_box_solid(Transform3D(place.basis, place.origin + here + Vector3(0, 0.9, 0)), Vector3(w, 1.8, 0.5))

func _line(points: Array) -> Array:
	return points.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))

## What makes the place lived in, still as blocks; where each thing stands is in the map.
func _small_things(g: Node3D) -> void:
	var b := Blocks.new()
	var put := func(q: Array) -> Vector3: return Vector3(q[0], at(q[0], q[1]), -float(q[1]))
	for q: Array in _d.washing:
		var u: Vector3 = put.call(q[0])
		var v: Vector3 = put.call(q[1])
		for e: Vector3 in [u, v]:
			b.drum(e + Vector3(0, -0.2, 0), 0.06, 0.05, 2.2, WOOD_, 6)
			_round_solid(e.x, -e.z, 0.15, 2.0)
		b.rail(u + Vector3(0, 1.9, 0), v + Vector3(0, 1.9, 0), 0.025, Color("d8c79a"))
		var turn := atan2(-(v.z - u.z), v.x - u.x)
		for k in 4:
			b.box(u.lerp(v, 0.16 + k * 0.22) + Vector3(0, 1.42, 0), Vector3(0.66, 0.92 - 0.12 * (k % 2), 0.03), [Color("f3ead8"), Color("b5473a"), Color("e9dcc0"), Color("d59a35")][k], turn)
	for q: Array in _d.firewood:
		var o: Vector3 = put.call(q)
		for r in 3:
			for k in 5 - r:
				b.box(o + Vector3((k - (4 - r) * 0.5) * 0.24, 0.12 + r * 0.21, 0), Vector3(0.2, 0.2, 1.1), Color("8a5f38").darkened(0.14 * fposmod(k * 0.61 + r * 0.3, 1.0)))
		_box_solid(Transform3D(Basis(), o + Vector3(0, 0.4, 0)), Vector3(1.2, 1.0, 1.1))
	for q: Array in _d.pots:
		var o: Vector3 = put.call(q)
		b.drum(o, q[2] * 0.62, q[2], q[2] * 0.9, Color("b8633c"), 9)
		b.drum(o + Vector3(0, q[2] * 0.9, 0), q[2], q[2] * 0.55, q[2] * 0.6, Color("ad5b36"), 9)
		_round_solid(q[0], q[1], float(q[2]) + 0.05, 1.0)
	for q: Array in _d.mats:
		for k in 2:
			var o: Vector3 = put.call([float(q[0]) + k * 1.2, q[1]])
			b.box(o + Vector3(0, 0.04, 0), Vector3(1.0, 0.05, 1.3), Color("cda766"), q[2])
			b.box(o + Vector3(0, 0.07, 0), Vector3(0.8, 0.03, 1.1), [Color("b5473a"), Color("d9b45a")][k], q[2])
	_put(g, "SmallThings", b, Transform3D())
	var w := Blocks.new()
	for q: Array in _d.walls:
		_stones(w, _line(q[0]), q[1])
	_put(g, "StoneWalls", w, Transform3D())
	var f := Blocks.new()
	for q: Array in _d.fences:
		_fence(f, _line(q[0]), q[1], q[2])
	_put(g, "Fences", f, Transform3D())
	var steps := Blocks.new()                          # flat stones let into the paths
	for q: Array in _d.slabs:
		var line := _line(q[0])
		for k in int(q[1]):
			var c: Vector2 = (line[0] as Vector2).lerp(line[1], (k + 0.5) / float(q[1]))
			var dir: Vector2 = (line[1] - line[0]).normalized()
			steps.box(Vector3(c.x, at(c.x, c.y), -c.y), Vector3(1.9, 0.14, 0.46), STONE_.lightened(0.10 * fposmod(k * 0.43, 1.0)), atan2(dir.y, dir.x) - PI * 0.5)
	_put(g, "StoneSteps", steps, Transform3D())

## Boulders: three shapes, set down at every size.
func _rocks() -> void:
	var g := _group("Rocks")
	for shape in 3:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 14
		ball.rings = 8
		var noise := FastNoiseLite.new()
		noise.seed = 7 + shape * 5
		noise.frequency = 0.55
		var tool := SurfaceTool.new()
		tool.create_from(ball, 0)
		var a := tool.commit_to_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(0)
		for i in idx:
			var p := v[i]
			var r := 1.0 + 0.42 * noise.get_noise_3dv(p * 1.6) + 0.16 * noise.get_noise_3dv(p * 4.0 + Vector3.ONE * 9.0)
			var q := Vector3(p.x * r, p.y * r * 0.86, p.z * r * 0.92)
			tool.set_color(Color("8e8576").lerp(Color("6f6a5e"), clampf(0.5 - q.y * 0.6, 0.0, 1.0)).lerp(Color("7c8a55"), clampf((q.y - 0.55) * 1.3, 0.0, 0.55)))
			tool.add_vertex(q)
		tool.index()
		tool.generate_normals()
		var mesh := tool.commit()
		mesh.surface_set_material(0, _block)
		mesh = _lighter(mesh)
		_keep(mesh, "boulder_%d.res" % shape)
		var cells := {}                              # by neighbourhoods: those behind one's back are not drawn
		for i in (_d.rocks as Array).size():
			if i % 3 == shape:
				var c := Vector2i(floori(float(_d.rocks[i][0]) / 22.0), floori(float(_d.rocks[i][1]) / 22.0))
				if not cells.has(c):
					cells[c] = []
				(cells[c] as Array).append(_d.rocks[i])
		for c: Vector2i in cells:
			_boulders(g, mesh, cells[c], "boulders_%d_%d_%d" % [shape, c.x, c.y])
	# stones in and along the stream
	var small := MultiMesh.new()
	small.transform_format = MultiMesh.TRANSFORM_3D
	small.mesh = load(TO + "boulder_0.res")
	var places := []
	var line: Array = _d.stream
	for i in range(18, line.size() - 6):
		var o: Dictionary = line[i]
		var n: Dictionary = line[i + 1]
		var side := Vector2(float(n.x) - float(o.x), float(n.y) - float(o.y)).normalized().orthogonal()
		for k in 2:
			var r := fposmod(sin(i * 12.9 + k * 78.2) * 437.5, 1.0)
			var r2 := fposmod(sin(i * 39.3 + k * 11.7) * 437.5, 1.0)
			if r > 0.62:
				continue
			var off := (1.35 + 0.9 * r2) * (1.0 if k == 0 else -1.0)
			var c := Vector2(float(o.x), float(o.y)) + side * off
			if absf(c.y - float(_d.bridges[0].y)) > 1.6:
				places.append(Transform3D(Basis(Vector3.UP, r * 6.0).scaled(Vector3.ONE * (0.22 + 0.38 * r2)), Vector3(c.x, at(c.x, c.y) + 0.05, -c.y)))
	small.instance_count = places.size()
	for i in places.size():
		small.set_instance_transform(i, places[i])
	_keep(small, "stream_stones.res")
	var node := MultiMeshInstance3D.new()
	node.name = "StreamStones"
	node.multimesh = small
	node.visibility_range_end = 45.0
	g.add_child(node)

func _boulders(g: Node, mesh: Mesh, mine: Array, called: String) -> void:
	var origin := Vector3(mine[0][0], mine[0][3], -float(mine[0][1]))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = mine.size()
	for i in mine.size():
		var q: Array = mine[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(q[0]) * 2.1).scaled(Vector3(1.0, 0.85 + 0.35 * fposmod(float(q[1]) * 0.37, 1.0), 1.0) * float(q[2])), Vector3(q[0], float(q[3]) + float(q[2]) * 0.30, -float(q[1])) - origin))
		_round_solid(q[0], q[1], float(q[2]) * 0.96, float(q[2]) * 1.4 + 1.6)
	_keep(mm, called + ".res")
	var node := MultiMeshInstance3D.new()
	node.name = called.to_pascal_case()
	node.multimesh = mm
	node.position = origin
	g.add_child(node)

## The same shape with lighter versions of itself inside, for farther off.
func _lighter(mesh: ArrayMesh) -> ArrayMesh:
	var work := ImporterMesh.from_mesh(mesh)
	work.generate_lods(35.0, -1.0, [])
	return work.get_mesh()

## A leafy shape with fewer and larger leaves (one in `of`, `grown` times as large),
## its stems as they are: for far off, and for the shadow it throws.
func _thinned(from: ArrayMesh, of: int, grown: float) -> ArrayMesh:
	var a := from.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if order.is_empty():
		order = PackedInt32Array(range(points.size()))
	var leaf := PackedInt32Array()                       # which leaf a corner belongs to: corners that share a face
	leaf.resize(points.size())
	for i in points.size():
		leaf[i] = i
	var root_of := func(i: int) -> int:
		while leaf[i] != i:
			i = leaf[i]
		return i
	for t in range(0, order.size(), 3):
		var r: int = root_of.call(order[t])
		leaf[root_of.call(order[t + 1])] = r
		leaf[root_of.call(order[t + 2])] = r
	var middle := {}
	var many := {}
	for i in points.size():
		var r: int = root_of.call(i)
		middle[r] = middle.get(r, Vector3.ZERO) + points[i]
		many[r] = int(many.get(r, 0)) + 1
	var stays := {}
	var n := 0
	for r: int in middle:
		if uv[r].x <= 9.5:
			stays[r] = 1.0                               # wood
		else:
			n += 1
			if n % of == 0:
				stays[r] = grown
	var out := PackedInt32Array()
	for t in range(0, order.size(), 3):
		if stays.has(root_of.call(order[t])):
			out.append_array([order[t], order[t + 1], order[t + 2]])
	for i in points.size():
		var r: int = root_of.call(i)
		if stays.has(r) and float(stays[r]) != 1.0:
			var m: Vector3 = middle[r] / float(many[r])
			points[i] = m + (points[i] - m) * grown
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_INDEX] = out
	var tool := SurfaceTool.new()                        # without the corners nobody uses any more
	tool.create_from_arrays(a)
	tool.deindex()
	tool.index()
	tool.set_material(from.surface_get_material(0))
	return tool.commit()

## The finished trees, one by one: whole when near, light when far, as in the village.
const NEAR_TREE := 15.0

func _trees() -> void:
	var g := _group("Trees")
	for n: String in ["tree_mid", "neem_far"]:
		_keep(_in_flower(n), n + "_pink.res")
	var together := {}
	for t: Dictionary in _d.trees:
		var kind := str(t.kind)
		var i := 0
		for p: Array in t.at:
			i += 1
			var r := fposmod(sin(float(p[0]) * 12.9) * 43.7, 1.0)
			var s := {"tree": 0.95 + 0.35 * r, "flowering": 0.95, "coconut": 1.0 + 0.2 * r, "banana": 0.85 + 0.35 * r, "palmyra": 0.85 + 0.25 * r}[kind] as float
			var place := Transform3D(Basis(Vector3.UP, r * TAU).scaled(Vector3.ONE * s), Vector3(p[0], float(p[2]) - 0.08, -float(p[1])))
			if kind in ["coconut", "banana", "palmyra"]:
				var c := Vector2i(floori(float(p[0]) / 26.0), floori(float(p[1]) / 26.0))
				var key := "%s_%d_%d" % [kind, c.x, c.y]
				if not together.has(key):
					together[key] = []
				(together[key] as Array).append(place)
			else:
				for far in [false, true]:
					var m := MeshInstance3D.new()
					m.name = "%s%d%s" % [kind.to_pascal_case(), i, "Far" if far else ""]
					var file: String = "neem_far" if far else "tree_mid"
					m.mesh = load(TO + file + "_pink.res" if kind == "flowering" else MESHES + file + ".res")
					m.transform = place
					if far:
						m.visibility_range_begin = NEAR_TREE
					else:
						m.visibility_range_end = NEAR_TREE
						m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					g.add_child(m)
				var shade := _model(g, "%sShade%d" % [kind, i], place, "neem_far")
				shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				shade.visibility_range_end = NEAR_TREE
			_round_solid(p[0], p[1], 0.55 if kind == "banana" else 0.34, 3.4)
	for key: String in together:                     # those that need no second, lighter shape are drawn a grove at a time
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = load(MESHES + key.get_slice("_", 0) + ".res")
		mm.instance_count = (together[key] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, together[key][i])
		_keep(mm, "grove_%s.res" % key)
		var node := MultiMeshInstance3D.new()
		node.name = key.to_pascal_case()
		node.multimesh = mm
		g.add_child(node)

## The same tree with its leaves turned to blossom.
func _in_flower(n: String) -> ArrayMesh:
	var from := load(MESHES + n + ".res") as ArrayMesh
	var a := from.surface_get_arrays(0)
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in c.size():
		if uv[i].x > 9.5:
			var l := c[i].get_luminance()
			c[i] = Color(minf(0.62 + l * 0.66, 1.0), 0.30 + l * 0.66, 0.38 + l * 0.66, c[i].a)
	a[Mesh.ARRAY_COLOR] = c
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, from.surface_get_material(0))
	return out

## Grass, reeds, rice, bushes and the forest round the village.
const SPREAD := {"grass": [8.0, 24.0], "reed": [8.0, 40.0], "paddy": [8.0, 34.0], "marigold": [12.0, 26.0], "neem_far": [18.0, 0.0], "shrub_green": [10.0, 27.0], "shrub_pink": [10.0, 27.0], "shrub_yellow": [10.0, 27.0], "shrub_red": [10.0, 27.0]}

## Beyond this the forest's trees are drawn with fewer, larger leaves (m).
const THIN_BEYOND := 42.0

func _planted() -> void:
	var g := _group("Planted")
	var thin := {}
	for n: String in _d.scatter:
		if n.begins_with("shrub"):                   # every bush is of one shape: the flowers need no shadow
			thin[n] = _thinned(load(MESHES + "shrub_green.res"), 5, 2.0)
			_keep(thin[n], "shrub_thin.res")
		elif n == "neem_far":
			thin[n] = _thinned(load(MESHES + n + ".res"), 3, 1.65)
			_keep(thin[n], n + "_thin.res")
		if thin.has(n):
			print("BLOCKOUT %s: %d, thinned %d" % [n, (load(MESHES + n + ".res") as Mesh).get_faces().size() / 3, (thin[n] as Mesh).get_faces().size() / 3])
	for n: String in _d.scatter:
		var size: float = SPREAD[n][0]
		var cells := {}
		for q: Array in _d.scatter[n]:
			if Vector2(float(q[0]) - SEED_AT.x, -float(q[1]) - SEED_AT.y).length() < 0.80:      # the Keeper's seed has its bed to itself
				continue
			if n == "paddy" and Rect2(RICE_FROM.x - 0.9, RICE_FROM.y - 0.7, 7.2, 5.4).has_point(Vector2(float(q[0]), -float(q[1]))):      # Ravi's strips are planted by hand
				continue
			if n in ["grass", "marigold"] and Vector2(float(q[0]), -float(q[1])).distance_to(Vector2(_pattern_place().origin.x, _pattern_place().origin.z)) < 1.9:
				continue
			var c := Vector2i(floori(float(q[0]) / size), floori(float(q[1]) / size))
			if not cells.has(c):
				cells[c] = []
			(cells[c] as Array).append(q)
		for c: Vector2i in cells:
			if n in ["grass", "reed", "paddy", "marigold"]:        # mixed, so the settings may leave some of them out anywhere
				(cells[c] as Array).sort_custom(func(a: Array, b: Array) -> bool: return fposmod(sin(float(a[0]) * 91.7 + float(a[1]) * 47.3) * 4375.0, 1.0) < fposmod(sin(float(b[0]) * 91.7 + float(b[1]) * 47.3) * 4375.0, 1.0))
			var origin := Vector3((c.x + 0.5) * size, 0.0, -(c.y + 0.5) * size)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = load(MESHES + n + ".res")
			mm.instance_count = (cells[c] as Array).size()
			for i in mm.instance_count:
				var q: Array = cells[c][i]
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * float(q[4])), Vector3(q[0], q[2], -float(q[1])) - origin))
				if n.begins_with("shrub") and float(q[4]) > 1.0 and absf(q[0]) < float(_d.half[0]) and absf(q[1]) < float(_d.half[1]):
					_round_solid(q[0], q[1], 0.36 * float(q[4]), 1.6)
			_keep(mm, "%s_%d_%d.res" % [n, c.x, c.y])
			var node := MultiMeshInstance3D.new()
			node.name = "%s_%d_%d" % [n.to_pascal_case(), c.x, c.y]
			node.multimesh = mm
			node.position = origin
			if float(SPREAD[n][1]) > 0.0:
				node.visibility_range_end = float(SPREAD[n][1]) + size * 0.7
			if n in ["grass", "reed", "paddy", "marigold"] or n == "neem_far":
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(node)
			if thin.has(n):
				var light := mm.duplicate() as MultiMesh
				light.mesh = thin[n]
				_keep(light, "%s_%d_%d_thin.res" % [n, c.x, c.y])
				var other := MultiMeshInstance3D.new()
				other.name = "%sThin_%d_%d" % [n.to_pascal_case(), c.x, c.y]
				other.multimesh = light
				other.position = origin
				if n == "neem_far":
					node.visibility_range_end = THIN_BEYOND
					other.visibility_range_begin = THIN_BEYOND
					other.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				else:                                    # a bush throws the shadow of a simpler bush
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					other.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					other.visibility_range_end = node.visibility_range_end
				g.add_child(other)

func _water() -> void:
	var g := _group("Water")
	var material := load(TO + "water.tres")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w: Array in _d.waters:                       # a sheet a little wider than the water: the shore is where the ground rises through it
		var c := Vector3(float(w[0]), float(_d.water), -float(w[1]))
		var turn := deg_to_rad(float(w[4]))
		for i in 72:
			for q: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 72), Vector2.from_angle(TAU * (i + 1) / 72)]:
				var o := Vector2(q.x * (float(w[2]) + 3.0), -q.y * (float(w[3]) + 3.0)).rotated(turn)
				tool.set_normal(Vector3.UP)
				tool.add_vertex(c + Vector3(o.x, 0, -o.y))
	tool.index()
	var mesh := tool.commit()
	mesh.surface_set_material(0, material)
	_keep(mesh, "pond.res")
	var pond := MeshInstance3D.new()
	pond.name = "Pond"
	pond.mesh = mesh
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(pond)
	for q: Array in [[1.6, -39.0, 1.25, 0.0], [-1.4, -50.0, 1.35, 2.0], [23.6, -26.6, 1.1, 1.0]]:
		_model(g, "lotus", Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3(q[2], 1.0, q[2])), Vector3(q[0], float(_d.water) + 0.29, -float(q[1]))) * Transform3D(Basis(), Vector3(-8.7, 0, -6.4)))
	var s: Array = _d.stream
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in s.size():
		var a: Dictionary = s[maxi(i - 1, 0)]
		var b: Dictionary = s[mini(i + 1, s.size() - 1)]
		var along := Vector2(float(b.x) - float(a.x), float(b.y) - float(a.y)).normalized()
		for side: float in [-1.0, 1.0]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(float(s[i].x) - along.y * side * 1.9, maxf(float(s[i].z), float(_d.water) + 0.01), -(float(s[i].y) + along.x * side * 1.9)))
	for i in s.size() - 1:
		for k in [0, 1, 2, 1, 3, 2]:
			tool.add_index(i * 2 + k)
	mesh = tool.commit()
	mesh.surface_set_material(0, material)
	_keep(mesh, "stream.res")
	var stream := MeshInstance3D.new()
	stream.name = "Stream"
	stream.mesh = mesh
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(stream)
	var fall := Blocks.new()                         # the falls: pale strands over each drop, and foam below
	for q: Dictionary in _d.falls:
		var u := Vector3(q.a[0], float(q.a[2]) + 0.36, -float(q.a[1]))
		var v := Vector3(q.b[0], float(q.b[2]) + 0.30, -float(q.b[1]))
		var along := Vector3(v.x - u.x, 0, v.z - u.z).normalized()
		var side := along.cross(Vector3.UP)
		for k in 14:
			var r := fposmod(sin(k * 12.9 + u.x) * 437.5, 1.0)
			var o := side * (k - 6.5) * 0.27
			var lip := u + o + along * (0.35 + 0.15 * r)
			fall.rail(u + o - along * 0.8 + Vector3(0, 0.02, 0), lip, 0.22, Color("d6ecee"))
			fall.rail(lip, Vector3(lip.x, 0, lip.z) + along * (0.35 + 0.2 * r) + Vector3(0, v.y, 0), 0.25, Color("eef7f6") if k % 2 == 0 else Color("cfe6ea"))
			fall.drum(Vector3(lip.x, v.y - 0.05, lip.z) + along * (0.5 + 0.7 * r), 0.34, 0.12, 0.24, Color("f4faf8"), 7)
	_put(g, "Fall", fall, Transform3D())
	for line: Array in _d.shores:                    # not for walking into: low walls where it gets deep
		for i in line.size() - 1:
			var u := Vector2(line[i][0], line[i][1])
			var v := Vector2(line[i + 1][0], line[i + 1][1])
			var m := u.lerp(v, 0.5)
			if absf(m.x) < float(_d.half[0]) + 1.0 and absf(m.y) < float(_d.half[1]) + 1.0:
				_box_solid(Transform3D(Basis(Vector3.UP, atan2(v.y - u.y, v.x - u.x)), Vector3(m.x, 0.6, -m.y)), Vector3(u.distance_to(v) + 0.1, 2.4, 0.3))

## The edge of the slice: the forest is what is seen, a wall is what stops.

## The last garland: as it is carried, and lying round the great trunk in one
## of three places; at the foot, small clay lamps that are lit for it.
const GARLAND_COLUMN := {"jasmine": 0, "marigold": 1, "mixed": 2}
const GARLAND_SHEET := 8

func _last_garland() -> void:
	var g := _top.get_node("Welcome")
	var thread := Node3D.new()
	thread.name = "Garland"
	thread.set_script(load("res://scripts/village/blockout_garland.gd"))
	g.add_child(thread)
	var kinds := ["jasmine", "marigold", "mixed"]
	var skin := (load("res://assets/village/library/library.tres") as ShaderMaterial).duplicate() as ShaderMaterial      # the library's own, but it never gives way: it is held right before the player
	skin.set_shader_parameter("reveal_radius", 0.0)
	skin.set_shader_parameter("reveal_height", -20.0)
	_keep(skin, "garland.tres")
	var carried: Array[Mesh] = []
	var loop := PackedVector3Array()                 # between the two hands, and an end hanging outside each
	for i in 6:
		loop.append(Vector3(-0.20 - 0.015 * (5 - i), -0.36 + 0.36 * i / 5.0, 0.02))
	for i in range(1, 14):
		var t := i / 14.0
		loop.append(Vector3(lerpf(-0.20, 0.20, t), -0.36 * sin(PI * t) ** 0.8, 0.02 + 0.05 * sin(PI * t)))
	for i in 6:
		loop.append(Vector3(0.20 + 0.015 * i, -0.36 * i / 5.0, 0.02))
	for k: String in kinds:
		var mesh := _garland_rope(loop, 0.042, k, 7)
		_keep(mesh, "garland_carried_%s.res" % k)
		carried.append(mesh)
	var x := float(_d.square[0])
	var top := float(_d.square[4]) + float(_d.square[3])
	var middle := Vector3(x, top, -float(_d.square[1]))
	top += 0.55                                      # the top of the Keeper's stone, whose back lies against the roots
	middle.y = top
	var places: Array[Node3D] = []
	var hangs := Node3D.new()
	hangs.name = "AtTheRoots"
	thread.add_child(hangs)
	for place: Array in [[-0.42, 3.72, 0.10, 0.0], [-0.98, 3.80, -0.35, 0.0], [-0.70, 3.66, 0.5, 0.075]]:      # aside, ahead, turned, lifted: each a closed string laid down round
		var path := PackedVector3Array()
		for i in 33:
			var a := TAU * i / 32.0
			var r := 1.0 + 0.07 * sin(a * 3.0 + float(place[2]) * 9.0)
			var there := Vector3(cos(a) * 0.255 * r, 0.0, sin(a) * 0.165 * r).rotated(Vector3.UP, float(place[2]))
			path.append(middle + Vector3(float(place[0]), 0.040 + float(place[3]), float(place[1])) + there)
		var one := Node3D.new()
		one.name = "Place%d" % (places.size() + 1)
		hangs.add_child(one)
		places.append(one)
		for k: String in kinds:
			var m := MeshInstance3D.new()
			m.name = k.capitalize()
			m.mesh = _garland_rope(path, 0.040, k, 7)
			_keep(m.mesh, "garland_tree_%d_%s.res" % [places.size(), k])
			m.visibility_range_end = 30.0
			m.visible = false
			one.add_child(m)
	var clay := Blocks.new()
	var flames: Array[Node3D] = []
	for i in 9:
		var a := (i - 4) * 0.27
		var at_ := middle + Vector3(sin(a), 0.055 if absf(a) < 0.30 else 0.005, cos(a) * 1.0) * Vector3(4.16, 1, 4.16)
		clay.drum(at_, 0.06, 0.115, 0.055, Color("b5623a"), 9)
		clay.drum(at_ + Vector3(0, 0.05, 0), 0.10, 0.09, 0.004, Color("4a2a14"), 9)
		var f := MeshInstance3D.new()
		f.name = "Flame%d" % (i + 1)
		_burns(f, 0.14)
		f.position = at_ + Vector3(0, 0.050, 0)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visibility_range_end = 45.0
		f.visible = false
		thread.add_child(f)
		flames.append(f)
	_put(thread, "SmallLamps", clay, Transform3D()).visible = false      # put there for the first garland
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.position = middle + Vector3(0, 0.70, 4.2)
	glow.light_color = Color(1.0, 0.62, 0.28)
	glow.omni_range = 5.5
	glow.light_energy = 0.0
	glow.set_meta(&"full", 1.5)
	thread.add_child(glow)
	var foot := Area3D.new()
	foot.name = "TheTree"
	foot.collision_layer = PhysicsLayers.INTERACTABLES
	foot.collision_mask = NOTHING
	foot.set_script(load("res://scripts/village/blockout_tree.gd"))
	foot.position = middle + Vector3(0.0, 0, 3.55)
	foot.set_meta(&"prompt_anchor", Vector3(-0.45, 0.62, 0.05))
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.8
	ball.position.y = 0.6
	foot.add_child(ball)
	var words := Node.new()
	words.name = "Words"
	words.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	words.set("words", "Offer the garland")
	words.set("height", 1.75)
	foot.add_child(words)
	thread.add_child(foot)
	foot.set("garland", thread)
	thread.set("host", g.get_node("Malli"))
	thread.set("tree", foot)
	thread.set("carried", carried)
	thread.set("places", places)
	thread.set("flames", flames)
	thread.set("glow", glow)
	thread.set("lamps", thread.get_node("SmallLamps"))
	thread.set("lap", g.get_node("Malli/Visual/Lap"))

## Flowers on a string along `path`: a round rope in the library's own material.
func _garland_rope(path: PackedVector3Array, r: float, kind: String, sides: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := (float(GARLAND_COLUMN[kind]) * 128.0 + 2.0) / 512.0
	var wide := 124.0 / 512.0
	var run := 0.0
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3(0.12, 0.2, 1.0)).normalized()
		var up := side.cross(along).normalized()
		if i > 0:
			run += path[i].distance_to(path[i - 1])
		var thick := r * (0.55 if i == 0 or i == path.size() - 1 else 1.0 + 0.07 * sin(i * 2.1))
		for j in sides + 1:
			var a := TAU * j / sides
			var out_ := side * cos(a) + up * sin(a)
			var shade := clampf(0.98 + 0.20 * out_.y, 0.7, 1.2) * 0.75
			tool.set_color(Color(shade, shade, shade, GARLAND_SHEET / 255.0))
			tool.set_normal(out_)
			tool.set_uv(Vector2(left + wide * absf(j * 2.0 / sides - 1.0), 0.02 + 0.96 * pingpong(run / (r * 14.0), 1.0)))
			tool.add_vertex(path[i] + out_ * thick)
	for i in path.size() - 1:
		for j in sides:
			var o := i * (sides + 1) + j
			for q: int in [0, sides + 1, 1, 1, sides + 1, sides + 2]:
				tool.add_index(o + q)
	var mesh := tool.commit()
	mesh.surface_set_material(0, load(TO + "garland.tres"))
	return mesh

## What can be picked (founder, 27 December 2026: the bag shows what one has
## gathered). Flowers from the bushes that stand by a path, one bush in each
## neighbourhood; and small things of their own lying about: leaves, a feather,
## stones, rice, a coconut, a lotus by the washing steps.
const PATHS_ARE := [1, 5, 11]
const APART := 13.0

func _gathering() -> void:
	var g := _group("Gather")
	for bush: Array in [["shrub_yellow", "marigold", "f2b02a", 6], ["shrub_pink", "rose", "ee7fa8", 6], ["shrub_red", "hibiscus", "d8352a", 5]]:
		var good := []
		for q: Array in _d.scatter[bush[0]]:
			if float(q[4]) > 0.8 and absf(q[0]) < float(_d.half[0]) - 4.0 and absf(q[1]) < float(_d.half[1]) - 4.0 and _by_a_path(q[0], q[1], 1.9):
				good.append(Vector4(q[0], q[1], q[2], q[4]))
		var taken: Array[Vector4] = []
		var from := Vector4(14.4, -46.0, 0, 0)
		while taken.size() < int(bush[3]) and not good.is_empty():     # the next is the nearest that is still far enough from the others
			good.sort_custom(func(a: Vector4, b: Vector4) -> bool: return Vector2(a.x, a.y).distance_to(Vector2(from.x, from.y)) < Vector2(b.x, b.y).distance_to(Vector2(from.x, from.y)))
			var next: Vector4 = good.pop_front()
			if taken.all(func(t: Vector4) -> bool: return Vector2(t.x, t.y).distance_to(Vector2(next.x, next.y)) > APART):
				taken.append(next)
		for t in taken:
			_pickable(g, bush[1], Vector3(t.x, t.z, -t.y), 0.92 * t.w, Color(str(bush[2])), 90.0)
		print("BLOCKOUT %s bushes to pick from: %d" % [bush[1], taken.size()])
	var shop := _shop_place()
	_pickable(g, "jasmine", shop * Vector3(-2.75, -0.05, 1.95), 1.62, Color("fbf6e6"), 90.0)
	var made := {}
	for it: Array in [["lotus", 22.9, -24.7, 0.0], ["banyan_leaf", -7.5, 3.0, 1.0], ["banyan_leaf", 8.2, 12.5, 4.0], ["banyan_leaf", -3.4, 17.6, 2.2], ["mango_leaf", 4.0, 30.6, 0.6], ["mango_leaf", 23.4, 21.6, 2.0], ["mango_leaf", -19.4, 22.0, 3.4],
			["stream_stone", 36.0, 18.6, 0.0], ["stream_stone", 40.4, 22.0, 1.3], ["stream_stone", 45.0, 45.4, 2.0], ["feather", -9.6, 50.0, 0.7], ["feather", 32.0, 47.4, 2.4], ["rice_ear", -28.4, 23.4, 0.4], ["rice_ear", -9.0, -14.8, 2.6], ["rice_ear", -33.6, 27.6, 1.8],
			["coconut", 13.0, -47.4, 0.0], ["coconut", 16.0, -39.6, 1.0], ["coconut", -14.6, -13.0, 2.0]]:
		var what: String = it[0]
		if not made.has(what):
			var b := Blocks.new()
			_thing(b, what)
			made[what] = b.mesh(_block)
			_keep(made[what], "pick_%s.res" % what)
		var y := float(_d.water) + 0.03 if what == "lotus" else float(_d.square[4]) + float(_d.square[3]) + 0.02 if what == "banyan_leaf" else at(it[1], it[2]) + 0.02
		var m := MeshInstance3D.new()
		m.name = "%s%d" % [what.to_pascal_case(), g.get_child_count()]
		m.mesh = made[what]
		m.transform = Transform3D(Basis(Vector3.UP, float(it[3])), Vector3(it[1], y, -float(it[2])))
		m.visibility_range_end = 26.0
		g.add_child(m)
		var a := _pickable(g, what, m.position + Vector3(0, 0, 0), 0.55, Color({"lotus": "f8bccb", "banyan_leaf": "c98a34", "mango_leaf": "5f9a3a", "stream_stone": "b9b4a8", "feather": "2f8f86", "rice_ear": "e0b64e", "coconut": "8fae4f"}[what]), 240.0)
		a.set("lies", m)

func _by_a_path(x: float, y: float, within: float) -> bool:
	for i in 16:
		var p := Vector2(x, y) + Vector2.from_angle(TAU * i / 16) * within
		var ix := int(round((p.x + float(_d.half[0]) + float(_d.edge)) / float(_d.step)))
		var iy := int(round((p.y + float(_d.half[1]) + float(_d.edge)) / float(_d.step)))
		if _k[iy * int(_d.nx) + ix] in PATHS_ARE:
			return true
	return false

func _pickable(parent: Node, what: String, place: Vector3, tag: float, petals: Color, again: float) -> Area3D:
	var a := Area3D.new()
	a.name = "Pick%s%d" % [what.to_pascal_case(), parent.get_child_count()]
	a.collision_layer = PhysicsLayers.INTERACTABLES
	a.collision_mask = NOTHING
	a.set_script(load("res://scripts/village/blockout_gather.gd"))
	a.position = place
	a.set("what", what)
	a.set("place", _nearest_place(place))
	a.set("petals", petals)
	a.set("again", again)
	a.set_meta(&"prompt_anchor", Vector3(0, tag, 0))
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.6
	ball.position.y = 0.5
	a.add_child(ball)
	var words := Node.new()
	words.name = "Words"
	words.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	words.set("words", "%s %s" % ["Take" if what in ["stream_stone", "feather", "coconut", "banyan_leaf"] else "Pick", {"jasmine": "jasmine", "marigold": "marigold", "rose": "a rose", "hibiscus": "hibiscus", "lotus": "a lotus", "banyan_leaf": "the leaf", "mango_leaf": "mango leaves", "stream_stone": "the stone", "feather": "the feather", "rice_ear": "an ear of rice", "coconut": "the coconut"}[what]])
	words.set("height", tag)
	a.add_child(words)
	parent.add_child(a)
	return a

## "the red road", "the great banyan": for the line in the bag.
func _nearest_place(p: Vector3) -> String:
	var best := ""
	var near := INF
	for q: Array in [["the red road", 14.4, 47.0], ["Malli's shop", 16.35, 26.35], ["the washing steps", 21.4, 21.2], ["the winding path", -9.8, 15.0], ["the great banyan", 0, -8.6], ["the cow shed", 26.8, -14.4], ["the village well", 19, -25.2], ["the potter's yard", 26, 5], ["the house among the fields", -30, 11], ["the threshing floor", -31, -25], ["the cart road", -40, -14], ["the little bridge", 38, -20], ["the waterfall", 47, -48], ["the open ground", -9, -51], ["the hilltop", 34, -50], ["the upper lane", 3, -33]]:
		var d := Vector2(p.x - float(q[1]), p.z - float(q[2])).length()
		if d < near:
			near = d
			best = q[0]
	return best

## A bent leaf or petal: from `p`, along `way`, as wide as `wide` in its middle.
func _petal(b: Blocks, p: Vector3, way: Vector3, long: float, wide: float, bend: float, colour: Color, tip: Color) -> void:
	var side := way.cross(Vector3.UP).normalized() * wide * 0.5
	var spine := []
	for i in 5:
		var t := i / 4.0
		spine.append(p + way * long * t + Vector3.UP * bend * t * t)
	for i in 4:
		var w0 := sin(PI * minf(0.08 + i / 4.0 * 0.92, 1.0))
		var w1 := sin(PI * minf(0.08 + (i + 1) / 4.0 * 0.92, 1.0))
		b.face([spine[i] - side * w0, spine[i] + side * w0, spine[i + 1] + side * w1, spine[i + 1] - side * w1], colour.lerp(tip, i / 3.0))

func _thing(b: Blocks, what: String) -> void:
	match what:
		"lotus":
			for ring: Array in [[9, 0.24, 0.13, 0.05, "f3a6bd", "fbd5df"], [8, 0.21, 0.12, 0.13, "f7bccc", "fde6ec"], [6, 0.16, 0.10, 0.20, "fbd9e1", "fff4f6"]]:
				for i in int(ring[0]):
					var a := TAU * i / float(ring[0]) + float(ring[3]) * 7.0
					_petal(b, Vector3(cos(a), 0, sin(a)) * 0.03 + Vector3.UP * 0.05, Vector3(cos(a), float(ring[3]) * 4.0, sin(a)).normalized(), ring[1], ring[2], 0.05, Color(str(ring[4])), Color(str(ring[5])))
			b.drum(Vector3(0, 0.08, 0), 0.035, 0.05, 0.05, Color("f0c23c"), 8)
			for a: float in [0.4, 2.5, 4.6]:
				b.drum(Vector3(cos(a), -0.03, sin(a)) * 0.34 + Vector3(0, 0.01, 0), 0.25, 0.24, 0.012, Color("4d8a45"), 11)
		"banyan_leaf":
			for q: Array in [[0.0, 0.0, 0.3, "cf9338"], [0.22, 0.16, 2.4, "b8792c"], [-0.18, 0.20, 4.4, "8f9a3c"]]:
				_petal(b, Vector3(q[0], 0.03, q[1]), Vector3(cos(q[2]), 0.10, sin(q[2])).normalized(), 0.27, 0.17, 0.02, Color(str(q[3])), Color(str(q[3])).lightened(0.12))
		"mango_leaf":
			b.rail(Vector3(-0.16, 0.03, 0), Vector3(0.12, 0.05, 0), 0.02, Color("6e4e2e"))
			for i in 7:
				var a := -1.5 + i * 0.5
				_petal(b, Vector3(0.05, 0.05, 0), Vector3(cos(a), 0.32, sin(a)).normalized(), 0.32, 0.085, -0.07, Color("3f7a30"), Color("6fae44") if i % 2 == 0 else Color("578f38"))
		"stream_stone":
			for q: Array in [[0, 0, 0.17, "8f918c"], [0.20, 0.10, 0.10, "b59a80"], [-0.07, 0.20, 0.08, "6f7674"]]:
				b.drum(Vector3(q[0], -0.02, q[1]), q[2], float(q[2]) * 0.94, float(q[2]) * 0.36, Color(str(q[3])), 10)
				b.drum(Vector3(q[0], float(q[2]) * 0.36 - 0.02, q[1]), float(q[2]) * 0.94, float(q[2]) * 0.52, float(q[2]) * 0.24, Color(str(q[3])).lightened(0.1), 10)
		"feather":
			b.rail(Vector3(-0.38, 0.03, 0), Vector3(0.2, 0.06, 0), 0.012, Color("e6dcb8"))
			for i in 12:
				for side: float in [-1.0, 1.0]:
					_petal(b, Vector3(-0.22 + i * 0.036, 0.045, 0), Vector3(0.75, 0.12, side * 0.62).normalized(), 0.13, 0.035, 0.0, Color("2c7d5c"), Color("49a86a"))
			for ring: Array in [[0.10, "3f9a5c", 0.060], [0.078, "c79a3a", 0.066], [0.056, "2aa0a8", 0.072], [0.034, "1b2f86", 0.078]]:
				b.drum(Vector3(0.24, ring[2], 0), ring[0], float(ring[0]) * 0.98, 0.006, Color(str(ring[1])), 14)
		"rice_ear":
			for i in 7:
				var a := -0.42 + i * 0.14
				var tip := Vector3(cos(a) * 0.46, 0.06, sin(a) * 0.46)
				b.rail(Vector3(-0.22, 0.03, (i - 3) * 0.01), tip, 0.010, Color("c9a24a"))
				for k in 5:
					b.drum(tip.lerp(Vector3(-0.22, 0.03, 0), k * 0.075) - Vector3(0, 0.012, 0), 0.020, 0.012, 0.030, Color("e8c25a") if k % 2 == 0 else Color("d6a840"), 6)
			b.rail(Vector3(-0.12, 0.04, -0.045), Vector3(-0.12, 0.04, 0.045), 0.04, Color("a8433a"))
		"coconut":
			for i in 6:
				var u0 := PI * i / 6.0
				var u1 := PI * (i + 1) / 6.0
				b.drum(Vector3(0, 0.16 - cos(u0) * 0.16, 0), sin(u0) * 0.145, sin(u1) * 0.145, (cos(u0) - cos(u1)) * 0.16, Color("7f9e3e").lerp(Color("a9bf5c"), i / 6.0), 11)
			b.drum(Vector3(0, 0.30, 0), 0.055, 0.03, 0.035, Color("9a7a48"), 7)

## The first welcome: Malli on her stool in the flower shop, tying jasmine; her
## water pots at the road's end of it; room on the ledge to sit with her. The
## shop itself is one of the houses.
func _welcome() -> void:
	var g := _group("Welcome")
	var place := _shop_place()
	var malli := _malli(g, place * Transform3D(Basis(), Vector3(0.20, 0.60, -0.06)))
	var spot := Marker3D.new()
	spot.name = "MalliMat"
	spot.set_script(load("res://scripts/npc/npc_routine_spot.gd"))
	spot.set("spot_id", "malli_mat")
	spot.transform = malli.transform
	g.add_child(spot)
	_box_solid(place * Transform3D(Basis(), Vector3(0.20, 1.05, 0.06)), Vector3(0.40, 0.9, 0.60))

	var cup := MeshInstance3D.new()
	cup.name = "Cup"
	cup.mesh = load("res://assets/village/library/cup_brass.res")
	cup.transform = place * Transform3D(Basis(), Vector3(3.16, 0.72, 0.70))
	g.add_child(cup)
	var water := Area3D.new()
	water.name = "Water"
	water.collision_layer = PhysicsLayers.INTERACTABLES
	water.collision_mask = NOTHING
	water.set_script(load("res://scripts/village/blockout_water.gd"))
	water.transform = place * Transform3D(Basis(), Vector3(3.24, 0, 1.35))
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.75
	ball.position.y = 0.6
	water.add_child(ball)
	var pour := AudioStreamPlayer3D.new()
	pour.name = "Pour"
	pour.stream = load("res://assets/village/sounds/pour.wav")
	pour.max_distance = 14.0
	water.add_child(pour)
	var words := Node.new()
	words.name = "Words"
	words.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	water.set_meta(&"prompt_anchor", Vector3(0.05, 1.62, -1.45))      # over the pots themselves
	words.set("words", "Drink water")
	words.set("height", 1.75)
	water.add_child(words)
	g.add_child(water)
	water.set("cup", cup)
	water.set("host", malli)

	var seat := (load("res://scenes/village/VillageSeat.tscn") as PackedScene).instantiate() as Node3D      # the stone ledge, facing her
	seat.name = "WithMalli"
	seat.transform = place * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-2.53, 0.60, -0.50))
	seat.set("own_view", true)                          # the two of them, from the road
	seat.set("view_degrees", -60.0)
	seat.set("settle_distance", 8.0)
	seat.set("framing_offset", Vector2(0.4, -0.8))
	(seat.get_node("StandPoint") as Marker3D).position = Vector3(0, 0, -0.84)
	(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.435, 0)      # the feet of both newcomers meet the floor
	_top.get_node("Seats").add_child(seat)
	seat.owner = _top
	_top.set_editable_instance(seat, true)

const NOTHING := PhysicsLayers.WORLD & PhysicsLayers.INTERACTABLES      # no layer at all

func _malli(parent: Node, place: Transform3D) -> Node3D:
	var she := CharacterBody3D.new()
	she.name = "Malli"
	she.collision_layer = NOTHING
	she.collision_mask = NOTHING
	she.set_script(load("res://scripts/village/blockout_host.gd"))
	she.transform = place
	parent.add_child(she)
	var body_ := CollisionShape3D.new()
	body_.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.0
	body_.shape = capsule
	body_.position.y = 0.5
	she.add_child(body_)
	var agent := NavigationAgent3D.new()
	agent.name = "NavigationAgent3D"
	she.add_child(agent)
	var visual := Node3D.new()
	visual.name = "Visual"
	she.add_child(visual)
	var model := (load("res://scenes/village/people/MalliModel.tscn") as PackedScene).instantiate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * 0.83
	visual.add_child(model)
	var garland := (load("res://scenes/village/library/GarlandLap.tscn") as PackedScene).instantiate() as Node3D
	garland.name = "Lap"
	garland.position = Vector3(0, 0.515, 0.215)
	visual.add_child(garland)
	var talk := Area3D.new()
	talk.name = "NpcTalk"
	talk.collision_layer = PhysicsLayers.INTERACTABLES
	talk.collision_mask = NOTHING
	talk.position = Vector3(-0.35, 0.0, 1.05)
	talk.set_script(load("res://scripts/village/blockout_talk.gd"))
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	var round_ := SphereShape3D.new()
	round_.radius = 0.85
	ball.shape = round_
	ball.position.y = 0.4
	talk.add_child(ball)
	var words := Node.new()
	words.name = "Words"
	words.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	talk.set_meta(&"prompt_anchor", Vector3(0.35, 1.24, -1.0))        # over her head
	words.set("words", "Talk")
	words.set("height", 1.45)
	talk.add_child(words)
	she.add_child(talk)
	she.set("definition", load("res://data/npcs/malli.tres"))
	she.set("welcome", load("res://data/dialogues/malli_welcome.tres"))
	var said := {}
	var by := {"dawn": ["morning_1"], "morning": ["morning_1", "morning_2", "day_1"], "afternoon": ["day_2", "day_1", "morning_2"], "evening": ["evening_1", "day_1"], "night": ["night_1"]}
	for phase: String in by:
		said[phase] = (by[phase] as Array).map(func(n: String) -> Resource: return load("res://data/dialogues/malli_%s.tres" % n))
	she.set("talk_by_phase", said)
	she.set("greeting", "You have come a long way. Drink some water first.")
	she.set("after_water", "Everyone who comes here goes to the tree first. You will see why.")
	she.set("model", model)
	she.set("clips", load("res://assets/village/people/malli_animations.res"))
	return she

func _edge() -> void:
	var hx := float(_d.half[0]) - 0.6
	var hy := float(_d.half[1]) - 0.6
	for q: Array in [[0.0, hy + 0.2, hx * 2.0 + 2.0, 1.0], [0.0, -hy - 0.2, hx * 2.0 + 2.0, 1.0], [hx + 0.2, 0.0, 1.0, hy * 2.0 + 2.0], [-hx - 0.2, 0.0, 1.0, hy * 2.0 + 2.0]]:
		_box_solid(Transform3D(Basis(), Vector3(q[0], 8.0, -q[1])), Vector3(q[2], 24.0, q[3]))

## The Banyan Keeper, by the great tree (VillageElder): he walks and sits by himself.
var _flame: Mesh

func _small_flame() -> Mesh:
	if _flame == null:
		var burning := ShaderMaterial.new()
		burning.shader = load("res://shaders/village/village_flame.gdshader")
		burning.render_priority = 2
		_keep(burning, "small_flame.tres")
		var drop := QuadMesh.new()
		drop.size = Vector2(0.62, 1.0)
		drop.material = burning
		_flame = drop
		_keep(_flame, "small_flame.res")
	return _flame

## So tall a flame (m) on this node.
func _burns(f: MeshInstance3D, tall := 0.15) -> void:
	f.mesh = _small_flame()
	f.scale = Vector3.ONE * tall
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A clay lamp, small and round, with a lip for the wick and the oil shining in it.
func _clay_lamp(b: Blocks, at_: Vector3, size := 1.0) -> void:
	b.drum(at_, 0.040 * size, 0.074 * size, 0.034 * size, Color("a9552f"), 12)
	b.drum(at_ + Vector3(0, 0.034 * size, 0), 0.080 * size, 0.074 * size, 0.008 * size, Color("c06a3e"), 12)
	b.drum(at_ + Vector3(0, 0.036 * size, 0), 0.062 * size, 0.058 * size, 0.0065 * size, Color("e8a13a"), 12)
	_petal(b, at_ + Vector3(0.050, 0.036, 0) * size, Vector3(1, 0.30, 0).normalized(), 0.048 * size, 0.046 * size, 0.0, Color("b5613a"), Color("c87648"))

func _banyan_keeper(parent: Node) -> void:
	var he := CharacterBody3D.new()
	he.name = "TheBanyanKeeper"
	he.collision_layer = PhysicsLayers.WORLD
	he.collision_mask = NOTHING
	he.set_script(load("res://scripts/village/village_elder.gd"))
	he.position = (_top.get_node("Square") as Node3D).position + Vector3(-6.2, 0.6, 3.6)
	parent.add_child(he)
	var body_ := CollisionShape3D.new()
	body_.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.1
	body_.shape = capsule
	body_.position.y = 0.56
	he.add_child(body_)
	var agent := NavigationAgent3D.new()
	agent.name = "NavigationAgent3D"
	he.add_child(agent)
	var visual := Node3D.new()
	visual.name = "Visual"
	he.add_child(visual)
	var model := (load("res://scenes/village/people/KeeperModel.tscn") as PackedScene).instantiate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * 0.96
	visual.add_child(model)
	var talk := Area3D.new()
	talk.name = "NpcTalk"
	talk.collision_layer = PhysicsLayers.INTERACTABLES
	talk.collision_mask = NOTHING
	talk.set_script(load("res://scripts/village/blockout_talk.gd"))
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.85
	talk.add_child(ball)
	var words := Node.new()
	words.name = "Words"
	words.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	words.set("words", "Talk")
	words.set("height", 2.0)
	talk.add_child(words)
	he.add_child(talk)
	he.set("definition", load("res://data/npcs/keeper.tres"))
	he.set("welcome", load("res://data/dialogues/keeper_welcome.tres"))
	var said := {}
	var by := {"dawn": ["morning_1"], "morning": ["morning_1", "morning_2", "day_2"], "afternoon": ["day_1", "day_2"], "evening": ["evening_1", "day_2"], "night": ["night_1"]}
	for phase: String in by:
		said[phase] = (by[phase] as Array).map(func(n: String) -> Resource: return load("res://data/dialogues/keeper_%s.tres" % n))
	he.set("talk_by_phase", said)
	he.set("greeting", "There you are. The tree has been wondering who was walking.")
	he.set("model", model)
	he.set("clips", load("res://assets/village/people/keeper_animations.res"))
	# one small clay lamp, which he lights in the evening
	var lamp := Node3D.new()
	lamp.name = "KeeperLamp"
	lamp.position = (_top.get_node("Square") as Node3D).position + Vector3(1.10, 1.205, 4.72)
	parent.add_child(lamp)
	var clay := Blocks.new()
	clay.drum(Vector3.ZERO, 0.06, 0.115, 0.055, Color("b5623a"), 9)
	clay.drum(Vector3(0, 0.05, 0), 0.10, 0.09, 0.004, Color("4a2a14"), 9)
	_put(lamp, "KeeperLampClay", clay, Transform3D())
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	_burns(flame, 0.15)
	flame.position = Vector3(0, 0.050, 0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.visibility_range_end = 45.0
	lamp.add_child(flame)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.position = Vector3(-0.05, 0.75, 0.75)
	glow.light_color = Color(1.0, 0.62, 0.28)
	glow.omni_range = 5.0
	glow.light_energy = 0.0
	lamp.add_child(glow)
	lamp.visible = false
	he.set("lamp", lamp)
	var spot := Marker3D.new()
	spot.name = "KeeperStone"
	spot.set_script(load("res://scripts/npc/npc_routine_spot.gd"))
	spot.set("spot_id", "keeper_stone")
	spot.position = (_top.get_node("Square") as Node3D).position + Vector3(0.62, 1.2, 4.10)
	parent.add_child(spot)

## The village's dog (VillageDog); he lives by the road, near Malli's shop.
func _dog(parent: Node) -> void:
	var dog := Node3D.new()
	dog.name = "Dog"
	var model := (load("res://scenes/village/DogModel.tscn") as PackedScene).instantiate() as Node3D
	model.name = "Model"
	dog.add_child(model)
	dog.set_script(load("res://scripts/village/village_dog.gd"))
	dog.position = Vector3(12.3, at(12.3, -30.6), 30.6)
	dog.rotation.y = 1.1
	for called: String in ["bark_1", "bark_2", "whine", "pant"]:
		dog.set(called, load("res://assets/village/sounds/%s.wav" % called))
	var care := Area3D.new()
	care.name = "Care"
	care.collision_layer = PhysicsLayers.INTERACTABLES
	care.collision_mask = NOTHING
	care.set_script(load("res://scripts/village/village_dog_care.gd"))
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.7
	ball.position.y = 0.35
	care.add_child(ball)
	var words := Node.new()
	words.name = "Words"
	words.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	words.set("words", "Pet the dog")
	words.set("height", 1.05)
	care.add_child(words)
	dog.add_child(care)
	care.set("dog", dog)
	parent.add_child(dog)

## Places to be still, on the ground round the great tree (founder, 27 December
## 2026): a flat old stone with a grass mat, a few river stones, nothing else. One
## sits down on it cross-legged, facing the tree.
const STILL_AT := [38.0, 142.0, 200.0, 246.0, 294.0, 340.0]
const STILL_FROM := 8.7

func _still_places() -> void:
	var seats := _top.get_node("Seats")
	seats.add_child(_swing_seat)
	_swing_seat.owner = _top
	_top.set_editable_instance(_swing_seat, true)
	_swing_seat.set("pivot", _swing_pivot)
	var middle := (_top.get_node("Square") as Node3D).position + Vector3(0, 0.60, 0)
	var b := Blocks.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in STILL_AT.size():
		var way := Vector3(cos(deg_to_rad(float(STILL_AT[i]))), 0, sin(deg_to_rad(float(STILL_AT[i]))))
		var at_ := middle + way * STILL_FROM
		b.drum(at_ + Vector3(0, -0.02, 0), 0.74, 0.69, 0.060, Color("a39a88"), 15)
		for ring: Array in [[0.56, 0.052, "b9945a"], [0.47, 0.056, "a67f48"], [0.38, 0.060, "c4a068"], [0.28, 0.064, "a67f48"], [0.17, 0.068, "c4a068"]]:
			b.drum(at_, float(ring[0]), float(ring[0]) - 0.008, float(ring[1]), Color(str(ring[2])), 18)
		for k in 5:                                      # river stones, by twos and threes
			var a: float = float(STILL_AT[i]) * 0.0174 + ([0.62, 0.70, 0.79, 1.92, 2.05][k] as float) * PI * 0.5 + rng.randf_range(-0.05, 0.05)
			var r := rng.randf_range(0.05, 0.125)
			b.drum(at_ + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.82, 0.95), r, r * 0.45, r * 0.95, Color("8d8577").lerp(Color("6e6a62"), rng.randf()), 7)
		var seat := (load("res://scenes/village/VillageSeat.tscn") as PackedScene).instantiate() as Node3D
		seat.name = "Still%d" % (i + 1)
		seat.position = at_
		seat.rotation.y = atan2(way.x, way.z)              # its -Z towards the tree
		seat.set("on_the_ground", true)
		seat.set("over_the_shoulder", true)
		seat.set("settle_distance", 7.0)
		seat.set("framing_offset", Vector2(0.0, -0.5))
		seat.set("seated_zoom_range", Vector2(2.6, 12.0))
		(seat.get_node("StandPoint") as Marker3D).position = Vector3.ZERO
		(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.07, 0)
		seat.get_node("Words").set("words", "Sit in stillness")
		seats.add_child(seat)
		seat.owner = _top
		_top.set_editable_instance(seat, true)
	_put(_top.get_node("Welcome"), "StillPlaces", b, Transform3D()).visibility_range_end = 60.0

## The swing itself, hung from the frame's beam: it can be sat on (VillageSwing).
func _swing(here: Vector3) -> void:
	var b := Blocks.new()
	for s: float in [-1.0, 1.0]:
		b.drum(Vector3(s * 0.34, -1.98, 0), 0.017, 0.017, 2.0, Color("d8bf88"), 6)
		b.drum(Vector3(s * 0.34, -2.03, 0), 0.05, 0.045, 0.06, Color("b89a62"), 7)
		b.drum(Vector3(s * 0.34, -0.06, 0), 0.055, 0.055, 0.12, Color("b89a62"), 7)
	b.box(Vector3(0, -1.95, 0), Vector3(0.80, 0.055, 0.30), Color("9a7142"))
	b.box(Vector3(0, -1.918, 0), Vector3(0.74, 0.012, 0.26), Color("a87d4c"))
	var pivot := Node3D.new()
	pivot.name = "SwingRopes"
	pivot.position = here + Vector3(0, 2.46, 0)
	_top.get_node("Props").add_child(pivot)
	_put(pivot, "SwingBoard", b, Transform3D())
	var seat := (load("res://scenes/village/VillageSeat.tscn") as PackedScene).instantiate() as Node3D
	seat.name = "Swing"
	seat.set_script(load("res://scripts/village/village_swing.gd"))
	seat.position = here
	seat.rotation.y = PI                                # looking to the village
	seat.set("settle_distance", 7.0)
	seat.set("framing_offset", Vector2(0.0, -0.4))
	seat.set("own_view", true)
	seat.set("view_degrees", 62.0)
	seat.set("clip", "swing")
	seat.set("ropes", 1.91)
	seat.set("creak", load("res://assets/village/sounds/creak.wav"))
	(seat.get_node("StandPoint") as Marker3D).position = Vector3(0, 0, -0.95)
	(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.55, 0)
	seat.get_node("Words").set("words", "Swing")
	_swing_seat = seat
	_swing_pivot = pivot

## A seat of the usual kind that does something of its own; its points may be moved.
func _doing_seat(called: String, script: String, words: String) -> Node3D:
	var seat := (load("res://scenes/village/VillageSeat.tscn") as PackedScene).instantiate() as Node3D
	seat.name = called
	seat.set_script(load(script))
	seat.get_node("Words").set("words", words)
	return seat

func _seat_done(seat: Node3D) -> void:
	_top.get_node("Seats").add_child(seat)
	seat.owner = _top
	_top.set_editable_instance(seat, true)

## The boat at the washing steps, its paddle and rope, and the way it goes round the
## lake (x, z). It lies with its stern to the steps (VillageBoat).
const MOORED := Vector2(26.0, 22.2)
const ROUND_THE_LAKE := [[26.0, 22.2], [29.2, 27.6], [35.5, 30.2], [43.5, 27.6], [52.0, 25.0], [58.6, 29.0], [60.6, 37.5], [55.0, 45.6], [46.0, 48.6], [37.5, 45.0], [33.2, 38.0], [31.6, 31.0]]

func _boat() -> void:
	var g := _group("Boat")
	var hull := Node3D.new()
	hull.name = "Hull"
	hull.position = Vector3(MOORED.x, float(_d.water) + 0.02, MOORED.y)
	hull.rotation.y = atan2(-0.5, -0.866)                # the bow (-Z) to the lake
	g.add_child(hull)
	var b := Blocks.new()
	var ribs := []
	for k in 13:
		var t := (k / 12.0) * 2.0 - 1.0
		var wide := 0.62 * sqrt(maxf(0.0, 1.0 - t * t)) + 0.05
		var ends := t * t
		ribs.append([Vector3(-wide, 0.40 + 0.26 * ends, t * 2.3), Vector3(-wide * 0.86, 0.10 + 0.24 * ends, t * 2.18), Vector3(-wide * 0.50, -0.13 + 0.22 * ends, t * 2.0), Vector3(wide * 0.50, -0.13 + 0.22 * ends, t * 2.0), Vector3(wide * 0.86, 0.10 + 0.24 * ends, t * 2.18), Vector3(wide, 0.40 + 0.26 * ends, t * 2.3)])
	for k in 12:
		for e in 5:
			b.face([ribs[k + 1][e], ribs[k + 1][e + 1], ribs[k][e + 1], ribs[k][e]], Color("7a4f2e").lightened(0.07 * (e % 2) + 0.02 * (k % 2)))
			b.face([ribs[k + 1][e], ribs[k][e], ribs[k][e + 1], ribs[k + 1][e + 1]], Color("8a5f3a").lightened(0.05 * (e % 2) + 0.02 * (k % 2)))
		for e: int in [0, 5]:                            # the gunwale
			b.rail(ribs[k][e], ribs[k + 1][e], 0.055, Color("5d3a20"))
	for z: float in [-0.75, 0.90]:
		b.box(Vector3(0, 0.415, z), Vector3(1.22, 0.045, 0.26), Color("9a7142"))
	for k in 16:                                         # planks above the bilge: the lake is not seen through the bottom
		var z := (k - 7.5) * 0.262
		var t := (absf(z) + 0.126) / 2.09
		var low := -0.13 + 0.22 * t * t
		var share := (0.050 - low) / (0.23 + 0.02 * t * t)
		if share > 0.0 and t < 1.0:
			b.box(Vector3(0, 0.050, z), Vector3(2.0 * (0.62 * sqrt(1.0 - t * t) + 0.05) * (0.50 + 0.36 * share), 0.022, 0.252), Color("8a5f3a").lightened(0.05 * (k % 3)))
	for s: float in [-1.0, 1.0]:                         # stem and stern
		b.drum(Vector3(0, 0.06, s * 2.17), 0.055, 0.05, 0.10, Color("5d3a20"), 7)
		b.rail(Vector3(0.001, 0.09, s * 2.09), Vector3(0, 0.72, s * 2.31), 0.13, Color("5d3a20"))
	for k in 5:                                          # a grass mat and a few marigolds for whoever comes along
		b.box(Vector3(0, 0.067, -0.25 + k * 0.13), Vector3(0.62, 0.012, 0.125), Color("c4a068") if k % 2 == 0 else Color("b08a52"))
	for k in 11:                                         # a string of marigolds across the bow
		var x := (k - 5) * 0.068
		b.drum(Vector3(x, 0.565 - 0.09 * (1.0 - pow(x / 0.34, 2.0)), -1.97), 0.030, 0.042, 0.045, Color("eda12b") if k % 2 == 0 else Color("f3c23f"), 7)
	_put(hull, "BoatHull", b, Transform3D())
	b = Blocks.new()                                     # the paddle, from its grip down
	b.drum(Vector3(0, -1.10, 0), 0.017, 0.017, 1.12, Color("a87d4c"), 7)
	b.rail(Vector3(-0.055, 0.0, 0), Vector3(0.055, 0.0, 0), 0.034, Color("8a5f3a"))
	for q: Array in [[0.045, 0.085, -1.02, -1.14], [0.085, 0.092, -1.14, -1.40], [0.092, 0.050, -1.40, -1.50]]:
		for s: float in [-1.0, 1.0]:
			b.face([Vector3(-q[0], q[2], 0.010 * s), Vector3(q[0], q[2], 0.010 * s), Vector3(q[1], q[3], 0.007 * s), Vector3(-q[1], q[3], 0.007 * s)] if s > 0 else [Vector3(q[0], q[2], 0.010 * s), Vector3(-q[0], q[2], 0.010 * s), Vector3(-q[1], q[3], 0.007 * s), Vector3(q[1], q[3], 0.007 * s)], Color("9a6b3c"))
	var lies := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) , Vector3(0.34, 0.47, 0.98))
	_put(hull, "BoatPaddle", b, lies)
	b = Blocks.new()
	b.drum(Vector3(24.75, -0.4, 19.75), 0.07, 0.06, 1.75, WOOD_, 7)
	_put(g, "BoatPost", b, Transform3D())
	b = Blocks.new()
	var from := hull.transform * Vector3(0, 0.62, 2.25)
	for k in 6:                                          # the rope hangs a little
		var u := k / 6.0
		var v := (k + 1) / 6.0
		b.rail(from.lerp(Vector3(24.75, 1.12, 19.75), u) - Vector3(0, 0.22 * sin(PI * u), 0), from.lerp(Vector3(24.75, 1.12, 19.75), v) - Vector3(0, 0.22 * sin(PI * v), 0), 0.026, Color("c9b07a"))
	_put(g, "BoatRope", b, Transform3D())
	var seat := _doing_seat("Boat", "res://scripts/village/village_boat.gd", "Take the boat out")
	var stand := _on_land(24.0, 20.2)
	seat.position = stand
	seat.rotation.y = hull.rotation.y
	seat.set_meta(&"prompt_anchor", Vector3(0, 1.0, -1.1))
	(seat.get_node("StandPoint") as Marker3D).position = Vector3(0, 0.001, 0)      # exactly nought would not be saved over the usual place
	(seat.get_node("SeatPoint") as Marker3D).position = seat.transform.affine_inverse() * (hull.transform * Vector3(-0.13, 0.44, 0.90))
	seat.set("clip", "row")
	seat.set("settle_distance", 7.0)
	seat.set("framing_offset", Vector2(0.0, -0.5))
	seat.set("seated_zoom_range", Vector2(3.0, 12.0))
	seat.set("over_the_shoulder", true)
	seat.set("way_round", PackedVector3Array(ROUND_THE_LAKE.map(func(q: Array) -> Vector3: return Vector3(q[0], 0, q[1]))))
	seat.set("dip", load("res://assets/village/sounds/paddle.wav"))
	_seat_done(seat)
	seat.set("hull", hull)
	seat.set("paddle", hull.get_node("BoatPaddle"))
	seat.set("rope", g.get_node("BoatRope"))

## Kumar's wheel, to sit down at; what is made there stands before the player's house.
func _potters_wheel() -> void:
	var g := _group("Pottery")
	var middle := Vector3(24.0, at(24.0, -8.2), 8.2)
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position = middle + Vector3(0, 0.20, 0)
	g.add_child(wheel)
	var b := Blocks.new()
	b.drum(Vector3.ZERO, 0.40, 0.42, 0.075, Color("7d6a55"), 28)
	for ring: Array in [[0.385, 0.078, "a5764f"], [0.30, 0.081, "94694a"], [0.21, 0.084, "a5764f"]]:
		b.drum(Vector3.ZERO, ring[0], float(ring[0]) - 0.004, ring[1], Color(str(ring[2])), 28)
	for q: Array in [[0.3, 0.33, 0.05], [2.3, 0.27, 0.035], [4.0, 0.34, 0.045], [5.1, 0.25, 0.03]]:      # wet clay left on it: so one sees it turn
		b.drum(Vector3(cos(q[0]) * q[1], 0.074, sin(q[0]) * q[1]), q[2], float(q[2]) * 0.6, 0.016, Color("6f4a35"), 7)
	_put(wheel, "WheelStone", b, Transform3D())
	var clay := MeshInstance3D.new()
	clay.name = "Clay"
	clay.position.y = 0.084
	wheel.add_child(clay)
	b = Blocks.new()                                     # a bowl of water, a wet cloth, two lumps for later
	b.drum(Vector3(0.62, 0, -0.10), 0.09, 0.15, 0.10, Color("b8633c"), 14)
	b.drum(Vector3(0.62, 0.085, -0.10), 0.135, 0.135, 0.004, Color("8fb4b8"), 14)
	b.box(Vector3(0.60, 0.012, 0.20), Vector3(0.24, 0.02, 0.17), Color("d8cbb0"), 0.4)
	b.drum(Vector3(-0.66, 0, -0.06), 0.12, 0.08, 0.13, Color("6f4a35"), 9)
	b.drum(Vector3(-0.58, 0, -0.30), 0.10, 0.06, 0.11, Color("7a5440"), 9)
	_put(g, "WheelThings", b, Transform3D(Basis(), middle))
	var glow := OmniLight3D.new()
	glow.name = "KilnGlow"
	glow.position = middle + Vector3(0.35, 0.75, -0.45)
	glow.light_color = Color(1.0, 0.45, 0.16)
	glow.light_energy = 0.0
	glow.omni_range = 2.6
	g.add_child(glow)
	var lens := Marker3D.new()
	lens.name = "Lens"
	var eye := middle + Vector3(-0.52, 1.02, -1.46)
	lens.transform = Transform3D(Basis(), eye).looking_at(middle + Vector3(0, 0.43, 0.10))
	g.add_child(lens)
	var seat := _doing_seat("Wheel", "res://scripts/village/village_wheel.gd", "Make a pot")
	seat.position = Vector3(24.0, at(24.0, -8.98), 8.98)
	seat.set("on_the_ground", true)
	seat.set("clip", "potter")
	seat.set("settle_distance", 7.0)
	seat.set("framing_offset", Vector2(0.0, -0.5))
	seat.set("own_view", true)
	seat.set("view_degrees", 205.0)
	seat.set_meta(&"prompt_anchor", Vector3(0, 1.05, -0.78))
	(seat.get_node("StandPoint") as Marker3D).position = Vector3(0, 0, 0.42)
	(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.02, 0)
	seat.set("hum", load("res://assets/village/sounds/wheel.wav"))
	_seat_done(seat)
	seat.set("wheel", wheel)
	seat.set("clay", clay)
	seat.set("glow", glow)
	seat.set("lens", lens)
	var home := _house_place("player_house")
	var shelf := Node3D.new()
	shelf.name = "MyPots"
	shelf.set_script(load("res://scripts/village/village_pot_shelf.gd"))
	shelf.transform = home
	g.add_child(shelf)
	b = Blocks.new()                                     # a low plank on stones, on the verandah
	b.box(Vector3(POTS_AT.x, POTS_AT.y - 0.03, POTS_AT.z), Vector3(3.0, 0.05, 0.42), Color("8a5f3a"))
	for s: float in [-1.3, 0.0, 1.3]:
		b.box(Vector3(POTS_AT.x + s, (POTS_AT.y - 0.055 + FLOOR) * 0.5, POTS_AT.z), Vector3(0.26, POTS_AT.y - 0.055 - FLOOR, 0.34), STONE_)
	_put(g, "PotPlank", b, home)
	for i in 6:
		var place := Node3D.new()
		place.name = "Place%d" % (i + 1)
		place.position = POTS_AT + Vector3((i - 2.5) * 0.48, 0, 0.02 * (i % 2))
		shelf.add_child(place)

const POTS_AT := Vector3(-2.1, 0.66, 1.62)

func _house_place(id: String) -> Transform3D:
	for h: Dictionary in _d.houses:
		if h.id == id:
			return Transform3D(Basis(Vector3.UP, deg_to_rad(float(h.turn))), Vector3(float(h.x), float(h.z), -float(h.y)))
	return Transform3D()

## The round of bare earth for the Keeper's seed, in the garden of the player's house.
const SEED_AT := Vector2(-30.2, 19.5)

func _seed_bed() -> void:
	var g := _group("LittleTree")
	var here := Vector3(SEED_AT.x, at(SEED_AT.x, -SEED_AT.y), SEED_AT.y)
	g.position = here
	var b := Blocks.new()
	b.drum(Vector3(0, -0.02, 0), 0.60, 0.50, 0.07, Color("7a5638"), 18)
	for k in 13:
		var a := TAU * k / 13.0
		var r := fposmod(sin(k * 12.9) * 437.5, 1.0)
		var stone := Color("9a9184").lerp(Color("75706a"), r)
		var o := Vector3(cos(a), 0, sin(a)) * (0.61 + 0.03 * r)
		var wide := 0.090 + 0.035 * r
		b.drum(o + Vector3(0, -0.02, 0), wide * 0.9, wide, 0.045 + 0.02 * r, stone.darkened(0.08), 7)
		b.drum(o + Vector3(0, 0.025 + 0.02 * r, 0), wide, wide * 0.55, 0.035, stone, 7)
	_put(g, "SeedEarth", b, Transform3D())
	b = Blocks.new()
	b.drum(Vector3(0, 0.046, 0), 0.40, 0.36, 0.008, Color("4a311f"), 18)
	var wet := _put(g, "SeedWet", b, Transform3D())
	wet.visible = false
	var stages: Array[Mesh] = []
	for k in 8:
		var m := _little_tree(k)
		_keep(m, "little_tree_%d.res" % k)
		stages.append(m)
	var plant := MeshInstance3D.new()
	plant.name = "Plant"
	plant.position.y = 0.045
	plant.mesh = stages[0]
	plant.visible = false
	g.add_child(plant)
	b = Blocks.new()                                     # the little water pot, as it is held
	b.drum(Vector3(0, -0.13, 0), 0.07, 0.13, 0.09, Color("b8633c"), 14)
	b.drum(Vector3(0, -0.04, 0), 0.13, 0.12, 0.07, Color("b8633c"), 14)
	b.drum(Vector3(0, 0.03, 0), 0.12, 0.065, 0.05, Color("ad5b36"), 14)
	b.drum(Vector3(0, 0.08, 0), 0.065, 0.095, 0.035, Color("b8633c"), 14)
	var pot := b.mesh(_block)
	_keep(pot, "water_pot.res")
	var drops := CPUParticles3D.new()
	drops.name = "Drops"
	drops.emitting = false
	drops.amount = 40
	drops.lifetime = 0.62
	drops.local_coords = false
	drops.spread = 5.0
	drops.gravity = Vector3(0, -9.0, 0)
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = 0.025
	var drop := SphereMesh.new()
	drop.radius = 0.016
	drop.height = 0.045
	drop.radial_segments = 5
	drop.rings = 3
	var shine := StandardMaterial3D.new()
	shine.albedo_color = Color(0.72, 0.88, 0.94, 0.85)
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.roughness = 0.15
	drop.material = shine
	drops.mesh = drop
	g.add_child(drops)
	var pour := AudioStreamPlayer3D.new()
	pour.name = "Pour"
	pour.stream = load("res://assets/village/sounds/pour.wav")
	pour.max_distance = 14.0
	g.add_child(pour)
	var bed := Area3D.new()
	bed.name = "Bed"
	bed.collision_layer = PhysicsLayers.INTERACTABLES
	bed.collision_mask = NOTHING
	bed.set_script(load("res://scripts/village/village_seed_bed.gd"))
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.7
	ball.position.y = 0.4
	bed.add_child(ball)
	var words := Node.new()
	words.name = "Words"
	words.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	words.set("words", "Plant the seed")
	words.set("height", 0.95)
	bed.add_child(words)
	g.add_child(bed)
	bed.set("stages", stages)
	bed.set("plant", plant)
	bed.set("wet", wet)
	bed.set("pot", pot)
	bed.set("drops", drops)
	bed.set("pour", pour)
	_round_solid(SEED_AT.x, -SEED_AT.y, 0.30, 0.9)
	(_top.get_node("Life/TheBanyanKeeper") as Node3D).set("bed", bed)

## Its crown at each age: how far up the stem, which way, how far out, how large.
const CROWNS := [[], [], [], [], [[1.0, 0.0, 0.0, 0.26]], [[1.0, 0.0, 0.0, 0.46], [0.76, 1.9, 0.16, 0.36]], [[1.0, 0.0, 0.0, 0.82], [0.80, 0.6, 0.30, 0.68], [0.78, 3.6, 0.28, 0.62]], [[0.98, 0.0, 0.0, 1.30], [0.80, 0.6, 0.48, 1.05], [0.78, 2.7, 0.46, 1.0], [0.76, 4.7, 0.46, 1.0]]]

## The little tree after so many waterings: a mound, a crack of green, leaves by twos,
## and in the end a young tree in yellow flower.
func _little_tree(stage: int) -> ArrayMesh:
	var b := Blocks.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + stage
	b.drum(Vector3(0, -0.01, 0), 0.15, 0.06, 0.035 if stage < 3 else 0.02, Color("6a4830"), 11)
	var tall: float = [0.0, 0.12, 0.26, 0.46, 0.78, 1.20, 1.75, 2.45][stage]
	if stage == 0:
		return b.mesh(_block)
	var bark := Color("7f9a4a").lerp(Color("7a5a3c"), clampf((stage - 2) / 3.0, 0.0, 1.0))
	var thick := 0.007 + 0.011 * tall
	var lean := Vector3(0.05, 0, 0.03) * tall
	var stem := func(u: float) -> Vector3: return Vector3(sin(u * 2.6) * 0.04 * tall, u * tall, cos(u * 2.1) * 0.03 * tall - 0.03 * tall) + lean * u * u
	for k in 6:
		b.rail(stem.call(k / 6.0), stem.call((k + 1) / 6.0), thick * 2.0 * (1.15 - 0.11 * k), bark)
		if stage >= 5:
			b.rail(stem.call(k / 6.0) + Vector3(0.001, 0, 0.001), stem.call((k + 1) / 6.0) + Vector3(0.001, 0, 0.001), thick * 1.5 * (1.15 - 0.11 * k), bark.lightened(0.05))
	if stage <= 2:
		for ring in stage:
			for i in 2 if stage == 1 else 2:
				var a := PI * i + ring * PI * 0.5 + 0.4
				_petal(b, stem.call(1.0 - ring * 0.38), Vector3(cos(a), 0.55, sin(a)).normalized(), 0.085 + 0.035 * stage, 0.055 + 0.014 * stage, -0.02, Color("8cc152"), Color("b5dc76"))
		return b.mesh(_block)
	var branches: int = [0, 0, 0, 3, 5, 7, 10, 14][stage]
	var long := 0.10 + 0.27 * tall
	for i in branches:
		var u := lerpf(0.30 if stage < 5 else 0.52, 1.0, float(i + 1) / branches)
		var a := i * 2.4 + 0.5
		var from: Vector3 = stem.call(u)
		var way := Vector3(cos(a), 0.55 + 0.75 * u, sin(a)).normalized()
		var tip := from + way * long * (1.15 - 0.62 * absf(u - 0.55)) * rng.randf_range(0.85, 1.1)
		if stage >= 4:
			b.rail(from, tip, thick * 0.8, bark)
		for j in 5 if stage < 5 else 0:
			var along := lerpf(0.30, 1.0, (j + 1) / 5.0)
			var turn := a + (1.0 if j % 2 == 0 else -1.0) * lerpf(1.5, 0.3, along) + rng.randf_range(-0.3, 0.3)
			var size := 0.13 * rng.randf_range(0.85, 1.15)
			_petal(b, from.lerp(tip, along), Vector3(cos(turn), rng.randf_range(0.3, 1.0), sin(turn)).normalized(), size, size * 0.52, -0.30 * size, Color("4f8a35").lerp(Color("6fa845"), rng.randf()), Color("94c95a"))
	# from here on the crown is of the village's own leaves; at the last, in flower
	var balls: Array = CROWNS[stage]
	if stage == 7:
		for q: Array in balls:
			var middle: Vector3 = stem.call(q[0]) + Vector3(cos(q[1]), 0, sin(q[1])) * float(q[2])
			for i in 11:
				var out_ := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.1, rng.randfn()).normalized()
				var c := middle + out_ * Vector3(0.56, 0.48, 0.56) * float(q[3])
				for k in 5:
					var h := TAU * k / 5.0 + i
					var side := out_.cross(Vector3.UP).normalized() if absf(out_.y) < 0.95 else Vector3.RIGHT
					_petal(b, c, (out_ * 0.6 + side * cos(h) + out_.cross(side) * sin(h)).normalized(), 0.105, 0.075, 0.0, Color("f0a92c"), Color("fbd768"))
	var out := b.mesh(_block)
	if balls.is_empty():
		return out
	var leaf := load(MESHES + "shrub_green.res") as Mesh
	var crown := SurfaceTool.new()
	for q: Array in balls:
		var middle: Vector3 = stem.call(q[0]) + Vector3(cos(q[1]), 0, sin(q[1])) * float(q[2]) + Vector3(0, -0.22 * float(q[3]), 0)
		crown.append_from(leaf, 0, Transform3D(Basis(Vector3.UP, float(q[1]) * 1.7).scaled(Vector3.ONE * float(q[3])), middle))
	crown.commit(out)
	out.surface_set_material(1, leaf.surface_get_material(0))
	return out

# --- Lamp Night (founder, 28 December 2026: a festival, and a whole day round it) -------

## The rows for the meal, across the circle: where one sits (x, z), and the way they look.
const MEAL_FAR := [[-3.0, -1.55], [-1.8, -1.60], [-0.6, -1.62], [0.6, -1.62], [1.8, -1.60], [3.0, -1.55]]
const MEAL_NEAR := [[-3.0, 2.15], [-1.8, 2.20], [-0.6, 2.22], [0.6, 2.22], [1.8, 2.20], [3.0, 2.15]]
const RIM_LAMPS := 40
const KITES_AT := Vector2(-9.0, -52.0)

func _paving() -> float:
	return (_top.get_node("Square") as Node3D).position.y + 0.60

func _lamp_night() -> void:
	var g := _group("Festival")
	g.set_script(load("res://scripts/village/village_finery.gd"))
	_finery(g)
	_round_the_tree(g)
	_the_meal(g)
	_the_kites(g)
	_small_props(g)
	_where_children_hide(g)
	_light_at_ones_door(g)

## Two poles and a string of mango leaves and marigolds between them, before a door.
func _arch(b: Blocks, wide: float, high: float) -> void:
	for s: float in [-1.0, 1.0]:
		b.drum(Vector3(s * wide * 0.5, -0.1, 0), 0.045, 0.034, high + 0.25, Color("b99a5a"), 7)
		for k in 3:
			b.drum(Vector3(s * wide * 0.5, 0.55 + k * 0.72, 0), 0.050, 0.050, 0.03, Color("8f7440"), 7)
		for k in 7:                                      # a tuft of leaves at the top
			var a := TAU * k / 7.0 + s
			_petal(b, Vector3(s * wide * 0.5, high + 0.12, 0), Vector3(cos(a), 0.55, sin(a)).normalized(), 0.62, 0.17, -0.16, Color("3f7a34"), Color("79a84a"))
	var n := 22
	var sag := func(t: float) -> Vector3: return Vector3((t - 0.5) * wide, high - 0.34 * sin(PI * t), 0.0)
	for k in n:
		var p: Vector3 = sag.call(float(k) / n)
		var q: Vector3 = sag.call(float(k + 1) / n)
		b.rail(p, q, 0.022, Color("d8c890"))
		var mid := (p + q) * 0.5
		if k % 2 == 0:                                   # a mango leaf hangs, a marigold sits between
			_petal(b, mid, Vector3(0.10 * sin(k * 2.1), -1.0, 0.22).normalized(), 0.30, 0.095, 0.05, Color("2f6b2e"), Color("5f9a3c"))
			_petal(b, mid, Vector3(0.10 * sin(k * 2.1), -1.0, -0.22).normalized(), 0.28, 0.095, 0.05, Color("2a6129"), Color("558f38"))
		else:
			b.drum(mid - Vector3(0, 0.055, 0), 0.050, 0.062, 0.040, Color("e88a1c"), 8)
			b.drum(mid - Vector3(0, 0.015, 0), 0.062, 0.020, 0.035, Color("f6ab34") if k % 4 == 1 else Color("f0c23c"), 8)

func _finery(g: Node3D) -> void:
	var b := Blocks.new()
	_arch(b, 2.9, 2.55)
	var arch := b.mesh(_block)
	_keep(arch, "festival_arch.res")
	b = Blocks.new()
	_clay_lamp(b, Vector3.ZERO, 1.0)
	var bowl := b.mesh(load(TO + "leaf_lamp.tres"))
	_keep(bowl, "clay_lamp.res")
	var powder := ShaderMaterial.new()
	powder.shader = load("res://shaders/village/village_powder.gdshader")
	powder.set_shader_parameter("brush", load("res://assets/village/textures/brush.png"))
	powder.set_shader_parameter("powder", load("res://assets/village/textures/ready_pattern.png"))
	powder.render_priority = 1
	_keep(powder, "ready_pattern.tres")
	var arches: Array[Node3D] = []
	var patterns: Array[Node3D] = []
	var lamps := PackedVector3Array()
	var names := []
	for h: Dictionary in _d.houses:
		if h.id in ["pavilion", "potter_shed"]:
			continue
		var place := _house_place(str(h.id))
		var front := place * Vector3(0, 0, float(h.d) * 0.5 + (2.0 if h.id != "shelter" else 2.6))
		var m := MeshInstance3D.new()
		m.name = "Arch" + str(h.id).to_pascal_case()
		m.mesh = arch
		m.transform = Transform3D(place.basis, _on_land(front.x, front.z))
		m.visibility_range_end = 70.0
		g.add_child(m)
		arches.append(m)
		names.append(str(h.id))
		for s: float in [-0.95, 0.95]:
			var stand := place * Vector3(s, 0, float(h.d) * 0.5 + (1.35 if h.id != "shelter" else 1.9))
			lamps.append(_on_land(stand.x, stand.z) + Vector3(0, 0.01, 0))
		if not h.id in ["meera_house", "shelter"]:
			var before := place * Vector3(0, 0, float(h.d) * 0.5 + 3.9)
			var q := MeshInstance3D.new()
			q.name = "Pattern" + str(h.id).to_pascal_case()
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE * 2.3
			quad.orientation = PlaneMesh.FACE_Y
			q.mesh = quad
			q.material_override = powder
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var up := _lie_of_the_land(before.x, before.z)
			q.transform = Transform3D(up * place.basis, _on_land(before.x, before.z) + Vector3(0, 0.035, 0))
			q.visibility_range_end = 40.0
			g.add_child(q)
			patterns.append(q)
	var gate := MeshInstance3D.new()                     # and one over the red road, for whoever arrives
	gate.name = "ArchRedRoad"
	gate.mesh = arch
	gate.transform = Transform3D(Basis(Vector3.UP, 0.10).scaled(Vector3(1.55, 1.30, 1.0)), _on_land(14.5, 44.2))
	gate.visibility_range_end = 90.0
	g.add_child(gate)
	arches.append(gate)
	g.set("arches", arches)
	g.set("patterns", patterns)
	g.set("houses", " ".join(PackedStringArray(names)))
	g.set("door_lamps", lamps)
	g.set("bowl", bowl)

## How the ground leans here, so that what lies on it lies on it.
func _lie_of_the_land(x: float, z: float) -> Basis:
	var e := 0.6
	var n := Vector3(at(x - e, -z) - at(x + e, -z), 2.0 * e, at(x, -z + e) - at(x, -z - e)).normalized()
	return Basis(Quaternion(Vector3.UP, n))

func _round_the_tree(g: Node3D) -> void:
	var middle := (_top.get_node("Square") as Node3D).position
	var y := _paving()
	var rim := PackedVector3Array()
	for k in RIM_LAMPS:                                  # from the Keeper's side both ways round, meeting behind the tree
		var a := PI * 0.5 + PI * float((k + 1) / 2) / (RIM_LAMPS * 0.5) * (1.0 if k % 2 == 0 else -1.0)
		rim.append(Vector3(middle.x + cos(a) * 12.75, y + 0.012, middle.z + sin(a) * 12.75))
	g.set("rim_lamps", rim)
	var big := MeshInstance3D.new()                      # what Anu draws in the afternoon: one's own pattern, large
	big.name = "BigPattern"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 6.0
	quad.orientation = PlaneMesh.FACE_Y
	big.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/village/village_powder.gdshader")
	paint.set_shader_parameter("brush", load("res://assets/village/textures/brush.png"))
	paint.set_shader_parameter("powder", load("res://assets/village/textures/ready_pattern.png"))
	paint.render_priority = 1
	big.material_override = paint
	big.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	big.position = Vector3(middle.x, y + 0.030, middle.z + 8.75)
	big.visible = false
	g.add_child(big)
	g.set("big_pattern", big)
	var first := _small_thing(g, "FirstLamp", Vector3(middle.x, y + 0.02, middle.z + 12.75), "Light the first lamp", 0.9)
	first.set_meta(&"prompt_anchor", Vector3(0, 0.55, 0))
	var ring := _doing_seat("DanceRing", "res://scripts/village/village_dance_ring.gd", "Join the ring")
	ring.position = Vector3(middle.x, y, middle.z + 8.75 + 3.6)
	ring.set("clip", "dance")
	ring.set("settle_distance", 8.5)
	ring.set("framing_offset", Vector2(0.0, -0.4))
	ring.set("seated_zoom_range", Vector2(3.0, 12.0))
	(ring.get_node("StandPoint") as Marker3D).position = Vector3(0, 0.001, 0)
	(ring.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.01, 0)
	_seat_done(ring)
	ring.set("middle", Vector3(middle.x, y, middle.z + 8.75))

func _the_meal(g: Node3D) -> void:
	var y := _paving()
	var b := Blocks.new()                                # half a banana leaf, what is on it already, and room for the rice
	for k in 8:
		var x0 := -0.30 + k * 0.075
		var w0 := 0.135 * sqrt(maxf(0.0, 1.0 - pow((x0 - 0.05) / 0.37, 4.0)))
		var w1 := 0.135 * sqrt(maxf(0.0, 1.0 - pow((x0 + 0.025) / 0.37, 4.0)))
		for s: float in [-1.0, 1.0]:
			var q := [Vector3(x0, 0.010, 0), Vector3(x0 + 0.075, 0.010, 0), Vector3(x0 + 0.075, 0.018, s * w1), Vector3(x0, 0.018, s * w0)]
			b.face(q if s < 0.0 else [q[3], q[2], q[1], q[0]], Color("5f9a3f") if k % 2 == 0 else Color("6aa648"))
	b.rail(Vector3(-0.33, 0.012, 0), Vector3(0.30, 0.012, 0), 0.012, Color("a9c46a"))
	for q: Array in [[-0.20, -0.065, "d9a02e", 0.036], [-0.12, -0.075, "4f7f2c", 0.034], [-0.04, -0.072, "b5482a", 0.030], [0.20, -0.055, "e8b63c", 0.034], [0.20, 0.050, "f4e9c8", 0.030]]:
		b.drum(Vector3(q[0], 0.016, q[1]), q[3], float(q[3]) * 0.72, 0.016, Color(str(q[2])), 9)
		b.drum(Vector3(q[0], 0.032, q[1]), float(q[3]) * 0.72, float(q[3]) * 0.25, 0.010, Color(str(q[2])).lightened(0.10), 9)
	var leaf := b.mesh(_block)
	_keep(leaf, "meal_leaf.res")
	b = Blocks.new()                                     # the rice, one whole portion
	b.drum(Vector3.ZERO, 0.085, 0.070, 0.022, Color("f6f1e4"), 11)
	b.drum(Vector3(0, 0.022, 0), 0.070, 0.040, 0.022, Color("fbf7ec"), 11)
	b.drum(Vector3(0, 0.044, 0), 0.040, 0.012, 0.014, Color("ffffff"), 9)
	b.drum(Vector3(0.012, 0.050, 0.004), 0.026, 0.016, 0.010, Color("e6b13a"), 8)
	var rice := b.mesh(_block)
	_keep(rice, "meal_rice.res")
	var spread := Node3D.new()
	spread.name = "Meal"
	spread.visible = false
	g.add_child(spread)
	for row: Array in [[MEAL_FAR, 1.0, "Far"], [MEAL_NEAR, -1.0, "Near"]]:
		for i in 6:
			var q: Array = row[0][i]
			var m := MeshInstance3D.new()
			m.name = "%s%d" % [row[2], i + 1]
			m.mesh = leaf
			m.transform = Transform3D(Basis(Vector3.UP, 0.0 if row[1] > 0.0 else PI), Vector3(q[0], y + 0.004, float(q[1]) + 0.62 * float(row[1])))
			m.visibility_range_end = 40.0
			spread.add_child(m)
			var r := MeshInstance3D.new()
			r.name = "Rice"
			r.mesh = rice
			r.position = Vector3(0.06, 0.014, 0.035)
			r.visible = false
			m.add_child(r)
	b = Blocks.new()                                     # what it was cooked in: two wide clay pots on stones, a heap of leaves
	for q: Array in [[0.0, 0.0, 1.0], [1.05, 0.25, 0.78]]:
		var k: float = q[2]
		var o := Vector3(q[0], 0, q[1])
		for e in 3:
			b.box(o + Vector3(cos(e * 2.1) * 0.30 * k, 0.08, sin(e * 2.1) * 0.30 * k), Vector3(0.20, 0.17, 0.16) * k, STONE_.darkened(0.15), e * 2.1)
		b.drum(o + Vector3(0, 0.15, 0), 0.20 * k, 0.40 * k, 0.20 * k, Color("7d3f26"), 14)
		b.drum(o + Vector3(0, 0.15 + 0.20 * k, 0), 0.40 * k, 0.33 * k, 0.17 * k, Color("8f4a2c"), 14)
		b.drum(o + Vector3(0, 0.15 + 0.37 * k, 0), 0.33 * k, 0.37 * k, 0.035 * k, Color("a55a36"), 14)
		b.drum(o + Vector3(0, 0.15 + 0.372 * k, 0), 0.31 * k, 0.18 * k, 0.05 * k, Color("f4eedd") if k == 1.0 else Color("d89b34"), 14)
	for k in 6:
		b.box(Vector3(-0.95, 0.03 + k * 0.022, 0.1), Vector3(0.70, 0.018, 0.30), Color("5f9a3f").darkened(0.05 * (k % 3)), 0.12 * (k - 2))
	_put(spread, "Kitchen", b, Transform3D(Basis(), Vector3(5.2, y, 0.35)))
	g.set("meal", spread)
	var row_ := _doing_seat("ServeRow", "res://scripts/village/village_serve_row.gd", "Serve the rice")
	row_.position = Vector3(4.15, y, 0.30)
	row_.rotation.y = PI * 0.5
	row_.set("clip", "serve_wait")
	row_.set("settle_distance", 5.6)
	row_.set("framing_offset", Vector2(0.0, -0.2))
	row_.set("seated_zoom_range", Vector2(3.0, 10.0))
	row_.set("own_view", true)
	row_.set("view_degrees", 8.0)
	(row_.get_node("StandPoint") as Marker3D).position = Vector3(0, 0.001, 0)
	(row_.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.01, 0)
	_seat_done(row_)
	var places := PackedVector3Array()
	for q: Array in MEAL_FAR:
		places.append(Vector3(q[0], y, float(q[1]) + 1.38))
	row_.set("places", places)
	var mine := _doing_seat("MealPlace", "res://scripts/village/village_meal_place.gd", "Sit down and eat")
	mine.position = Vector3(MEAL_NEAR[3][0], y, MEAL_NEAR[3][1])
	mine.set("clip", "eat")
	mine.set("on_the_ground", true)
	mine.set("settle_distance", 4.6)
	mine.set("framing_offset", Vector2(0.0, -0.3))
	mine.set("seated_zoom_range", Vector2(2.6, 9.0))
	mine.set("over_the_shoulder", true)
	(mine.get_node("StandPoint") as Marker3D).position = Vector3(0, 0.001, 0)
	(mine.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.01, 0)
	_seat_done(mine)
	b = Blocks.new()                                     # a leaf folded over, tied: kept for whoever did not come
	b.box(Vector3(0, 0.045, 0), Vector3(0.26, 0.085, 0.19), Color("5f9a3f"), 0.2)
	b.box(Vector3(0, 0.090, 0), Vector3(0.20, 0.018, 0.15), Color("74ad50"), 0.2)
	b.rail(Vector3(-0.14, 0.095, -0.02), Vector3(0.14, 0.095, 0.03), 0.014, Color("e2d3a0"))
	var kept := _small_thing(g, "KeptForYou", (_top.get_node("Square") as Node3D).position + Vector3(-1.15, 1.215, 4.80), "Eat what was kept for you", 0.9)
	_put(kept, "KeptLeaf", b, Transform3D())
	kept.visible = false

func _the_kites(g: Node3D) -> void:
	var here := _on_land(KITES_AT.x, KITES_AT.y)
	var colours := [["e8483a", "f7c23a"], ["2f9fb0", "f4efe0"], ["f08a24", "7a2f6a"], ["6fae3c", "f7d64a"], ["d23c78", "ffffff"]]
	var all: Array[Node3D] = []
	for i in 5:
		var b := Blocks.new()                            # paper on two sticks, and a tail
		var one := Color(str(colours[i][0]))
		var two := Color(str(colours[i][1]))
		var top := Vector3(0, 0.62, 0)
		var low := Vector3(0, -0.70, 0)
		var l := Vector3(-0.58, 0.10, -0.06)
		var r := Vector3(0.58, 0.10, -0.06)
		var mid := Vector3(0, 0.10, 0.05)
		for f: Array in [[top, l, mid, one], [top, mid, r, two], [low, mid, l, two], [low, r, mid, one]]:
			b.face([f[0], f[1], f[2]], f[3])
			b.face([f[0], f[2], f[1]], (f[3] as Color).darkened(0.12))
		b.rail(top, low, 0.016, Color("d8c08a"))
		b.rail(l, r, 0.014, Color("d8c08a"))
		var m := _put(g, "Kite%d" % (i + 1), b, Transform3D(Basis(), here + Vector3(0, 12, 0)))
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		all.append(m)
	g.set("kites", all)
	var seat := _doing_seat("KiteField", "res://scripts/village/village_kite_field.gd", "Fly the kite")
	seat.position = here
	seat.rotation.y = atan2(-0.57, -0.82)                # down the wind (VillageKites.WIND)
	seat.set("clip", "fly")
	seat.set("settle_distance", 6.0)
	seat.set("seated_zoom_range", Vector2(3.0, 12.0))
	(seat.get_node("StandPoint") as Marker3D).position = Vector3(0, 0.001, 0)
	(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.01, 0)
	_seat_done(seat)

## Behind the houses' corners, behind the hay, the cow shed, the carts: a child fits there.
func _where_children_hide(g: Node3D) -> void:
	var all := PackedVector3Array()
	for h: Dictionary in _d.houses:
		if h.id in ["pavilion", "shelter", "potter_shed"]:   # these are open: one would see them at once
			continue
		var place := _house_place(str(h.id))
		var w := float(h.w) * 0.5
		var d := float(h.d) * 0.5
		for q: Array in [[-w - 0.75, -d + 0.8], [w + 0.75, -d + 0.8], [-w * 0.55, -d - 0.75], [w * 0.55, -d - 0.75], [-w - 0.75, d - 1.0], [w + 0.75, d - 1.0]]:
			var at_ := place * Vector3(q[0], 0, q[1])
			all.append(_on_land(at_.x, at_.z))
	for q: Array in _d.hay + _d.carts:
		for k in 4:
			var a := TAU * k / 4.0 + 0.6
			all.append(_on_land(float(q[0]) + cos(a) * 1.9, -float(q[1]) + sin(a) * 1.9))
	for q: Array in _d.firewood:
		all.append(_on_land(float(q[0]) + 0.9, -float(q[1]) - 0.9))
	for t: Dictionary in _d.trees:                       # a trunk is just wide enough, if one holds one's breath
		if t.kind in ["tree", "flowering"]:
			for q: Array in t.at:
				for k in 3:
					var a := TAU * k / 3.0 + float(q[0])
					all.append(_on_land(float(q[0]) + cos(a) * 1.0, -float(q[1]) + sin(a) * 1.0))
	for q: Array in _d.rocks:
		if float(q[2]) >= 1.6:
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				all.append(_on_land(float(q[0]) + cos(a) * (float(q[2]) * 0.6 + 0.6), -float(q[1]) + sin(a) * (float(q[2]) * 0.6 + 0.6)))
	var tree := (_top.get_node("Square") as Node3D).position
	for k in 6:                                          # and behind the great trunk itself
		var a := TAU * k / 6.0
		all.append(Vector3(tree.x + cos(a) * 5.6, _paving(), tree.z + sin(a) * 5.6))
	g.set("hides", all)

func _light_at_ones_door(g: Node3D) -> void:
	var lamps: PackedVector3Array = g.get("door_lamps")
	var i := str(g.get("houses")).split(" ").find("player_house")
	var mine := _small_thing(g, "MyDoorLight", lamps[i * 2 + 1], "Set the light at your door", 1.1)
	mine.set_script(load("res://scripts/village/village_home_light.gd"))
	mine.set("which", i * 2 + 1)
	mine.set_meta(&"prompt_anchor", Vector3(0, 0.6, 0))

## What people have in their hands on this day.
func _small_props(g: Node3D) -> void:
	var held := StandardMaterial3D.new()                 # it stays whole however near one looks
	held.vertex_color_use_as_albedo = true
	held.vertex_color_is_srgb = true
	held.cull_mode = BaseMaterial3D.CULL_DISABLED
	held.roughness = 0.9
	held.metallic_specular = 0.2
	_keep(held, "held.tres")
	var b := Blocks.new()                                # the crier's flat drum, hung before him
	for k in 18:
		var a := TAU * k / 18.0
		var c := TAU * (k + 1) / 18.0
		var p := Vector3(cos(a), sin(a), 0) * 0.20
		var q := Vector3(cos(c), sin(c), 0) * 0.20
		var back := Vector3(0, 0, 0.085)
		b.face([p, q, q + back, p + back], Color("8a4a26") if k % 3 != 0 else Color("a8433a"))
		b.face([p + back, q + back, back], Color("ead7ae"))
		b.face([q, p, Vector3.ZERO], Color("d9c08e"))
	b.drum(Vector3(0, 0, 0), 0.0, 0.0, 0.0, Color.WHITE, 3)
	_keep(b.mesh(held), "drum.res")
	b = Blocks.new()                                     # a wide wooden bowl of rice for the arm
	b.drum(Vector3.ZERO, 0.11, 0.19, 0.12, Color("8a5a34"), 14)
	b.drum(Vector3(0, 0.105, 0), 0.175, 0.09, 0.06, Color("f8f3e6"), 14)
	_keep(b.mesh(held), "serving_bowl.res")
	b = Blocks.new()                                     # and what it is given with
	b.rail(Vector3(0, 0, -0.10), Vector3(0, -0.02, 0.17), 0.020, Color("7a4f2e"))
	b.drum(Vector3(0, -0.045, 0.205), 0.028, 0.050, 0.030, Color("8a5a34"), 9)
	_keep(b.mesh(held), "ladle.res")
	b = Blocks.new()                                     # flowers for a cow's brow
	for k in 13:
		var a := lerpf(-1.25, 1.25, k / 12.0)
		var p := Vector3(sin(a) * 0.125, 0.035 + cos(a) * 0.055, 0.02)
		b.drum(p - Vector3(0, 0.022, 0), 0.026, 0.033, 0.022, Color("e88a1c") if k % 2 == 0 else Color("fbf3e2"), 7)
		b.drum(p, 0.033, 0.010, 0.018, Color("f6ab34") if k % 2 == 0 else Color("ffffff"), 7)
	_keep(b.mesh(held), "cow_flowers.res")
	b = Blocks.new()                                     # a ribbon round a horn, its two ends hanging, a small bell at each
	for k in 3:
		b.drum(Vector3(0, -0.026 + k * 0.018, 0), 0.040, 0.039, 0.016, [Color("f2b632"), Color("e23a5c"), Color("f2b632")][k], 9)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(0, 0.0, s * 0.052), Vector3(0.030, 0.034, 0.040), Color("e23a5c"))
		var last := Vector3(0, -0.012, s * 0.046)
		for k in 4:
			var next := last + Vector3(0.010 * sin(k * 1.9 + s), -0.040, s * (0.016 - 0.007 * k))
			b.rail(last, next, 0.022 if k % 2 == 0 else 0.018, Color("e23a5c") if k % 2 == 0 else Color("f2b632"))
			last = next
		b.drum(last - Vector3(0, 0.024, 0), 0.017, 0.009, 0.026, Color("e8b83c"), 7)
	_keep(b.mesh(held), "horn_rings.res")
	b = Blocks.new()                                     # small bells round an ankle
	for k in 9:
		var a := TAU * k / 9.0
		b.drum(Vector3(cos(a) * 0.052, -0.018, sin(a) * 0.052), 0.014, 0.010, 0.022, Color("e8b83c"), 6)
	_keep(b.mesh(held), "anklet.res")
	b = Blocks.new()                                     # a mango, and the basket it ran away from
	for q: Array in [[0.0, 0.020, 0.046, 0.022, "d98a24"], [0.022, 0.046, 0.054, 0.026, "eda32c"], [0.048, 0.054, 0.040, 0.026, "f2b838"], [0.074, 0.040, 0.012, 0.020, "e9b53a"]]:
		b.drum(Vector3(0, q[0], 0), q[1], q[2], q[3], Color(str(q[4])), 9)
	b.rail(Vector3(0, 0.092, 0), Vector3(0.006, 0.112, 0), 0.007, Color("5a3d20"))
	_petal(b, Vector3(0, 0.098, 0), Vector3(0.8, 0.35, 0.2).normalized(), 0.055, 0.022, 0.004, Color("3f7a34"), Color("6b9a44"))
	_keep(b.mesh(held), "mango.res")
	b = Blocks.new()
	for k in 4:
		b.drum(Vector3(0, k * 0.050, 0), 0.155 + k * 0.014, 0.170 + k * 0.014, 0.050, Color("b98a4a") if k % 2 == 0 else Color("a5763a"), 13)
	b.drum(Vector3(0, 0.20, 0), 0.222, 0.206, 0.022, Color("8f6430"), 13)
	b.drum(Vector3(0, 0.17, 0), 0.19, 0.19, 0.004, Color("5a3d20"), 13)
	_keep(b.mesh(held), "basket.res")
	b = Blocks.new()                                     # a pot not yet fired, for both hands; its middle where it is held
	for q: Array in [[-0.13, 0.070, 0.130, 0.060], [-0.07, 0.130, 0.150, 0.065], [-0.005, 0.150, 0.110, 0.070], [0.065, 0.110, 0.075, 0.030], [0.095, 0.075, 0.098, 0.028]]:
		b.drum(Vector3(0, q[0], 0), q[1], q[2], q[3], Color("8c5a42").lightened(0.05 * sin(float(q[0]) * 40.0)), 14)
	b.drum(Vector3(0, 0.121, 0), 0.080, 0.080, 0.003, Color("4a2a1c"), 14)
	_keep(b.mesh(held), "errand_pot.res")
	for bird: bool in [false, true]:                     # wings and a body, flapped by their shader (x: out along the wing)
		b = Blocks.new()
		var one := Color("4f9a3a") if bird else Color("ffffff")
		var two := Color("8fc94a") if bird else Color("fff1d6")
		var k := 1.0 if bird else 0.27
		for s: float in [-1.0, 1.0]:
			var wing := [Vector3(s * 0.05, 0, 0.13), Vector3(s * 0.34, 0, 0.05), Vector3(s * 0.40, 0, -0.10), Vector3(s * 0.05, 0, -0.09)] if bird else [Vector3(s * 0.02, 0, 0.12), Vector3(s * 0.34, 0, 0.26), Vector3(s * 0.40, 0, 0.0), Vector3(s * 0.03, 0, -0.02)]
			var low := [Vector3(s * 0.03, 0, -0.02), Vector3(s * 0.34, 0, -0.02), Vector3(s * 0.24, 0, -0.26), Vector3(s * 0.03, 0, -0.10)]
			for f: Array in ([wing] if bird else [wing, low]):
				var f_ := f.map(func(v: Vector3) -> Vector3: return v * k)
				b.face(f_, one if f == wing else two)
				b.face([f_[3], f_[2], f_[1], f_[0]], (one if f == wing else two).darkened(0.10))
		if bird:
			b.rail(Vector3(0, 0, -0.14), Vector3(0, 0.01, 0.16), 0.075, Color("5fae42"))
			b.rail(Vector3(0, 0, -0.12), Vector3(0, -0.01, -0.46), 0.035, Color("3f8a5a"))
			b.rail(Vector3(0, 0.01, 0.16), Vector3(0, 0.0, 0.235), 0.045, Color("d8442e"))
		else:
			b.rail(Vector3(0, 0, -0.10) * k, Vector3(0, 0, 0.14) * k, 0.006, Color("3a2a1c"))
		var flaps := ShaderMaterial.new()
		flaps.shader = load("res://shaders/village/village_wings.gdshader")
		flaps.set_shader_parameter("reach", 0.40 * k)
		flaps.set_shader_parameter("beats", 5.2 if bird else 9.0)
		flaps.set_shader_parameter("lifts", 0.75 if bird else 1.15)
		_keep(flaps, "wings_%s.tres" % ("bird" if bird else "butterfly"))
		_keep(b.mesh(flaps), "%s.res" % ("parrot" if bird else "butterfly"))

# --- one day in the village (founder's plan, 27 December 2026) -----------------------

## Ravi's strips for planting by hand: the first seedling, in the field between the
## red road and the great tree (x, z).
const RICE_FROM := Vector2(1.2, 14.3)
## Who stands where on the shore when the lamps are set: x, z.
const SHORE := {"Anu": [23.15, 21.70], "Meera": [21.45, 24.6], "Villager6": [21.2, 25.5], "Villager7": [20.9, 26.3], "Kumar": [23.3, 19.2], "Ravi": [23.3, 20.05], "Villager": [21.5, 22.2],
	"Villager2": [20.65, 27.2], "Villager3": [20.4, 28.1], "Villager4": [20.05, 29.3], "Villager5": [22.1, 17.7]}
const MY_LAMP := Vector2(23.35, 20.90)
## The other light: beyond the far shore, among the trees.
const FAR_LIGHTS := [Vector3(82.5, 3.1, 50.0), Vector3(87.0, 3.0, 40.0), Vector3(74.0, 3.0, 59.5), Vector3(86.0, 3.2, 29.0), Vector3(79.0, 3.4, 54.0)]
const COT_AT := Vector2(-33.2, 16.25)

func _pattern_place() -> Transform3D:
	var door := _house_place("meera_house")
	var here := door * Vector3(0.25, 0.0, 5.80)
	return Transform3D(door.basis, Vector3(here.x, at(here.x, -here.z), here.z))

func _on_land(x: float, z: float) -> Vector3:
	return Vector3(x, maxf(at(x, -z), _ghat(x, z)), z)

func _the_day() -> void:
	var friends := _group("Friends")
	_the_pattern(friends)
	_the_rice(friends)
	var wheel := _on_land(25.35, 7.35)
	_friend(friends, "Kumar", "pot", Vector2(12.4, 17.0), wheel, Vector3(24.0, 0, 8.3) - Vector3(25.35, 0, 7.35), {"invites": "The wheel is free, and so is the clay. What comes out of it is between the two of you.",
		"thanks": "It leans a little. Good. Straight pots are bought. Leaning ones are made.", "gives": "And take this small lamp. You will want it tonight, at the lake.", "keepsake": "lamp",
		"points_on": "When the light turns red, follow the children. They always know where to go.",
		"invites_again": "The clay remembers you. Sit.\nYesterday's pot is still thinking about its shape. Make it a brother.", "thanks_again": "This one has a belly like my uncle. I mean it kindly.\nPut it in the shade and forget it. That is the whole secret."})
	_the_lake_lamps()
	_the_cot()
	_the_shelf()
	_lamp_night()

func _friend(parent: Node, person: String, thing: String, hours: Vector2, place: Vector3, looks: Vector3, words: Dictionary) -> void:
	var f := Node.new()
	f.name = person
	f.set_script(load("res://scripts/village/village_friend.gd"))
	parent.add_child(f)
	f.set("person", _top.get_node("Life/" + person))
	f.set("called", person)
	f.set("thing", thing)
	f.set("hours", hours)
	f.set("place", place)
	f.set("looks", looks.normalized())
	for k: String in words:
		f.set(k, words[k])

func _the_pattern(friends: Node) -> void:
	var g := _group("Pattern")
	var place := _pattern_place()
	g.transform = place
	var sheet := MeshInstance3D.new()
	sheet.name = "Powder"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.5
	quad.orientation = PlaneMesh.FACE_Y
	sheet.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/village/village_powder.gdshader")
	paint.set_shader_parameter("brush", load("res://assets/village/textures/brush.png"))
	paint.render_priority = 1
	sheet.material_override = paint
	sheet.position.y = 0.035                             # over the ground's own small unevenness
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visibility_range_end = 45.0
	g.add_child(sheet)
	var petals: Array[Node3D] = []
	var head := Blocks.new()
	for ring: Array in [[0.050, 0.0, "e08a1e"], [0.041, 0.016, "f0a42c"], [0.026, 0.030, "f8c548"]]:
		head.drum(Vector3(0, ring[1], 0), ring[0], float(ring[0]) * 0.72, 0.020, Color(str(ring[2])), 9)
	var marigold := head.mesh(_block)
	_keep(marigold, "marigold_head.res")
	for k in 9:
		var m := MeshInstance3D.new()
		m.name = "Marigold%d" % k
		m.mesh = marigold
		var r := 0.0 if k == 0 else 0.285 * (3.0 if k % 2 == 1 else 2.0 * sqrt(2.0))
		m.position = Vector3(cos(TAU * (k - 1) / 8.0) * r, 0.02, sin(TAU * (k - 1) / 8.0) * r)
		m.visible = false
		m.visibility_range_end = 30.0
		g.add_child(m)
		petals.append(m)
	var lens := Marker3D.new()
	lens.name = "Lens"
	lens.transform = Transform3D(Basis(), Vector3(0, 2.75, -1.35)).looking_at(Vector3(0, 0, 0.12))
	g.add_child(lens)
	var seat := _doing_seat("Pattern", "res://scripts/village/village_pattern.gd", "Draw the morning pattern")
	seat.transform = place * Transform3D(Basis(), Vector3(0, 0, 1.52))
	seat.set("on_the_ground", true)
	seat.set("clip", "draw")
	seat.set("settle_distance", 7.0)
	seat.set("framing_offset", Vector2(0.0, -0.5))
	seat.set_meta(&"prompt_anchor", Vector3(0, 0.75, -1.4))
	(seat.get_node("StandPoint") as Marker3D).position = Vector3(0, 0, 0.45)
	(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.01, 0)
	_seat_done(seat)
	seat.set("sheet", sheet)
	seat.set("lens", lens)
	seat.set("petals", petals)
	var stands := place * Vector3(1.95, 0, -0.35)
	_friend(friends, "Meera", "pattern", Vector2(6.0, 12.2), _on_land(stands.x, stands.z), place.origin - stands, {"invites": "You are awake early too. Come, help me with my doorstep. One finger is enough.",
		"begins": "Begin anywhere you like. It always comes out right. That is the secret of it.", "thanks": "Look at that. By evening it will be gone, under everybody's feet. Tomorrow we draw another.",
		"gives": "Here, a little of the powder, in a shell. For a door of your own, some day.", "keepsake": "shell", "points_on": "Ravi has let the water into his field. He likes company, though he will never say so.",
		"invites_again": "There is the morning hand I was hoping for. The dots are waiting.\nI dreamed of a pattern, and forgot it. You draw, and I will remember.", "thanks_again": "Yesterday's was good too. The wind liked it so much, it took it along.\nAnu says yours look like stars that sat down to rest."})

func _the_rice(friends: Node) -> void:
	var g := _group("RiceStrips")
	var water := 1.75
	for f: Dictionary in _d.fields:
		if f.wet and Geometry2D.is_point_in_polygon(Vector2(RICE_FROM.x + 2.0, -RICE_FROM.y - 1.0), PackedVector2Array(_line(f.at))):
			water = float(f.z) - 0.06
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var tuft := _seedling()
	_keep(tuft, "seedling.res")
	mm.mesh = tuft
	mm.instance_count = 12 * 2 * 5
	mm.visible_instance_count = 0
	_keep(mm, "seedlings.res")
	var all := MultiMeshInstance3D.new()
	all.name = "Seedlings"
	all.multimesh = mm
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.visibility_range_end = 60.0
	all.custom_aabb = AABB(Vector3(RICE_FROM.x - 1.0, water - 0.4, RICE_FROM.y - 1.0), Vector3(8, 1.6, 7))
	g.add_child(all)
	var stand := _on_land(2.3, 11.2)
	var seat := _doing_seat("RiceRow", "res://scripts/village/village_rice_row.gd", "Plant rice with Ravi")
	seat.position = stand
	seat.rotation.y = PI                                 # towards the field
	seat.set("clip", "wade")
	seat.set("settle_distance", 7.0)
	seat.set("framing_offset", Vector2(0.0, -0.3))
	seat.set("seated_zoom_range", Vector2(3.0, 12.0))
	seat.set("own_view", true)
	seat.set("view_degrees", 28.0)
	seat.set_meta(&"prompt_anchor", Vector3(0, 1.0, -0.6))
	(seat.get_node("StandPoint") as Marker3D).position = Vector3(0, 0.001, 0)
	(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.01, 0)
	_seat_done(seat)
	seat.set("seedlings", all)
	seat.set("from", Vector3(RICE_FROM.x, water, RICE_FROM.y))
	seat.set("along", Vector3.RIGHT)
	seat.set("beside", Vector3.BACK)
	seat.set("splash", load("res://assets/village/sounds/paddle.wav"))
	_friend(friends, "Ravi", "rice", Vector2(8.2, 13.6), _on_land(3.9, 11.0), Vector3(-0.6, 0, 1.0), {"invites": "Come in, come in. It is only mud, it does not bite. Take a handful of seedlings.",
		"begins": "One here, one there. Do not hurry the rice. It has never once hurried for me.", "thanks": "A whole row. When it turns gold, you will know which one is yours.",
		"gives": "Take this ear, from last year. Keep it dry, and it keeps its smell.", "keepsake": "rice", "points_on": "The sun is high. Go and sit with the Keeper. Everybody does, and nobody can say why.",
		"invites_again": "Your row is asking about you. Come and see it, and plant the next.\nThe water is warm today. My feet told me before the sun did.", "thanks_again": "Look how the first one stands up already. It is showing off for you.\nGood. Now comes the hardest part of farming. We wait."})

## A few young blades of rice; white, so that each may take its age's colour.
func _seedling() -> ArrayMesh:
	var b := Blocks.new()
	for i in 9:
		var a := i * 2.4
		var way := Vector3(cos(a) * 0.34, 1.0, sin(a) * 0.34).normalized()
		_petal(b, Vector3(cos(a), 0, sin(a)) * 0.016, way, 0.42 + 0.05 * (i % 3), 0.046, -0.10, Color(0.62, 0.66, 0.55), Color(1.0, 1.0, 0.86))
	var m := b.mesh(null)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.9
	paint.metallic_specular = 0.1
	_keep(paint, "seedling.tres")
	m.surface_set_material(0, paint)
	return m

func _the_lake_lamps() -> void:
	var g := Node3D.new()
	g.name = "LakeLamps"
	g.set_script(load("res://scripts/village/village_lamps.gd"))
	_top.add_child(g)
	var b := Blocks.new()                                # a leaf folded into a small boat, a clay lamp in it
	for k in 8:
		var a := TAU * k / 8.0
		_petal(b, Vector3(cos(a), 0, sin(a)) * 0.02, Vector3(cos(a), 0.30, sin(a)).normalized(), 0.115, 0.085, 0.012, Color("4c7a34"), Color("6f9c48"))
	for k in 11:                                         # marigold and jasmine laid round the lamp
		var a := TAU * k / 11.0 + 0.2
		_petal(b, Vector3(cos(a), 0, sin(a)) * 0.052 + Vector3(0, 0.014, 0), Vector3(cos(a), 0.55, sin(a)).normalized(), 0.040, 0.034, 0.0, Color("e98a1c") if k % 3 != 0 else Color("fbf3e2"), Color("ffb63a") if k % 3 != 0 else Color("ffffff"))
	_clay_lamp(b, Vector3(0, 0.010, 0), 0.72)
	var lit := StandardMaterial3D.new()                  # its own flame warms it from within
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	lit.cull_mode = BaseMaterial3D.CULL_DISABLED
	lit.roughness = 0.9
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.50, 0.16)
	lit.emission_energy_multiplier = 0.10
	_keep(lit, "leaf_lamp.tres")
	var bowl := b.mesh(lit)
	_keep(bowl, "leaf_lamp.res")
	var stands := {}
	for who: String in SHORE:
		var here := _on_land(SHORE[who][0], SHORE[who][1])
		stands[who] = [here, Vector3(0.86, 0, 0.50 if float(SHORE[who][1]) < 24.0 else 0.30).normalized()]
	var mine := Area3D.new()
	mine.name = "MyLamp"
	mine.collision_layer = PhysicsLayers.INTERACTABLES
	mine.collision_mask = NOTHING
	mine.set_script(load("res://scripts/village/village_lamp_offer.gd"))
	var spot := _on_land(MY_LAMP.x, MY_LAMP.y)
	mine.transform = Transform3D(Basis(), spot).looking_at(spot + Vector3(0.86, 0, 0.50))
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.7
	ball.position.y = 0.5
	mine.add_child(ball)
	var words := Node.new()
	words.name = "Words"
	words.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	words.set("words", "Set your lamp on the water")
	words.set("height", 1.0)
	mine.add_child(words)
	var held := Node3D.new()
	held.name = "Held"
	held.top_level = true
	mine.add_child(held)
	held.scale = Vector3.ONE * 0.85
	for part: Array in [[bowl, Vector3.ZERO]]:
		var m := MeshInstance3D.new()
		m.name = "Part%d" % held.get_child_count()
		m.mesh = part[0]
		m.position = part[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		held.add_child(m)
	g.add_child(mine)
	mine.set("in_the_hands", held)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.position = Vector3(25.2, 1.35, 22.6)
	glow.light_color = Color(1.0, 0.58, 0.24)
	glow.light_energy = 0.0
	glow.omni_range = 9.5
	glow.omni_attenuation = 1.1
	g.add_child(glow)
	g.set("bowl", bowl)
	g.set("stands", stands)
	g.set("offer", mine)
	g.set("glow", glow)
	g.set("water", float(_d.water) + 0.02)
	g.set("far_places", PackedVector3Array(FAR_LIGHTS))

func _the_cot() -> void:
	var g := _group("Cot")
	var here := Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.12), _on_land(COT_AT.x, COT_AT.y))
	var b := Blocks.new()
	for q: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		b.drum(Vector3(float(q[0]) * 0.40, -0.05, float(q[1]) * 0.93), 0.042, 0.050, 0.55, WOOD_, 8)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 0.40, 0.405, 0), Vector3(0.06, 0.06, 1.86), WOOD_)
		b.box(Vector3(0, 0.405, s * 0.93), Vector3(0.80, 0.06, 0.06), WOOD_)
	for k in 22:                                         # woven rope, this way and that
		b.box(Vector3(0, 0.428 + 0.005 * (k % 2), -0.88 + k * 0.0838), Vector3(0.78, 0.016, 0.060), Color("d9c79a") if k % 2 == 0 else Color("cbb680"))
	b.box(Vector3(0, 0.475, 0.74), Vector3(0.52, 0.075, 0.26), Color("c9583c"))      # a small pillow and a folded cloth
	b.box(Vector3(0.02, 0.452, -0.70), Vector3(0.66, 0.035, 0.36), Color("e9dfc6"))
	_put(g, "CotFrame", b, here)
	var foot := here * Vector3(-0.80, 0, -0.72)
	var gift := _small_thing(g, "NotOneOfOurs", _on_land(foot.x, foot.z) + Vector3(0, 0.03, 0), "What is this?", 0.6)
	b = Blocks.new()
	_keepsake(b, "their_lamp")
	_put(gift, "Drawn", b, Transform3D(Basis().scaled(Vector3.ONE * 1.5), Vector3.ZERO))
	_box_solid(here * Transform3D(Basis(), Vector3(0, 0.22, 0)), Vector3(0.86, 0.46, 1.95))
	var seat := _doing_seat("Cot", "res://scripts/village/village_cot.gd", "Lie down for the night")
	seat.transform = here
	seat.set("settle_distance", 7.0)
	seat.set("framing_offset", Vector2(0.0, -0.5))
	seat.set_meta(&"prompt_anchor", Vector3(0, 0.95, 0))
	(seat.get_node("StandPoint") as Marker3D).position = Vector3(-0.98, 0, 0)
	(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, 0.44, 0.05)
	_seat_done(seat)

## One's own shelf, on the other side of the door from the pots.
const SHELF_AT := Vector3(2.15, 0.66, 1.60)

func _the_shelf() -> void:
	var home := _house_place("player_house")
	var b := Blocks.new()
	b.box(Vector3(SHELF_AT.x, SHELF_AT.y - 0.03, SHELF_AT.z), Vector3(3.0, 0.05, 0.40), Color("8a5f3a"))
	b.box(Vector3(SHELF_AT.x, SHELF_AT.y - 0.001, SHELF_AT.z), Vector3(2.7, 0.010, 0.30), Color("a8433a"))
	for s: float in [-1.3, 0.0, 1.3]:
		b.box(Vector3(SHELF_AT.x + s, (SHELF_AT.y - 0.055 + FLOOR) * 0.5, SHELF_AT.z), Vector3(0.26, SHELF_AT.y - 0.055 - FLOOR, 0.32), STONE_)
	var g := _group("Keepsakes")
	_put(g, "KeepsakePlank", b, home)
	var shelf := Node3D.new()
	shelf.name = "Shelf"
	shelf.set_script(load("res://scripts/village/village_keepsake_shelf.gd"))
	shelf.transform = home * Transform3D(Basis(), SHELF_AT + Vector3(0, 0.006, 0))
	g.add_child(shelf)
	var all := ["thread", "shell", "rice", "lamp", "leaf", "stone", "red_thread", "feather", "their_lamp"]
	for i in all.size():
		b = Blocks.new()
		_keepsake(b, all[i])
		var m := _put(shelf, "Keepsake" + str(all[i]).to_pascal_case(), b, Transform3D(Basis(Vector3.UP, 0.3 * sin(i * 2.0)), Vector3((i - 4.0) * 0.315, 0, 0)).scaled_local(Vector3.ONE * 1.2))
		m.name = str(all[i]).to_pascal_case()
		m.visible = false
		m.visibility_range_end = 26.0
	var there := home * (SHELF_AT + Vector3(0, 0.12, 0.35))
	_small_thing(g, "Look", there, "Look at your keepsakes", 0.7)

## Something small to touch: a ball round it, its words, and what is drawn there.
func _small_thing(parent: Node, called: String, place: Vector3, words: String, reach: float) -> Area3D:
	var thing := Area3D.new()
	thing.name = called
	thing.collision_layer = PhysicsLayers.INTERACTABLES
	thing.collision_mask = NOTHING
	thing.set_script(load("res://scripts/village/village_small_thing.gd"))
	thing.position = place
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = reach
	thing.add_child(ball)
	var say := Node.new()
	say.name = "Words"
	say.set_script(load("res://scripts/village/village_prompt_offer.gd"))
	say.set("words", words)
	say.set("height", 0.55)
	thing.add_child(say)
	parent.add_child(thing)
	return thing

func _keepsake(b: Blocks, what: String) -> void:
	match what:
		"their_lamp":                                    # a red leaf folded another way, burnt out, a blue flower in it
			for k in 5:
				var a := TAU * k / 5.0
				_petal(b, Vector3(cos(a), 0, sin(a)) * 0.012 + Vector3(0, 0.006, 0), Vector3(cos(a), 0.42, sin(a)).normalized(), 0.125, 0.105, 0.016, Color("7a1f2a"), Color("b2403c"))
			for k in 7:
				var a := TAU * k / 7.0 + 0.3
				_petal(b, Vector3(0, 0.030, 0), Vector3(cos(a), 0.55, sin(a)).normalized(), 0.058, 0.030, 0.004, Color("2436b8"), Color("6f8bff"))
			b.drum(Vector3(0, 0.040, 0), 0.012, 0.007, 0.012, Color("ffe9a0"), 7)
		"thread":                                        # a loop of garland thread, one jasmine still in it
			for k in 18:
				var a := TAU * k / 18.0
				var c := TAU * (k + 1) / 18.0
				b.rail(Vector3(cos(a) * 0.085, 0.012, sin(a) * 0.070), Vector3(cos(c) * 0.085, 0.012, sin(c) * 0.070), 0.011, Color("efe4c4"))
				b.rail(Vector3(cos(a) * 0.060, 0.020, sin(a) * 0.052), Vector3(cos(c) * 0.060, 0.020, sin(c) * 0.052), 0.010, Color("e4d5ae"))
			b.drum(Vector3(0.085, 0.018, 0), 0.010, 0.040, 0.020, Color("fffef6"), 5)
			b.drum(Vector3(0.085, 0.036, 0), 0.012, 0.004, 0.006, Color("f2cf5a"), 5)
		"shell":                                         # half a shell with white powder in it
			for k in 11:                                 # ribs from the hinge outwards, the rim a little higher
				var a := (k - 5) * 0.235
				var c := (k - 4) * 0.235
				var hinge := Vector3(0, 0.012, -0.085)
				var rib := func(w: float, far: float, up: float) -> Vector3: return hinge + Vector3(sin(w) * far, up, cos(w) * far)
				if k < 10:
					b.face([hinge, rib.call(a, 0.11, 0.004), rib.call(c, 0.11, 0.004)], Color("c99a70") if k % 2 == 0 else Color("dcb48c"))
					b.face([rib.call(a, 0.11, 0.004), rib.call(a, 0.185, 0.045), rib.call(c, 0.185, 0.045), rib.call(c, 0.11, 0.004)], Color("e6c09a") if k % 2 == 0 else Color("f6e0c6"))
					b.face([rib.call(c, 0.11, 0.004), rib.call(c, 0.185, 0.045), rib.call(a, 0.185, 0.045), rib.call(a, 0.11, 0.004)], Color("b98a62"))
			b.drum(Vector3(0, 0.014, 0.0), 0.052, 0.016, 0.028, Color("fbf8ee"), 12)
		"rice":                                          # last year's ear, tied with red
			for i in 7:
				var a := -0.42 + i * 0.14
				var tip := Vector3(sin(a) * 0.17, 0.05, cos(a) * 0.17)
				b.rail(Vector3((i - 3) * 0.004, 0.015, -0.11), tip, 0.006, Color("c9a24a"))
				for k in 5:
					b.drum(tip.lerp(Vector3(0, 0.02, -0.11), k * 0.09) - Vector3(0, 0.006, 0), 0.011, 0.006, 0.017, Color("e8c25a") if k % 2 == 0 else Color("d6a840"), 6)
			b.rail(Vector3(-0.02, 0.022, -0.055), Vector3(0.02, 0.022, -0.055), 0.022, Color("a8433a"))
		"lamp":                                          # Kumar's small clay lamp
			b.drum(Vector3.ZERO, 0.040, 0.078, 0.036, Color("b5623a"), 14)
			b.drum(Vector3(0, 0.032, 0), 0.068, 0.062, 0.003, Color("4a2a14"), 14)
			_petal(b, Vector3(0.05, 0.034, 0), Vector3(1, 0.25, 0).normalized(), 0.052, 0.05, 0.0, Color("b5623a"), Color("c47046"))
			b.rail(Vector3(0.02, 0.038, 0), Vector3(0.095, 0.050, 0), 0.007, Color("f1e7cf"))
		"leaf":                                          # a dry leaf of the great tree
			_petal(b, Vector3(-0.02, 0.014, -0.11), Vector3(0.12, 0.10, 1).normalized(), 0.24, 0.155, 0.020, Color("a86b2c"), Color("cf9338"))
			b.rail(Vector3(-0.02, 0.016, -0.17), Vector3(0.0, 0.026, 0.09), 0.006, Color("7a4a20"))
		"stone":                                         # smooth, from the lake
			for ring: Array in [[0.0, 0.048, 0.072, 0.018], [0.018, 0.072, 0.074, 0.014], [0.032, 0.074, 0.040, 0.020]]:
				b.drum(Vector3(0, ring[0], 0), ring[1], ring[2], ring[3], Color("7f8a8c").lightened(0.05 + float(ring[0]) * 3.0), 13)
			b.drum(Vector3(0, 0.0505, 0), 0.040, 0.0, 0.004, Color("a4adac"), 13)
		"red_thread":                                    # the old one from the dog's neck
			for k in 14:
				var a := TAU * k / 16.0
				var c := TAU * (k + 1) / 16.0
				b.rail(Vector3(cos(a) * 0.075, 0.010 + 0.010 * sin(k * 1.3), sin(a) * 0.075), Vector3(cos(c) * 0.075, 0.010 + 0.010 * sin((k + 1) * 1.3), sin(c) * 0.075), 0.014, Color("c2302a") if k % 2 == 0 else Color("a82420"))
			b.rail(Vector3(0.05, 0.012, -0.045), Vector3(0.12, 0.010, -0.09), 0.010, Color("c2302a"))
		"feather":
			b.rail(Vector3(-0.15, 0.02, 0), Vector3(0.10, 0.045, 0), 0.006, Color("e6dcb8"))
			for i in 12:
				for side: float in [-1.0, 1.0]:
					_petal(b, Vector3(-0.09 + i * 0.016, 0.030, 0), Vector3(0.75, 0.12, side * 0.62).normalized(), 0.060, 0.017, 0.0, Color("2c7d5c"), Color("49a86a"))
			for ring: Array in [[0.048, "3f9a5c", 0.046], [0.037, "c79a3a", 0.049], [0.026, "2aa0a8", 0.052], [0.016, "1b2f86", 0.055]]:
				b.drum(Vector3(0.11, ring[2], 0), ring[0], float(ring[0]) * 0.98, 0.003, Color(str(ring[1])), 14)

## Who they are, for now: [body, clothes, size, whose clips, pace, a child, sits on the
## ground, where in the evening (degrees round the tree as in STILL_AT, distance)].
var _swing_seat: Node3D
var _swing_pivot: Node3D
const PEOPLE := {
	"Meera": ["folk_woman", "meera", 1.03, "neighbour", 0.95, false, false, 77.0, 14.55], "Villager": ["folk_woman", "blue", 1.02, "neighbour", 0.92, false, false, 73.2, 14.55],
	"Villager 4": ["folk_woman", "ochre", 1.0, "neighbour", 0.95, false, false, 103.0, 14.55], "Villager 5": ["folk_woman", "granny", 0.96, "neighbour", 0.70, false, false, 106.8, 14.55],
	"Kumar": ["folk_man", "kumar", 0.99, "hero", 1.05, false, true, 78.0, 10.7], "Ravi": ["folk_man", "ravi", 1.0, "hero", 1.05, false, true, 103.0, 10.9],
	"Villager 2": ["folk_man", "blue_man", 0.97, "hero", 0.90, false, true, 110.0, 9.4], "Villager 3": ["folk_man", "ravi", 0.98, "hero", 1.0, false, true, 69.0, 9.3],
	"Anu": ["folk_girl_body", "anu", 0.70, "woman", 1.25, true, true, 97.5, 8.7], "Villager 6": ["folk_man", "boy", 0.66, "hero", 1.30, true, true, 102.5, 8.5], "Villager 7": ["folk_girl_body", "girl", 0.64, "woman", 1.20, true, true, 80.0, 8.6]}

## Whose house is whose: they go in at the end of the day.
const HOMES := {"Meera": "meera_house", "Anu": "meera_house", "Kumar": "potter_house", "Ravi": "farmer_house", "Villager": "tall_house", "Villager 2": "farmer_house", "Villager 3": "potter_house", "Villager 4": "long_house",
	"Villager 5": "tall_house", "Villager 6": "farmer_house", "Villager 7": "long_house"}

func _person(parent: Node, called: String, stops_: Array) -> void:
	var who: Array = PEOPLE[called]
	var one := Node3D.new()
	one.name = called.to_pascal_case()
	one.set_script(load("res://scripts/village/village_person.gd"))
	var stops := PackedVector3Array()
	for s: Array in stops_:
		stops.append(Vector3(s[0], -float(s[1]), s[2]))
	one.position = Vector3(stops[0].x, at(stops[0].x, -stops[0].y), stops[0].y)
	parent.add_child(one)
	var model := (load("res://scenes/village/people/%s.tscn" % str(who[0]).to_pascal_case()) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * float(who[2])
	one.add_child(model)
	var wears: Array[Material] = []
	if who[0] == "folk_man":
		wears.append(load("res://assets/village/people/folk_skin%s.tres" % ("_boy" if who[5] else "")))
	wears.append(load("res://assets/village/people/folk_%s.tres" % who[1]))
	one.set("wears", wears)
	var house := _house_place(HOMES[called])
	var deep := 0.0
	for h: Dictionary in _d.houses:
		deep = float(h.d) if h.id == HOMES[called] else deep
	var step := house * Vector3(0, 0, deep * 0.5 + 2.6)
	one.set("home_front", _on_land(step.x, step.z))
	one.set("home_door", house * Vector3(0, FLOOR, deep * 0.5 - 0.7))
	one.set("stops", stops)
	one.set("pace", who[4])
	one.set("child", who[5])
	one.set("on_the_ground", who[6])
	one.set("model", model)
	one.set("clips", load("res://assets/village/people/%s_animations.res" % who[3]))
	var middle := (_top.get_node("Square") as Node3D).position + Vector3(0, 0.60, 0)
	var way := Vector3(cos(deg_to_rad(float(who[7]))), 0, sin(deg_to_rad(float(who[7]))))
	var sits := middle + way * float(who[8]) + Vector3(0, 0.0 if who[6] else 0.45, 0)
	var to := middle + Vector3(0.62, 0, 4.1) - sits if who[6] else -way
	to.y = 0.0
	one.set("evening_place", Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), sits))

func _life() -> void:
	var g := _group("Life")
	_banyan_keeper(g)
	_dog(g)
	for p: Dictionary in _d.people:
		_person(g, str(p.name), p.stops)
	for a: Dictionary in _d.animals:
		for i in int(a.count):
			var s: Array = a.size
			var b := Blocks.new()
			var l := float(s[0])
			var h := float(s[1])
			var t := float(s[2])
			var c := Color(str(a.colour))
			if a.name in ["Egret", "Duck"]:
				_water_bird(b, a.name == "Egret", i)
			elif a.name in ["Goat", "Peacock", "Cat", "Squirrel", "Bullock"]:
				_small_creature(b, str(a.name), i)
			else:
				b.box(Vector3(0, h * 0.62, 0), Vector3(t, h * 0.45, l * 0.72), c)
				b.box(Vector3(0, h * 0.85, l * 0.42), Vector3(t * 0.55, h * 0.30, l * 0.26), c.darkened(0.08))
				b.box(Vector3(0, h * 0.2, 0), Vector3(t * 0.7, h * 0.4, l * 0.5), c.darkened(0.25))
			var angle := i * 2.4
			var x := float(a.x) + cos(angle) * float(a.roam) * 0.5
			var y := float(a.y) + sin(angle) * float(a.roam) * 0.5
			var w := _walker(g, "%s%d" % [str(a.name), i + 1], b, x, y)
			w.set("roam", float(a.roam))
			w.set("pace", 0.35 if h > 0.7 else 0.6)
			if a.name in ["Duck", "Butterfly"]:
				w.set_script(null)                     # these stay where they are: on the water, in the air
				w.position.y = float(_d.water) + 0.02 if a.name == "Duck" else w.position.y + 0.9 + 0.2 * (i % 3)

	var hens := _group("Hens")
	for i in (_d.hens as Array).size():
		var q: Array = _d.hens[i]
		var hen := (load("res://scenes/village/VillageHen.tscn") as PackedScene).instantiate() as Node3D
		hen.name = "Hen%d" % (i + 1)
		hen.position = Vector3(q[0], q[2], -float(q[1]))
		hen.set("roam", 1.6)
		hens.add_child(hen)

## An egret in the rice, or a duck on the water: a body like a drop, a neck, a beak.
func _water_bird(b: Blocks, tall: bool, k: int) -> void:
	var rings := []                                      # [middle, half wide, half high]
	if tall:
		rings = [[Vector3(0, 0.40, -0.27), 0.012, 0.010], [Vector3(0, 0.42, -0.18), 0.050, 0.036], [Vector3(0, 0.46, -0.04), 0.082, 0.078], [Vector3(0, 0.50, 0.08), 0.070, 0.072], [Vector3(0, 0.55, 0.15), 0.034, 0.040],
			[Vector3(0, 0.63, 0.165), 0.022, 0.024], [Vector3(0, 0.71, 0.135), 0.019, 0.021], [Vector3(0, 0.79, 0.150), 0.021, 0.023], [Vector3(0, 0.825, 0.195), 0.024, 0.024], [Vector3(0, 0.815, 0.235), 0.011, 0.010]]
	else:
		rings = [[Vector3(0, 0.15, -0.23), 0.012, 0.010], [Vector3(0, 0.10, -0.17), 0.062, 0.040], [Vector3(0, 0.065, -0.04), 0.100, 0.080], [Vector3(0, 0.075, 0.08), 0.082, 0.074], [Vector3(0, 0.13, 0.14), 0.045, 0.048],
			[Vector3(0, 0.20, 0.145), 0.034, 0.036], [Vector3(0, 0.255, 0.160), 0.042, 0.042], [Vector3(0, 0.250, 0.205), 0.026, 0.024]]
	var feathers := [Color("fbfaf4"), Color("f4f1e6"), Color("ffffff"), Color("a8794a"), Color("8b6440")]
	var c: Color = feathers[k % 3] if tall or k % 5 < 3 else feathers[k % 5]
	var sides := 7
	var ring := func(r: Array, before: Array, after: Array) -> Array:
		var way: Vector3 = ((after[0] as Vector3) - (before[0] as Vector3)).normalized()
		var up := way.cross(Vector3.RIGHT).normalized() * -1.0
		return range(sides).map(func(i: int) -> Vector3: return (r[0] as Vector3) + Vector3.RIGHT * cos(TAU * i / sides) * float(r[1]) + up * sin(TAU * i / sides) * float(r[2]))
	var shown := []
	for i in rings.size():
		shown.append(ring.call(rings[i], rings[maxi(0, i - 1)], rings[mini(rings.size() - 1, i + 1)]))
	for i in rings.size() - 1:
		for s in sides:
			var n := (s + 1) % sides
			var from_above := clampf(sin(TAU * (s + 0.5) / sides) * 0.5 + 0.5, 0.0, 1.0)
			b.face([shown[i][s], shown[i][n], shown[i + 1][n], shown[i + 1][s]], c.darkened(0.16 * (1.0 - from_above)))
	var tip: Vector3 = rings[-1][0]
	b.rail(tip - Vector3(0, 0, 0.01), tip + Vector3(0, -0.012, 0.105 if tall else 0.055), 0.016 if tall else 0.026, Color("e2a62e") if tall else Color("e08a2e"))
	if tall:
		for s: float in [-0.03, 0.03]:
			b.rail(Vector3(s, 0.0, 0.02), Vector3(s, 0.42, -0.01), 0.014, Color("3a3630"))
			b.rail(Vector3(s, 0.006, -0.02), Vector3(s, 0.006, 0.08), 0.012, Color("4a4034"))

## A body from rings, one after another along it: [middle, half wide, half high, colour].
func _body_of(b: Blocks, rings: Array, sides := 8) -> void:
	var shown := []
	for i in rings.size():
		var before: Vector3 = rings[maxi(0, i - 1)][0]
		var after: Vector3 = rings[mini(rings.size() - 1, i + 1)][0]
		var way := (after - before).normalized()
		var up := way.cross(Vector3.RIGHT).normalized() * -1.0
		shown.append(range(sides).map(func(k: int) -> Vector3: return (rings[i][0] as Vector3) + Vector3.RIGHT * cos(TAU * k / sides) * float(rings[i][1]) + up * sin(TAU * k / sides) * float(rings[i][2])))
	for i in rings.size() - 1:
		for k in sides:
			var n := (k + 1) % sides
			var from_above := clampf(sin(TAU * (k + 0.5) / sides) * 0.5 + 0.5, 0.0, 1.0)
			b.face([shown[i][k], shown[i][n], shown[i + 1][n], shown[i + 1][k]], (rings[i][3] as Color).lerp(rings[i + 1][3], 0.5).darkened(0.20 * (1.0 - from_above)))

func _small_creature(b: Blocks, what: String, i: int) -> void:
	var rings := func(all: Array, c: Color) -> Array: return all.map(func(q: Array) -> Array: return [Vector3(0, q[0], q[1]), q[2], q[3], q[4] if q.size() > 4 else c])
	match what:
		"Goat", "Bullock":
			var big := what == "Bullock"
			var c: Color = Color("efe7d8") if big else [Color("7a5a42"), Color("e9ddc8"), Color("4a3a30")][i % 3]
			var k := 1.0 if not big else 1.72
			var legs := c.darkened(0.25)
			_body_of(b, rings.call([[0.52 * k, -0.40 * k, 0.03 * k, 0.03 * k], [0.52 * k, -0.36 * k, 0.12 * k, 0.12 * k], [0.51 * k, -0.18 * k, 0.155 * k, 0.155 * k], [0.50 * k, 0.05 * k, 0.16 * k, 0.17 * k], [0.53 * k, 0.24 * k, 0.135 * k, 0.16 * k], [0.62 * k, 0.36 * k, 0.085 * k, 0.11 * k], [0.72 * k, 0.43 * k, 0.062 * k, 0.075 * k], [0.79 * k, 0.49 * k, 0.062 * k, 0.066 * k], [0.77 * k, 0.58 * k, 0.050 * k, 0.050 * k], [0.735 * k, 0.665 * k, 0.034 * k, 0.034 * k, legs], [0.725 * k, 0.69 * k, 0.010, 0.010, legs]], c))
			for q: Array in [[0.085, 0.27], [-0.085, 0.27], [0.085, -0.27], [-0.085, -0.27]]:
				b.rail(Vector3(q[0] * k, 0.46 * k, q[1] * k), Vector3(q[0] * k, 0.22 * k, q[1] * k - 0.01), 0.062 * k, c)
				b.rail(Vector3(q[0] * k, 0.24 * k, q[1] * k - 0.01), Vector3(q[0] * k, 0.0, q[1] * k), 0.042 * k, legs)
			for s: float in [-1.0, 1.0]:
				_petal(b, Vector3(s * 0.05 * k, 0.80 * k, 0.47 * k), Vector3(s, -0.25, -0.15).normalized(), 0.13 * k, 0.055 * k, -0.02, c.darkened(0.12), c.lightened(0.08))
				b.rail(Vector3(s * 0.026 * k, 0.84 * k, 0.47 * k), Vector3(s * (0.05 if not big else 0.12) * k, 0.95 * k, (0.40 if not big else 0.49) * k), 0.026 * k, Color("4a4038"))
				b.rail(Vector3(s * (0.05 if not big else 0.12) * k, 0.95 * k, (0.40 if not big else 0.49) * k), Vector3(s * (0.065 if not big else 0.10) * k, (0.97 if not big else 1.08) * k, (0.31 if not big else 0.50) * k), 0.018 * k, Color("5a5048"))
			if big:
				_body_of(b, rings.call([[1.06, 0.18, 0.02, 0.02], [1.16, 0.26, 0.09, 0.09], [1.18, 0.36, 0.09, 0.10], [1.08, 0.46, 0.02, 0.02]], c))
				b.rail(Vector3(0, 0.95, -0.68), Vector3(0, 0.40, -0.75), 0.030, c.darkened(0.1))
			else:
				b.rail(Vector3(0, 0.58, -0.40), Vector3(0, 0.66, -0.48), 0.035, c.darkened(0.1))
				b.rail(Vector3(0, 0.71, 0.63), Vector3(0, 0.62, 0.625), 0.026, c.darkened(0.2))
		"Peacock":
			var blue := Color("1f5fb4")
			_body_of(b, rings.call([[0.44, -0.30, 0.03, 0.03, Color("7a6a3a")], [0.44, -0.18, 0.095, 0.085, Color("8a7a44")], [0.42, 0.0, 0.115, 0.115, Color("2a7a6a")], [0.45, 0.13, 0.095, 0.105], [0.55, 0.21, 0.055, 0.062], [0.70, 0.235, 0.036, 0.040], [0.82, 0.25, 0.036, 0.036], [0.86, 0.285, 0.034, 0.030], [0.85, 0.325, 0.012, 0.010]], blue))
			b.rail(Vector3(0, 0.852, 0.32), Vector3(0, 0.835, 0.375), 0.016, Color("cfc4a4"))
			for k in 5:
				var tip := Vector3((k - 2) * 0.022, 0.985, 0.225 + 0.012 * absf(k - 2))
				b.rail(Vector3(0, 0.89, 0.262), tip, 0.006, blue)
				b.box(tip, Vector3.ONE * 0.020, Color("2fb0a0"))
			for s: float in [-0.045, 0.045]:
				b.rail(Vector3(s, 0.34, 0.0), Vector3(s, 0.0, 0.02), 0.018, Color("8a7a60"))
				b.rail(Vector3(s, 0.006, -0.02), Vector3(s, 0.006, 0.08), 0.014, Color("8a7a60"))
			for k in 11:                                     # the long train, laid back, an eye at every end
				var x := (k - 5) / 5.0
				var from := Vector3(x * 0.05, 0.46, -0.24)
				var to := Vector3(x * 0.34, 0.09 + 0.05 * (1.0 - absf(x)), -1.30 + 0.24 * absf(x))
				_petal(b, from, (to - from).normalized(), from.distance_to(to), 0.115, 0.02, Color("1f6a4a"), Color("6a8a34"))
				b.box(to + Vector3(0, 0.020, 0.09), Vector3(0.080, 0.008, 0.095), Color("c79a3a"))
				b.box(to + Vector3(0, 0.026, 0.09), Vector3(0.052, 0.008, 0.062), Color("2aa0a8"))
				b.box(to + Vector3(0, 0.032, 0.09), Vector3(0.026, 0.008, 0.034), Color("1b2f86"))
		"Cat", "Squirrel":
			var cat := what == "Cat"
			var c := Color("e4cfa8") if cat else Color("8a6a48")
			var k := 1.0 if cat else 0.52
			_body_of(b, rings.call([[0.17 * k, -0.18 * k, 0.02 * k, 0.02 * k], [0.17 * k, -0.13 * k, 0.060 * k, 0.062 * k], [0.165 * k, 0.0, 0.062 * k, 0.064 * k], [0.18 * k, 0.12 * k, 0.050 * k, 0.056 * k], [0.225 * k, 0.17 * k, 0.040 * k, 0.040 * k], [0.25 * k, 0.21 * k, 0.050 * k, 0.045 * k], [0.24 * k, 0.26 * k, 0.034 * k, 0.030 * k], [0.235 * k, 0.285 * k, 0.010 * k, 0.010 * k]], c))
			for q: Array in [[0.038, 0.10], [-0.038, 0.10], [0.038, -0.12], [-0.038, -0.12]]:
				b.rail(Vector3(q[0] * k, 0.15 * k, q[1] * k), Vector3(q[0] * k, 0.0, q[1] * k), 0.028 * k, c.darkened(0.12))
			for s: float in [-1.0, 1.0]:
				_petal(b, Vector3(s * 0.028 * k, 0.275 * k, 0.205 * k), Vector3(s * 0.3, 1, -0.1).normalized(), 0.055 * k, 0.036 * k, 0.0, c.darkened(0.15), c)
			var last := Vector3(0, 0.18, -0.16) * k
			for t in 6:
				var next := last + Vector3(0.015 * sin(t * 1.1), 0.030 + 0.012 * t, -0.055 + 0.014 * t) * k * (1.0 if cat else 1.35)
				b.rail(last, next, (0.026 if cat else 0.085 - 0.007 * absf(t - 3)) * k * (1.0 if cat else 1.5), c.darkened(0.05 * (t % 2)))
				last = next

func _walker(parent: Node, n: String, b: Blocks, x: float, y: float) -> Node3D:
	var w := Node3D.new()
	w.name = n.to_pascal_case()
	w.set_script(load("res://scripts/village/blockout_walker.gd"))
	w.position = Vector3(x, at(x, y), -y)
	parent.add_child(w)
	var m := MeshInstance3D.new()
	m.name = "Body"
	m.mesh = b.mesh(_block)
	_keep(m.mesh, "life_%s.res" % n.to_snake_case())
	w.add_child(m)
	return w

func _seats() -> void:
	var g := _group("Seats")
	for s: Dictionary in _d.seats:
		var f := Vector2(float(s.face[0]), float(s.face[1])).normalized()
		var b := Blocks.new()
		b.box(Vector3(0, 0.21, 0), Vector3(1.5, 0.42, 0.45), Color("a89c8c"))
		var place := Transform3D(Basis(Vector3.UP, atan2(-f.x, f.y)), Vector3(float(s.x), at(float(s.x), float(s.y)), -float(s.y)))
		place.origin.y += float(s.up)
		_put(g, str(s.id) + "Block", b, place)
		_box_solid(place * Transform3D(Basis(), Vector3(0, 0.2, 0.12)), Vector3(1.5, 0.44, 0.22))   # the back half: the spot to stand on stays walkable
		var seat := (load("res://scenes/village/VillageSeat.tscn") as PackedScene).instantiate() as Node3D
		seat.name = str(s.id)
		seat.transform = place * Transform3D(Basis(), Vector3(0, 0, -0.12))
		seat.set("over_the_shoulder", true)
		g.add_child(seat)

## Lit from dusk to dawn by the village's own light: the clay lamps on the
## pillars, and one on the verandah of three houses.
func _lamps() -> void:
	var g := _group("Lamps")
	var lit: Array[Node3D] = []
	var places := []
	for h: Dictionary in _d.houses:
		if h.id in ["player_house", "meera_house", "farmer_house"]:
			var at_ := Transform3D(Basis(Vector3.UP, deg_to_rad(float(h.turn))), Vector3(float(h.x), float(h.z), -float(h.y))) * Vector3(1.0, FLOOR + 1.7, float(h.d) * 0.5 - 0.7)
			places.append([at_, 6.5, 1.7])
			_flames.append(at_ + Vector3(0, -0.1, 0))
	for q: Array in places:
		var l := OmniLight3D.new()
		l.name = "Lamp%d" % (lit.size() + 1)
		l.position = q[0]
		l.light_color = Color(1.0, 0.62, 0.28)
		l.omni_range = q[1]
		l.omni_attenuation = 1.2
		l.light_energy = q[2]
		l.set_meta(&"full", q[2])
		g.add_child(l)
		lit.append(l)
	var tool := Blocks.new()
	for f in _flames:
		tool.drum(f, 0.055, 0.075, 0.08, Color.WHITE, 6)
		tool.drum(f + Vector3(0, 0.08, 0), 0.075, 0.0, 0.17, Color.WHITE, 6)
	var m := MeshInstance3D.new()
	m.name = "Flames"
	m.mesh = tool.mesh(load("res://assets/village/materials/village_glow.tres"))
	_keep(m.mesh, "flames.res")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(m)
	lit.append(m)
	_top.get_node("Light").set("lamps", lit)

## The names the map shows.
func _places() -> void:
	var shown := {"square": "The great banyan", "cow_shed": "Cow shed", "well": "Well", "lake": "The lake", "ghat": "Washing steps", "backwater": "Backwater", "fields": "Rice fields", "threshing": "Threshing floor", "cart_road": "Cart road", "bridge": "Little bridge", "waterfall": "Waterfall", "clearing": "Open ground"}
	var list := []
	for h: Dictionary in _d.houses:
		if h.id != "potter_shed":
			list.append([str(h.name).get_slice(" (", 0), float(h.x), -float(h.y)])
	for q: Dictionary in _d.places:
		if shown.has(q.id):
			list.append([shown[q.id], float(q.x) + (12.0 if q.id == "lake" else 0.0), -float(q.y)])
	_top.set_meta(&"places", list)

func _navigation() -> void:
	var old := load("res://assets/village/meshes/village_navigation.res") as NavigationMesh
	var nav := old.duplicate() as NavigationMesh
	nav.clear()
	nav.filter_baking_aabb = AABB(Vector3(-float(_d.half[0]) - 1, -2.5, -float(_d.half[1]) - 1), Vector3(float(_d.half[0]) * 2 + 2, 26.0, float(_d.half[1]) * 2 + 2))
	nav.region_min_size = 7.0
	nav.agent_radius = 0.5
	nav.agent_max_slope = 34.0
	nav.detail_sample_distance = 4.0
	nav.detail_sample_max_error = 0.3
	_keep(nav, "navigation.res")
	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion3D"
	region.navigation_mesh = nav
	_top.add_child(region)
	var bounds := Node3D.new()
	bounds.name = "CameraBounds"
	bounds.set_script(load("res://scripts/world/area_camera_bounds.gd"))
	bounds.set("size", Vector2(float(_d.half[0]) * 2 - 2, float(_d.half[1]) * 2 - 2))
	_top.add_child(bounds)
	var entry := Marker3D.new()
	entry.name = "EntryStart"
	entry.set_script(load("res://scripts/world/area_entry.gd"))
	entry.set("entry_id", "village_start")
	entry.position = Vector3(14.6, at(14.6, -58.0) + 0.05, 58.0)
	entry.rotation.y = deg_to_rad(8.0)
	_top.add_child(entry)
