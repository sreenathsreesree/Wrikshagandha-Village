extends SceneTree

## Stage 2 of the village slice's art (stage 1 is build_village.py): turns
## its JSON + binary into Godot resources. Run headless:
##   godot --headless --path <project> -s res://tools/art/village/generate_village_assets.gd -- in=<OUT_DIR>
## Writes assets/village/meshes/*.res, assets/village/materials/*.tres,
## assets/village/planting/*.res and scenes/village/VillageWorld.tscn (visual
## models, plants and solid shapes only — no gameplay; that is Village.tscn).

const ROOT := "res://assets/village/"
const NAV_GROUP := &"village_navigation_source"
## Plants drawn in cells, so what is off screen or far away costs nothing:
## name -> [cell size, drawn within (0 = always), casts a shadow].
const PLANTS := {
	"grass": [8.0, 24.0, false], "reed": [7.0, 40.0, false], "paddy": [10.0, 42.0, false],
	"marigold": [30.0, 45.0, false], "palmyra": [60.0, 0.0, false], "neem_far": [70.0, 0.0, false],
	"shrub_red": [22.0, 60.0, true], "shrub_pink": [22.0, 60.0, true], "shrub_yellow": [22.0, 60.0, true], "shrub_green": [22.0, 60.0, true],
}
const MATERIAL_OF := {
	"ground_north": "ground", "midde": "midde", "midde_roof": "midde_roof", "weaver": "weaver", "weaver_roof": "weaver_roof", "potter": "potter", "potter_roof": "potter_roof", "banyan": "leaf", "tree_mid": "leaf", "banyan_wood": "bark",
	"ground": "ground", "ground_far": "ground", "house": "house", "house_roof": "house_roof", "hut": "hut", "hut_roof": "hut_roof", "goshala_roof": "goshala_roof", "grass_bundle": "leaf_far", "hills": "hills", "home": "room", "door_leaf": "room", "cloth": "leaf_far", "lotus": "leaf_far", "tulasi_plant": "leaf_far",
	"neem_a": "leaf", "neem_b": "leaf", "coconut": "leaf", "banana": "leaf", "neem_far": "leaf_far", "palmyra": "leaf_far", "marigold": "leaf_far",
	"shrub_red": "leaf_far", "shrub_pink": "leaf_far", "shrub_yellow": "leaf_far", "shrub_green": "leaf_far", "grass": "grass", "reed": "reed", "paddy": "paddy",
}
const NO_SHADOW := ["ground_north", "sheet_yard", "weaver_roof", "potter_roof", "banyan", "ground", "ground_far", "hills", "lotus", "field", "house_roof", "hut_roof", "goshala_roof"]
## Seen only as shadows: the roofs' plain shapes, and for each neem the light
## far-off tree in the same place.
const SHADE_ONLY := ["roof_shade", "square_shade", "banyan_shade"]
const SHADE_FOR := {"neem_a": "neem_far", "neem_b": "neem_far", "tree_mid": "neem_far"}
## Farther off than this (m) the near trees are drawn as the light ones.
const FULL_TREE := 30.0
## Things of the first yards nobody can make out from the square.
const DRAWN_WITHIN := {"yard": 45.0, "straw": 60.0, "well": 45.0, "seats": 40.0, "tulasi_plant": 40.0, "cloth": 45.0, "lotus": 50.0, "goshala": 52.0, "sheet_yard": 45.0, "square_things": 55.0, "platform": 55.0}
const SEPARATE := ["well_wheel", "well_pot", "hen", "home", "door_leaf", "flower_tray", "gate", "grass_bundle"]

const SHEET_NEAR := 24.0

var _meta: Dictionary
var _bin: PackedByteArray
var _materials := {}
var _meshes := {}

