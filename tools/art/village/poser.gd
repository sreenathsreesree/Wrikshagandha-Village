extends SceneTree

## For making clips by hand on the villagers' common skeleton: a pose is taken from
## a clip there is, bones are aimed in the body's own space (x to its left, y up, z
## ahead), hands and feet are put where they belong. Used by keeper/ and pet/.

const RIG := "KinemIQ_Mannequin/Scene/Armature/Skeleton3D"

var _s: Skeleton3D
var _from: AnimationLibrary
var _local := {}          # the pose being made: bone -> Transform3D in its parent

func _take(clip: String, share: float) -> Dictionary:
	var a := _from.get_animation(clip)
	var out := {}
	for i in _s.get_bone_count():
		var b := _s.get_bone_name(i)
		var rest := _s.get_bone_rest(i)
		var turn := rest.basis.get_rotation_quaternion()
		var place := rest.origin
		var t := a.find_track(NodePath("%s:%s" % [RIG, b]), Animation.TYPE_ROTATION_3D)
		if t >= 0:
			turn = a.rotation_track_interpolate(t, share * a.length)
		t = a.find_track(NodePath("%s:%s" % [RIG, b]), Animation.TYPE_POSITION_3D)
		if t >= 0:
			place = a.position_track_interpolate(t, share * a.length)
		out[b] = Transform3D(Basis(turn), place)
	return out

func _above(b: String) -> Transform3D:
	var p := _s.get_bone_parent(_s.find_bone(b))
	return Transform3D() if p < 0 else _at(_s.get_bone_name(p))

func _at(b: String) -> Transform3D:
	return _above(b) * (_local[b] as Transform3D)

func _rest(b: String) -> Transform3D:
	return _s.get_bone_global_rest(_s.find_bone(b)).orthonormalized()

func _face(b: String, g: Basis) -> void:
	_local[b] = Transform3D(_above(b).basis.orthonormalized().inverse() * g, (_local[b] as Transform3D).origin)

## Turned in his own space (x to his left, y up, z ahead), wherever the bone lies.
func _turn(b: String, axis: Vector3, angle: float) -> void:
	_face(b, Basis(axis.normalized(), angle) * _at(b).basis.orthonormalized())

## A bone's length along `along`, its other mark (palm, kneecap) towards `mark`,
## told from the way both lie in the rigging pose.
func _aim(b: String, was_along: Vector3, was_mark: Vector3, along: Vector3, mark: Vector3) -> void:
	_face(b, _frame(along, mark) * _frame(was_along, was_mark).inverse() * _rest(b).basis)

func _frame(along: Vector3, mark: Vector3) -> Basis:
	along = along.normalized()
	mark = (mark - along * mark.dot(along)).normalized()
	return Basis(along, mark, along.cross(mark))

func _between(from: String, to: String) -> Vector3:
	return (_rest(to).origin - _rest(from).origin).normalized()

func _side(side: String) -> float:
	return 1.0 if side == "l" else -1.0

## The wrist to a place, the elbow towards `elbow`; the hand's length and palm as given.
func _reach(side: String, wrist: Vector3, elbow: Vector3, along: Vector3, palm: Vector3) -> void:
	var names := ["upperarm_" + side, "lowerarm_" + side, "hand_" + side]
	var a := (_rest(names[1]).origin - _rest(names[0]).origin).length()
	var b := (_rest(names[2]).origin - _rest(names[1]).origin).length()
	var from := _at(names[0]).origin
	var way := wrist - from
	var d := clampf(way.length(), 0.08, a + b - 0.004)
	way = way.normalized()
	var out := (elbow - way * elbow.dot(way)).normalized()
	var c := (a * a + d * d - b * b) / (2.0 * a * d)
	var bend := from + way * a * c + out * a * sqrt(maxf(0.0, 1.0 - c * c))
	var hinge := (bend - from).cross(way).normalized()
	var s := _side(side)
	var was_hinge := (_rest(names[1]).origin - _rest(names[0]).origin).cross(_rest(names[2]).origin - _rest(names[0]).origin).normalized()
	_aim(names[0], _between(names[0], names[1]), was_hinge, bend - from, hinge)
	_aim(names[1], _between(names[1], names[2]), was_hinge, from + way * d - bend, hinge)
	var g := _frame(along, palm) * _frame(_hand_along(side), _hand_palm(side)).inverse() * _rest(names[2]).basis
	# the forearm takes a part of the hand's twist
	var fore := _at(names[1]).basis.orthonormalized()
	var axis := (from + way * d - bend).normalized()
	var twist := Quaternion((g * (_rest(names[2]).basis.inverse() * _rest(names[1]).basis)).orthonormalized() * fore.inverse())
	var about := 2.0 * atan2(Vector3(twist.x, twist.y, twist.z).dot(axis), twist.w)
	_face(names[1], Basis(axis, wrapf(about, -PI, PI) * 0.45) * fore)
	_face(names[2], g)
	assert(s != 0.0)

