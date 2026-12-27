extends "res://tools/art/village/poser.gd"

## The Banyan Keeper's temporary body (see build_keeper.py): "dump DIR" writes the
## two old bodies out for it, "build DIR" puts what it made on the hero's skeleton,
## with lighter shapes for farther off, and makes his clips: standing with his stick,
## walking slowly with it, sitting cross-legged, greeting, talking. The stick is part
## of every clip: it stands on the ground while the ground goes by under him.

const PEOPLE := "res://assets/village/people/"
const FPS := 15.0
## How far he bends forward (rad), and how much smaller his steps are than the hero's.
const BENT := 0.10
const STEP := 0.78
## The hero's walk goes round this many times in its clip.
const ROUNDS := 4.0
const GRIP := 1.12
const STAND_FOOT := Vector3(-0.40, 0.0, 0.33)

var _dir := ""

func _init() -> void:
	var words := OS.get_cmdline_user_args()
	_dir = words[1] + "/"
	if words[0] == "dump":
		for n: String in ["sage_mesh", "hero_mesh"]:
			_dump(n)
		var hero := (load("res://scenes/village/people/HeroModel.tscn") as PackedScene).instantiate()
		var sk := hero.get_node(RIG) as Skeleton3D
		var bones := []
		for i in sk.get_bone_count():
			bones.append([sk.get_bone_name(i), sk.get_bone_parent(i)])
		FileAccess.open(_dir + "Hero_bones.json", FileAccess.WRITE).store_string(JSON.stringify(bones))
		hero.free()
	else:
		_build()
	quit()

func _dump(n: String) -> void:
	var m := load(PEOPLE + n + ".res") as ArrayMesh
	for s in m.get_surface_count():
		var arrays := m.surface_get_arrays(s)
		var f := FileAccess.open(_dir + "%s_%d.bin" % [n, s], FileAccess.WRITE)
		var list := []
		for i in arrays.size():
			if arrays[i] == null or not i in [0, 1, 2, 4, 10, 11, 12]:
				continue
			var bytes: PackedByteArray = arrays[i].to_byte_array()
			list.append([i, typeof(arrays[i]), arrays[i].size(), bytes.size()])
			f.store_buffer(bytes)
		FileAccess.open(_dir + "%s_%d.json" % [n, s], FileAccess.WRITE).store_string(JSON.stringify(list))

# ------------------------------------------------------------------ the body
func _build() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_dir + "keeper.json"))
	var skin := ShaderMaterial.new()
	skin.shader = load("res://shaders/village/village_character.gdshader")
	skin.set_shader_parameter("paint", load(PEOPLE + "keeper_paint.png"))
	skin.set_shader_parameter("form", load(PEOPLE + "keeper_form.png"))
	ResourceSaver.save(skin, PEOPLE + "keeper.tres")
	skin.take_over_path(PEOPLE + "keeper.tres")
	var model := (load("res://scenes/village/people/HeroModel.tscn") as PackedScene).instantiate() as Node3D
	model.name = "KeeperModel"
	_s = model.get_node(RIG) as Skeleton3D
	var body := _s.get_node(^"Body") as MeshInstance3D
	body.mesh = _mesh("body", info, skin)
	body.lod_bias = 0.8
	var staff := MeshInstance3D.new()
	staff.name = "Staff"
	staff.mesh = _mesh("staff", info, skin)
	staff.transform = _stick(STAND_FOOT, STAND_FOOT + Vector3(0.05, GRIP, -0.03))
	model.add_child(staff)
	for node in model.find_children("*", "", true, false):
		node.owner = model
	var scene := PackedScene.new()
	scene.pack(model)
	ResourceSaver.save(scene, "res://scenes/village/people/KeeperModel.tscn")

	_from = load(PEOPLE + "hero_animations.res")
	var clips := AnimationLibrary.new()
	clips.add_animation("stand", _clip(4.0, true, _standing))
	clips.add_animation("walk", _clip(_from.get_animation("walk").length / ROUNDS, true, _walking))
	clips.add_animation("stand_greet", _clip(2.6, false, _standing_greet))
	clips.add_animation("stand_talk", _clip(4.4, true, _standing_talk))
	clips.add_animation("sit", _clip(4.0, true, _sitting))
	clips.add_animation("sit_greet", _clip(2.8, false, _sitting_greet))
	clips.add_animation("sit_talk", _clip(5.2, true, _sitting_talk))
	ResourceSaver.save(clips, PEOPLE + "keeper_animations.res", ResourceSaver.FLAG_COMPRESS)
	model.free()

