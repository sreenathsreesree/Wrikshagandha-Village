extends RefCounted

## Original movement for the village's people, worked out from how people walk
## and run rather than taken from a recorded clip: the heel lands, the foot
## rolls flat, the weight goes over it, the heel lifts and the toes push off.
## A foot on the ground travels back at exactly the clip's own speed, so when
## the game plays the clip at the body's real speed the feet hold the ground.
## Everything is in the skeleton's own space: +Z ahead, +X to the left, metres
## for the full-size skeleton (each person's scale is applied by the game).
##
## Second version (the founder found the first "like marching"): shorter, lower
## steps on soft knees, hips and shoulders turning against each other, arms that
## hang and lag, and four strides to a loop, no two quite the same.
##
## make(): "walk", "run", "idle", "give" (hands something forward and lets it
## go) and "carry" (both arms holding a bundle; only its arms are used).
## drape(): lets a hanging shoulder cloth (cloth_f1..3, cloth_b1..3) fall, swing
## and lie on the lap, for those who wear one.

const KEYS := 28          # a stride
const STRIDES := 4        # a loop
const WALK := {speed = 1.30, time = 1.10, duty = 0.62, strike = 0.335, drop = 0.056, bob = 0.015, sway = 0.021, lean = 2.2, width = 0.066, toe_out = 8.0}
const RUN := {speed = 3.45, time = 0.72, duty = 0.315, strike = 0.205, drop = 0.092, bob = 0.032, sway = 0.010, lean = 9.5, width = 0.045, toe_out = 5.0}
const BODY := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"]

var skeleton: Skeleton3D
var path: String
var _rest := {}      # bone -> global rest

func _init(for_skeleton: Skeleton3D, skeleton_path: String) -> void:
	skeleton = for_skeleton
	path = skeleton_path
	for i in skeleton.get_bone_count():
		_rest[skeleton.get_bone_name(i)] = Transform3D(skeleton.get_bone_global_rest(i).basis.orthonormalized(), skeleton.get_bone_global_rest(i).origin)
	_ankle_up = _rest["foot_l"].origin.y
	_ball = Vector2(_rest["ball_l"].origin.z - _rest["foot_l"].origin.z, 0.006 - _ankle_up)
	_heel = Vector2(-0.050, -_ankle_up)
	# how an arm bone lies in its own space is the same for every villager: read it once from the first of them
	var first := (load("res://scenes/village/people/WomanModel.tscn") as PackedScene).instantiate()
	var known := first.get_node(path) as Skeleton3D
	for s: String in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var length := Vector3(sg * cos(deg_to_rad(62.0)), -sin(deg_to_rad(62.0)), 0.0)
		var inward := Vector3(-sg * sin(deg_to_rad(62.0)), -cos(deg_to_rad(62.0)), 0.0)
		for bone: String in ["upperarm_", "lowerarm_", "hand_"]:
			var g := known.get_bone_global_rest(known.find_bone(bone + s)).basis.orthonormalized()
			_lies[bone + s] = Basis(length, inward, length.cross(inward)).inverse() * g
	first.free()

var _ankle_up := 0.086
var _ball := Vector2(0.105, -0.080)
var _heel := Vector2(-0.050, -0.086)
var _lies := {}

## A slow wander that comes round once a loop, so that steps differ: -1 to 1.
func _wander(at: float, seed_: float) -> float:
	var u := TAU * at / STRIDES
	return 0.55 * sin(u + seed_) + 0.45 * sin(2.0 * u + seed_ * 2.3 + 1.0) + 0.25 * sin(3.0 * u + seed_ * 4.1)

## who: "woman" steps a little shorter and turns more in the hips.
func make(who: String, fingers: Animation) -> Dictionary:
	var out := {}
	for clip: String in ["walk", "run"]:
		var g: Dictionary = (WALK if clip == "walk" else RUN).duplicate()
		g.run = clip == "run"
		g.hips = 1.35 if who == "woman" else 1.0
		var poses := []
		for k in KEYS * STRIDES + 1:
			poses.append(_stride(g, float(k % (KEYS * STRIDES)) / KEYS))
		print("VILLAGE   %s: over-reach %.1f mm" % [clip, _worst * 1000.0])
		_worst = 0.0
		grip = 2.0 if g.run else 1.25
		out[clip] = _animation(poses, g.time * STRIDES, true, fingers)
		grip = 1.25
	var still := []
	var beats := 24 if who == "neighbour" else 80
	for k in beats + 1:
		var at := float(k % beats) / beats
		still.append(_idle(at, 0.8) if who == "neighbour" else _at_ease(at, 0.8 if who == "woman" else 1.0))
	out["idle"] = _animation(still, 5.2 if who == "neighbour" else 10.0, true, fingers)
	var give := []
	for k in 25:
		give.append(_give(float(k) / 24.0))
	out["give"] = _animation(give, 1.5, false, fingers)
	out["carry"] = _animation([_carry(), _carry()], 1.0, true, fingers)
	return out

