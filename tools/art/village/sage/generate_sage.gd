extends SceneTree

## Stage 5: puts the sage into the game. Run with his folder from finish.py and
## paint.py, after his two pictures are imported:
##   godot --headless --path <project> -s res://tools/art/village/sage/generate_sage.gd -- in=<OUT_DIR>
## Writes assets/village/people/sage_mesh.res, sage.tres, sage_animations.res and
## scenes/village/people/SageModel.tscn. He has a small skeleton of his own,
## lying unturned in the seated pose.

const ROOT := "res://assets/village/people/"

func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			from = a.trim_prefix("in=")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("sage.json")))
	var bin := FileAccess.get_file_as_bytes(from.path_join("sage.bin"))
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	var skin := Skin.new()
	var places := {}
	for b: Dictionary in d.bones:
		var at := Vector3(b.at[0], b.at[1], b.at[2])
		places[b.name] = at
		var i := skeleton.add_bone(b.name)
		if b.parent != "":
			skeleton.set_bone_parent(i, skeleton.find_bone(b.parent))
		var rest := Transform3D(Basis(), at - places.get(b.parent, Vector3.ZERO))
		skeleton.set_bone_rest(i, rest)
		skeleton.set_bone_pose(i, rest)
		skin.add_named_bind(b.name, Transform3D(Basis(), -at))
	var m: Dictionary = d.mesh
	var count := int(m.v)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = bin.slice(int(m.p), int(m.p) + count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = bin.slice(int(m.n), int(m.n) + count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = bin.slice(int(m.uv), int(m.uv) + count * 8).to_vector2_array()
	arrays[Mesh.ARRAY_BONES] = bin.slice(int(m.j), int(m.j) + count * 16).to_int32_array()
	arrays[Mesh.ARRAY_WEIGHTS] = bin.slice(int(m.w), int(m.w) + count * 16).to_float32_array()
	arrays[Mesh.ARRAY_INDEX] = bin.slice(int(m.i), int(m.i) + int(m.t) * 12).to_int32_array()
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_tangents()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/village/village_character.gdshader")
	material.set_shader_parameter("paint", load(ROOT + "sage_paint.png"))
	material.set_shader_parameter("form", load(ROOT + "sage_form.png"))
	ResourceSaver.save(material, ROOT + "sage.tres")
	material.take_over_path(ROOT + "sage.tres")
	var light := ImporterMesh.new()
	light.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, material, "sage")
	light.generate_lods(25.0, 60.0, [])
	var mesh := light.get_mesh()
	ResourceSaver.save(mesh, ROOT + "sage_mesh.res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(ROOT + "sage_mesh.res")
	ResourceSaver.save(skin, ROOT + "sage_skin.res", ResourceSaver.FLAG_COMPRESS)
	skin.take_over_path(ROOT + "sage_skin.res")
	var library := AnimationLibrary.new()
	for c: Dictionary in d.clips:
		var clip := Animation.new()
		clip.length = float(c.secs)
		clip.loop_mode = Animation.LOOP_LINEAR if c.loop else Animation.LOOP_NONE
		var keys := bin.slice(int(c.q), int(c.q) + d.bones.size() * int(c.n) * 16).to_float32_array()
		for b in d.bones.size():
			var track := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, NodePath("Skeleton3D:" + str(d.bones[b].name)))
			for k in int(c.n):
				var o: int = (b * int(c.n) + k) * 4
				clip.rotation_track_insert_key(track, k / float(c.hz), Quaternion(keys[o], keys[o + 1], keys[o + 2], keys[o + 3]).normalized())
		clip.optimize(0.01, 0.01)
		library.add_animation(c.name, clip)
	ResourceSaver.save(library, ROOT + "sage_animations.res", ResourceSaver.FLAG_COMPRESS)
	var top := Node3D.new()
	top.name = "SageModel"
	top.add_child(skeleton)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh
	body.skin = skin
	body.skeleton = NodePath("..")
	body.custom_aabb = AABB(Vector3(-0.8, -0.2, -0.6), Vector3(1.6, 1.5, 1.4))
	skeleton.add_child(body)
	for node in top.find_children("*", "", true, false):
		node.owner = top
	var scene := PackedScene.new()
	scene.pack(top)
	ResourceSaver.save(scene, "res://scenes/village/people/SageModel.tscn")
	print("SAGE saved: %d triangles, %d lighter versions, clips %s" % [int(m.t), light.get_surface_lod_count(0), library.get_animation_list()])
	top.free()
	quit()