func _mesh(n: String, info: Dictionary, skin: Material) -> ArrayMesh:
	var f := FileAccess.open(_dir + n + ".bin", FileAccess.READ)
	var count := int(info[n].verts)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	for k: String in info[n].order:
		match k:
			"v": arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(count * 12).to_vector3_array()
			"n": arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(count * 12).to_vector3_array()
			"uv": arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(count * 8).to_vector2_array()
			"i": arrays[Mesh.ARRAY_INDEX] = f.get_buffer(int(info[n].tris) * 12).to_int32_array()
			"b": arrays[Mesh.ARRAY_BONES] = f.get_buffer(count * 16).to_int32_array()
			"w": arrays[Mesh.ARRAY_WEIGHTS] = f.get_buffer(count * 16).to_float32_array()
	var i: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for t in range(0, i.size(), 3):                      # the engine's front is the other way round where they were made here
		var a: Vector3 = arrays[0][i[t]]
		var across := (arrays[0][i[t + 1]] - a as Vector3).cross(arrays[0][i[t + 2]] - a)
		if across.dot(arrays[1][i[t]]) > 0.0:
			var keep := i[t + 1]
			i[t + 1] = i[t + 2]
			i[t + 2] = keep
	arrays[Mesh.ARRAY_INDEX] = i
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_tangents()
	var light := ImporterMesh.new()
	light.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, skin, n)
	light.generate_lods(25.0, 60.0, [])
	print("KEEPER %s near: %d triangles" % [n, light.get_surface_arrays(0)[Mesh.ARRAY_INDEX].size() / 3])
	for l in light.get_surface_lod_count(0):
		print("KEEPER %s lighter %d: %d" % [n, l + 1, light.get_surface_lod_indices(0, l).size() / 3])
	var mesh := light.get_mesh()
	ResourceSaver.save(mesh, PEOPLE + "keeper_%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(PEOPLE + "keeper_%s.res" % n)
	return mesh

# ------------------------------------------------------------------ clips
## Every clip is a pose for each moment: `at` fills _local and returns where the stick is.
func _clip(seconds: float, loops: bool, at: Callable) -> Animation:
	var a := Animation.new()
	a.length = seconds
	a.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
	var n := int(round(seconds * FPS))
	var turns := {}
	for i in _s.get_bone_count():
		var b := _s.get_bone_name(i)
		if b.ends_with("_leaf") or "_leaf_" in b:
			continue
		turns[b] = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(turns[b], NodePath("%s:%s" % [RIG, b]))
	var hips := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(hips, NodePath("%s:pelvis" % RIG))
	var stick_at := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(stick_at, ^"Staff")
	var stick_turn := a.add_track(Animation.TYPE_ROTATION_3D)
	a.track_set_path(stick_turn, ^"Staff")
	for k in n + 1:
		var share := float(k) / n
		var stick: Transform3D = at.call(0.0 if loops and k == n else share)
		for b: String in turns:
			a.rotation_track_insert_key(turns[b], share * seconds, (_local[b] as Transform3D).basis.get_rotation_quaternion())
		a.position_track_insert_key(hips, share * seconds, (_local["pelvis"] as Transform3D).origin)
		a.position_track_insert_key(stick_at, share * seconds, stick.origin)
		a.rotation_track_insert_key(stick_turn, share * seconds, stick.basis.get_rotation_quaternion())
	a.optimize(0.004, 0.004, 3)
	return a

## The back bent, the face still looking ahead.
func _old(more := 0.0) -> void:
	for q: Array in [["spine_01", 0.25], ["spine_02", 0.30], ["spine_03", 0.45]]:
		_turn(q[0], Vector3.RIGHT, (BENT + more) * float(q[1]) * 2.0)
	_turn("neck_01", Vector3.RIGHT, 0.06)
	_turn("Head", Vector3.RIGHT, -(BENT + more) * 1.5)

## The stick: its foot on `foot`, going through `grip`.
func _stick(foot: Vector3, grip: Vector3) -> Transform3D:
	var up := (grip - foot).normalized()
	var right := up.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(right, up, right.cross(up)), foot)