func _hand_along(side: String) -> Vector3:
	return _between("hand_" + side, "middle_01_" + side)

## The palm looks away from the back of the hand: across the knuckles and along the fingers.
func _hand_palm(side: String) -> Vector3:
	var across := _rest("index_01_" + side).origin - _rest("pinky_01_" + side).origin
	return (_hand_along(side).cross(across) * _side(side)).normalized()

## Fingers closed by so much (0 open .. 1 round a stick).
func _close(side: String, share: float, thumb: float) -> void:
	for f: String in ["index", "middle", "ring", "pinky"]:
		for k in 3:
			var b := "%s_0%d_%s" % [f, k + 1, side]
			_local[b] = _s.get_bone_rest(_s.find_bone(b))
			var hand := _at("hand_" + side).basis.orthonormalized() * _rest("hand_" + side).basis.inverse()
			var axis := hand * _hand_along(side).cross(_hand_palm(side))
			_turn(b, axis, share * [0.95, 1.35, 0.85][k])
	for k in 3:
		var b := "thumb_0%d_%s" % [k + 1, side]
		_local[b] = _s.get_bone_rest(_s.find_bone(b))
		var hand := _at("hand_" + side).basis.orthonormalized() * _rest("hand_" + side).basis.inverse()
		_turn(b, hand * _hand_along(side), -_side(side) * thumb * [0.5, 0.35, 0.5][k])
		_turn(b, hand * _hand_along(side).cross(_hand_palm(side)), thumb * [0.1, 0.3, 0.5][k])

## A hand from where it is to `to`, by `amount`.
func _lift(side: String, amount: float, to: Vector3, elbow: Vector3, along: Vector3, palm: Vector3) -> void:
	if amount <= 0.001:
		return
	var was := {}
	for b: String in ["upperarm_", "lowerarm_", "hand_"]:
		was[b + side] = _local[b + side]
	_reach(side, to, elbow, along, palm)
	for b: String in was:
		_local[b] = (was[b] as Transform3D).interpolate_with(_local[b], amount)

## The ankle to a place, the knee towards `knee`; the foot keeps the way it lies now.
func _plant(side: String, ankle: Vector3, knee: Vector3) -> void:
	var names := ["thigh_" + side, "calf_" + side, "foot_" + side]
	var foot := _at(names[2]).basis.orthonormalized()
	var a := (_rest(names[1]).origin - _rest(names[0]).origin).length()
	var b := (_rest(names[2]).origin - _rest(names[1]).origin).length()
	var from := _at(names[0]).origin
	var way := ankle - from
	var d := clampf(way.length(), 0.10, a + b - 0.003)
	way = way.normalized()
	var out := (knee - way * knee.dot(way)).normalized()
	var c := (a * a + d * d - b * b) / (2.0 * a * d)
	var bend := from + way * a * c + out * a * sqrt(maxf(0.0, 1.0 - c * c))
	_aim(names[0], _between(names[0], names[1]), Vector3.BACK, bend - from, out)
	_aim(names[1], _between(names[1], names[2]), Vector3.BACK, from + way * d - bend, out)
	_face(names[2], foot)

## Cross-legged, from wherever the hips are.
func _cross_the_legs() -> void:
	for q: Array in [["l", Vector3(0.76, -0.07, 0.63), Vector3(-0.955, -0.03, -0.20)], ["r", Vector3(-0.72, -0.07, 0.69), Vector3(0.94, -0.03, 0.10)]]:
		var side: String = q[0]
		var a := (q[1] as Vector3).normalized()
		var c := (q[2] as Vector3).normalized()
		_aim("thigh_" + side, _between("thigh_" + side, "calf_" + side), Vector3.BACK, a, -c)
		_aim("calf_" + side, _between("calf_" + side, "foot_" + side), Vector3.BACK, c, a)
		for b: String in ["foot_", "ball_"]:
			_local[b + side] = _s.get_bone_rest(_s.find_bone(b + side))
		_turn("foot_" + side, a.cross(c), 0.75)

## A hand resting on its own knee.
func _on_knee(side: String) -> void:
	var knee := _at("calf_" + side).origin
	var s := _side(side)
	_reach(side, knee + Vector3(-s * 0.045, 0.108, -0.085), Vector3(s * 0.45, -0.75, -0.6), Vector3(s * 0.25, -0.30, 0.9), Vector3(0.0, -1.0, -0.25))
	_close(side, 0.17, 0.15)

## The shoulder cloth: which way its three parts fall in front, and behind.
func _hang(front: Array, back: Array) -> void:
	for k in 3:
		for q: Array in [["cloth_f%d" % (k + 1), front[k], Vector3.BACK], ["cloth_b%d" % (k + 1), back[k], Vector3.FORWARD]]:
			_local[q[0]] = _s.get_bone_rest(_s.find_bone(q[0]))
			_aim(q[0], Vector3.DOWN, q[2], q[1], (q[2] as Vector3) + Vector3.UP * 0.8)
