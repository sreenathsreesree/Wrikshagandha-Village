extends SceneTree

## Stage 2 of the village's people (stage 1 is build_people.py). Run:
##   godot --headless --path <project> -s res://tools/art/village/generate_people.gd -- in=<OUT_DIR>
## For each villager found there, writes to assets/village/people/:
##   <name>_mesh.res, <name>_skin.res, <name>.tres (material) and
##   scenes/village/people/<Name>Model.tscn — a scene shaped exactly like the
##   game's mannequin (KinemIQ_Mannequin/Scene/Armature/Skeleton3D), so every
##   existing clip plays on it unchanged.
##   <name>_animations.res — the game's clips, fitted to that villager.
## Run it after generate_village_assets.gd (the neighbour's tray is made there).

const ROOT := "res://assets/village/people/"
const CLIPS := "res://assets/organic/character/kinemiq_animations.res"
const SKELETON_PATH := "KinemIQ_Mannequin/Scene/Armature/Skeleton3D"

func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			from = a.trim_prefix("in=")
	DirAccess.make_dir_recursive_absolute(ROOT)
	DirAccess.make_dir_recursive_absolute("res://scenes/village/people")
	for n in ["woman", "man", "neighbour"]:
		if FileAccess.file_exists(from.path_join(n + ".json")):
			_make(from, n)
			_make_clips(n)
	quit()

func _make(from: String, n: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join(n + ".json")))
	var bin := FileAccess.get_file_as_bytes(from.path_join(n + ".bin"))
	var count := int(d.v)
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	var skin := Skin.new()
	var globals := {}
	for b: Dictionary in d.bones:
		var g: Array = b.g
		var pose := Transform3D(Vector3(g[0], g[1], g[2]), Vector3(g[4], g[5], g[6]), Vector3(g[8], g[9], g[10]), Vector3(g[12], g[13], g[14]))
		globals[b.name] = pose
		var i := skeleton.add_bone(b.name)
		var parent := skeleton.find_bone(b.parent) if b.parent != "" else -1
		skeleton.set_bone_parent(i, parent)
		var rest: Transform3D = pose
		if parent >= 0:
			rest = (globals[b.parent] as Transform3D).affine_inverse() * pose
		skeleton.set_bone_rest(i, rest)
		skeleton.set_bone_pose(i, rest)
		skin.add_named_bind(b.name, pose.affine_inverse())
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
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/village/village_character.gdshader")
	material.set_shader_parameter("paint", load(ROOT + n + "_paint.png"))
	material.set_shader_parameter("form", load(ROOT + n + "_form.png"))
	ResourceSaver.save(material, ROOT + n + ".tres")
	material.take_over_path(ROOT + n + ".tres")
	mesh.surface_set_material(0, material)
	ResourceSaver.save(mesh, ROOT + n + "_mesh.res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(ROOT + n + "_mesh.res")
	ResourceSaver.save(skin, ROOT + n + "_skin.res", ResourceSaver.FLAG_COMPRESS)
	skin.take_over_path(ROOT + n + "_skin.res")
	var top := Node3D.new()
	top.name = n.to_pascal_case() + "Model"
	var at: Node3D = top
	for part in SKELETON_PATH.get_base_dir().split("/"):
		var step := Node3D.new()
		step.name = part
		at.add_child(step)
		at = step
	at.scale = Vector3.ONE * float(d.scale)
	at.add_child(skeleton)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh
	body.skin = skin
	body.skeleton = NodePath("..")
	body.custom_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 2.4, 2))
	skeleton.add_child(body)
	for node in top.find_children("*", "", true, false):
		node.owner = top
	var scene := PackedScene.new()
	scene.pack(top)
	ResourceSaver.save(scene, "res://scenes/village/people/%sModel.tscn" % n.to_pascal_case())
	print("VILLAGE person %s: %d vertices, %d triangles, scale %.3f" % [n, count, int(d.t), float(d.scale)])
	top.free()

## Each villager's own copy of the game's clips: in the idle the feet stand
## closer together (the clips come from a broad-shouldered mannequin), and the
## neighbour's left arm is held to carry her winnowing tray: upper arm down and
## a little back, forearm forward, palm up. Directions are in the skeleton's
## own space (+Z ahead).
const STANCE := {"woman": 6.5, "neighbour": 6.5, "man": 3.0}
const CARRY_ALONG := {"upperarm_l": Vector3(0.20, -0.96, -0.10), "lowerarm_l": Vector3(-0.34, 0.06, 0.94), "hand_l": Vector3(-0.52, 0.04, 0.85)}
const CARRY_PALM := {"upperarm_l": Vector3(-1, 0, 0), "lowerarm_l": Vector3(-0.2, 1, 0), "hand_l": Vector3(0, 1, 0)}

