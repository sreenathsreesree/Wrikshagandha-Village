extends Node3D
class_name VillageDog

## The village's dog, who belongs to nobody and so to everybody. He sleeps by the
## road, gets up, strolls a little and sits; when someone he can see comes near he
## barks once or twice, trots up with his tail going, sits down before them and
## looks up. Stroked (VillageDogCare), he leans into the hand, and afterwards keeps
## them company for a while before he goes home.
##
## Once he is a friend he also knows where something is going on, and runs ahead to
## show it: he waits when one is slow, barks, and sits down when one is there (lead_to).
##
## Like the cow he has no recorded clips: his body has a height and a slope, his
## feet have places on the ground, and the legs are worked out from those, so
## walking, sitting and lying flow into one another. Alive scenery: no collider,
## nothing counted, nothing saved.
##
## He only ever goes where his nose points (28 December 2026): he comes round in a
## curve, or on the spot with small steps, never like a turntable; he slows down
## before he stops, stops beside one and not against one, looks over his shoulder
## first and turns round only if there is a reason to stay looking.

enum Doing { LIES, STANDS, STROLLS, COMES, SITS, IS_STROKED, FOLLOWS, GOES_HOME, LEADS }

const AWAKE_WITHIN := 46.0
const SEES := 9.0
const GONE := 12.0
## Where he stops before someone, and where he sits to be stroked (m).
const STOPS_AT := 1.15
const STROKED_AT := 0.80
const WALK := 0.85
const TROT := 2.3
const RUN := 3.9
const KEEPS_COMPANY := 100.0
const FAR_FROM_HOME := 48.0
## Stroked, he has enough for this long (s).
const CONTENT_FOR := 90.0
const FOLLOWS_AT := 1.7
const BARKS_AGAIN := 45.0
## Showing the way: no farther ahead than this, called again so often, and given up beyond (m, s, m).
const AHEAD := 5.5
const CALLS := 7.0
const GIVES_UP := 26.0
const THERE := 4.5
const PATH_EVERY := 0.6
## How quickly he comes round (rad/s): on the spot, and in a curve; how he starts and stops (m/s2).
const TURNS := 2.7
const CURVES := 3.6
const STARTS := 2.8
const STOPS := 3.2
## With one he keeps to a side, a little behind (m). He goes on again once one is this far.
const BESIDE := Vector2(0.85, 0.75)
const GOES_AGAIN := 2.9
## His head goes round so far (rad); somebody beyond that for so long (s) is worth turning for.
const HEAD_ROUND := 1.25
const WORTH_TURNING := 1.2
## The body in each way of being: height, slope (degrees, + front up), fore feet
## ahead, hind feet ahead, how far the hind foot lies down (degrees), hind height.
const STANDING := [0.0, 0.0, 0.0, 0.0, 0.0]
const SITTING := [-0.105, 37.0, 0.045, 0.125, 76.0]
const LYING := [-0.268, 0.0, 0.165, 0.150, 82.0]

@export var bark_1: AudioStream
@export var bark_2: AudioStream
@export var whine: AudioStream
@export var pant: AudioStream

signal shows_the_way

var doing := Doing.LIES
var _goal := Vector3.INF
var _called := 0.0
var _shown := {}
var _skeleton: Skeleton3D
var _bones := {}
var _rest := {}
var _rng := RandomNumberGenerator.new()
var _player: VillagePlayer
var _care: Interactable
var _home: Vector3
var _clock := 0.0
var _wait := 6.0
var _barked := -BARKS_AGAIN
var _company := 0.0
var _content := 0.0
var _way := PackedVector3Array()
var _path_age := 99.0
var _pace := 0.0
var _speed := 0.0
var _aim := Vector3.ZERO
var _turning := 0.0
var _shuffle := 0.0
var _rests := false
var _waits_for_one := false
var _aside := 0.0
var _comes_round := false
var _side := 1.0
var _heel := 1.0
var _strolls_to := Vector3.ZERO
var _was_there := Vector3.INF
var _their_pace := 0.0
var _ground := NAN
var _steps_to_look := 0
var _gait := 0.0
var _stride := 0.0
var _body := LYING.duplicate()
var _body_goes := [0.0, 0.0, 0.0, 0.0, 0.0]
var _sleep := 1.0
var _look := Vector2.ZERO
var _curve := 0.0
var _wag := 0.0
var _glad := 0.0
var _joy := 0.0
var _ear := {"l": 0.0, "r": 0.0}
var _ear_wait := 1.0
var _mouth: AudioStreamPlayer3D
var _breath: AudioStreamPlayer3D

