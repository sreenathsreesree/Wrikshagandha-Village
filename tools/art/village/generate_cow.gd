extends SceneTree

## Stage 2 of the goshala's cow (stage 1 is build_cow.py). Run:
##   godot --headless --path <project> -s res://tools/art/village/generate_cow.gd -- in=<OUT_DIR>
## Writes assets/village/animals/ (mesh, skin, a material per coat; the
## painted textures are copied there first) and scenes/village/CowModel.tscn.

const ROOT := "res://assets/village/animals/"

func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			from = a.trim_prefix("in=")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("cow.json")))
	var bin := FileAccess.get_file_as_bytes(from.path_join("cow.bin"))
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
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	for coat: String in ["white", "red", "fawn"]:
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/village/village_character.gdshader")
		material.set_shader_parameter("paint", load(ROOT + "cow_%s.png" % coat))
		material.set_shader_parameter("form", load(ROOT + "cow_form.png"))
		ResourceSaver.save(material, ROOT + "cow_%s.tres" % coat)
		material.take_over_path(ROOT + "cow_%s.tres" % coat)
		if coat == "white":
			mesh.surface_set_material(0, material)
	ResourceSaver.save(mesh, ROOT + "cow_mesh.res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(ROOT + "cow_mesh.res")
	ResourceSaver.save(skin, ROOT + "cow_skin.res", ResourceSaver.FLAG_COMPRESS)
	skin.take_over_path(ROOT + "cow_skin.res")
	var top := Node3D.new()
	top.name = "CowModel"
	top.add_child(skeleton)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.visibility_range_end = 44.0       # not seen from the village square
	body.mesh = mesh
	body.skin = skin
	body.skeleton = NodePath("..")
	body.custom_aabb = AABB(Vector3(-0.6, -0.1, -1.2), Vector3(1.2, 2.1, 3.0))
	skeleton.add_child(body)
	for node in top.find_children("*", "", true, false):
		node.owner = top
	var scene := PackedScene.new()
	scene.pack(top)
	ResourceSaver.save(scene, "res://scenes/village/CowModel.tscn")
	print("VILLAGE cow: %d vertices, %d triangles, %d bones" % [count, int(d.t), skeleton.get_bone_count()])
	top.free()
	quit()
