extends SceneTree

## Malli, until her own sheet comes: the body, relief and rig of the village's
## older woman in Malli's colours (paint.py), with lighter shapes for farther
## off, seated clips of her own (tying, greeting, talking) and no tray.
##   godot --headless --path . -s res://tools/art/village/malli/generate_malli.gd

const ROOT := "res://assets/village/people/"
const PATH := "KinemIQ_Mannequin/Scene/Armature/Skeleton3D"
const SEATED_AT := 0.5
## Where the arms point through each clip, in her own space (+Z ahead, +X her
## left): time (s), upper arm, forearm, palm.
const TIE_R := [[0.0, Vector3(-0.20, -0.95, 0.20), Vector3(0.62, 0.16, 0.76), Vector3(0.3, 0.75, -0.3)],
	[0.7, Vector3(-0.24, -0.94, 0.22), Vector3(0.52, 0.30, 0.80), Vector3(0.5, 0.6, -0.3)],
	[1.3, Vector3(-0.42, -0.88, 0.16), Vector3(-0.02, 0.52, 0.86), Vector3(0.8, 0.4, -0.2)],
	[1.8, Vector3(-0.40, -0.89, 0.16), Vector3(0.05, 0.46, 0.88), Vector3(0.8, 0.4, -0.2)],
	[2.5, Vector3(-0.22, -0.95, 0.20), Vector3(0.58, 0.20, 0.78), Vector3(0.4, 0.7, -0.3)],
	[3.1, Vector3(-0.18, -0.96, 0.20), Vector3(0.64, 0.10, 0.76), Vector3(0.3, 0.8, -0.3)]]
const TIE_L := [[0.0, Vector3(0.22, -0.95, 0.16), Vector3(-0.42, 0.10, 0.90), Vector3(-0.1, 1.0, 0.0)],
	[1.3, Vector3(0.26, -0.94, 0.18), Vector3(-0.34, 0.16, 0.92), Vector3(-0.2, 1.0, 0.0)],
	[2.5, Vector3(0.21, -0.95, 0.16), Vector3(-0.44, 0.08, 0.90), Vector3(-0.1, 1.0, 0.0)]]
const GREET_R := [[0.0, Vector3(-0.20, -0.95, 0.20), Vector3(0.62, 0.16, 0.76), Vector3(0.3, 0.75, -0.3)],
	[0.55, Vector3(-0.62, -0.50, 0.60), Vector3(-0.12, 0.93, 0.34), Vector3(0.1, -0.2, 1.0)],
	[0.85, Vector3(-0.62, -0.48, 0.62), Vector3(-0.34, 0.90, 0.28), Vector3(0.1, -0.2, 1.0)],
	[1.15, Vector3(-0.62, -0.48, 0.62), Vector3(0.05, 0.95, 0.30), Vector3(0.1, -0.2, 1.0)],
	[1.45, Vector3(-0.62, -0.48, 0.62), Vector3(-0.32, 0.90, 0.28), Vector3(0.1, -0.2, 1.0)],
	[1.75, Vector3(-0.60, -0.52, 0.60), Vector3(-0.08, 0.93, 0.34), Vector3(0.1, -0.2, 1.0)],
	[2.4, Vector3(-0.20, -0.95, 0.20), Vector3(0.62, 0.16, 0.76), Vector3(0.3, 0.75, -0.3)]]
const TALK_R := [[0.0, Vector3(-0.24, -0.94, 0.22), Vector3(0.40, 0.18, 0.90), Vector3(0.3, 0.9, 0.0)],
	[0.8, Vector3(-0.36, -0.88, 0.30), Vector3(-0.05, 0.42, 0.90), Vector3(0.1, 0.9, -0.2)],
	[1.5, Vector3(-0.34, -0.89, 0.30), Vector3(0.10, 0.34, 0.93), Vector3(0.1, 1.0, -0.2)],
	[2.2, Vector3(-0.40, -0.86, 0.32), Vector3(-0.18, 0.46, 0.87), Vector3(0.0, 0.9, -0.3)],
	[3.0, Vector3(-0.26, -0.93, 0.24), Vector3(0.34, 0.20, 0.92), Vector3(0.3, 0.9, 0.0)]]

var _skeleton: Skeleton3D
var _seated: Animation