func _ready() -> void:
	_rng.seed = hash(name)
	_home = position
	_skeleton = find_child("Skeleton3D", true, false) as Skeleton3D
	for i in _skeleton.get_bone_count():
		_bones[_skeleton.get_bone_name(i)] = i
		_rest[_skeleton.get_bone_name(i)] = _skeleton.get_bone_global_rest(i).origin
	_mouth = _voice(null, 0.0)
	_breath = _voice(pant, -11.0)

func attend(player: VillagePlayer, care: Interactable) -> void:
	_player = player
	_care = care

func _voice(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.stream = stream
	v.volume_db = db
	v.unit_size = 5.0
	v.max_distance = 26.0
	v.position = Vector3(0, 0.55, 0.4)
	v.bus = BlockoutTuning.THINGS
	add_child(v)
	return v

func _says(stream: AudioStream) -> void:
	_mouth.stream = stream
	_mouth.pitch_scale = _rng.randf_range(0.95, 1.06)
	_mouth.play()

## Shows the way there (in the area), once for each thing; only from beside one, and not in the middle of something else.
func lead_to(there: Vector3, what: String) -> bool:
	if _shown.has(what) or not doing in [Doing.SITS, Doing.FOLLOWS] or _player == null or _player.get_animation_state() == Player.AnimState.SEATED:
		return false
	if _player.global_position.distance_to(global_position) > 5.0 or position.distance_to(there) < 9.0:
		return false
	_shown[what] = true
	_goal = there
	doing = Doing.LEADS
	_waits_for_one = false
	_path_age = 99.0
	_called = 0.0
	_says(bark_1)
	shows_the_way.emit()
	return true

func new_day() -> void:
	_shown.clear()

func can_be_stroked() -> bool:
	return doing != Doing.IS_STROKED and doing != Doing.LEADS and _sleep < 0.9 and _content <= 0.0

# ------------------------------------------------------------------ what he does
func _process(delta: float) -> void:
	var lens := get_viewport().get_camera_3d()
	if lens != null and lens.global_position.distance_to(global_position) > AWAKE_WITHIN and doing != Doing.FOLLOWS and doing != Doing.GOES_HOME:
		return
	_clock += delta
	_path_age += delta
	_live(delta)
	_find_footing(delta)
	_pose(delta)

func _live(delta: float) -> void:
	var to := _player.global_position - global_position if _player != null and _player.is_inside_tree() else Vector3(99, 0, 0)
	to.y = 0.0
	var away := to.length()
	var chosen := _care != null and _care.is_tap_selected()
	_wait -= delta
	_speed = 0.0                                         # how fast he would like to go, and which way
	_aim = Vector3.ZERO
	_mark_their_pace(delta)
	match doing:
		Doing.LIES, Doing.STANDS, Doing.STROLLS:
			if away < SEES and _wait < 30.0:
				if _clock - _barked > BARKS_AGAIN:
					_barked = _clock
					_says(bark_1 if _rng.randf() < 0.6 else bark_2)
				doing = Doing.COMES
				_path_age = 99.0
			elif doing == Doing.STROLLS:
				if _head_for(_strolls_to, 0.3, WALK):
					doing = Doing.STANDS
					_wait = _rng.randf_range(2.0, 5.0)
			elif _wait <= 0.0:
				if doing == Doing.LIES or _rng.randf() < 0.55:
					_strolls_to = _home + Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * _rng.randf_range(1.0, 3.6)
					_path_age = 99.0
					doing = Doing.STROLLS
				else:
					doing = Doing.LIES
					_wait = _rng.randf_range(14.0, 34.0)
		Doing.COMES:
			if away > GONE:
				doing = Doing.STANDS
				_wait = 3.0
			elif chosen or _head_for(_player.position, STOPS_AT, TROT if away > 2.6 else WALK * 1.3):
				doing = Doing.SITS
				_wait = 0.0
		Doing.SITS:
			_look_round_at(to, delta)
			if away > 3.4 and not chosen:
				doing = Doing.FOLLOWS if _company > 0.0 else Doing.COMES if away < SEES and _wait > -14.0 else Doing.GOES_HOME
				_rests = false
				_path_age = 99.0
			elif _wait < -26.0 and not chosen and _company <= 0.0:      # long enough: he lies down where he is
				doing = Doing.LIES
				_wait = 40.0
		Doing.IS_STROKED:
			_aim = to
			var off := absf(_angle_to(to))
			if away > STROKED_AT + 0.10 and off < 0.7:
				_speed = clampf((away - STROKED_AT) * 2.4, 0.15, 0.7)
			elif away > 0.2 and off < 0.7:
				position = position.lerp(_player.position - to.normalized() * STROKED_AT, 1.0 - exp(-2.6 * delta))
			if _wait <= 0.0:
				doing = Doing.SITS
				_company = KEEPS_COMPANY
				_content = CONTENT_FOR
		Doing.FOLLOWS:
			if _company <= 0.0 or position.distance_to(_home) > FAR_FROM_HOME * 1.6 or away > 22.0:
				_company = 0.0
				doing = Doing.GOES_HOME
				_path_age = 99.0
			elif _rests:
				_look_round_at(to, delta)
				if away > GOES_AGAIN:
					_rests = false
					_path_age = 99.0
				elif _wait < -2.6 and _is_still():
					doing = Doing.SITS
					_wait = 0.0
			else:
				var heel := _beside_them(to)
				var left := Vector2(heel.x - position.x, heel.z - position.z).length()
				if _head_for(heel, 0.40, clampf(left * 1.5 + _their_pace, WALK, RUN)) and _their_pace < 0.4:
					_rests = true
					_wait = 0.0
		Doing.LEADS:
			_called += delta
			_company = maxf(_company, 12.0)
			if away > GIVES_UP or not _goal.is_finite():
				doing = Doing.GOES_HOME
				_path_age = 99.0
			elif position.distance_to(_goal) < 2.2:
				_look_round_at(to, delta)
				if away < THERE and _is_still():
					doing = Doing.SITS
					_wait = 0.0
			elif _waits_for_one:                         # he looks back at the slow one, and only then turns round
				_look_round_at(to, delta)
				if away < AHEAD * 0.72:
					_waits_for_one = false
					_path_age = 99.0
				elif _called > CALLS:
					_called = 0.0
					_says(bark_1 if _rng.randf() < 0.5 else bark_2)
			elif away > AHEAD + 0.8:
				_waits_for_one = true
				_called = CALLS * 0.6
			else:
				_head_for(_goal, 1.6, clampf(TROT * 0.75 + (AHEAD - away) * 0.6, WALK * 1.2, RUN))
		Doing.GOES_HOME:
			if _head_for(_home, 0.5, TROT * 0.75):
				doing = Doing.STANDS
				_wait = 4.0
			elif away < 2.0 and _clock - _barked > BARKS_AGAIN:
				doing = Doing.COMES
	_move(delta)
	_company = maxf(0.0, _company - delta)
	_content = maxf(0.0, _content - delta)
	_joy = move_toward(_joy, 1.0 if doing == Doing.IS_STROKED else 0.55 if doing in [Doing.COMES, Doing.SITS, Doing.FOLLOWS, Doing.LEADS] else 0.0, delta * 1.6)
	_sleep = move_toward(_sleep, 1.0 if doing == Doing.LIES and _wait > 0.0 else 0.0, delta * (0.5 if doing == Doing.LIES else 2.2))
	var panting := _joy > 0.5 and (doing in [Doing.IS_STROKED, Doing.SITS])
	if panting and not _breath.playing:
		_breath.play()
	elif not panting and _breath.playing and _breath.get_playback_position() > 2.0:
		_breath.stop()

func _is_still() -> bool:
	return _pace < 0.06 and absf(_turning) < 0.25

## Someone kneels to stroke him, for so long (s).
func is_stroked_for(seconds: float) -> void:
	doing = Doing.IS_STROKED
	_wait = seconds
	await get_tree().create_timer(1.3).timeout
	_says(whine)

# ------------------------------------------------------------------ his way
func _find_way(there: Vector3) -> void:
	_path_age = 0.0
	var map := get_world_3d().navigation_map
	_way = NavigationServer3D.map_get_path(map, global_position, NavigationServer3D.map_get_closest_point(map, there), true)

## Along the path there, and slower towards its end; true once he is within `near`
## of it, or as near as there is a way.
func _head_for(there: Vector3, near: float, pace: float) -> bool:
	var left := Vector2(there.x - position.x, there.z - position.z).length()
	if left < near:
		return true
	if _path_age > PATH_EVERY or _way.is_empty():
		_find_way(there)
	if _way.is_empty():
		return true
	var on := _along(0.7 + _pace * 0.28)
	_aim = Vector3(on.x - position.x, 0.0, on.z - position.z)
	var last := _way[-1]
	var to_last := Vector2(last.x - position.x, last.z - position.z).length()
	if to_last < 0.18:
		return true
	_speed = minf(pace, sqrt(2.0 * STOPS * 0.8 * maxf(0.0, minf(left - near, to_last))) + 0.12)
	return false

## A point on the path so far ahead of where he is on it. What he has passed is let go
## of, so that nothing behind him ever calls him back.
func _along(ahead: float) -> Vector3:
	var here := Vector2(position.x, position.z)
	var best := INF
	var on := here
	var which := 0
	for i in _way.size() - 1:
		var a := Vector2(_way[i].x, _way[i].z)
		var b := Vector2(_way[i + 1].x, _way[i + 1].z)
		var q := Geometry2D.get_closest_point_to_segment(here, a, b)
		if q.distance_to(here) < best - 0.02:
			best = q.distance_to(here)
			on = q
			which = i
	for i in which:
		_way.remove_at(0)
	if _way.size() < 2:
		return _way[0]
	var at := on
	for i in range(1, _way.size()):
		var next := Vector2(_way[i].x, _way[i].z)
		var step := at.distance_to(next)
		if step >= ahead:
			at = at.lerp(next, ahead / maxf(step, 0.001))
			return Vector3(at.x, 0.0, at.y)
		ahead -= step
		at = next
	return _way[-1]

func _angle_to(way: Vector3) -> float:
	return wrapf(atan2(way.x, way.z) - rotation.y, -PI, PI) if way.length() > 0.05 else 0.0

## Turns towards where he wants to go as fast as a dog can, and goes where he looks.
func _move(delta: float) -> void:
	var off := _angle_to(_aim)
	var most := 3.6 if doing == Doing.IS_STROKED else lerpf(TURNS, CURVES, clampf(_pace / TROT, 0.0, 1.0))
	_turning = move_toward(_turning, clampf(off * 3.8, -most, most), delta * 14.0)
	rotation.y = wrapf(rotation.y + _turning * delta, -PI, PI)
	var up := 1.0 - smoothstep(4.0, 16.0, maxf(absf(float(_body[1])), -float(_body[0]) * 120.0))      # first he gets up
	var goal := _speed * clampf(1.25 - absf(off) * 0.85, 0.10, 1.0) * up
	_pace = move_toward(_pace, goal, delta * (STARTS if goal > _pace else STOPS))
	position += Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * _pace * delta

## Somebody he would like to look at: with the head alone as long as that will do.
func _look_round_at(to: Vector3, delta: float) -> void:
	var off := absf(_angle_to(to))
	_aside = _aside + delta if off > HEAD_ROUND else maxf(0.0, _aside - delta * 2.0)
	if _aside > WORTH_TURNING:
		_comes_round = true
	if _comes_round:
		_aim = to
		if off < 0.30:
			_comes_round = false
			_aside = 0.0

func _mark_their_pace(delta: float) -> void:
	if _player == null:
		return
	if _was_there.is_finite() and _was_there.distance_to(_player.position) < 2.0:
		_their_pace = lerpf(_their_pace, Vector2(_player.position.x - _was_there.x, _player.position.z - _was_there.z).length() / maxf(delta, 0.001), 1.0 - exp(-7.0 * delta))
	_was_there = _player.position

## His own place beside whoever he goes with: on the side he is on already.
func _beside_them(to: Vector3) -> Vector3:
	var ahead := -_player.visual.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var right := ahead.cross(Vector3.UP)
	var on := -to.dot(right)
	if absf(on) > 0.55:
		_heel = signf(on)
	return _player.position + right * _heel * BESIDE.x - ahead * BESIDE.y

## The ground, a floor or a step under him: asked a few times a second.
func _find_footing(delta: float) -> void:
	_steps_to_look -= 1
	if _steps_to_look <= 0:
		_steps_to_look = 5 if _pace > 0.05 else 30
		var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.75, global_position + Vector3.DOWN * 1.5, PhysicsLayers.WORLD)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			_ground = hit.position.y - (global_position.y - position.y)
	if not is_nan(_ground):
		position.y = lerpf(position.y, _ground, 1.0 - exp(-12.0 * delta))

