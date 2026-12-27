extends SceneTree

## Makes the village library's prefabs from what parts.py wrote: one mesh to a
## part, with its three levels of detail inside it, one shared material, simple
## collision; and each whole building twice: joined into one mesh for the game,
## and as its separate parts, to change and to copy from.
##   godot --headless --path . -s res://tools/art/village/library/generate_library.gd -- in=<folder>

const TO := "res://assets/village/library/"
const SCENES := "res://scenes/village/library/"
## How long an edge (m) may be lost at each step. Together with the screen this
## decides how far off the lighter shapes begin: on a phone about 14 and 40 m
## for a building, 7 and 17 m for a thing by itself.
const STEPS := {"building": [0.0120, 0.0340], "module": [0.0120, 0.0340], "furniture": [0.0085, 0.022], "prop": [0.0060, 0.0150]}

var _data: PackedByteArray
var _skin: ShaderMaterial

func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			from = a.trim_prefix("in=")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("parts.json")))
	_data = FileAccess.get_file_as_bytes(from.path_join("parts.bin"))
	for d in [TO, SCENES]:
		DirAccess.make_dir_recursive_absolute(d)
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://shaders/village/village_library.gdshader")
	_skin.set_shader_parameter("stack", load(TO + "library.png"))
	ResourceSaver.save(_skin, TO + "library.tres")
	_skin.take_over_path(TO + "library.tres")
	for n: String in info.parts:
		var p: Dictionary = info.parts[n]
		_save(_prefab(n, p, str(p.kind)), n)
	for n: String in info.buildings:
		var b: Dictionary = info.buildings[n]
		_save(_prefab(n, b, "building"), n)
		var whole := Node3D.new()
		whole.name = n.to_pascal_case() + "Parts"
		for q: Dictionary in b.parts:
			var one := (load(SCENES + str(q.part).to_pascal_case() + ".tscn") as PackedScene).instantiate() as Node3D
			one.position = Vector3(q.at[0], q.at[1], q.at[2])
			one.rotation.y = deg_to_rad(float(q.turn))
			one.scale = Vector3.ONE * float(q.scale)
			whole.add_child(one, true)
			one.owner = whole
		_save(whole, n + "_parts")
	print("LIBRARY %d parts, %d buildings" % [info.parts.size(), info.buildings.size()])
	quit()

func _save(top: Node, n: String) -> void:
	for node in top.find_children("*", "", true, false):
		if node.owner == null:
			node.owner = top
	var scene := PackedScene.new()
	scene.pack(top)
	var err := ResourceSaver.save(scene, SCENES + n.to_pascal_case() + ".tscn")
	if err != OK:
		push_error("LIBRARY could not save " + n)
	top.free()

func _prefab(n: String, p: Dictionary, kind: String) -> Node3D:
	var top := Node3D.new()
	top.name = n.to_pascal_case()
	top.set_meta(&"uses", str(p.uses))
	var m := MeshInstance3D.new()
	m.name = "Shape"
	m.mesh = _mesh(n, p.lods, STEPS[kind])
	if kind == "prop":
		m.visibility_range_end = 60.0                 # a small thing by itself is not looked for from farther off
	top.add_child(m)
	if (p.solid as Array).is_empty():
		return top
	var body := StaticBody3D.new()
	body.name = "Solid"
	top.add_child(body)
	for s: Array in p.solid:
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(s[3], s[4], s[5])
		c.shape = box
		c.position = Vector3(s[0], s[1], s[2])
		body.add_child(c, true)
	for r: Dictionary in p.get("ramps", []):          # steps are one slope to the foot
		var c := CollisionShape3D.new()
		c.name = "Steps"
		var shape := ConvexPolygonShape3D.new()
		var w := float(r.w) * 0.5
		var points := PackedVector3Array()
		for x: float in [-w, w]:
			points.append_array([Vector3(x, float(r.rise), 0.0), Vector3(x, -0.12, float(r.run) * (1.0 + 0.12 / float(r.rise))), Vector3(x, -0.12, -0.2), Vector3(x, float(r.rise), -0.2)])
		shape.points = points
		c.shape = shape
		c.position = Vector3(float(r.x), 0.0, float(r.z))
		c.rotation.y = deg_to_rad(float(r.turn))
		body.add_child(c, true)
	for s: Dictionary in p.get("seats", []):
		var mark := Marker3D.new()
		mark.name = "SeatTop"
		mark.position = Vector3(s.at[0], s.at[1], s.at[2])
		mark.rotation.y = deg_to_rad(float(s.face))
		top.add_child(mark, true)
	return top

## All three levels lie in one list of corners; the farther ones are only other
## ways to join them, so the engine changes between them by itself.
func _mesh(n: String, lods: Array, steps: Array) -> ArrayMesh:
	var p := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var near := PackedInt32Array()
	var far := {}
	for k in lods.size():
		var l: Dictionary = lods[k]
		var v := int(l.verts)
		var at := int(l.at)
		var first := p.size()
		var f := _data.slice(at, at + v * 48).to_float32_array()
		for i in v:
			p.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
			nn.append(Vector3(f[v * 3 + i * 3], f[v * 3 + i * 3 + 1], f[v * 3 + i * 3 + 2]).normalized())
			uv.append(Vector2(f[v * 6 + i * 2], f[v * 6 + i * 2 + 1]))
			var c := v * 8 + i * 4
			col.append(Color(minf(f[c] * 0.75, 1.0), minf(f[c + 1] * 0.75, 1.0), minf(f[c + 2] * 0.75, 1.0), f[c + 3] / 255.0))
		var t := _data.slice(at + v * 48, at + v * 48 + int(l.tris) * 12).to_int32_array()
		for i in t.size():
			t[i] += first
		if k == 0:
			near = t
		elif t.size() > 0 and int(l.tris) < int(lods[k - 1].tris):
			far[float(steps[k - 1])] = t
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = nn
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = near
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], far)
	mesh.surface_set_material(0, _skin)
	mesh.surface_set_name(0, "library")
	var path := TO + n + ".res"
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(path)
	return mesh
