extends "res://tools/art/village/poser.gd"

## What both newcomers do besides walking and sitting on seats, added to each one's
## own library: "pet", going down on one knee to stroke an animal; "ground_down",
## "ground" and "ground_up", sitting cross-legged on the ground, hands on the knees; "swing", holding the ropes;
## "row", a paddle on the right of a boat; "potter", both hands round the clay on a wheel;
## "draw", on one knee over a pattern on the ground; "plant", bending to put a rice
## seedling into the mud; "offer", going down to set a lamp on the water; "lie", on one's
## back on a cot. For the village's own people too: "greet", palms together, and "talk".
##   godot --headless --path . -s res://tools/art/village/pet/generate_pet.gd

const PEOPLE := "res://assets/village/people/"
const FPS := 20.0
const LONG := 4.6
## The cheek and the neck of a sitting dog, before the one who kneels (m, for the full-size body).
const HEAD := Vector3(-0.085, 0.625, 0.49)
const NECK := Vector3(-0.105, 0.475, 0.63)

func _init() -> void:
	for who: String in ["hero", "woman", "neighbour"]:
		var model := (load("res://scenes/village/people/%sModel.tscn" % who.capitalize()) as PackedScene).instantiate() as Node3D
		_s = model.get_node(RIG) as Skeleton3D
		var file := PEOPLE + who + "_animations.res"
		_from = load(file)
		_make("greet", 2.6, false, _greeting)
		_make("talk", 5.2, true, func(t: float) -> void: _talking(t / 5.2))
		_make("kneel_down", 0.9, false, func(t: float) -> void: _to_the_pattern(smoothstep(0.0, 1.0, t / 0.9)))
		_make("kneel_up", 0.9, false, func(t: float) -> void: _to_the_pattern(1.0 - smoothstep(0.0, 1.0, t / 0.9)))
		_make("wade_in", 0.5, false, func(_t: float) -> void: _planting(0.0))
		_make("wade", 4.0, true, func(t: float) -> void: _in_the_field(t / 4.0))
		_make("draw", 3.0, true, func(t: float) -> void: _over_the_pattern(t / 3.0))
		_make("plant", 1.5, false, _planting)
		_make("offer", 3.4, false, _offering)
		_festival()
		if who == "neighbour":                           # they do no more than that
			print("PET %s: %s" % [who, error_string(ResourceSaver.save(_from, file, ResourceSaver.FLAG_COMPRESS))])
			model.free()
			continue
		_make("lie", 6.0, true, func(t: float) -> void: _lying(t / 6.0))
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