# --- one moment of a stride ------------------------------------------------------

## at: strides since the loop began.
func _stride(g: Dictionary, at_: float) -> Dictionary:
	var run: bool = g.run
	var t := fposmod(at_, 1.0)
	var mid: float = g.duty * 0.5
	var p := {}
	var low := cos(2.0 * TAU * (t - mid))      # 1 over the standing leg
	var y: float = _rest["pelvis"].origin.y - g.drop + (g.bob * low if not run else -g.bob * low)
	var side: float = g.sway * cos(TAU * (t - mid)) + 0.004 * _wander(at_, 0.7)
	var turn: float = (-5.0 if not run else -7.5) * g.hips * cos(TAU * (t + 0.02))
	var over := cos(TAU * (t - mid * 0.72))
	var tip: float = (3.4 if not run else 3.6) * g.hips * (over + 0.18 * cos(3.0 * TAU * (t - mid * 0.72)))
	var lean: float = g.lean + (0.7 if not run else 1.0) * _wander(at_, 2.1)
	var hip := _spin(lean * 0.75 + 1.1 * cos(2.0 * TAU * (t - 0.04)), turn, tip)
	p["pelvis"] = hip * _rest["pelvis"].basis
	var at := Vector3(side, y, 0.0)
	p["@pelvis"] = at
	# the turn climbs the back a little late and comes out at the shoulders the other way round; the head only drifts
	var chest_turn: float = (6.5 if not run else 11.0) * (1.0 + 0.12 * _wander(at_, 4.0)) * cos(TAU * (t - 0.035))
	var mid_turn := lerpf(turn, chest_turn, 0.55)
	var give_in: float = (1.2 if not run else 2.0) * cos(2.0 * TAU * (t - 0.10))       # the back gives as each foot takes the weight
	var tilt := -0.42 * (3.4 if not run else 3.6) * cos(TAU * (t - mid * 0.72 - 0.05))   # shoulders dip over the standing leg
	p["spine_01"] = _spin(lean * 0.9 + give_in * 0.4, lerpf(turn, chest_turn, 0.25), tip * 0.50) * _rest["spine_01"].basis
	p["spine_02"] = _spin(lean + give_in * 0.8, mid_turn, tip * 0.08) * _rest["spine_02"].basis
	p["spine_03"] = _spin(lean + give_in, chest_turn, tilt) * _rest["spine_03"].basis
	var look := 3.2 * _wander(at_, 5.3) * (1.0 if not run else 0.5)
	p["neck_01"] = _spin(lean * 0.70 + give_in * 0.5, chest_turn * 0.40 + look * 0.4, tilt * 0.4) * _rest["neck_01"].basis
	p["Head"] = _spin(lean * 0.25 + 0.8 * cos(2.0 * TAU * (t - 0.16)) + 1.0 * _wander(at_, 1.2), look + chest_turn * 0.10, tilt * 0.12 + 0.6 * _wander(at_, 3.3)) * _rest["Head"].basis
	for s: String in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var phase := t if s == "l" else fposmod(t + 0.5, 1.0)
		_leg(p, g, s, sg, phase, hip, at)
		_arm(p, g, s, sg, phase, chest_turn, tilt, at_)
	return p

func _leg(p: Dictionary, g: Dictionary, s: String, sg: float, t: float, hip: Basis, at: Vector3) -> void:
	var f := _foot(g, t) if t >= 0.0 else _fixed
	var hip_at: Vector3 = at + hip * (_rest["thigh_" + s].origin - _rest["pelvis"].origin)
	var ankle := Vector3(sg * (g.width + 0.012 * (1.0 - f.ground)), f.y, f.z)
	var upper: float = _rest["thigh_" + s].origin.distance_to(_rest["calf_" + s].origin)
	var lower: float = _rest["calf_" + s].origin.distance_to(_rest["foot_" + s].origin)
	var to := ankle - hip_at
	var reach := to.length()
	var longest := (upper + lower) * 0.997
	if reach > longest:
		_worst = maxf(_worst, reach - longest)
		reach = longest
	var ahead := Vector3(sg * 0.06, 0.0, 1.0).normalized()
	var axis := ahead.cross(to).normalized() * -1.0          # the knee's hinge, pointing to the left
	if axis.x < 0.0:
		axis = -axis
	var bend := acos(clampf((upper * upper + reach * reach - lower * lower) / (2.0 * upper * reach), -1.0, 1.0))
	var thigh := to.normalized().rotated(axis, -bend)
	var knee := hip_at + thigh * upper
	var calf := (ankle - knee).normalized()
	p["thigh_" + s] = _laid("thigh_" + s, "calf_" + s, thigh, axis)
	p["calf_" + s] = _laid("calf_" + s, "foot_" + s, calf, axis)
	var yaw := Basis(Vector3.UP, deg_to_rad(sg * float(g.toe_out)))
	p["foot_" + s] = yaw * Basis(Vector3.RIGHT, deg_to_rad(-f.pitch)) * _rest["foot_" + s].basis
	p["ball_" + s] = yaw * Basis(Vector3.RIGHT, deg_to_rad(-f.toes)) * _rest["ball_" + s].basis
	p["#foot_" + s] = f.ground