func _initialize() -> void:
	var model := (load("res://scenes/village/people/NeighbourModel.tscn") as PackedScene).instantiate() as Node3D
	model.name = "MalliModel"
	_skeleton = model.get_node(PATH) as Skeleton3D
	var tray := _skeleton.get_node_or_null(^"Tray")
	if tray != null:
		_skeleton.remove_child(tray)
		tray.free()
	var body := _skeleton.get_node(^"Body") as MeshInstance3D
	var skin := ShaderMaterial.new()
	skin.shader = load("res://shaders/village/village_character.gdshader")
	skin.set_shader_parameter("paint", load(ROOT + "malli_paint.png"))
	skin.set_shader_parameter("form", load(ROOT + "neighbour_form.png"))
	ResourceSaver.save(skin, ROOT + "malli.tres")
	skin.take_over_path(ROOT + "malli.tres")
	var light := ImporterMesh.new()
	light.add_surface(Mesh.PRIMITIVE_TRIANGLES, body.mesh.surface_get_arrays(0), [], {}, skin, "malli")
	light.generate_lods(25.0, 60.0, [])
	print("MALLI near: %d triangles" % (light.get_surface_arrays(0)[Mesh.ARRAY_INDEX].size() / 3))
	for l in light.get_surface_lod_count(0):
		print("MALLI lighter %d: %d triangles" % [l + 1, light.get_surface_lod_indices(0, l).size() / 3])
	var mesh := light.get_mesh()
	ResourceSaver.save(mesh, ROOT + "malli_mesh.res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(ROOT + "malli_mesh.res")
	body.mesh = mesh
	body.lod_bias = 0.7                              # one of many people to come: lighter a little sooner
	for node in model.find_children("*", "", true, false):
		node.owner = model
	var scene := PackedScene.new()
	scene.pack(model)
	ResourceSaver.save(scene, "res://scenes/village/people/MalliModel.tscn")
	_seated = (load(ROOT + "neighbour_animations.res") as AnimationLibrary).get_animation("sitting")
	var library := AnimationLibrary.new()
	library.add_animation("work", _clip(3.6, true, TIE_R, TIE_L))
	library.add_animation("greet", _clip(2.4, false, GREET_R, [TIE_L[0]]))
	library.add_animation("talk", _clip(3.6, true, TALK_R, TIE_L))
	ResourceSaver.save(library, ROOT + "malli_animations.res", ResourceSaver.FLAG_COMPRESS)
	model.free()
	quit()

## One seated moment held, with the arms moving and a little breath in the back.
func _clip(seconds: float, loops: bool, right: Array, left: Array) -> Animation:
	var a := Animation.new()
	a.length = seconds
	a.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
	var own := ["upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l", "spine_03"]
	for t in _seated.get_track_count():
		var path := _seated.track_get_path(t)
		var kind := _seated.track_get_type(t)
		if kind == Animation.TYPE_ROTATION_3D and path.get_concatenated_subnames() in own:
			continue
		var to := a.add_track(kind)
		a.track_set_path(to, path)
		match kind:
			Animation.TYPE_ROTATION_3D: a.rotation_track_insert_key(to, 0.0, _seated.rotation_track_interpolate(t, SEATED_AT))
			Animation.TYPE_POSITION_3D: a.position_track_insert_key(to, 0.0, _seated.position_track_interpolate(t, SEATED_AT))
			Animation.TYPE_SCALE_3D: a.scale_track_insert_key(to, 0.0, _seated.scale_track_interpolate(t, SEATED_AT))
	var back := _track(a, "spine_03")
	var still := _seated_rotation("spine_03")
	for i in 7:
		var f := i / 6.0
		a.rotation_track_insert_key(back, seconds * f, still * Quaternion(Vector3.RIGHT, 0.018 * sin(f * TAU)))
	_arm(a, "r", right, loops)
	_arm(a, "l", left, loops)
	return a

func _track(a: Animation, bone: String) -> int:
	var t := a.add_track(Animation.TYPE_ROTATION_3D)
	a.track_set_path(t, NodePath("%s:%s" % [PATH, bone]))
	a.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
	return t

func _arm(a: Animation, side: String, keys: Array, loops: bool) -> void:
	var tracks := [_track(a, "upperarm_" + side), _track(a, "lowerarm_" + side), _track(a, "hand_" + side)]
	var above := _global("clavicle_" + side)
	var all := keys.duplicate()
	if loops:
		all.append([a.length, keys[0][1], keys[0][2], keys[0][3]])
	for k: Array in all:
		var parent := above
		var outward := Vector3(-1.0 if side == "r" else 1.0, 0.0, 0.0)
		for i in 3:
			var bone: String = ["upperarm_", "lowerarm_", "hand_"][i] + side
			var along: Vector3 = k[1] if i == 0 else k[2]
			var palm: Vector3 = -outward if i == 0 else k[3]
			var g := _aimed(bone, along, palm, side)
			a.rotation_track_insert_key(tracks[i], k[0], (parent.inverse() * g).normalized())
			parent = g

func _seated_rotation(bone: String) -> Quaternion:
	var t := _seated.find_track(NodePath("%s:%s" % [PATH, bone]), Animation.TYPE_ROTATION_3D)
	return _seated.rotation_track_interpolate(t, SEATED_AT) if t >= 0 else _skeleton.get_bone_rest(_skeleton.find_bone(bone)).basis.get_rotation_quaternion()

func _global(bone: String) -> Quaternion:
	var parent := _skeleton.get_bone_parent(_skeleton.find_bone(bone))
	return _seated_rotation(bone) if parent < 0 else _global(_skeleton.get_bone_name(parent)) * _seated_rotation(bone)

## As generate_people.gd: a bone's length along `along`, its palm side towards
## `palm`, told from the rigging pose (arms hanging 62 degrees, palms inward).
func _aimed(bone: String, along: Vector3, palm: Vector3, side: String) -> Quaternion:
	var s := -1.0 if side == "r" else 1.0
	var g := _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).basis.orthonormalized()
	var length := Vector3(s * cos(deg_to_rad(62.0)), -sin(deg_to_rad(62.0)), 0.0)
	var inward := Vector3(-s * sin(deg_to_rad(62.0)), -cos(deg_to_rad(62.0)), 0.0)
	var from := Basis(length, inward, length.cross(inward)).orthonormalized()
	along = along.normalized()
	palm = (palm - along * palm.dot(along)).normalized()
	var to := Basis(along, palm, along.cross(palm)).orthonormalized()
	return ((to * from.inverse()) * g).get_rotation_quaternion()