# ------------------------------------------------------------------ his body
func _pose(delta: float) -> void:
	var seated := doing in [Doing.SITS, Doing.IS_STROKED] and _pace < 0.12 and not _comes_round and (absf(_turning) < 0.5 or float(_body[1]) > 20.0)
	var want: Array = LYING if doing == Doing.LIES and _pace < 0.1 else SITTING if seated else STANDING
	var quick := 5.2 if want == LYING else 7.4           # down and up without a jerk at either end
	for i in 5:
		_body_goes[i] += (quick * quick * (float(want[i]) - float(_body[i])) - 2.0 * quick * float(_body_goes[i])) * minf(delta, 0.04)
		_body[i] += float(_body_goes[i]) * minf(delta, 0.04)
	_stride = move_toward(_stride, clampf(_pace / 0.32, 0.0, 1.0), delta * 5.0)
	_shuffle = move_toward(_shuffle, clampf(absf(_turning) * 0.6 - 0.15, 0.0, 1.0) * (1.0 - _stride), delta * 6.0)
	var length := lerpf(0.17, 0.66, clampf(_pace / RUN, 0.0, 1.0))      # of one step (m): the feet hold the ground
	_gait = fmod(_gait + (_pace / (length * 2.0) + absf(_turning) * 0.55 * _shuffle) * delta, 1.0)
	var trots := smoothstep(1.1, 1.9, _pace)             # walking, one foot after another; trotting, two and two
	var breath := sin(_clock * (2.1 + 16.0 * smoothstep(0.5, 1.0, _joy) * (1.0 if _breath.playing else 0.0)))
	var bob := absf(sin(_gait * TAU)) * 0.016 * _stride
	var slope := deg_to_rad(_body[1]) - 0.03 * sin(_gait * TAU * 2.0) * _stride
	var drop := float(_body[0]) + bob
	var middle: Vector3 = _rest["body"]
	_skeleton.set_bone_pose_position(_bones["body"], middle + Vector3(0, drop, 0))
	_skeleton.set_bone_pose_scale(_bones["belly"], Vector3(1.0 + 0.022 * breath, 1.0 + 0.016 * breath, 1.0))
	_skeleton.set_bone_pose_scale(_bones["chest"], Vector3(1.0 + 0.010 * breath, 1.0, 1.0))
	var sway := 0.05 * _wag_now() * _glad
	_curve = lerpf(_curve, clampf(_turning * 0.085, -0.28, 0.28), 1.0 - exp(-8.0 * delta))
	_set_bone("body", -slope, -_curve * 0.35, sway * 0.5 - _curve * 0.35 * clampf(_pace, 0.0, 1.5))
	_set_bone("chest", 0.0, _curve, 0.0)                 # he bends into the way he turns
	for side: String in ["l", "r"]:
		var half := 0.0 if side == "l" else 0.5
		_fore(side, middle, slope, drop, _foot(_gait + half, length), sway)
		_hind(side, middle, slope, drop, _foot(_gait + half + lerpf(0.75, 0.5, trots), length), sway)
	_head_and_tail(slope, breath, delta)