var _worst := 0.0

## The foot through its cycle: ankle (z ahead, y up), pitch and toes in degrees
## (+ is toes up), and whether it bears on the ground.
func _foot(g: Dictionary, t: float) -> Dictionary:
	if t <= g.duty:
		var r := _planted(g, t)
		r.ground = 1.0
		return r
	var a := _planted(g, g.duty)
	var b := _planted(g, 0.0)
	var dur: float = 1.0 - g.duty
	var s: float = (t - g.duty) / dur
	var ks: Array
	var up := _ankle_up - 0.086
	if g.run:
		ks = [[0.0, a.z, a.y, a.pitch], [0.20, -0.455, 0.315 + up, -76.0], [0.42, -0.215, 0.365 + up, -60.0], [0.64, 0.115, 0.265 + up, -22.0], [0.84, 0.300, 0.155 + up, 1.0], [1.0, b.z, b.y, b.pitch]]
	else:
		ks = [[0.0, a.z, a.y, a.pitch], [0.20, a.z + 0.125, 0.168 + up, -49.0], [0.48, 0.015, 0.132 + up, -13.0], [0.76, b.z - 0.085, 0.107 + up, 9.0], [1.0, b.z, b.y, b.pitch]]
	var before := _planted(g, g.duty - 0.03 * dur)
	var after := _planted(g, 0.03 * dur)
	var first := [(a.z - before.z) / 0.03, (a.y - before.y) / 0.03, (a.pitch - before.pitch) / 0.03]
	var last := [(after.z - b.z) / 0.03, (after.y - b.y) / 0.03 * 0.4, (after.pitch - b.pitch) / 0.03 * 0.4]
	var v := []
	for c in 3:
		v.append(_curve(ks, c + 1, s, first[c], last[c]))
	var toes: float = lerpf(v[2] * 0.35, v[2], smoothstep(0.0, 0.5, s)) if v[2] < 0.0 else v[2] + 6.0 * smoothstep(0.6, 1.0, s)
	return {z = v[0], y = v[1], pitch = v[2], toes = toes, ground = 0.0}

func _planted(g: Dictionary, t: float) -> Dictionary:
	var u: float = t / g.duty
	var flat_z: float = g.strike - 0.02 - g.speed * g.time * t
	var pitch := 0.0
	if g.run:
		pitch = 5.0 * (1.0 - smoothstep(0.0, 0.16, u)) - 62.0 * pow(clampf((u - 0.40) / 0.60, 0.0, 1.0), 1.55)
	else:
		pitch = 17.0 * (1.0 - smoothstep(0.0, 0.19, u)) - 58.0 * pow(clampf((u - 0.50) / 0.50, 0.0, 1.0), 1.80)
	var pivot := _heel if pitch > 0.0 else _ball
	var a := deg_to_rad(pitch)
	var turned := Vector2(pivot.x * cos(a) - pivot.y * sin(a), pivot.x * sin(a) + pivot.y * cos(a))
	var ground := _ankle_up + pivot.y
	return {z = flat_z + pivot.x - turned.x, y = ground - turned.y, pitch = pitch, toes = maxf(pitch, 0.0) + pitch * 0.12 * float(pitch < 0.0)}