func _hold(foot: Vector3, grip: Vector3, still := true) -> Transform3D:
	if still:
		_hang([Vector3(0.0, -1.0, 0.07), Vector3(0.0, -1.0, 0.06), Vector3(0.0, -1.0, 0.02)], [Vector3(0.0, -1.0, -0.12), Vector3(0.0, -1.0, -0.08), Vector3(0.0, -1.0, -0.04)])
	var t := _stick(foot, grip)
	var up := t.basis.y
	var along := (Vector3(0.42, 0.10, 0.90) - up * Vector3(0.42, 0.10, 0.90).dot(up)).normalized()
	var palm := up.cross(along) * -1.0                    # to his left
	if palm.x < 0.0:
		palm = -palm
	_reach("r", grip - along * 0.075 - palm * 0.030, Vector3(-0.45, -0.75, -0.6), along, palm)
	_close("r", 1.0, 0.8)
	return t

func _wave(share: float, times := 1.0) -> float:
	return sin(share * TAU * times)

func _stand_on(share: float) -> Transform3D:
	_local = _take("idle", fposmod(share, 1.0))
	_old(0.012 * _wave(share))
	return _hold(STAND_FOOT, STAND_FOOT + Vector3(0.05, GRIP, -0.03))

func _standing(share: float) -> Transform3D:
	return _stand_on(share)

func _walking(share: float) -> Transform3D:
	var whole := _take("walk", share / ROUNDS)
	var middle := _take("idle", 0.0)
	_local = {}
	for b: String in whole:
		var legs := b.begins_with("thigh") or b.begins_with("calf") or b.begins_with("foot") or b.begins_with("ball")
		var arms := b.contains("arm_") or b.begins_with("clavicle") or b.begins_with("hand")
		_local[b] = (middle[b] as Transform3D).interpolate_with(whole[b], STEP if legs else 0.55 if arms else 0.8 if b.begins_with("spine") or b == "pelvis" else 1.0)
	_old(0.03)
	var sway := 0.05 * _wave(share, 2.0)
	_hang([Vector3(0.02 * _wave(share), -1.0, 0.09), Vector3(0.0, -1.0, 0.07 - sway), Vector3(0.0, -1.0, 0.03 - sway * 1.6)], [Vector3(0.0, -1.0, -0.10), Vector3(0.02 * _wave(share), -1.0, -0.10 + sway), Vector3(0.0, -1.0, -0.16 + sway * 1.5)])
	# the stick goes with the left foot: on the ground while that foot is
	var length := _from.get_animation("walk").length / ROUNDS
	var goes := 1.30 * STEP * length
	var own := fposmod(share - _planted_at("l"), 1.0)
	var down := 0.58
	var z := 0.0
	var lift := 0.0
	if own < down:
		z = 0.48 - goes * own
	else:
		var f := (own - down) / (1.0 - down)
		z = lerpf(0.48 - goes * down, 0.48, smoothstep(0.0, 1.0, f))
		lift = 0.09 * sin(f * PI)
	var foot := Vector3(-0.40, lift, z)
	return _hold(foot, Vector3(-0.35, GRIP + lift * 0.7 - 0.01, 0.30 + (z - 0.15) * 0.30), false)

## When a foot is farthest ahead in the walk (share of the clip).
func _planted_at(side: String) -> float:
	var keep := _local
	var best := -INF
	var at := 0.0
	for k in 24:
		_local = _take("walk", k / 24.0 / ROUNDS)
		var z := _at("foot_" + side).origin.z
		if z > best:
			best = z
			at = k / 24.0
	_local = keep
	return at

func _rise(share: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, share) * (1.0 - smoothstep(c, d, share))

## The hand to the heart, and a small bow.
func _standing_greet(share: float) -> Transform3D:
	var up := _rise(share, 0.02, 0.34, 0.66, 0.98)
	_local = _take("idle", 0.0)
	_old(0.10 * _rise(share, 0.12, 0.42, 0.55, 0.90))
	_turn("Head", Vector3.RIGHT, 0.16 * _rise(share, 0.15, 0.42, 0.52, 0.85))
	var chest := _at("spine_03").origin
	_lift("l", up, chest + Vector3(0.105, 0.075, 0.245), Vector3(0.75, -0.7, 0.0), Vector3(-0.90, 0.36, 0.10), Vector3(0.05, 0.0, -1.0))
	return _hold(STAND_FOOT, STAND_FOOT + Vector3(0.05, GRIP, -0.03))