## Where a foot is in its step: how far ahead, and how high (m).
func _foot(at: float, length: float) -> Vector2:
	var u := fposmod(at, 1.0)
	if u < 0.5:                                          # on the ground, going back under him
		return Vector2(lerpf(0.5, -0.5, u * 2.0) * length, 0.0) * _stride
	var f := (u - 0.5) * 2.0
	return Vector2(lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, f)) * length * _stride, sin(f * PI) * lerpf(0.045, 0.080, clampf(_pace / TROT, 0.0, 1.0)) * maxf(_stride, _shuffle))

## A point of the resting body, where the slope and height have taken it (z ahead, y up).
func _moved(point: Vector3, middle: Vector3, slope: float, drop: float) -> Vector2:
	var q := Vector2(point.z - middle.z, point.y - middle.y).rotated(slope)
	return Vector2(middle.z + q.x, middle.y + drop + q.y)

## Two bones from `from` to `to`, bent towards `bend` (+1 ahead, -1 back): how far
## each has turned from the way it rests, in the side view (+ front up).
func _two(from: Vector2, to: Vector2, a: Vector2, b: Vector2, bend: float) -> Vector2:
	var la := a.length()
	var lb := b.length()
	var way := to - from
	var d := clampf(way.length(), absf(la - lb) + 0.004, la + lb - 0.002)
	var c := clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0)
	var first := way.angle() + acos(c) * bend
	var knee := from + Vector2.from_angle(first) * la
	var second := (from + way.normalized() * d - knee).angle()
	return Vector2(wrapf(first - a.angle(), -PI, PI), wrapf(second - b.angle(), -PI, PI))