## The arm hangs from the turning shoulder and is late the further down it goes:
## shoulder, then elbow, then wrist. The two sides differ a little.
func _arm(p: Dictionary, g: Dictionary, s: String, sg: float, t: float, chest_turn: float, tilt: float, at_: float) -> void:
	var free := (1.0 if sg > 0.0 else 0.84) * (1.0 + 0.13 * _wander(at_, 6.0 + sg))
	var swing := -cos(TAU * (t - 0.045))               # behind while its own leg is ahead
	var elbow_swing := -cos(TAU * (t - 0.105))
	var wrist_swing := -cos(TAU * (t - 0.165))
	var shoulder: float
	var elbow: float
	var out: float
	var inward: float
	if g.run:
		shoulder = -13.0 + 26.0 * free * swing
		elbow = 86.0 + 13.0 * elbow_swing
		out = 17.0
		inward = 0.10 + 0.13 * elbow_swing
	else:
		shoulder = -2.5 + 15.5 * free * swing
		elbow = 19.0 + 9.5 * free * elbow_swing
		out = 13.5 + 1.0 * _wander(at_, 8.0 + sg)
		inward = 0.075 + 0.055 * elbow_swing
	var twist := Basis(Vector3.UP, deg_to_rad(chest_turn * 0.55))
	var a := deg_to_rad(shoulder)
	var o := deg_to_rad(out)
	var upper := twist * Vector3(sg * sin(o), -cos(o) * cos(a), sin(a))
	var b := deg_to_rad(shoulder + elbow)
	var fore := twist * Vector3(sg * (sin(o) * 0.75 - inward), -cos(b), sin(b)).normalized()
	var c := deg_to_rad(shoulder + elbow + (3.0 + 7.0 * wrist_swing if g.run else 2.0 + 8.0 * free * wrist_swing))
	var palm_at := twist * Vector3(sg * (sin(o) * 0.55 - inward * 1.2), -cos(c), sin(c)).normalized()
	var palm := twist * Vector3(-sg, 0.0, -0.42 if not g.run else 0.08)
	p["clavicle_" + s] = _spin(0.0, chest_turn - sg * 3.0 * swing, tilt + sg * (1.0 * cos(2.0 * TAU * (t - 0.08)) - 0.6)) * _rest["clavicle_" + s].basis
	p["upperarm_" + s] = _aimed("upperarm_" + s, sg, upper, palm)
	p["lowerarm_" + s] = _aimed("lowerarm_" + s, sg, fore, palm)
	p["hand_" + s] = _aimed("hand_" + s, sg, palm_at, palm)

# --- standing gestures ---------------------------------------------------------------

## At ease: breathing, the weight a little on one leg, the arms loose.
func _idle(t: float, wide: float) -> Dictionary:
	var breath := sin(TAU * t * 2.0)
	var ease := sin(TAU * t)
	var p := {}
	var hip := _spin(1.0, 3.0, 1.6 + 0.5 * ease)
	var at := Vector3(0.020 + 0.006 * ease, _rest["pelvis"].origin.y - 0.016, -0.006)
	p["pelvis"] = hip * _rest["pelvis"].basis
	p["@pelvis"] = at
	p["spine_01"] = _spin(0.5, 2.0, 0.6) * _rest["spine_01"].basis
	p["spine_02"] = _spin(-0.5 - 0.5 * breath, 1.0, -0.4) * _rest["spine_02"].basis
	p["spine_03"] = _spin(0.6 - 1.0 * breath, 0.0, -1.2) * _rest["spine_03"].basis
	p["neck_01"] = _spin(1.5, 1.0 + 1.5 * ease, -0.3) * _rest["neck_01"].basis
	p["Head"] = _spin(0.6 + 0.4 * breath, 2.0 + 4.0 * sin(TAU * t + 0.8), 0.6) * _rest["Head"].basis
	for s: String in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var g := {width = 0.105 * wide, toe_out = 11.0}
		_leg_at(p, g, s, sg, {z = 0.0 if s == "l" else 0.035, y = _ankle_up, pitch = 0.0, toes = 0.0, ground = 1.0}, hip, at)
		var loose := deg_to_rad(1.2) * sin(TAU * t + 0.5 + sg)
		p["clavicle_" + s] = _spin(0.0, 0.0, sg * (0.8 + 0.8 * breath)) * _rest["clavicle_" + s].basis
		p["upperarm_" + s] = _aimed("upperarm_" + s, sg, Vector3(sg * 0.17, -0.985, -0.03 + loose), Vector3(-sg, 0.0, -0.25))
		p["lowerarm_" + s] = _aimed("lowerarm_" + s, sg, Vector3(sg * 0.07, -0.965, 0.25 + loose), Vector3(-sg, 0.0, -0.25))
		p["hand_" + s] = _aimed("hand_" + s, sg, Vector3(sg * 0.02, -0.96, 0.28 + loose * 1.5), Vector3(-sg, 0.0, -0.2))
	return p

