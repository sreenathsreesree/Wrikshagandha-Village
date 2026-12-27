extends SceneTree

## Makes the heart of the village from what build_banyan.py wrote: the great
## tree and the round gathering place, each a prefab of its own with its
## lighter shapes, simple collision and places to sit, and both together.
##   godot --headless --path . -s res://tools/art/village/banyan/generate_banyan.gd -- in=<folder>

const TO := "res://assets/village/banyan/"
const SCENES := "res://scenes/village/banyan/"
## How long an edge (m) may be lost at each step; with the screen it decides how far off the lighter shapes begin.
const STEPS := {"tree_wood": [0.020, 0.060, 0.16], "tree_leaves": [0.026, 0.075, 0.17], "tree_shade": [0.05], "wood_shade": [0.05], "circle_shade": [], "circle": [0.020, 0.065, 0.16], "circle_plants": [0.020, 0.055]}

var _data: PackedByteArray
var _info: Dictionary
var _skins := {}

func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			from = a.trim_prefix("in=")
	_info = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("banyan.json")))
	_data = FileAccess.get_file_as_bytes(from.path_join("banyan.bin"))
	DirAccess.make_dir_recursive_absolute(SCENES)
	for n: String in ["stone", "wood"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/village/village_heart_%s.gdshader" % n)
		m.set_shader_parameter("stack", load(TO + "stone.png"))
		m.set_shader_parameter("bumps", load(TO + "bumps.png"))
		m.set_shader_parameter("bump", 0.62 if n == "wood" else 0.9)
		m.set_shader_parameter("brush", load("res://assets/village/textures/brush.png"))
		_skin(n, m)
	for n: String in ["leaf", "leaf_shade"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/village/village_heart_leaf.gdshader")
		m.set_shader_parameter("leaves", load(TO + "leaves.png"))
		m.set_shader_parameter("brush", load("res://assets/village/textures/brush.png"))
		m.set_shader_parameter("opens", 0.0 if n == "leaf_shade" else 1.0)
		_skin(n, m)
	_tree()
	_circle()
	_both()
	print("HEART made")
	quit()

func _skin(n: String, m: ShaderMaterial) -> void:
	ResourceSaver.save(m, TO + "heart_%s.tres" % n)
	m.take_over_path(TO + "heart_%s.tres" % n)
	_skins[n] = m

func _tree() -> void:
	var top := Node3D.new()
	top.name = "BanyanTree"
	_shape(top, "Wood", "tree_wood", "wood").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # lighter shapes throw the shadows
	_shape(top, "Leaves", "tree_leaves", "leaf").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shape(top, "Shade", "tree_shade", "leaf_shade").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shape(top, "WoodShade", "wood_shade", "stone").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var body := _body(top)
	_drum(body, _info.solids.drums[2])
	_save(top)

func _circle() -> void:
	var top := Node3D.new()
	top.name = "GatheringCircle"
	for k: String in _info.sizes:
		top.set_meta(k, float(_info.sizes[k]))
	_shape(top, "Stone", "circle", "stone").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shape(top, "Shade", "circle_shade", "stone").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var plants := _shape(top, "Plants", "circle_plants", "leaf")
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plants.visibility_range_end = 70.0
	var body := _body(top)
	for i in (_info.solids.drums as Array).size():
		if i != 2:
			_drum(body, _info.solids.drums[i])
	for q: Array in _info.solids.boxes:
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(q[3], q[4], q[5])
		c.name = "Box"
		c.shape = box
		c.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[6]))), Vector3(q[0], q[1], q[2]))
		body.add_child(c, true)
	for q: Dictionary in _info.solids.ramps:            # the steps are one slope to the foot
		var way := Vector3(cos(deg_to_rad(float(q.turn))), 0, sin(deg_to_rad(float(q.turn))))
		var side := way.cross(Vector3.UP)
		var points := PackedVector3Array()
		for s: float in [-0.5, 0.5]:
			for p: Vector2 in [Vector2(-0.6, float(q.rise)), Vector2(0.02, float(q.rise)), Vector2(float(q.run), -0.05), Vector2(-0.6, -0.05)]:
				points.append(way * (float(q.at) + p.x) + Vector3(0, p.y + float(q.base), 0) + side * s * float(q.width))
		var c := CollisionShape3D.new()
		c.name = "Steps"
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		c.shape = hull
		body.add_child(c, true)
	var seats := Node3D.new()
	seats.name = "Seats"
	top.add_child(seats)
	for s: Dictionary in _info.seats:
		var high := float(_info.sizes.ledge if str(s.name).begins_with("Tree") else _info.sizes.seat)
		var seat := (load("res://scenes/village/VillageSeat.tscn") as PackedScene).instantiate() as Node3D
		seat.name = s.name
		seat.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(s.turn))), Vector3(s.at[0], float(s.at[1]) - high, s.at[2]))
		seat.set("over_the_shoulder", s.over)
		seat.set("settle_distance", 8.0)
		(seat.get_node("SeatPoint") as Marker3D).position = Vector3(0, high, 0)
		(seat.get_node("StandPoint") as Marker3D).position = Vector3(0, 0, -1.05)
		seats.add_child(seat)
	for m: Array in [["KeeperPlace", Vector3(0, float(_info.sizes.floor) + float(_info.sizes.ledge) + 0.05, float(_info.sizes.island) - 0.45)], ["DanceRing", Vector3(0, float(_info.sizes.floor), 0)], ["Listeners", Vector3(0, float(_info.sizes.floor), 9.0)]]:
		var mark := Marker3D.new()                       # for what is to happen here: the Keeper's talks, the children's dance, those who sit on the floor to listen
		mark.name = m[0]
		mark.position = m[1]
		mark.rotation.y = PI
		top.add_child(mark)
	_save(top)