func _standing_talk(share: float) -> Transform3D:
	_local = _take("idle", 0.0)
	_old(0.02 * _wave(share, 2.0))
	_turn("Head", Vector3.UP, 0.05 * _wave(share))
	var chest := _at("spine_03").origin
	var w := Vector3(0.24 + 0.05 * _wave(share, 2.0), -0.02 + 0.05 * _wave(share + 0.1, 3.0), 0.33 + 0.03 * _wave(share + 0.3, 2.0))
	_lift("l", 1.0, chest + w, Vector3(0.6, -0.9, -0.2), Vector3(-0.10 + 0.25 * _wave(share + 0.2, 2.0), 0.30, 0.95), Vector3(-0.35, 0.85, 0.15))
	_close("l", 0.16 + 0.08 * _wave(share, 3.0), 0.1)
	return _hold(STAND_FOOT, STAND_FOOT + Vector3(0.05, GRIP, -0.03))

const HIP := 0.125
const BESIDE := Vector3(-0.74, 0.030, -0.72)

## Cross-legged on the stone, the stick laid down beside him.
func _sit_on(share: float, more := 0.0) -> Transform3D:
	_local = _take("sitting", 0.5)
	var root := _above("pelvis")
	var p := Transform3D(_rest("pelvis").basis, Vector3(0, HIP - 0.02, 0))
	_local["pelvis"] = root.affine_inverse() * p
	_turn("pelvis", Vector3.RIGHT, -0.12)
	for q: Array in [["spine_01", 0.10], ["spine_02", 0.10], ["spine_03", 0.10]]:
		_local[q[0]] = _s.get_bone_rest(_s.find_bone(q[0]))
		_turn(q[0], Vector3.RIGHT, float(q[1]) + (0.010 * _wave(share) + more) * 0.33)
	for b: String in ["neck_01", "Head", "clavicle_l", "clavicle_r"]:
		_local[b] = _s.get_bone_rest(_s.find_bone(b))
	_turn("Head", Vector3.RIGHT, -0.10)
	_cross_the_legs()
	# the shoulder cloth falls to the lap in front and to the stone behind
	_hang([Vector3(0.0, -1.0, 0.16), Vector3(0.02, -1.0, 0.30), Vector3(0.05, -0.55, 0.85)], [Vector3(0.0, -1.0, -0.06), Vector3(0.0, -1.0, -0.10), Vector3(0.0, -0.55, -0.85)])
	return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), BESIDE)

func _sitting(share: float) -> Transform3D:
	var t := _sit_on(share)
	_on_knee("l")
	_on_knee("r")
	return t

## Both palms together before the heart, the head bowed over them.
func _sitting_greet(share: float) -> Transform3D:
	var up := _rise(share, 0.0, 0.32, 0.66, 1.0)
	var t := _sit_on(0.0, 0.22 * _rise(share, 0.15, 0.42, 0.55, 0.90))
	_turn("Head", Vector3.RIGHT, 0.18 * _rise(share, 0.18, 0.42, 0.52, 0.85))
	_on_knee("l")
	_on_knee("r")
	var chest := _at("spine_03").origin
	for side: String in ["l", "r"]:
		var s := _side(side)
		_lift(side, up, chest + Vector3(s * 0.030, 0.045, 0.285), Vector3(s * 0.9, -0.55, -0.1), Vector3(-s * 0.10, 0.93, 0.28), Vector3(-s, 0.0, 0.0))
		_close(side, lerpf(0.17, 0.0, up), 0.15)
	return t

## The right hand speaks, the left rests.
func _sitting_talk(share: float) -> Transform3D:
	var t := _sit_on(share, 0.03 * _wave(share, 2.0))
	_turn("Head", Vector3.UP, 0.07 * _wave(share))
	_on_knee("l")
	_on_knee("r")
	var chest := _at("spine_03").origin
	var w := Vector3(-0.27 - 0.07 * _wave(share, 2.0), -0.03 + 0.06 * _wave(share + 0.12, 2.0), 0.32 + 0.04 * _wave(share + 0.3))
	_lift("r", 0.5 - 0.5 * cos(minf(1.0, share * 6.0) * PI) if share < 0.16 else 1.0 - smoothstep(0.86, 1.0, share), chest + w, Vector3(-0.6, -0.9, -0.2), Vector3(0.05 + 0.3 * _wave(share + 0.2, 2.0), 0.35, 0.92), Vector3(0.30, 0.90, 0.10))
	_close("r", 0.20 + 0.08 * _wave(share, 3.0), 0.1)
	return t