## Waiting without hurry: the weight goes from one leg to the other and back,
## the free knee softens, the shoulders answer the hips, the eyes wander.
func _at_ease(t: float, wide: float) -> Dictionary:
	var breath := sin(TAU * t * 3.0)
	var onto := smoothstep(0.10, 0.27, t) - smoothstep(0.60, 0.77, t)      # 0 on the left leg, 1 on the right
	var w := 1.0 - 2.0 * onto
	var late := 1.0 - 2.0 * (smoothstep(0.13, 0.32, t) - smoothstep(0.63, 0.82, t))
	var p := {}
	var hip := _spin(1.0, 3.0 * w, 3.0 * w)
	var at := Vector3(0.034 * w, _rest["pelvis"].origin.y - 0.022 + 0.004 * (1.0 - w * w), -0.004)
	p["pelvis"] = hip * _rest["pelvis"].basis
	p["@pelvis"] = at
	p["spine_01"] = _spin(0.6, 2.0 * w, 1.4 * w) * _rest["spine_01"].basis
	p["spine_02"] = _spin(-0.3 - 0.5 * breath, 0.5 * late, -0.6 * late) * _rest["spine_02"].basis
	p["spine_03"] = _spin(0.7 - 1.1 * breath, -1.2 * late, -2.0 * late) * _rest["spine_03"].basis
	var look := 9.0 * sin(TAU * t + 0.4) * smoothstep(-0.2, 0.9, sin(TAU * t + 0.4)) - 5.0 * smoothstep(0.3, 1.0, sin(TAU * t - 2.6))
	p["neck_01"] = _spin(1.6, look * 0.4, -0.8 * late) * _rest["neck_01"].basis
	p["Head"] = _spin(0.8 + 0.5 * breath + 1.5 * sin(TAU * t + 2.0), look, 0.8 * late) * _rest["Head"].basis
	for s: String in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var g := {width = 0.110 * wide, toe_out = 12.0}
		_leg_at(p, g, s, sg, {z = 0.012 if s == "l" else -0.012, y = _ankle_up, pitch = 0.0, toes = 0.0, ground = 1.0}, hip, at)
		var loose := deg_to_rad(1.4) * sin(TAU * t * 2.0 + 0.5 + sg) + deg_to_rad(1.0) * (late - w)
		p["clavicle_" + s] = _spin(0.0, 0.0, -2.0 * late + sg * (0.6 + 0.9 * breath)) * _rest["clavicle_" + s].basis
		p["upperarm_" + s] = _aimed("upperarm_" + s, sg, Vector3(sg * 0.235 - 0.02 * late, -0.970, 0.0 + loose), Vector3(-sg, 0.0, -0.35))
		p["lowerarm_" + s] = _aimed("lowerarm_" + s, sg, Vector3(sg * 0.115 - 0.02 * late, -0.965, (0.20 if s == "l" else 0.25) + loose * 1.6), Vector3(-sg, 0.0, -0.35))
		p["hand_" + s] = _aimed("hand_" + s, sg, Vector3(sg * 0.050, -0.96, 0.25 + loose * 2.0), Vector3(-sg, 0.0, -0.30))
	return p

func _stand(lean: float, drop: float, ahead: float) -> Dictionary:
	var p := {}
	var hip := _spin(lean * 0.55, 0.0, 0.0)
	var at := Vector3(0.0, _rest["pelvis"].origin.y - drop, ahead)
	p["pelvis"] = hip * _rest["pelvis"].basis
	p["@pelvis"] = at
	p["spine_01"] = _spin(lean * 0.75, 0.0, 0.0) * _rest["spine_01"].basis
	p["spine_02"] = _spin(lean * 0.9, 0.0, 0.0) * _rest["spine_02"].basis
	p["spine_03"] = _spin(lean, 0.0, 0.0) * _rest["spine_03"].basis
	p["neck_01"] = _spin(lean * 0.9, 0.0, 0.0) * _rest["neck_01"].basis
	p["Head"] = _spin(lean * 0.75, 0.0, 0.0) * _rest["Head"].basis
	for s: String in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var g := {width = 0.095, toe_out = 8.0}
		var z := 0.13 if s == "l" else -0.12
		var f := {z = z, y = _ankle_up, pitch = 0.0, toes = 0.0, ground = 1.0}
		if s == "r":
			f = {z = z + 0.02, y = _ankle_up + 0.03, pitch = -18.0, toes = 0.0, ground = 1.0}
		_leg_at(p, g, s, sg, f, hip, at)
	return p

func _leg_at(p: Dictionary, g: Dictionary, s: String, sg: float, f: Dictionary, hip: Basis, at: Vector3) -> void:
	_fixed = f
	_leg(p, g, s, sg, -1.0, hip, at)
	_fixed = {}

var _fixed := {}

