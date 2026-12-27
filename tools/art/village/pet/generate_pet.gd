extends "res://tools/art/village/poser.gd"

## What both newcomers do besides walking and sitting on seats, added to each one's
## own library: "pet", going down on one knee to stroke an animal; "ground_down",
## "ground" and "ground_up", sitting cross-legged on the ground, hands on the knees; "swing", holding the ropes;
## "row", a paddle on the right of a boat; "potter", both hands round the clay on a wheel.
##   godot --headless --path . -s res://tools/art/village/pet/generate_pet.gd

const PEOPLE := "res://assets/village/people/"
const FPS := 20.0
const LONG := 4.6
## The cheek and the neck of a sitting dog, before the one who kneels (m, for the full-size body).
const HEAD := Vector3(-0.085, 0.625, 0.49)
const NECK := Vector3(-0.105, 0.475, 0.63)

func _init() -> void:
	for who: String in ["hero", "woman"]:
		var model := (load("res://scenes/village/people/%sModel.tscn" % who.capitalize()) as PackedScene).instantiate() as Node3D
		_s = model.get_node(RIG) as Skeleton3D
		var file := PEOPLE + who + "_animations.res"
		_from = load(file)
		_make("pet", LONG, false, _pose)
		_make("ground_down", 1.9, false, func(t: float) -> void: _on_the_ground(smoothstep(0.0, 1.0, t / 1.9), 0.0))
		_make("ground", 6.0, true, func(t: float) -> void: _on_the_ground(1.0, t / 6.0))
		_make("ground_up", 1.7, false, func(t: float) -> void: _on_the_ground(1.0 - smoothstep(0.0, 1.0, t / 1.7), 0.0))
		_make("swing", 2.8, true, func(t: float) -> void: _on_the_swing(t / 2.8))
		_make("row", 3.6, true, func(t: float) -> void: _in_the_boat(t / 3.6))
		_make("potter", 4.0, true, func(t: float) -> void: _at_the_wheel(t / 4.0))
		print("PET %s: %s" % [who, error_string(ResourceSaver.save(_from, file, ResourceSaver.FLAG_COMPRESS))])
		model.free()
	quit()

func _make(called: String, long: float, loops: bool, pose: Callable) -> void:
	var a := Animation.new()
	a.length = long
	a.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
	var turns := {}
	for i in _s.get_bone_count():
		var b := _s.get_bone_name(i)
		if "_leaf" in b:
			continue
		turns[b] = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(turns[b], NodePath("%s:%s" % [RIG, b]))
	var hips := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(hips, NodePath("%s:pelvis" % RIG))
	var n := int(long * FPS)
	for k in n + 1:
		pose.call(0.0 if loops and k == n else long * k / n)
		for b: String in turns:
			a.rotation_track_insert_key(turns[b], long * k / n, (_local[b] as Transform3D).basis.get_rotation_quaternion())
		a.position_track_insert_key(hips, long * k / n, (_local["pelvis"] as Transform3D).origin)
	a.optimize(0.003, 0.003, 3)
	if _from.has_animation(called):
		_from.remove_animation(called)
	_from.add_animation(called, a)

## Sitting on the swing: both hands on the ropes, the legs a little out.
func _on_the_swing(share: float) -> void:
	_local = _take("sitting", 0.5)
	var sway := sin(share * TAU)
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.03 + 0.025 * sway)
	for side: String in ["l", "r"]:
		var s := _side(side)
		_turn("calf_" + side, Vector3.RIGHT, -0.28 - 0.16 * sway)
		_reach(side, Vector3(s * 0.315, 1.10, 0.10 + 0.02 * sway), Vector3(s * 0.7, -0.8, -0.3), Vector3(-s * 0.10, 0.75, 0.62), Vector3(-s, 0.05, 0.05))
		_close(side, 0.95, 0.7)

