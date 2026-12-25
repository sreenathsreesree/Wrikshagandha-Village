extends RefCounted

## Original movement for the village's people, worked out from how people walk
## and run rather than taken from a recorded clip: the heel lands, the foot
## rolls flat, the weight goes over it, the heel lifts and the toes push off.
## A foot on the ground travels back at exactly the clip's own speed, so when
## the game plays the clip at the body's real speed the feet hold the ground.
## Everything is in the skeleton's own space: +Z ahead, +X to the left, metres
## for the full-size skeleton (each person's scale is applied by the game).
##
## make(): "walk", "run", "give" (hands something forward and lets it go) and
## "carry" (both arms holding a bundle; only its arms are used).

const KEYS := 32
const WALK := {speed = 1.40, time = 1.02, duty = 0.605, strike = 0.375, drop = 0.052, bob = 0.019, sway = 0.020, lean = 2.5, width = 0.070, toe_out = 6.0}
const RUN := {speed = 3.80, time = 0.70, duty = 0.30, strike = 0.27, drop = 0.075, bob = 0.030, sway = 0.010, lean = 9.0, width = 0.050, toe_out = 3.0}
const BODY := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"]

var skeleton: Skeleton3D
var path: String
var _rest := {}      # bone -> global rest

func _init(for_skeleton: Skeleton3D, skeleton_path: String) -> void:
	skeleton = for_skeleton
	path = skeleton_path
	for i in skeleton.get_bone_count():
		_rest[skeleton.get_bone_name(i)] = Transform3D(skeleton.get_bone_global_rest(i).basis.orthonormalized(), skeleton.get_bone_global_rest(i).origin)

## who: "woman" steps a little shorter and turns more in the hips.
func make(who: String, fingers: Animation) -> Dictionary:
	var out := {}
	for clip: String in ["walk", "run"]:
		var g: Dictionary = (WALK if clip == "walk" else RUN).duplicate()
		g.run = clip == "run"
		g.hips = 1.35 if who == "woman" else 1.0
		var poses := []
		for k in KEYS + 1:
			poses.append(_stride(g, float(k % KEYS) / KEYS))
		out[clip] = _animation(poses, g.time, true, fingers)
	var still := []
	for k in 25:
		still.append(_idle(float(k % 24) / 24.0, 0.8 if who == "woman" else 1.0))
	out["idle"] = _animation(still, 5.2, true, fingers)
	var give := []
	for k in 25:
		give.append(_give(float(k) / 24.0))
	out["give"] = _animation(give, 1.5, false, fingers)
	out["carry"] = _animation([_carry(), _carry()], 1.0, true, fingers)
	return out

# --- one moment of a stride ------------------------------------------------------

func _stride(g: Dictionary, t: float) -> Dictionary:
	var run: bool = g.run
	var mid: float = g.duty * 0.5
	var p := {}
	var low := cos(2.0 * TAU * (t - mid))      # 1 over the standing leg
	var y: float = _rest["pelvis"].origin.y - g.drop + (g.bob * low if not run else -g.bob * low)
	var side: float = g.sway * cos(TAU * (t - mid))
	var turn: float = (-4.5 if not run else -7.0) * g.hips * cos(TAU * t)
	var tip: float = (3.6 if not run else 4.0) * g.hips * cos(TAU * (t - mid * 0.75))
	var hip := _spin(g.lean * 0.7, turn, tip)
	p["pelvis"] = hip * _rest["pelvis"].basis
	var at := Vector3(side, y, 0.0)
	p["@pelvis"] = at
	# the chest turns against the hips, the head stays quiet
	var chest_turn: float = (5.5 if not run else 11.0) * cos(TAU * t)
	p["spine_01"] = _spin(g.lean * 0.9, lerpf(turn, chest_turn, 0.30), tip * 0.45) * _rest["spine_01"].basis
	p["spine_02"] = _spin(g.lean, lerpf(turn, chest_turn, 0.65), tip * 0.05) * _rest["spine_02"].basis
	p["spine_03"] = _spin(g.lean, chest_turn, -tip * 0.30) * _rest["spine_03"].basis
	p["neck_01"] = _spin(g.lean * 0.6, chest_turn * 0.45, -tip * 0.1) * _rest["neck_01"].basis
	p["Head"] = _spin(g.lean * 0.15 + (0.9 * low if not run else 0.0), chest_turn * 0.10, 0.0) * _rest["Head"].basis
	for s: String in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var phase := t if s == "l" else fposmod(t + 0.5, 1.0)
		_leg(p, g, s, sg, phase, hip, at)
		_arm(p, g, s, sg, phase, chest_turn)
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