## For Lamp Night (28 December 2026): carrying a lamp in both palms, the ring dance,
## the drum, serving and eating, the children's hiding place, the kite.
func _festival() -> void:
	_make("lamp", 6.0, true, func(t: float) -> void: _with_a_lamp(_take("idle", fmod(t / 6.0, 1.0))))
	_make("lamp_walk", _from.get_animation("walk").length, true, func(t: float) -> void: _with_a_lamp(_take("walk", fmod(t / _from.get_animation("walk").length, 1.0))))
	_make("drum", 1.2, true, func(t: float) -> void: _drumming(_take("idle", 0.0), t / 1.2))
	_make("drum_walk", _from.get_animation("walk").length, true, func(t: float) -> void: _drumming(_take("walk", fmod(t / _from.get_animation("walk").length, 1.0)), fmod(t / 1.1, 1.0)))
	_make("dance", 2.4, true, func(t: float) -> void: _dancing(t / 2.4))
	_make("clap", 1.2, true, func(t: float) -> void: _clapping(t / 1.2))
	_make("fly", 3.2, true, func(t: float) -> void: _at_the_string(t / 3.2))
	_make("hide", 2.0, true, func(t: float) -> void: _hiding(t / 2.0))
	_make("cheer", 1.4, false, _cheering)
	_make("count", 2.4, true, func(t: float) -> void: _counting(t / 2.4))
	_make("stir", 2.4, true, func(t: float) -> void: _stirring(t / 2.4))
	_make("serve_in", 0.45, false, func(_t: float) -> void: _serving(0.0, 0.0))
	_make("serve_wait", 3.0, true, func(t: float) -> void: _waiting_to_serve(t / 3.0))
	_make("fly_in", 0.45, false, func(_t: float) -> void: _at_the_string(0.0))
	_make("dance_in", 0.40, false, func(_t: float) -> void: _dancing(0.0))
	_make("hide_in", 0.45, false, func(_t: float) -> void: _hiding(0.0))
	_make("serve_down", 0.55, false, func(t: float) -> void: _serving(smoothstep(0.0, 0.55, t), 0.0))
	_make("serve", 1.6, true, func(t: float) -> void: _serving(1.0, t / 1.6))
	_make("serve_up", 0.6, false, func(t: float) -> void: _serving(1.0 - smoothstep(0.0, 0.6, t), 0.0))
	_make("ground_down", 1.9, false, func(t: float) -> void: _on_the_ground(smoothstep(0.0, 1.0, t / 1.9), 0.0))
	_make("ground", 6.0, true, func(t: float) -> void: _on_the_ground(1.0, t / 6.0))
	_make("ground_up", 1.7, false, func(t: float) -> void: _on_the_ground(1.0 - smoothstep(0.0, 1.0, t / 1.7), 0.0))
	_make("eat", 4.4, true, func(t: float) -> void: _eating(t / 4.4))

func _with_a_lamp(from: Dictionary) -> void:
	_local = from
	var chest := _at("spine_03").origin
	for side: String in ["l", "r"]:
		var s := _side(side)
		_reach(side, Vector3(chest.x + s * 0.062, chest.y - 0.215, chest.z + 0.265), Vector3(s * 0.8, -0.75, -0.3), Vector3(-s * 0.42, 0.10, 0.85), Vector3(-s * 0.42, 0.90, -0.10))
		_close(side, 0.24, 0.2)
	_turn("Head", Vector3.RIGHT, 0.10)

func _drumming(from: Dictionary, share: float) -> void:
	_local = from
	var chest := _at("spine_03").origin
	for side: String in ["l", "r"]:
		var s := _side(side)
		var beat := maxf(0.0, sin((share * (2.0 if side == "r" else 1.0) + (0.0 if side == "r" else 0.35)) * TAU))
		_reach(side, chest + Vector3(s * (0.225 - 0.05 * beat), -0.30 + 0.05 * beat, 0.20 + 0.03 * beat), Vector3(s * 0.9, -0.35, -0.5), Vector3(-s * 0.55, -0.12, 0.78), Vector3(-s * 0.75, -0.25, -0.45))
		_close(side, 0.35, 0.3)
	_turn("Head", Vector3.RIGHT, -0.08)