func _flat(from: String, to: String) -> Vector2:
	return Vector2(_rest[to].z - _rest[from].z, _rest[to].y - _rest[from].y)

func _fore(side: String, middle: Vector3, slope: float, drop: float, foot: Vector2, sway: float) -> void:
	var s := "_" + side
	var from := _moved(_rest["fore_1" + s], middle, slope, drop)
	var wrist: Vector3 = _rest["fore_3" + s]
	var lying := smoothstep(0.10, 0.165, float(_body[2]))
	var to := Vector2(wrist.z + float(_body[2]) + foot.x, wrist.y + foot.y - 0.030 * lying)
	var t := _two(from, to, _flat("fore_1" + s, "fore_2" + s), _flat("fore_2" + s, "fore_3" + s), -1.0)
	var paw := -foot.y * 9.0 + 0.9 * lying                # let hang while it is in the air; flat ahead when he lies
	_set_bone("fore_1" + s, -(t.x - slope), 0.0, -sway * 0.5)
	_set_bone("fore_2" + s, -(t.y - t.x), 0.0, 0.0)
	_set_bone("fore_3" + s, -(paw - t.y), 0.0, 0.0)

func _hind(side: String, middle: Vector3, slope: float, drop: float, foot: Vector2, sway: float) -> void:
	var s := "_" + side
	var from := _moved(_rest["hind_1" + s], middle, slope, drop)
	var paw: Vector3 = _rest["hind_4" + s]
	var laid := deg_to_rad(float(_body[4])) - foot.y * 5.0
	var to := Vector2(paw.z + float(_body[3]) + foot.x, paw.y + foot.y - 0.016 * smoothstep(0.0, 1.2, laid))
	var hock := to - _flat("hind_3" + s, "hind_4" + s).rotated(laid)
	var t := _two(from, hock, _flat("hind_1" + s, "hind_2" + s), _flat("hind_2" + s, "hind_3" + s), 1.0)
	_set_bone("hind_1" + s, -(t.x - slope), 0.0, -sway * 0.5 + (0.12 if side == "l" else -0.12) * smoothstep(0.6, 1.3, laid))
	_set_bone("hind_2" + s, -(t.y - t.x), 0.0, 0.0)
	_set_bone("hind_3" + s, -(laid - t.y), 0.0, 0.0)
	_set_bone("hind_4" + s, laid - foot.y * 6.0, 0.0, 0.0)