const ANKLE_UP := 0.086
const HEEL := Vector2(-0.050, -0.086)      # from the ankle: ahead, up
const BALL := Vector2(0.105, -0.080)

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
	if g.run:
		ks = [[0.0, a.z, a.y, a.pitch], [0.22, -0.50, 0.40, -82.0], [0.45, -0.14, 0.43, -62.0], [0.66, 0.24, 0.31, -18.0], [0.84, 0.40, 0.17, 6.0], [1.0, b.z, b.y, b.pitch]]
	else:
		ks = [[0.0, a.z, a.y, a.pitch], [0.24, a.z + 0.155, 0.195, -50.0], [0.50, 0.02, 0.168, -11.0], [0.76, b.z - 0.105, 0.120, 13.0], [1.0, b.z, b.y, b.pitch]]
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
		pitch = 7.0 * (1.0 - smoothstep(0.0, 0.18, u)) - 66.0 * pow(clampf((u - 0.42) / 0.58, 0.0, 1.0), 1.55)
	else:
		pitch = 21.0 * (1.0 - smoothstep(0.0, 0.17, u)) - 64.0 * pow(clampf((u - 0.50) / 0.50, 0.0, 1.0), 1.75)
	var pivot := HEEL if pitch > 0.0 else BALL
	var a := deg_to_rad(pitch)
	var turned := Vector2(pivot.x * cos(a) - pivot.y * sin(a), pivot.x * sin(a) + pivot.y * cos(a))
	var ground := ANKLE_UP + pivot.y
	return {z = flat_z + pivot.x - turned.x, y = ground - turned.y, pitch = pitch, toes = maxf(pitch, 0.0) + pitch * 0.12 * float(pitch < 0.0)}

func _arm(p: Dictionary, g: Dictionary, s: String, sg: float, t: float, chest_turn: float) -> void:
	var swing := -cos(TAU * (t - 0.03))               # behind while its own leg is ahead
	var shoulder: float
	var elbow: float
	var out: float
	if g.run:
		shoulder = -17.0 + 31.0 * swing
		elbow = 94.0 + 12.0 * swing
		out = 13.0
	else:
		shoulder = 0.0 + 19.0 * swing + (3.0 if swing > 0.0 else 0.0) * swing
		elbow = 17.0 + 11.0 * (-cos(TAU * (t - 0.07)))
		out = 7.5
	var twist := Basis(Vector3.UP, deg_to_rad(chest_turn * 0.6))
	var a := deg_to_rad(shoulder)
	var o := deg_to_rad(out)
	var upper := twist * Vector3(sg * sin(o), -cos(o) * cos(a), sin(a))
	var b := deg_to_rad(shoulder + elbow)
	var inward := -0.20 if g.run else 0.0
	var fore := twist * Vector3(sg * (sin(o) * 0.35 + inward), -cos(b), sin(b)).normalized()
	var c := deg_to_rad(shoulder + elbow + (4.0 if g.run else 9.0 * (-cos(TAU * (t - 0.12)))))
	var palm_at := twist * Vector3(sg * (sin(o) * 0.2 + inward), -cos(c), sin(c)).normalized()
	var palm := twist * Vector3(-sg, 0.0, -0.25 if not g.run else 0.0)
	p["clavicle_" + s] = _spin(0.0, chest_turn + sg * -2.5 * swing, 0.0) * _rest["clavicle_" + s].basis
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
		_leg_at(p, g, s, sg, {z = 0.0 if s == "l" else 0.035, y = ANKLE_UP, pitch = 0.0, toes = 0.0, ground = 1.0}, hip, at)
		var loose := deg_to_rad(1.2) * sin(TAU * t + 0.5 + sg)
		p["clavicle_" + s] = _spin(0.0, 0.0, sg * (0.8 + 0.8 * breath)) * _rest["clavicle_" + s].basis
		p["upperarm_" + s] = _aimed("upperarm_" + s, sg, Vector3(sg * 0.17, -0.985, -0.03 + loose), Vector3(-sg, 0.0, -0.25))
		p["lowerarm_" + s] = _aimed("lowerarm_" + s, sg, Vector3(sg * 0.07, -0.965, 0.25 + loose), Vector3(-sg, 0.0, -0.25))
		p["hand_" + s] = _aimed("hand_" + s, sg, Vector3(sg * 0.02, -0.96, 0.28 + loose * 1.5), Vector3(-sg, 0.0, -0.2))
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
		var f := {z = z, y = ANKLE_UP, pitch = 0.0, toes = 0.0, ground = 1.0}
		if s == "r":
			f = {z = z + 0.02, y = ANKLE_UP + 0.03, pitch = -18.0, toes = 0.0, ground = 1.0}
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

# --- small tools ----------------------------------------------------------------------------

func _spin(lean: float, turn: float, tip: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.BACK, deg_to_rad(tip)) * Basis(Vector3.RIGHT, deg_to_rad(lean))

## Turns a bone so that its length lies along `along` and its hinge along `axis`.
func _laid(bone: String, child: String, along: Vector3, axis: Vector3) -> Basis:
	var d: Vector3 = (_rest[child].origin - _rest[bone].origin).normalized()
	var x := (Vector3.RIGHT - d * d.x).normalized()
	var a := (axis - along * along.dot(axis)).normalized()
	return Basis(a, along, a.cross(along)) * Basis(x, d, x.cross(d)).inverse() * (_rest[bone].basis as Basis)

func _aimed(bone: String, sg: float, along: Vector3, palm: Vector3) -> Basis:
	var length := Vector3(sg * cos(deg_to_rad(62.0)), -sin(deg_to_rad(62.0)), 0.0)
	var inward := Vector3(-sg * sin(deg_to_rad(62.0)), -cos(deg_to_rad(62.0)), 0.0)
	along = along.normalized()
	palm = (palm - along * palm.dot(along)).normalized()
	return Basis(along, palm, along.cross(palm)) * Basis(length, inward, length.cross(inward)).inverse() * (_rest[bone].basis as Basis)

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