## Four beats: a clap up to the right, open low; a clap up to the left, open low. The
## feet go side to side under it, and the hips with them.
func _dancing(share: float) -> void:
	_local = _take("idle", 0.0)
	var beat := share * 4.0
	var a := share * TAU
	var sway := sin(a)
	var hop := absf(sin(beat * PI)) 
	var feet := {}
	for s: String in ["l", "r"]:
		feet[s] = _at("foot_" + s).origin
	var root := _above("pelvis")
	var hips := _at("pelvis")
	hips.origin += Vector3(0.075 * sway, -0.055 + 0.030 * hop, 0.0)
	_local["pelvis"] = root.affine_inverse() * hips
	_turn("pelvis", Vector3.FORWARD, 0.07 * sway)
	_turn("spine_02", Vector3.UP, 0.20 * sway)
	_turn("spine_01", Vector3.RIGHT, 0.10 * (1.0 - hop))
	_turn("Head", Vector3.UP, -0.10 * sway)
	_turn("Head", Vector3.FORWARD, 0.08 * sway)
	for side: String in ["l", "r"]:
		var up := maxf(0.0, -sway * _side(side))         # the foot without the weight is lifted a little
		_plant(side, (feet[side] as Vector3) + Vector3(_side(side) * 0.03, 0.10 * up, 0.07 * up), Vector3(_side(side) * 0.22, 0.0, 1.0))
	# together at the middle of the first and the third beat
	var shut := pow(maxf(0.0, cos(fmod(share * 2.0, 1.0) * TAU - 0.9)), 1.6)
	var high := shut
	for side: String in ["l", "r"]:
		var s := _side(side)
		var open := Vector3(s * 0.40, 0.98, 0.20)
		var there := Vector3(0.24 * sway + s * 0.035, 1.38, 0.30)
		_reach(side, open.lerp(there, high), Vector3(s * 0.9, -0.5, -0.35), Vector3(-s * 0.25, 0.80, 0.45).lerp(Vector3(s * 0.4, -0.25, 0.8), 1.0 - high), Vector3(-s, 0.1, 0.1))
		_close(side, 0.10, 0.15)
	if _s.find_bone("cloth_f1") >= 0:
		_hang([Vector3(0.08 * sway, -1.0, 0.10), Vector3(0.12 * sway, -1.0, 0.06), Vector3(0.14 * sway, -1.0, 0.0)], [Vector3(0.10 * sway, -1.0, -0.12), Vector3(0.14 * sway, -1.0, -0.14), Vector3(0.18 * sway, -1.0, -0.20)])

func _clapping(share: float) -> void:
	_local = _take("idle", 0.0)
	var shut := pow(maxf(0.0, cos(fmod(share * 2.0, 1.0) * TAU)), 1.4)
	_turn("spine_02", Vector3.UP, 0.05 * sin(share * TAU))
	_turn("Head", Vector3.FORWARD, 0.05 * sin(share * TAU))
	for side: String in ["l", "r"]:
		var s := _side(side)
		_reach(side, Vector3(s * lerpf(0.17, 0.038, shut), 1.16, 0.30), Vector3(s * 0.85, -0.7, -0.3), Vector3(-s * 0.18, 0.62, 0.72), Vector3(-s, 0.0, 0.1))
		_close(side, 0.06, 0.12)

## The string runs from the left hand over the right one and up; now and then a pull.
func _at_the_string(share: float) -> void:
	_local = _take("idle", 0.0)
	var a := share * TAU
	var pull := maxf(0.0, sin(a)) 
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, -0.055 - 0.02 * pull)
	_turn("neck_01", Vector3.RIGHT, -0.16)
	_turn("Head", Vector3.RIGHT, -0.24)
	_reach("r", Vector3(-0.10, 1.47 - 0.17 * pull, 0.33 - 0.08 * pull), Vector3(-0.8, -0.55, -0.2), Vector3(0.15, 0.80, 0.50), Vector3(0.6, 0.0, -0.6))
	_close("r", 0.75, 0.8)
	_reach("l", Vector3(0.06, 1.14 - 0.05 * pull, 0.29), Vector3(0.85, -0.6, -0.2), Vector3(-0.45, 0.45, 0.7), Vector3(-0.5, 0.2, -0.7))
	_close("l", 0.8, 0.8)