func _wag_now() -> float:
	return sin(_wag)

func _head_and_tail(slope: float, breath: float, delta: float) -> void:
	_glad = move_toward(_glad, _joy, delta * 1.5)
	_wag += delta * lerpf(3.0, 17.0, _glad)
	# towards the face of whoever is near, else about him; asleep his chin is on his paws
	var aim := Vector2(0.35 * sin(_clock * 0.31) + 0.2 * sin(_clock * 0.83), 0.05 * sin(_clock * 0.5))
	if _player != null and doing != Doing.LIES and doing != Doing.STROLLS and doing != Doing.GOES_HOME:
		var to := to_local(_player.global_position + Vector3.UP * (0.95 if doing == Doing.IS_STROKED else 1.5)) - Vector3(0, 0.62, 0.25)
		if absf(to.x) > 0.3 or to.z > 0.0:
			_side = signf(to.x) if absf(to.x) > 0.05 else _side
		var round_ := absf(atan2(to.x, to.z))            # over the shoulder he is on already, not across his back
		aim = Vector2(_side * minf(round_, HEAD_ROUND), clampf(atan2(to.y, maxf(0.6, Vector2(to.x, to.z).length())), -0.3, 0.62) * (1.0 - 0.6 * smoothstep(1.0, 2.0, round_)))
		if _pace > 0.35:                                 # on his way he looks where he goes, and now and then at one
			var there := _angle_to(_aim)
			var glance := smoothstep(0.55, 0.9, sin(_clock * 0.9)) if round_ < 1.4 else 0.0
			aim = Vector2(clampf(there * 0.8, -0.8, 0.8), 0.05).lerp(aim, glance)
	_look = _look.lerp(aim * (1.0 - _sleep), 1.0 - exp(-4.2 * delta))
	var pleased := smoothstep(0.6, 1.0, _joy)
	var nose := slope - _look.y + 0.10 * pleased * sin(_clock * 2.6) - 0.05 * pleased      # nods against the slope of the body, up to the face
	var low := _sleep * 0.62
	_set_bone("neck_1", nose * 0.30 + low * 0.95 + 0.10 * _stride * sin(_gait * TAU * 2.0) * 0.3, _look.x * 0.32, 0.0)
	_set_bone("neck_2", nose * 0.30 + low * 0.55, _look.x * 0.32, 0.0)
	_set_bone("head", nose * 0.40 - low * 1.15 + 0.012 * breath, _look.x * 0.36 + 0.10 * pleased * sin(_clock * 1.7), 0.16 * sin(_clock * 0.9) * (0.4 + _glad) + 0.10 * pleased)
	var open := 0.0
	if _mouth.playing and _mouth.stream != whine:
		open = 0.42 * maxf(0.0, sin(minf(_mouth.get_playback_position() * 9.0, 9.0)))
	elif _breath.playing:
		open = 0.17 + 0.05 * breath
	_set_bone("jaw", open, 0.0, 0.0)
	_ear_wait -= delta
	if _ear_wait <= 0.0:
		_ear_wait = _rng.randf_range(1.0, 5.0)
		_ear["l" if _rng.randf() < 0.5 else "r"] = 1.0
	for side: String in _ear:
		_ear[side] = maxf(0.0, _ear[side] - delta * 3.2)
		var sign_ := 1.0 if side == "l" else -1.0
		_set_bone("ear_" + side, -0.55 * pleased - 0.10 * _sleep, sign_ * 0.30 * sin(_ear[side] * PI * 3.0) * _ear[side], sign_ * -(0.10 + 0.35 * pleased + 0.10 * _sleep))
	var wag := sin(_wag) * lerpf(0.05, 0.62, _glad) * (1.0 - 0.8 * _sleep)
	var droop := 0.95 * _sleep
	_set_bone("tail_1", -droop * 1.1 - slope * 0.35, wag * 0.35, wag * 0.75)
	_set_bone("tail_2", -droop * 0.6, sin(_wag - 0.7) * 0.25 * _glad, sin(_wag - 0.7) * lerpf(0.04, 0.42, _glad))
	_set_bone("tail_3", -droop * 0.4, 0.0, sin(_wag - 1.3) * lerpf(0.04, 0.38, _glad))

## About his own axes (rad): + nods down, + turns to his left, + tips.
func _set_bone(bone: String, nod: float, turn: float, tip: float) -> void:
	_skeleton.set_bone_pose_rotation(_bones[bone], Quaternion.from_euler(Vector3(nod, turn, tip)))