func _both_arms(p: Dictionary, upper: Vector3, fore: Vector3, palm: Vector3) -> void:
	for s: String in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var m := Vector3(sg, 1.0, 1.0)
		p["clavicle_" + s] = _rest["clavicle_" + s].basis
		p["upperarm_" + s] = _aimed("upperarm_" + s, sg, upper * m, palm * m)
		p["lowerarm_" + s] = _aimed("lowerarm_" + s, sg, fore * m, palm * m)
		p["hand_" + s] = _aimed("hand_" + s, sg, (fore + Vector3(-0.05, 0.05, 0.0)) * m, palm * m)

func _carry() -> Dictionary:
	var p := _stand(0.0, 0.01, 0.0)
	_both_arms(p, Vector3(0.20, -0.93, 0.10), Vector3(-0.42, 0.12, 0.90), Vector3(-0.35, 0.94, 0.0))
	return p

## Leans in, reaches out and down, lets go, straightens.
func _give(t: float) -> Dictionary:
	var k := smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(0.62, 1.0, t))
	var p := _stand(26.0 * k, 0.012 + 0.05 * k, 0.05 * k)
	var spin := _spin(26.0 * k * 0.6, 0.0, 0.0)
	var letting := smoothstep(0.62, 1.0, t)
	var u := Vector3(0.20, -0.93, 0.10).lerp(Vector3(0.14, -0.50, 0.80), k)
	var f := Vector3(-0.42, 0.12, 0.90).lerp(Vector3(-0.10, -0.22, 0.97), k).lerp(Vector3(-0.02, -0.96, 0.26), letting * (1.0 - k))
	var palm := Vector3(-0.35, 0.94, 0.0).lerp(Vector3(-0.9, 0.2, 0.0), maxf(k, letting))
	_both_arms(p, spin * u if k > 0.0 else u, f, palm)
	return p

# --- hands at ease ---------------------------------------------------------------------------

## Set for those whose fingers are modelled apart; grip 1 is a hanging hand, 2 a loose fist.
var own_hands := false
var grip := 1.25

func _curl_of(bone: String) -> float:
	var parts := bone.split("_")
	if parts.size() != 3 or not parts[1].is_valid_int():
		return 0.0
	var by := {"index": 1.0, "middle": 1.0, "ring": 1.15, "pinky": 1.25, "thumb": 0.9}
	return float(by.get(parts[0], 0.0)) * [14.0, 21.0, 13.0][int(parts[1]) - 1]

## A turn towards the palm, as the hand lies in the rigging pose.
func _curled(bone: String, degrees: float) -> Basis:
	var s := bone.right(1)
	var hand: Basis = _rest["hand_" + s].basis * (_lies["hand_" + s] as Basis).inverse()      # along, palm, across
	var axis := hand.x.cross(hand.y).normalized()
	var turned := Basis(axis, deg_to_rad(degrees))
	if not bone.begins_with("thumb"):               # and the fingers close up beside each other
		var f := bone.get_slice("_", 0)
		var along: Vector3 = (_rest[f + "_02_" + s].origin - _rest[f + "_01_" + s].origin).normalized()
		var beside: Vector3 = (_rest["middle_02_" + s].origin - _rest["middle_01_" + s].origin).normalized()
		turned = turned * Basis(Quaternion(along, along.slerp(beside, 0.7)))
	return turned

# --- small tools ----------------------------------------------------------------------------

func _spin(lean: float, turn: float, tip: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.BACK, deg_to_rad(tip)) * Basis(Vector3.RIGHT, deg_to_rad(lean))

## Turns a bone so that its length lies along `along` and its hinge along `axis`.
func _laid(bone: String, child: String, along: Vector3, axis: Vector3) -> Basis:
	var d: Vector3 = (_rest[child].origin - _rest[bone].origin).normalized()
	var x := (Vector3.RIGHT - d * d.x).normalized()
	var a := (axis - along * along.dot(axis)).normalized()
	return Basis(a, along, a.cross(along)) * Basis(x, d, x.cross(d)).inverse() * (_rest[bone].basis as Basis)

func _aimed(bone: String, _sg: float, along: Vector3, palm: Vector3) -> Basis:
	along = along.normalized()
	palm = (palm - along * palm.dot(along)).normalized()
	return Basis(along, palm, along.cross(palm)) * (_lies[bone] as Basis)

## A smooth curve through keys [s, ...], with given slopes at its ends.
func _curve(ks: Array, c: int, s: float, first: float, last: float) -> float:
	var i := 0
	while i < ks.size() - 2 and s > ks[i + 1][0]:
		i += 1
	var slope := func(j: int) -> float:
		if j == 0:
			return first
		if j == ks.size() - 1:
			return last
		return (ks[j + 1][c] - ks[j - 1][c]) / (ks[j + 1][0] - ks[j - 1][0])
	var h: float = ks[i + 1][0] - ks[i][0]
	var u: float = (s - ks[i][0]) / h
	var m0: float = slope.call(i) * h
	var m1: float = slope.call(i + 1) * h
	return (2 * u ** 3 - 3 * u ** 2 + 1) * ks[i][c] + (u ** 3 - 2 * u ** 2 + u) * m0 + (3 * u ** 2 - 2 * u ** 3) * ks[i + 1][c] + (u ** 3 - u ** 2) * m1