## Low behind something, one hand over the mouth not to laugh.
func _hiding(share: float) -> void:
	_local = _take("idle", 0.0)
	var a := share * TAU
	var feet := {}
	for s: String in ["l", "r"]:
		feet[s] = _at("foot_" + s).origin
	var root := _above("pelvis")
	var hips := _at("pelvis")
	hips.origin += Vector3(0.0, -0.52, -0.16)
	_local["pelvis"] = root.affine_inverse() * hips
	_turn("pelvis", Vector3.RIGHT, 0.32)
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.17 + 0.012 * sin(a * 4.0))
	_turn("Head", Vector3.RIGHT, -0.42)
	_turn("Head", Vector3.UP, 0.30 * sin(a))
	for side: String in ["l", "r"]:
		_plant(side, (feet[side] as Vector3) + Vector3(_side(side) * 0.05, 0.0, 0.06), Vector3(_side(side) * 0.45, 0.35, 1.0))
	var head := _at("Head").origin
	_reach("r", head + Vector3(-0.02, -0.055, 0.165), Vector3(-0.8, -0.8, 0.1), Vector3(0.80, 0.45, -0.1), Vector3(0.0, 0.1, -1.0))
	_close("r", 0.15, 0.2)
	_reach("l", _at("calf_l").origin + Vector3(0.0, 0.075, 0.01), Vector3(0.8, -0.2, -0.5), Vector3(-0.5, -0.3, 0.75), Vector3(0.0, -1.0, -0.1))
	_close("l", 0.25, 0.2)
	if _s.find_bone("cloth_f1") >= 0:
		_hang([Vector3(0.0, -1.0, 0.45), Vector3(0.0, -1.0, 0.30), Vector3(0.0, -1.0, 0.10)], [Vector3(0.0, -1.0, -0.25), Vector3(0.0, -1.0, -0.10), Vector3(0.0, -0.8, -0.60)])

func _cheering(t: float) -> void:
	_local = _take("idle", 0.0)
	var ready := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.24, 0.36, t))
	var up := smoothstep(0.24, 0.48, t) * (1.0 - smoothstep(0.95, 1.38, t))
	var air := sin(PI * clampf((t - 0.30) / 0.42, 0.0, 1.0))
	var feet := {}
	for s: String in ["l", "r"]:
		feet[s] = _at("foot_" + s).origin
	var root := _above("pelvis")
	var hips := _at("pelvis")
	hips.origin += Vector3(0.0, -0.16 * ready + 0.17 * air, 0.0)
	_local["pelvis"] = root.affine_inverse() * hips
	_turn("spine_01", Vector3.RIGHT, 0.22 * ready - 0.08 * up)
	_turn("Head", Vector3.RIGHT, -0.15 * up)
	for side: String in ["l", "r"]:
		var s := _side(side)
		_plant(side, (feet[side] as Vector3) + Vector3(s * 0.02, 0.17 * air, -0.05 * air), Vector3(s * 0.2, 0.0, 1.0))
		_lift(side, maxf(ready * 0.6, up), Vector3(s * 0.30, 0.95, -0.05).lerp(Vector3(s * 0.27, 1.78, 0.10), up), Vector3(s * 0.9, 0.1, -0.2), Vector3(s * 0.15, 1.0, 0.0), Vector3(-s * 0.5, 0.0, 0.8))
		_close(side, 0.05, 0.1)

## Both hands before the eyes, and no looking.
func _counting(share: float) -> void:
	_local = _take("idle", 0.0)
	var a := share * TAU
	_turn("Head", Vector3.RIGHT, 0.30 + 0.03 * sin(a * 2.0))
	_turn("spine_03", Vector3.RIGHT, 0.06 + 0.012 * sin(a))
	var head := _at("Head")
	for side: String in ["l", "r"]:
		var s := _side(side)
		_reach(side, head.origin + Vector3(s * 0.062, -0.085, 0.180), Vector3(s * 0.8, -0.75, 0.1), Vector3(-s * 0.35, 0.92, -0.15), Vector3(0.0, 0.0, -1.0))
		_close(side, 0.06, 0.1)