func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			from = a.trim_prefix("in=")
	_meta = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("village.json")))
	_bin = FileAccess.get_file_as_bytes(from.path_join("village.bin"))
	for d in ["meshes", "materials", "planting"]:
		DirAccess.make_dir_recursive_absolute(ROOT + d)
	_make_materials()
	for n: String in _meta.meshes:
		_meshes[n] = _make_mesh(n)
	_make_water()
	_make_world()
	quit()

func _make_materials() -> void:
	var brush: Texture2D = load(ROOT + "textures/brush.png")
	for spec: Array in [["surface", "village_surface", {}], ["house", "village_roof", {"reveal_radius": 1.2, "reveal_height": 0.5}], ["house_roof", "village_roof", {"reveal_radius": 1.4}], ["hut", "village_roof", {"reveal_radius": 1.2, "reveal_height": 0.5}], ["hut_roof", "village_roof", {"reveal_radius": 1.4}], ["room", "village_room", {}], ["goshala_roof", "village_roof", {"reveal_radius": 1.6}], ["bark", "village_roof", {"reveal_radius": 1.1, "reveal_height": 0.2}], ["midde", "village_roof", {"reveal_radius": 1.2, "reveal_height": 0.5}], ["midde_roof", "village_roof", {"reveal_radius": 1.4}], ["weaver", "village_roof", {"reveal_radius": 1.2, "reveal_height": 0.5}], ["weaver_roof", "village_roof", {"reveal_radius": 1.4}],
			["potter", "village_roof", {"reveal_radius": 1.2, "reveal_height": 0.5}], ["potter_roof", "village_roof", {"reveal_radius": 1.4}], ["ground", "village_ground", {}], ["water", "village_water", {}],
			["leaf", "village_leaf", {}], ["leaf_far", "village_leaf_far", {}], ["grass", "village_grass", {}],
			["reed", "village_grass", {"fade_begin": 30.0, "fade_end": 40.0}], ["paddy", "village_grass", {"fade_begin": 32.0, "fade_end": 42.0}]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/village/%s.gdshader" % spec[1])
		m.set_shader_parameter("brush", brush)
		for k: String in spec[2]:
			m.set_shader_parameter(k, spec[2][k])
		_keep(m, "materials/village_%s.tres" % spec[0])
		_materials[spec[0]] = m
	var hills := StandardMaterial3D.new()
	hills.vertex_color_use_as_albedo = true
	hills.vertex_color_is_srgb = true
	hills.roughness = 1.0
	hills.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_keep(hills, "materials/village_hills.tres")
	_materials["hills"] = hills

func _keep(resource: Resource, path: String) -> void:
	var err := ResourceSaver.save(resource, ROOT + path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("VILLAGE could not save %s: %s" % [path, error_string(err)])
	resource.take_over_path(ROOT + path)

func _floats(offset: int, count: int) -> PackedFloat32Array:
	return _bin.slice(offset, offset + count * 4).to_float32_array()

func _vectors(offset: int, count: int) -> PackedVector3Array:
	return _bin.slice(offset, offset + count * 12).to_vector3_array()

func _make_mesh(n: String) -> ArrayMesh:
	var d: Dictionary = _meta.meshes[n]
	var count := int(d.v)
	var colours := PackedColorArray()
	colours.resize(count)
	for i in count:
		var o := int(d.c) + i * 4
		colours[i] = Color8(_bin[o], _bin[o + 1], _bin[o + 2], _bin[o + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vectors(int(d.p), count)
	arrays[Mesh.ARRAY_NORMAL] = _vectors(int(d.n), count)
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = _bin.slice(int(d.uv), int(d.uv) + count * 8).to_vector2_array()
	arrays[Mesh.ARRAY_INDEX] = _bin.slice(int(d.i), int(d.i) + int(d.t) * 12).to_int32_array()
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.optimize_indices_for_cache()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	mesh.surface_set_name(0, n)
	mesh.surface_set_material(0, _materials[MATERIAL_OF.get(n, "surface")])
	_keep(mesh, "meshes/%s.res" % n)
	return mesh

func _make_water() -> void:
	var p: Array = _meta.layout.pond
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := 40
	for i in ring:
		for q: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / ring), Vector2.from_angle(TAU * (i + 1) / ring)]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(float(p[0]) + q.x * float(p[2]) * 1.2, float(_meta.layout.water_z), -float(p[1]) + q.y * float(p[3]) * 1.2))
	tool.index()
	var mesh := tool.commit()
	mesh.surface_set_material(0, _materials.water)
	_keep(mesh, "meshes/pond_water.res")
	_meshes["pond_water"] = mesh

func _make_world() -> void:
	var world := Node3D.new()
	world.name = "VillageWorld"
	var statics := _group(world, "Models")
	var names: Array = _meta.meshes.keys()
	for n: String in names + ["pond_water"]:
		if _meta.place.has(n) or n in SEPARATE or n.begins_with("shrub_"):
			continue
		var model := _model(statics, n.to_pascal_case(), _meshes[n], Transform3D(), n in NO_SHADOW or n == "pond_water")
		if DRAWN_WITHIN.has(n):
			model.visibility_range_end = DRAWN_WITHIN[n] + model.mesh.get_aabb().size.length() * 0.5
		if n in SHADE_ONLY:
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_sheet_house(statics)
	var trees := _group(world, "Trees")
	var planting := _group(world, "Planting")
	for n: String in _meta.place:
		var spec: Dictionary = _meta.place[n]
		var data := _floats(int(spec.o), int(spec.count) * 5)
		if PLANTS.has(n):
			_plant(planting, n, data, PLANTS[n])
			continue
		for i in int(spec.count):
			var at := _placed(data, i, Vector3.ZERO)
			var tree := _model(trees, "%s%d" % [n.to_pascal_case(), i + 1], _meshes[n], at, SHADE_FOR.has(n))
			if SHADE_FOR.has(n):
				tree.visibility_range_end = FULL_TREE
				_model(trees, "%sFar%d" % [n.to_pascal_case(), i + 1], _meshes[SHADE_FOR[n]], at, true).visibility_range_begin = FULL_TREE
				var shade := _model(trees, "%sShade%d" % [n.to_pascal_case(), i + 1], _meshes[SHADE_FOR[n]], at, false)
				shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_solids(world)
	for node in world.find_children("*", "", true, false):
		node.owner = world
	var scene := PackedScene.new()
	scene.pack(world)
	ResourceSaver.save(scene, "res://scenes/village/VillageWorld.tscn")
	print("VILLAGE saved: %d meshes, %d nodes" % [_meshes.size(), world.find_children("*", "", true, false).size()])
	world.free()

## The house of the founder's own sheet, made by sheet_house/ (generate_sheet_house.gd):
## the full model nearby, a light one far off, and that light one alone casts the shadow.
func _sheet_house(parent: Node) -> void:
	var h: Array = _meta.layout.houses.sheet
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(float(h[2]))), Vector3(float(h[0]), float(_meta.layout.sheet_z), -float(h[1])))
	var near := _model(parent, "Sheet", load(ROOT + "meshes/sheet_near.res"), at, true)
	near.visibility_range_end = SHEET_NEAR
	var far := _model(parent, "SheetFar", load(ROOT + "meshes/sheet_far.res"), at, true)
	far.visibility_range_begin = SHEET_NEAR
	var shade := _model(parent, "SheetShade", load(ROOT + "meshes/sheet_far.res"), at, false)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _group(parent: Node, n: String) -> Node3D:
	var g := Node3D.new()
	g.name = n
	parent.add_child(g)
	return g

