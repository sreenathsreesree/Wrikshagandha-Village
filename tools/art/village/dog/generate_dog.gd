extends SceneTree

## Stage 2 of the village's dog (stage 1 is build_dog.py). Run:
##   godot --headless --path . -s res://tools/art/village/dog/generate_dog.gd -- in=<OUT_DIR>
## Writes assets/village/animals/dog_* (the painted textures are copied there and
## imported first) and scenes/village/DogModel.tscn, with lighter shapes inside.

const ROOT := "res://assets/village/animals/"

func _initialize() -> void:
	var from := OS.get_cmdline_user_args()[0].trim_prefix("in=")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("dog.json")))
	var bin := FileAccess.get_file_as_bytes(from.path_join("dog.bin"))
	var count := int(d.v)
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	var skin := Skin.new()
	var places := {}
	for b: Dictionary in d.bones:
		var place := Vector3(b.at[0], b.at[1], b.at[2])
		places[b.name] = place
		var i := skeleton.add_bone(b.name)
		skeleton.set_bone_parent(i, skeleton.find_bone(b.parent) if b.parent != "" else -1)
		var above: Vector3 = places[b.parent] if b.parent != "" else Vector3.ZERO
		skeleton.set_bone_rest(i, Transform3D(Basis(), place - above))
		skeleton.set_bone_pose(i, Transform3D(Basis(), place - above))
		skin.add_named_bind(b.name, Transform3D(Basis(), -place))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = bin.slice(int(d.p), int(d.p) + count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = bin.slice(int(d.n), int(d.n) + count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = bin.slice(int(d.uv), int(d.uv) + count * 8).to_vector2_array()
	arrays[Mesh.ARRAY_BONES] = bin.slice(int(d.j), int(d.j) + count * 16).to_int32_array()
	arrays[Mesh.ARRAY_WEIGHTS] = bin.slice(int(d.w), int(d.w) + count * 16).to_float32_array()
	arrays[Mesh.ARRAY_INDEX] = bin.slice(int(d.i), int(d.i) + int(d.t) * 12).to_int32_array()
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_tangents()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/village/village_character.gdshader")
	material.set_shader_parameter("paint", load(ROOT + "dog_tan.png"))
	material.set_shader_parameter("form", load(ROOT + "dog_form.png"))
	ResourceSaver.save(material, ROOT + "dog.tres")
	material.take_over_path(ROOT + "dog.tres")
	var light := ImporterMesh.new()
	light.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, material, "dog")
	light.generate_lods(25.0, 60.0, [])
	var mesh := light.get_mesh()
	ResourceSaver.save(mesh, ROOT + "dog_mesh.res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(ROOT + "dog_mesh.res")
	ResourceSaver.save(skin, ROOT + "dog_skin.res", ResourceSaver.FLAG_COMPRESS)
	skin.take_over_path(ROOT + "dog_skin.res")
	var top := Node3D.new()
	top.name = "DogModel"
	top.add_child(skeleton)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.visibility_range_end = 42.0
	body.mesh = mesh
	body.skin = skin
	body.skeleton = NodePath("..")
	body.custom_aabb = AABB(Vector3(-0.4, -0.1, -0.6), Vector3(0.8, 1.1, 1.3))
	skeleton.add_child(body)
	for node in top.find_children("*", "", true, false):
		node.owner = top
	var scene := PackedScene.new()
	scene.pack(top)
	ResourceSaver.save(scene, "res://scenes/village/DogModel.tscn")
	print("VILLAGE dog: %d vertices, %d triangles, lighter %s, %d bones" % [count, int(d.t), range(light.get_surface_lod_count(0)).map(func(l: int) -> int: return light.get_surface_lod_indices(0, l).size() / 3), skeleton.get_bone_count()])
	top.free()
	quit()