## A long ladle in both hands, round and round in a wide pot before one.
func _stirring(share: float) -> void:
	_local = _take("idle", 0.0)
	var a := share * TAU
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.12 + 0.015 * sin(a))
		_turn(b, Vector3.UP, 0.05 * cos(a))
	_turn("Head", Vector3.RIGHT, 0.10)
	var round_ := Vector3(0.085 * cos(a), 0.0, 0.075 * sin(a))
	_reach("r", Vector3(-0.045, 1.13, 0.42) + round_, Vector3(-0.85, -0.4, -0.3), Vector3(0.45, -0.25, 0.75), Vector3(0.55, -0.4, -0.6))
	_close("r", 0.9, 0.8)
	_reach("l", Vector3(0.045, 0.96, 0.45) + round_ * 1.25, Vector3(0.85, -0.4, -0.3), Vector3(-0.45, -0.25, 0.75), Vector3(-0.55, -0.4, -0.6))
	_close("l", 0.9, 0.8)

## Bent over somebody's leaf, the pot on the left arm: the right hand gives.
func _serving(down: float, share: float) -> void:
	_local = _take("idle", 0.0)
	var a := share * TAU
	var feet := {}
	for s: String in ["l", "r"]:
		feet[s] = _at("foot_" + s).origin
	var root := _above("pelvis")
	var hips := _at("pelvis")
	hips.origin += Vector3(0.0, -0.17, -0.20) * down
	_local["pelvis"] = root.affine_inverse() * hips
	_turn("pelvis", Vector3.RIGHT, 0.62 * down)
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.24 * down)
	_turn("Head", Vector3.RIGHT, -0.30 * down)
	for side: String in ["l", "r"]:
		_plant(side, (feet[side] as Vector3) + Vector3(_side(side) * 0.04, 0.0, 0.05 * _side(side) * down), Vector3(_side(side) * 0.25, 0.0, 1.0))
	var over := Vector3(-0.07 + 0.03 * sin(a), 0.42 + 0.05 * maxf(0.0, cos(a)), 0.66)
	_lift("r", 1.0, Vector3(-0.12, 1.02, 0.34).lerp(over, down), Vector3(-0.85, 0.15, -0.4), Vector3(0.20, -0.45, 0.85).lerp(Vector3(0.10, -0.72, 0.55), down), Vector3(0.75, 0.25 + 0.5 * sin(a), -0.3))
	_close("r", 0.7, 0.7)
	_reach("l", Vector3(0.12, 0.99, 0.23).lerp(Vector3(0.13, 0.70, 0.42), down), Vector3(0.9, -0.45, -0.25), Vector3(-0.85, 0.12, 0.45), Vector3(0.1, 0.9, -0.3))
	_close("l", 0.45, 0.4)
	if _s.find_bone("cloth_f1") >= 0 and down > 0.02:
		_hang([Vector3(0.0, -1.0, 0.04), Vector3(0.0, -1.0, 0.02), Vector3(0.0, -1.0, 0.0)], [Vector3(0.0, -1.0 + 0.4 * down, -0.5 * down), Vector3(0.0, -1.0, -0.2 * down), Vector3(0.0, -1.0, -0.10)])

func _waiting_to_serve(share: float) -> void:
	_serving(0.0, 0.0)
	_turn("spine_02", Vector3.RIGHT, 0.015 * sin(share * TAU))
	_turn("Head", Vector3.RIGHT, 0.06)

## Cross-legged before the leaf: the right hand goes to the leaf, gathers, and to the mouth.
func _eating(share: float) -> void:
	_on_the_ground(1.0, share)
	var to_leaf := smoothstep(0.02, 0.20, share) * (1.0 - smoothstep(0.44, 0.58, share))
	var to_mouth := smoothstep(0.46, 0.62, share) * (1.0 - smoothstep(0.76, 0.92, share))
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.12 * to_leaf + 0.045 * to_mouth)
	_turn("Head", Vector3.RIGHT, 0.10 * to_leaf + 0.04 * to_mouth + (0.02 * sin(share * TAU * 9.0) if share > 0.78 or share < 0.05 else 0.0))
	var knee := _at("calf_r").origin + Vector3(-0.02, 0.075, 0.03)
	var mix_ := 0.022 * sin(share * TAU * 6.0) * to_leaf
	var leaf := Vector3(-0.06 + mix_, 0.115, 0.60)
	var mouth := _at("Head").origin + Vector3(-0.055, -0.150, 0.215)
	_reach("r", knee.lerp(leaf, to_leaf).lerp(mouth, to_mouth), Vector3(-0.85, -0.55 + 0.2 * to_leaf, -0.2), Vector3(0.20, -0.72, 0.55).lerp(Vector3(0.62, 0.60, -0.25), to_mouth), Vector3(0.5, -0.5, -0.6).lerp(Vector3(0.1, 0.35, -0.9), to_mouth))
	_close("r", 0.30 + 0.35 * maxf(to_leaf * smoothstep(0.28, 0.42, share), to_mouth), 0.55)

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

