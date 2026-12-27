extends SceneTree

## The bodies of the village's people, for now (paint.py dresses them): light
## shapes made from the hero, the young woman and the older woman, with still
## lighter ones inside for farther off, since many of them are seen at once.
##   godot --headless --path . -s res://tools/art/village/villagers/generate_villagers.gd

const ROOT := "res://assets/village/people/"
const RIG := "KinemIQ_Mannequin/Scene/Armature/Skeleton3D"
## file -> [whose body, whose relief for each surface]
const BODIES := {"folk_man": ["Hero", ["hero_skin_form", "hero_cloth_form"]], "folk_girl_body": ["Woman", ["woman_form"]], "folk_woman": ["Neighbour", ["neighbour_form"]]}
const FOLK := {"meera": "folk_woman", "blue": "folk_woman", "ochre": "folk_woman", "granny": "folk_woman", "kumar": "folk_man", "ravi": "folk_man", "blue_man": "folk_man", "boy": "folk_man", "anu": "folk_girl_body", "girl": "folk_girl_body"}
const MOST := 9400

func _init() -> void:
	for file: String in BODIES:
		var who: String = BODIES[file][0]
		var model := (load("res://scenes/village/people/%sModel.tscn" % who) as PackedScene).instantiate() as Node3D
		model.name = "Model"
		var skeleton := model.get_node(RIG) as Skeleton3D
		var tray := skeleton.get_node_or_null(^"Tray")
		if tray != null:
			skeleton.remove_child(tray)
			tray.free()
		var body := skeleton.get_node(^"Body") as MeshInstance3D
		var light := ImporterMesh.new()
		var whole := 0
		for s in body.mesh.get_surface_count():
			whole += body.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
		for s in body.mesh.get_surface_count():
			var arrays: Array = body.mesh.surface_get_arrays(s)
			var share := float(arrays[Mesh.ARRAY_INDEX].size() / 3) / whole
			light.add_surface(Mesh.PRIMITIVE_TRIANGLES, _lighter(arrays, int(MOST * share)), [], {}, null, "s%d" % s)
		light.generate_lods(25.0, 60.0, [])
		var mesh := light.get_mesh()
		var n := 0
		var v := 0
		for s in mesh.get_surface_count():
			n += mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
			v += mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size()
		print("FOLK %s: %d of %d triangles, %d corners, %d lighter shapes" % [file, n, whole, v, light.get_surface_lod_count(0)])
		ResourceSaver.save(mesh, ROOT + file + ".res", ResourceSaver.FLAG_COMPRESS)
		mesh.take_over_path(ROOT + file + ".res")
		body.mesh = mesh
		body.lod_bias = 0.55
		body.visibility_range_end = 70.0
		for node in model.find_children("*", "", true, false):
			node.owner = model
		var scene := PackedScene.new()
		scene.pack(model)
		ResourceSaver.save(scene, "res://scenes/village/people/%s.tscn" % file.to_pascal_case())
		model.free()
	for who: String in FOLK:
		_dress("folk_" + who, "folk_" + who, BODIES[FOLK[who]][1][-1])
	_dress("folk_skin", "folk_skin_man", "hero_skin_form")
	_dress("folk_skin_boy", "folk_skin_boy", "hero_skin_form")
	quit()

func _dress(file: String, paint: String, form: String) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/village/village_character.gdshader")
	m.set_shader_parameter("paint", load(ROOT + paint + ".png"))
	m.set_shader_parameter("form", load(ROOT + form + ".png"))
	ResourceSaver.save(m, ROOT + file + ".tres")

## The shape with no more than so many triangles, and only the corners they use.
func _lighter(arrays: Array, most: int) -> Array:
	var full := ImporterMesh.new()
	full.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	full.generate_lods(25.0, 60.0, [])
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for l in full.get_surface_lod_count(0):
		index = full.get_surface_lod_indices(0, l)
		if index.size() / 3 <= most:
			break
	var place := {}
	var used := PackedInt32Array()
	var out_index := PackedInt32Array()
	for i in index:
		if not place.has(i):
			place[i] = used.size()
			used.append(i)
		out_index.append(place[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var corners: int = arrays[Mesh.ARRAY_VERTEX].size()
	for k in Mesh.ARRAY_MAX:
		if arrays[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var many: int = arrays[k].size() / corners
		var list: Variant = arrays[k].duplicate()
		list.resize(used.size() * many)
		for i in used.size():
			for j in many:
				list[i * many + j] = arrays[k][used[i] * many + j]
		out[k] = list
	out[Mesh.ARRAY_INDEX] = out_index
	return out