## One stroke of the paddle, on the right: when, where the upper hand is, and which way
## the shaft goes down from it. It takes the water ahead, is drawn back, comes out and
## swings forward low over the water.
const STROKE := [[0.00, Vector3(-0.20, 0.95, 0.41), Vector3(-0.62, -1.18, 0.62)], [0.12, Vector3(-0.21, 0.92, 0.43), Vector3(-0.56, -1.36, 0.36)], [0.30, Vector3(-0.21, 0.89, 0.47), Vector3(-0.54, -1.38, -0.10)],
	[0.46, Vector3(-0.19, 0.87, 0.47), Vector3(-0.62, -1.22, -0.52)], [0.58, Vector3(-0.13, 0.84, 0.43), Vector3(-1.02, -0.86, -0.42)], [0.76, Vector3(-0.10, 0.86, 0.39), Vector3(-1.18, -0.72, 0.26)], [0.92, Vector3(-0.16, 0.94, 0.39), Vector3(-0.86, -0.92, 0.66)]]
const APART := 0.50

func _along_the_stroke(share: float, which: int) -> Vector3:
	var n := STROKE.size()
	var i := 0
	while i < n - 1 and float(STROKE[i + 1][0]) <= share:
		i += 1
	var from := float(STROKE[i][0])
	var to := float(STROKE[(i + 1) % n][0]) + (1.0 if i == n - 1 else 0.0)
	var pick := func(k: int) -> Vector3: return STROKE[posmod(k, n)][which]
	return (pick.call(i) as Vector3).cubic_interpolate(pick.call(i + 1), pick.call(i - 1), pick.call(i + 2), (share - from) / (to - from))

func _in_the_boat(share: float) -> void:
	_local = _take("sitting", 0.5)
	var reach := cos(share * TAU)                        # ahead at the catch, back at the end
	for side: String in ["l", "r"]:                      # the feet on the planks, a little before the knees
		_plant(side, _at("foot_" + side).origin + Vector3(_side(side) * 0.03, 0.075, 0.15), Vector3(_side(side) * 0.25, 0.6, 1.0))
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.005 + 0.045 * reach)
		_turn(b, Vector3.UP, 0.05 + 0.085 * reach)
	for b: String in ["neck_01", "Head"]:
		_turn(b, Vector3.UP, -0.06 - 0.10 * reach)
		_turn(b, Vector3.RIGHT, -0.05 - 0.03 * reach)
	if _s.find_bone("cloth_f1") >= 0:
		_hang([Vector3(0.0, -1.0, 0.20), Vector3(0.02, -1.0, 0.26), Vector3(0.04, -0.75, 0.65)], [Vector3(0.0, -1.0, -0.10 - 0.03 * reach), Vector3(0.0, -1.0, -0.14), Vector3(0.0, -1.0, -0.22)])
	var top := _along_the_stroke(share, 1)
	var down := _along_the_stroke(share, 2).normalized()
	var low := top + down * APART
	# the upper hand lies over the grip, the lower one round the shaft
	_reach("l", top - down * 0.045 + Vector3(0.055, 0.03, -0.055), Vector3(0.75, -0.25, 0.1), Vector3(-0.72, -0.12, 0.62), (down + Vector3(-0.2, 0, 0.25)).normalized())
	_close("l", 0.92, 0.75)
	_reach("r", low - Vector3(-0.045, -0.02, 0.075), Vector3(-0.7, -0.5, -0.45), Vector3(-0.55, -0.10, 0.80), Vector3(0.62, 0.05, 0.55))
	_close("r", 0.92, 0.75)

## Cross-legged at the wheel, leaning over it, the hands round the clay; they go up
## with it and down again.
func _at_the_wheel(share: float) -> void:
	_on_the_ground(1.0, share)
	var up := 0.5 - 0.5 * cos(share * TAU)
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.150 + 0.012 * up)
	_turn("neck_01", Vector3.RIGHT, 0.10)
	_turn("Head", Vector3.RIGHT, 0.06)
	for side: String in ["l", "r"]:
		var s := _side(side)
		_reach(side, Vector3(s * 0.232, 0.40 + 0.085 * up, 0.665), Vector3(s * 0.85, -0.45, -0.2), Vector3(-s * 0.18, 0.20, 0.95), Vector3(-s, -0.10, 0.10))
		_close(side, 0.20, 0.25)