## Palms together before the heart, and a small bow of the head.
func _greeting(t: float) -> void:
	_local = _take("idle", fmod(t / 6.0, 1.0))
	var up := smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(1.95, 2.55, t))
	var bow := smoothstep(0.5, 0.95, t) * (1.0 - smoothstep(1.4, 1.9, t))
	_turn("spine_03", Vector3.RIGHT, 0.09 * bow)
	_turn("neck_01", Vector3.RIGHT, 0.14 * bow)
	_turn("Head", Vector3.RIGHT, 0.16 * bow)
	for side: String in ["l", "r"]:
		var s := _side(side)
		_lift(side, up, Vector3(s * 0.030, 1.135, 0.235), Vector3(s * 0.95, -0.35, -0.1), Vector3(-s * 0.05, 0.95, 0.22), Vector3(-s, 0.0, 0.0))
		if up > 0.0:
			_close(side, 0.04, 0.10)

## Saying something with the hands, as people do: the right one more than the left.
func _talking(share: float) -> void:
	_local = _take("idle", share)
	var a := share * TAU
	_turn("spine_02", Vector3.UP, 0.05 * sin(a))
	_turn("Head", Vector3.RIGHT, 0.05 * sin(a * 3.0))
	_turn("Head", Vector3.UP, 0.06 * sin(a * 2.0 + 1.0))
	_lift("r", 0.92, Vector3(-0.235 + 0.05 * sin(a * 2.0), 1.02 + 0.055 * sin(a * 3.0 + 0.5), 0.265 + 0.03 * cos(a * 2.0)), Vector3(-0.75, -0.7, -0.35), Vector3(0.22 + 0.2 * sin(a * 2.0), 0.35 + 0.25 * sin(a * 3.0), 0.85), Vector3(0.25, 0.85, -0.25))
	_close("r", 0.22, 0.15)
	_lift("l", 0.75, Vector3(0.175, 0.93 + 0.02 * sin(a), 0.20), Vector3(0.8, -0.6, -0.3), Vector3(-0.7, 0.10, 0.6), Vector3(-0.1, 0.9, -0.2))
	_close("l", 0.30, 0.2)

func _on_one_knee(down: float, lean: float) -> void:
	_local = _take("idle", 0.0)
	var feet := {}
	for s: String in ["l", "r"]:
		feet[s] = _at("foot_" + s).origin
	var root := _above("pelvis")
	var hips := _at("pelvis")
	hips.origin += Vector3(0.0, -0.475, -0.06) * down
	_local["pelvis"] = root.affine_inverse() * hips
	_turn("pelvis", Vector3.RIGHT, 0.20 * down)
	for q: Array in [["spine_01", 0.16], ["spine_02", 0.17], ["spine_03", 0.16]]:
		_turn(q[0], Vector3.RIGHT, (float(q[1]) + lean / 3.0) * down)
	_turn("Head", Vector3.RIGHT, 0.12 * down)
	_plant("l", (feet["l"] as Vector3) + Vector3(0.02, 0.0, 0.24) * down + Vector3(0, 0.05, 0) * sin(PI * down), Vector3(0.18, 0.1, 1.0))
	_plant("r", (feet["r"] as Vector3) + Vector3(-0.02, 0.055, -0.26) * down, Vector3(-0.22, -0.25 * down, 1.0))
	_turn("foot_r", Vector3.RIGHT, 0.85 * down)
	if _s.find_bone("cloth_f1") >= 0 and down > 0.0:
		_hang([Vector3(0.0, -1.0, 0.30 * down), Vector3(0.0, -1.0, 0.20 * down), Vector3(0.0, -1.0, 0.10)], [Vector3(0.0, -1.0, 0.0), Vector3(0.0, -1.0, 0.0), Vector3(0.0, -1.0, -0.10)])