func _model(parent: Node, n: String, mesh: Mesh, at: Transform3D, no_shadow: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = mesh
	m.transform = at
	if no_shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func _placed(data: PackedFloat32Array, i: int, origin: Vector3) -> Transform3D:
	var o := i * 5
	return Transform3D(Basis(Vector3.UP, data[o + 3]).scaled(Vector3.ONE * data[o + 4]), Vector3(data[o], data[o + 1], data[o + 2]) - origin)

func _plant(parent: Node, n: String, data: PackedFloat32Array, spec: Array) -> void:
	var cells := {}
	for i in data.size() / 5:
		var c := Vector2i(floori(data[i * 5] / spec[0]), floori(data[i * 5 + 2] / spec[0]))
		if not cells.has(c):
			cells[c] = []
		(cells[c] as Array).append(i)
	for c: Vector2i in cells:
		var picks: Array = cells[c]
		var origin := Vector3((c.x + 0.5) * spec[0], 0.0, (c.y + 0.5) * spec[0])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _meshes[n]
		mm.instance_count = picks.size()
		for k in picks.size():
			mm.set_instance_transform(k, _placed(data, picks[k], origin))
		var file := "planting/%s_%d_%d.res" % [n, c.x, c.y]
		_keep(mm, file)
		var node := MultiMeshInstance3D.new()
		node.name = "%s_%d_%d" % [n.to_pascal_case(), c.x, c.y]
		node.multimesh = mm
		node.position = origin
		if spec[1] > 0.0:
			node.visibility_range_end = spec[1] + spec[0] * 0.7
		if not spec[2]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

## Solid shapes: the ground as its own triangles, everything else as boxes and
## cylinders. All of it feeds the walkable mesh, so tapping to walk and the
## joystick agree about what is in the way.
func _solids(world: Node3D) -> void:
	var ground := StaticBody3D.new()
	ground.name = "GroundBody"
	ground.collision_layer = PhysicsLayers.WORLD
	ground.add_to_group(NAV_GROUP, true)
	world.add_child(ground)
	var g: Dictionary = _meta.grid
	var z := _floats(int(g.o), int(g.nx) * int(g.ny))
	var b: Array = _meta.layout.bounds
	var faces := PackedVector3Array()
	var at := func(i: int, j: int) -> Vector3: return Vector3(float(g.x0) + i * float(g.step), z[j * int(g.nx) + i], -(float(g.y0) + j * float(g.step)))
	for j in int(g.ny) - 1:
		for i in int(g.nx) - 1:
			var p: Vector3 = at.call(i, j)
			if p.x < b[0] - 1.6 or p.x > b[1] + 1.6 or -p.z < b[2] - 1.6 or -p.z > b[3] + 1.6:
				continue
			faces.append_array([at.call(i, j), at.call(i + 1, j + 1), at.call(i + 1, j), at.call(i, j), at.call(i, j + 1), at.call(i + 1, j + 1)])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	_keep(shape, "meshes/ground_shape.res")
	var c := CollisionShape3D.new()
	c.name = "Ground"
	c.shape = shape
	ground.add_child(c)
	var body := StaticBody3D.new()
	body.name = "SolidBody"
	body.collision_layer = PhysicsLayers.WORLD
	body.add_to_group(NAV_GROUP, true)
	world.add_child(body)
	_add_shapes(body, _meta.solids)

func _add_shapes(body: StaticBody3D, solids: Array) -> void:
	var k := 0
	for s: Dictionary in solids:
		k += 1
		var node := CollisionShape3D.new()
		node.name = "%s%d" % [String(s.get("tag", "")).to_pascal_case() if s.get("tag", "") != "" else "Solid", k]
		if s.kind == "box":
			var box := BoxShape3D.new()
			box.size = Vector3(s.d[0], s.d[2], s.d[1])
			node.shape = box
			node.transform = Transform3D(Basis(Vector3.UP, s.rz) * Basis(Vector3.RIGHT, s.rx), Vector3(s.c[0], s.c[2], -s.c[1]))
		else:
			var cyl := CylinderShape3D.new()
			cyl.radius = s.r
			cyl.height = s.h
			node.shape = cyl
			node.position = Vector3(s.c[0], s.c[2], -s.c[1])
		body.add_child(node)