const HIP := 0.125

## Between standing (0) and sitting cross-legged (1): the hips sink, the legs fold
## under, the hands go down to the knees; sitting, only the breath moves.
func _on_the_ground(down: float, breath: float) -> void:
	var standing := _take("idle", 0.0)
	_local = _take("sitting", 0.5)
	var root := _above("pelvis")
	_local["pelvis"] = root.affine_inverse() * Transform3D(_rest("pelvis").basis, Vector3(0, HIP - 0.02, 0))
	_turn("pelvis", Vector3.RIGHT, -0.12)
	var air := sin(breath * TAU)
	for b: String in ["spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "clavicle_r"]:
		_local[b] = _s.get_bone_rest(_s.find_bone(b))
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.055 - 0.012 * air)
	_turn("Head", Vector3.RIGHT, 0.10 + 0.010 * air)
	_cross_the_legs()
	if _s.find_bone("cloth_f1") >= 0:
		_hang([Vector3(0.0, -1.0, 0.16), Vector3(0.02, -1.0, 0.30), Vector3(0.05, -0.55, 0.85)], [Vector3(0.0, -1.0, -0.06), Vector3(0.0, -1.0, -0.10), Vector3(0.0, -0.55, -0.85)])
	_on_knee("l")
	_on_knee("r")
	if down >= 1.0:
		return
	var seated := _local
	_local = {}
	for b: String in seated:
		_local[b] = (standing[b] as Transform3D).interpolate_with(seated[b], down)
	# on the way he bends forward and puts his hands down
	var mid := sin(down * PI)
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.16 * mid)

func _pose(t: float) -> void:
	_local = _take("idle", 0.0)
	var down := smoothstep(0.0, 0.95, t) * (1.0 - smoothstep(LONG - 0.95, LONG - 0.05, t))
	var feet := {}
	for s: String in ["l", "r"]:
		feet[s] = _at("foot_" + s).origin
	var root := _above("pelvis")
	var hips := _at("pelvis")
	hips.origin += Vector3(0.0, -0.475, -0.06) * down
	_local["pelvis"] = root.affine_inverse() * hips
	_turn("pelvis", Vector3.RIGHT, 0.16 * down)
	for q: Array in [["spine_01", 0.16], ["spine_02", 0.16], ["spine_03", 0.14]]:
		_turn(q[0], Vector3.RIGHT, float(q[1]) * down)
	_turn("Head", Vector3.RIGHT, 0.10 * down)
	# the left foot before him, the right knee near the ground
	_plant("l", (feet["l"] as Vector3) + Vector3(0.02, 0.0, 0.24) * down + Vector3(0, 0.05, 0) * sin(PI * down) , Vector3(0.18, 0.1, 1.0))
	_plant("r", (feet["r"] as Vector3) + Vector3(-0.02, 0.055, -0.26) * down, Vector3(-0.22, -0.25 * down, 1.0))
	_turn("foot_r", Vector3.RIGHT, 0.85 * down)
	# the right hand strokes from the cheek to the neck and back, the left rests on the knee
	var strokes := smoothstep(0.75, 1.15, t) * (1.0 - smoothstep(LONG - 1.25, LONG - 0.85, t))
	var way := 0.5 - 0.5 * cos((t - 1.0) * TAU / 0.95)
	var palm_at := HEAD.lerp(NECK, way) + Vector3(-0.018 * sin(PI * way), 0, 0)
	_lift("r", strokes, palm_at - Vector3(0.0, -0.02, 0.09), Vector3(-0.9, -0.25, -0.2), Vector3(0.20, 0.05 - 0.45 * way, 0.92), Vector3(1.0, -0.25, -0.12))
	if strokes > 0.0:
		_close("r", 0.22 + 0.16 * way, 0.15)
	_lift("l", down, _at("calf_l").origin + Vector3(-0.02, 0.085, -0.03), Vector3(0.75, -0.5, -0.4), Vector3(-0.35, -0.35, 0.85), Vector3(0.0, -1.0, -0.2))