## The right hand lets the powder run, close to the ground, round and round.
func _over_the_pattern(share: float) -> void:
	_on_one_knee(1.0, 0.30)
	var a := share * TAU
	_reach("r", Vector3(-0.13 + 0.13 * cos(a), 0.135, 0.60 + 0.085 * sin(a)), Vector3(-0.8, 0.3, -0.5), Vector3(0.10, -0.80, 0.55), Vector3(0.35, -0.45, -0.75))
	_close("r", 0.55, 0.75)
	_reach("l", _at("calf_l").origin + Vector3(-0.02, 0.085, -0.03), Vector3(0.75, -0.5, -0.4), Vector3(-0.35, -0.35, 0.85), Vector3(0.0, -1.0, -0.2))
	_close("l", 0.2, 0.2)

## Between standing (0) and kneeling over the pattern (1).
func _to_the_pattern(down: float) -> void:
	_over_the_pattern(0.0)
	var over := _local
	var up := _take("idle", 0.0)
	_local = {}
	for b: String in over:
		_local[b] = (up[b] as Transform3D).interpolate_with(over[b], down)
	if down > 0.0 and down < 1.0:                        # the feet stay on the ground on the way
		var feet := {"l": 0.0, "r": 0.0}
		for side: String in feet:
			var foot := _at("foot_" + side).origin
			_plant(side, Vector3(foot.x, maxf(foot.y, 0.075), foot.z), Vector3(_side(side) * 0.2, 0.0, 1.0))

## Standing in the mud with the bundle on the arm, breathing.
func _in_the_field(share: float) -> void:
	_planting(0.0)
	for b: String in ["spine_01", "spine_02"]:
		_turn(b, Vector3.RIGHT, 0.05 + 0.012 * sin(share * TAU))
	_turn("Head", Vector3.RIGHT, 0.12)

## Down from the hips, a seedling into the mud between the feet, and up again; the
## bundle stays on the left arm.
func _planting(t: float) -> void:
	_local = _take("idle", 0.0)
	var down := smoothstep(0.0, 0.48, t) * (1.0 - smoothstep(0.86, 1.46, t))
	var feet := {}
	for s: String in ["l", "r"]:
		feet[s] = _at("foot_" + s).origin
	var root := _above("pelvis")
	var hips := _at("pelvis")
	hips.origin += Vector3(0.0, -0.27, -0.22) * down
	_local["pelvis"] = root.affine_inverse() * hips
	_turn("pelvis", Vector3.RIGHT, 0.86 * down)
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(b, Vector3.RIGHT, 0.32 * down)
	_turn("Head", Vector3.RIGHT, -0.22 * down)
	for side: String in ["l", "r"]:
		_plant(side, (feet[side] as Vector3) + Vector3(_side(side) * 0.05, 0.0, 0.02), Vector3(_side(side) * 0.30, 0.0, 1.0))
	_lift("r", smoothstep(0.02, 0.30, t) * (1.0 - smoothstep(1.0, 1.46, t)), Vector3(-0.06, 0.14, 0.50).lerp(Vector3(-0.20, 0.95, 0.30), 1.0 - down), Vector3(-0.7, 0.35, -0.45), Vector3(0.05, -0.93, 0.35), Vector3(0.75, 0.0, -0.5))
	_close("r", 0.62, 0.7)
	_reach("l", Vector3(0.10, 1.0, 0.24).lerp(Vector3(0.09, 0.62, 0.40), down), Vector3(0.85, -0.45, -0.25), Vector3(-0.85, 0.15, 0.45), Vector3(0.1, 0.9, -0.3))
	_close("l", 0.55, 0.5)
	if _s.find_bone("cloth_f1") >= 0 and down > 0.02:
		_hang([Vector3(0.0, -1.0, 0.06), Vector3(0.0, -1.0, 0.03), Vector3(0.0, -1.0, 0.0)], [Vector3(0.0, -1.0 + 0.6 * down, -0.75 * down), Vector3(0.0, -1.0, -0.25 * down), Vector3(0.0, -1.0, -0.10)])