## Poses (whole-body rotations per bone) to a clip of local rotations.
func _animation(poses: Array, time: float, looped: bool, fingers: Animation) -> Animation:
	var a := Animation.new()
	a.length = time
	a.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	var hips := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(hips, NodePath(path + ":pelvis"))
	var root_turn: Basis = _rest["root"].basis
	for k in poses.size():
		a.position_track_insert_key(hips, time * k / (poses.size() - 1), root_turn.inverse() * (poses[k]["@pelvis"] as Vector3))
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		if not poses[0].has(bone) and _curl_of(bone) > 0.0 and own_hands:
			var over := skeleton.get_bone_name(skeleton.get_bone_parent(i))
			var curled := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(curled, NodePath(path + ":" + bone))
			a.rotation_track_insert_key(curled, 0.0, ((_rest[over].basis as Basis).inverse() * _curled(bone, _curl_of(bone) * grip) * (_rest[bone].basis as Basis)).orthonormalized().get_rotation_quaternion())
			continue
		if not poses[0].has(bone):
			var from := fingers.find_track(NodePath(path + ":" + bone), Animation.TYPE_ROTATION_3D) if fingers != null else -1
			if from >= 0:
				var held := a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(held, NodePath(path + ":" + bone))
				a.rotation_track_insert_key(held, 0.0, fingers.track_get_key_value(from, 0))
			continue
		var track := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(track, NodePath(path + ":" + bone))
		var above := skeleton.get_bone_name(skeleton.get_bone_parent(i))
		var was := Quaternion.IDENTITY
		for k in poses.size():
			var outer: Basis = poses[k][above] if poses[k].has(above) else _rest[above].basis
			var q := (outer.inverse() * (poses[k][bone] as Basis)).orthonormalized().get_rotation_quaternion()
			if k > 0 and was.dot(q) < 0.0:
				q = -q
			was = q
			a.rotation_track_insert_key(track, time * k / (poses.size() - 1), q)
	return a

# --- the shoulder cloth ---------------------------------------------------------------------

const CLOTH_TIP := 0.130          # below the last cloth bone
const LAP := 0.118                # how far the clothes stand off the thigh's bone
const RATE := 120.0