func _both() -> void:
	var top := Node3D.new()
	top.name = "HeartOfTheVillage"
	for n: String in ["GatheringCircle", "BanyanTree"]:
		top.add_child((load(SCENES + n + ".tscn") as PackedScene).instantiate())
	_save(top)

func _body(top: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = PhysicsLayers.WORLD & PhysicsLayers.INTERACTABLES      # none
	top.add_child(body)
	return body

func _drum(body: StaticBody3D, q: Array) -> void:
	var c := CollisionShape3D.new()
	c.name = "Drum"
	var shape := CylinderShape3D.new()
	shape.radius = q[3]
	shape.height = q[4]
	c.shape = shape
	c.position = Vector3(q[0], q[1], q[2])
	body.add_child(c, true)

func _save(top: Node) -> void:
	for node in top.find_children("*", "", true, false):
		if node.owner == null:
			node.owner = top
	for seat in top.find_children("*", "Area3D", true, false):
		if seat.scene_file_path != "":
			top.set_editable_instance(seat, true)
	var scene := PackedScene.new()
	scene.pack(top)
	var err := ResourceSaver.save(scene, SCENES + String(top.name) + ".tscn")
	if err != OK:
		push_error("HEART could not save %s" % top.name)
	top.free()

func _shape(top: Node3D, called: String, n: String, skin: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = called
	m.mesh = _mesh(n, _skins[skin])
	top.add_child(m)
	return m

## All levels lie in one list of corners; the farther ones are other ways to
## join them, so the engine changes between them by itself.
func _mesh(n: String, skin: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array()
	var nn := PackedVector3Array()
	var tan := PackedFloat32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var near := PackedInt32Array()
	var far := {}
	var lods: Array = _info.meshes[n]
	for k in lods.size():
		var v := int(lods[k].verts)
		var at := int(lods[k].at)
		var first := p.size()
		var f := _data.slice(at, at + v * 68).to_float32_array()
		for i in v:
			p.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
			nn.append(Vector3(f[v * 3 + i * 3], f[v * 3 + i * 3 + 1], f[v * 3 + i * 3 + 2]).normalized())
			for j in 4:
				tan.append(f[v * 6 + i * 4 + j])
			uv.append(Vector2(f[v * 10 + i * 2], f[v * 10 + i * 2 + 1]))
			var c := v * 12 + i * 4
			col.append(Color(clampf(f[c] / 1.1, 0, 1), clampf(f[c + 1], 0, 1), clampf(f[c + 2], 0, 1), f[c + 3] / 255.0 if skin != _skins["leaf"] and skin != _skins["leaf_shade"] else 1.0))
			uv2.append(Vector2(f[v * 16 + i], 0))
		var t := _data.slice(at + v * 68, at + v * 68 + int(lods[k].tris) * 12).to_int32_array()
		for i in t.size():
			t[i] += first
		if k == 0:
			near = t
		else:
			far[float(STEPS[n][k - 1])] = t
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = nn
	arrays[Mesh.ARRAY_TANGENT] = tan
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = near
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], far)
	mesh.surface_set_material(0, skin)
	var path := TO + n + ".res"
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(path)
	return mesh