## Down on one knee; both hands carry something low and forward, let it go, and come back.
func _offering(t: float) -> void:
	var down := smoothstep(0.0, 0.95, t) * (1.0 - smoothstep(2.45, 3.35, t))
	_on_one_knee(down, 0.52)
	var out := smoothstep(0.85, 1.45, t) * (1.0 - smoothstep(1.95, 2.5, t))
	var holds := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(2.6, 3.3, t))
	for side: String in ["l", "r"]:
		var s := _side(side)
		var near := Vector3(s * 0.085, 1.02 - 0.46 * down, 0.27 + 0.10 * down)
		var there := Vector3(s * (0.085 + 0.05 * smoothstep(1.6, 1.9, t)), 0.155, 0.70)
		_lift(side, holds, near.lerp(there, out), Vector3(s * 0.85, -0.5, -0.3), Vector3(-s * 0.15, -0.18, 0.95), Vector3(-s * 0.75, 0.62, 0.05))
		if holds > 0.0:
			_close(side, 0.28, 0.2)

## On the back, on something of a seat's height: the head behind, one hand on the belly.
func _lying(share: float) -> void:
	_local = _take("idle", 0.0)
	var air := sin(share * TAU)
	for b: String in ["spine_01", "spine_02", "spine_03", "neck_01", "Head"]:
		_local[b] = _s.get_bone_rest(_s.find_bone(b))
	var root := _above("pelvis")
	_local["pelvis"] = root.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * _rest("pelvis").basis, Vector3(0.0, 0.575, 0.0))
	_turn("spine_02", Vector3.RIGHT, 0.030 + 0.012 * air)
	_turn("neck_01", Vector3.RIGHT, 0.16)
	_turn("Head", Vector3.RIGHT, 0.08)
	for side: String in ["l", "r"]:
		var s := _side(side)
		_aim("thigh_" + side, _between("thigh_" + side, "calf_" + side), Vector3.BACK, Vector3(s * 0.07, -0.01, 1.0), Vector3(s * 0.25, 1.0, 0.0))
		_aim("calf_" + side, _between("calf_" + side, "foot_" + side), Vector3.BACK, Vector3(s * 0.03, -0.02, 1.0), Vector3(s * 0.25, 1.0, 0.0))
		_local["foot_" + side] = _s.get_bone_rest(_s.find_bone("foot_" + side))
		_turn("foot_" + side, Vector3.RIGHT, 0.45)
	_reach("r", Vector3(-0.05, 0.725 + 0.010 * air, -0.16), Vector3(-1.0, 0.15, 0.1), Vector3(0.85, -0.06, 0.45), Vector3(0.0, -1.0, 0.0))
	_close("r", 0.18, 0.15)
	_reach("l", Vector3(0.30, 0.50, 0.04), Vector3(0.9, 0.1, 0.3), Vector3(0.10, -0.05, 1.0), Vector3(-0.3, -0.9, 0.0))
	_close("l", 0.25, 0.2)
	if _s.find_bone("cloth_f1") >= 0:
		_hang([Vector3(0.0, 0.10, 1.0), Vector3(0.0, -0.05, 1.0), Vector3(0.0, -0.12, 1.0)], [Vector3(0.0, -0.05, 1.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, 1.0)])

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