## Adds the six cloth bones' tracks to a finished clip: each hanging end is a
## chain of three links that falls, is late, is held off the body and the
## thighs, and lies on the lap or the seat when its wearer sits.
## wind: how fast the wearer moves (m/s).
func drape(a: Animation, wind: float, seated: bool) -> void:
	if skeleton.find_bone("cloth_f1") < 0:
		return
	var looped := a.loop_mode != Animation.LOOP_NONE
	var steps := maxi(2, int(round(a.length * RATE)))
	var frames := []
	for k in steps + 1:
		frames.append(_places(a, a.length * k / steps))
	for end: String in ["f", "b"]:
		var ahead := 1.0 if end == "f" else -1.0
		var bones := ["cloth_%s1" % end, "cloth_%s2" % end, "cloth_%s3" % end]
		var hang: Array[Vector3] = []                    # rest: down each link
		for j in 3:
			hang.append((_rest[bones[j + 1]].origin - _rest[bones[j]].origin) if j < 2 else Vector3(0.0, -CLOTH_TIP, 0.0))
		var q: Array[Vector3] = []
		var was: Array[Vector3] = []
		var root_was := Vector3.INF
		var out := []
		var laps := 6 if looped else 1
		var before := 0 if looped else int(RATE * 2.0)      # a clip played once begins from rest
		for n in before + steps * laps + 1:
			var k := maxi(0, n - before)
			if looped:
				k %= steps
			var f: Dictionary = frames[k]
			var chest: Transform3D = f["spine_03"] * (_rest["spine_03"] as Transform3D).affine_inverse()
			var root_at: Vector3 = chest * (_rest[bones[0]].origin as Vector3)
			if q.is_empty():
				var c := root_at
				var legs: Vector3 = (f["calf_r"].origin - f["thigh_r"].origin).normalized()
				for j in 3:
					var sits: bool = seated and legs.z > 0.6 and j > 0
					c += hang[j] if not sits else Vector3(0.0, 0.1, ahead).normalized() * hang[j].length()
					q.append(c)
					was.append(c)
			var dt := 1.0 / RATE
			var carried := (root_at - root_was) / dt if root_was != Vector3.INF else Vector3.ZERO
			root_was = root_at
			for j in 3:
				var speed := (q[j] - was[j]) / dt
				if seated:                           # sitting down is slow and the cloth rubs: it follows, it does not fly
					speed = carried + ((speed - carried) * 0.93).limit_length(1.2)
				was[j] = q[j]
				var air := Vector3.ZERO if seated else -(speed + Vector3(0.0, 0.0, wind * (0.45 if ahead > 0.0 else 0.75))) * (1.5 + 0.4 * j)
				q[j] += (speed * 0.996 + (Vector3(0.0, -9.8, 0.0) + air) * dt) * dt
			for turn in 6:
				var from := root_at
				for j in 3:
					q[j] = _held_off(q[j], f, chest, ahead, seated)
					var d := q[j] - from
					var wrong := d.normalized() * (d.length() - hang[j].length())
					if j == 0:
						q[j] -= wrong
					else:
						q[j] -= wrong * 0.6
						q[j - 1] += wrong * 0.4
					from = q[j]
			if n >= before + steps * (laps - 1):
				# the links' turns, each from the one above
				var above := chest.basis.orthonormalized()
				var from := root_at
				var row := []
				for j in 3:
					var d := (q[j] - from).normalized()
					var straight := above * hang[j].normalized()
					above = Basis(Quaternion(straight, d)) * above
					row.append(above)
					from = q[j]
				out.append([chest.basis.orthonormalized(), row])
		var every := 4
		for j in 3:
			var i := skeleton.find_bone(bones[j])
			var track := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(track, NodePath(path + ":" + bones[j]))
			var last := Quaternion.IDENTITY
			for k in range(0, steps + 1, every):
				var e: Array = out[k % steps if looped else k]
				var g: Basis = e[1][j] * (_rest[bones[j]].basis as Basis)
				var over: Basis = e[0] * (_rest["spine_03"].basis as Basis)
				if j > 0:
					over = e[1][j - 1] * (_rest[bones[j - 1]].basis as Basis)
				var r := (over.inverse() * g).orthonormalized().get_rotation_quaternion()
				if k > 0 and last.dot(r) < 0.0:
					r = -r
				last = r
				a.rotation_track_insert_key(track, a.length * k / steps, r)
			assert(i >= 0)

## Out of the chest and the belly, off the right thigh, onto the seat.
func _held_off(v: Vector3, f: Dictionary, chest: Transform3D, ahead: float, seated: bool) -> Vector3:
	var local := chest.affine_inverse() * v
	var off: float = absf((_rest["cloth_f1" if ahead > 0.0 else "cloth_b1"].origin as Vector3).z) - 0.006
	var hip: Vector3 = f["thigh_r"].origin
	var line: Vector3 = (f["calf_r"].origin - hip).normalized()
	var lies := line.z > 0.6                               # the thigh is a lap
	if local.y > (1.10 if lies else 0.98) and local.z * ahead < off:
		local.z = off * ahead
		v = chest * local
	if v.y < hip.y + 0.12:
		var top := Vector3(0.0, line.z, -line.y).normalized()          # the thigh's front, its upper side when it lies
		if ahead > 0.0:
			var along := (v - hip).dot(line)
			var need := LAP + 0.014
			if along < 0.47 and (v - hip).dot(top) < need:
				v += top * (need - (v - hip).dot(top))
		else:
			v.z = minf(v.z, hip.z - 0.125)
			if line.z < 0.0 and (v - hip).dot(-top) < LAP:
				v += -top * (LAP - (v - hip).dot(-top))
	if seated and ahead < 0.0 and hip.y < 0.72:
		v.y = maxf(v.y, minf(0.475, hip.y - 0.08))
	return v

## Where the bones the cloth touches are at a moment of a clip.
func _places(a: Animation, time: float) -> Dictionary:
	var out := {}
	for bone: String in ["spine_03", "thigh_r", "calf_r"]:
		var chain: Array[int] = []
		var i := skeleton.find_bone(bone)
		while i >= 0:
			chain.push_front(i)
			i = skeleton.get_bone_parent(i)
		var g := Transform3D()
		for b in chain:
			var n := skeleton.get_bone_name(b)
			var local := skeleton.get_bone_rest(b)
			var turned := a.find_track(NodePath(path + ":" + n), Animation.TYPE_ROTATION_3D)
			if turned >= 0:
				local.basis = Basis(a.rotation_track_interpolate(turned, time))
			var moved := a.find_track(NodePath(path + ":" + n), Animation.TYPE_POSITION_3D)
			if moved >= 0:
				local.origin = a.position_track_interpolate(moved, time)
			g = g * local
		out[bone] = g
	return out