func _make_clips(n: String) -> void:
	var library := AnimationLibrary.new()
	var source: AnimationLibrary = load(CLIPS)
	var model := (load("res://scenes/village/people/%sModel.tscn" % n.to_pascal_case()) as PackedScene).instantiate()
	var skeleton := model.get_node(SKELETON_PATH) as Skeleton3D
	for clip in source.get_animation_list():
		var animation: Animation = source.get_animation(clip).duplicate(true)
		if clip == &"idle":
			for side: float in [1.0, -1.0]:
				var s := "_l" if side > 0.0 else "_r"
				_turn_bone(animation, skeleton, "thigh" + s, Vector3.BACK, -side * STANCE[n])
				_turn_bone(animation, skeleton, "foot" + s, Vector3.BACK, side * STANCE[n])
		if n == "neighbour":
			for bone: String in CARRY_ALONG:
				var i := skeleton.find_bone(bone)
				var parent := _global_rotation(animation, skeleton, skeleton.get_bone_parent(i), 0.0)
				var track := _rotation_track(animation, bone)
				if track >= 0:
					animation.remove_track(track)
				track = animation.add_track(Animation.TYPE_ROTATION_3D)
				animation.track_set_path(track, NodePath("%s:%s" % [SKELETON_PATH, bone]))
				animation.rotation_track_insert_key(track, 0.0, parent.inverse() * _aimed(skeleton, i, CARRY_ALONG[bone], CARRY_PALM[bone]))
		library.add_animation(clip, animation)
	ResourceSaver.save(library, ROOT + n + "_animations.res", ResourceSaver.FLAG_COMPRESS)
	if n == "neighbour":
		_give_tray(model, skeleton, library.get_animation("idle"))
	model.free()

func _rotation_track(animation: Animation, bone: String) -> int:
	return animation.find_track(NodePath("%s:%s" % [SKELETON_PATH, bone]), Animation.TYPE_ROTATION_3D)

func _global_rotation(animation: Animation, skeleton: Skeleton3D, bone: int, time: float) -> Quaternion:
	var track := _rotation_track(animation, skeleton.get_bone_name(bone))
	var q := animation.rotation_track_interpolate(track, time) if track >= 0 else skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	var parent := skeleton.get_bone_parent(bone)
	return q if parent < 0 else _global_rotation(animation, skeleton, parent, time) * q

## Turns one bone, in every key of a clip, about an axis of the whole body.
func _turn_bone(animation: Animation, skeleton: Skeleton3D, bone: String, axis: Vector3, degrees: float) -> void:
	var track := _rotation_track(animation, bone)
	var parent := skeleton.get_bone_parent(skeleton.find_bone(bone))
	var turn := Quaternion(axis, deg_to_rad(degrees))
	for k in animation.track_get_key_count(track):
		var p := _global_rotation(animation, skeleton, parent, animation.track_get_key_time(track, k))
		animation.track_set_key_value(track, k, (p.inverse() * turn * p * (animation.track_get_key_value(track, k) as Quaternion)).normalized())

## The tray of marigolds rests on her palm, level while she stands.
func _give_tray(model: Node, skeleton: Skeleton3D, idle: Animation) -> void:
	var hand := Transform3D()
	var chain: Array[int] = []
	var bone := skeleton.find_bone("hand_l")
	while bone >= 0:
		chain.push_front(bone)
		bone = skeleton.get_bone_parent(bone)
	for b in chain:
		var local := Transform3D(Basis(_global_rotation(idle, skeleton, b, 0.0)), Vector3.ZERO)
		var above := Transform3D(Basis(_global_rotation(idle, skeleton, skeleton.get_bone_parent(b), 0.0)), Vector3.ZERO) if skeleton.get_bone_parent(b) >= 0 else Transform3D()
		var origin := skeleton.get_bone_rest(b).origin
		if skeleton.get_bone_name(b) == "pelvis":
			origin = idle.position_track_interpolate(idle.find_track(NodePath(SKELETON_PATH + ":pelvis"), Animation.TYPE_POSITION_3D), 0.0)
		hand = Transform3D(local.basis, hand.origin + above.basis * origin)
	var hold := BoneAttachment3D.new()
	hold.name = "Tray"
	hold.bone_name = "hand_l"
	skeleton.add_child(hold)
	var tray := MeshInstance3D.new()
	tray.name = "Flowers"
	tray.mesh = load("res://assets/village/meshes/flower_tray.res")
	var place := Transform3D(Basis().scaled(Vector3.ONE / float((skeleton.get_parent() as Node3D).scale.x)), hand.origin + Vector3(-0.075, 0.062, 0.075))
	tray.transform = hand.affine_inverse() * place
	hold.add_child(tray)
	hold.owner = model
	tray.owner = model
	var scene := PackedScene.new()
	scene.pack(model)
	ResourceSaver.save(scene, "res://scenes/village/people/NeighbourModel.tscn")

## A rotation that points a bone's length along `along` with its palm side
## towards `palm`, told from how the bone lies in the rigging pose (where the
## arms hang and the palms face the body).
func _aimed(skeleton: Skeleton3D, bone: int, along: Vector3, palm: Vector3) -> Quaternion:
	var g := skeleton.get_bone_global_rest(bone).basis.orthonormalized()
	var length := Vector3(cos(deg_to_rad(62.0)), -sin(deg_to_rad(62.0)), 0.0)
	var inward := Vector3(-sin(deg_to_rad(62.0)), -cos(deg_to_rad(62.0)), 0.0)
	var from := Basis(length, inward, length.cross(inward)).orthonormalized()
	along = along.normalized()
	palm = (palm - along * palm.dot(along)).normalized()
	var to := Basis(along, palm, along.cross(palm)).orthonormalized()
	return ((to * from.inverse()) * g).get_rotation_quaternion()
