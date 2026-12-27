extends Node3D
class_name VillageDog

## The village's dog, who belongs to nobody and so to everybody. He sleeps by the
## road, gets up, strolls a little and sits; when someone he can see comes near he
## barks once or twice, trots up with his tail going, sits down before them and
## looks up. Stroked (VillageDogCare), he leans into the hand, and afterwards keeps
## them company for a while before he goes home.
##
## Like the cow he has no recorded clips: his body has a height and a slope, his
## feet have places on the ground, and the legs are worked out from those, so
## walking, sitting and lying flow into one another. Alive scenery: no collider,
## nothing counted, nothing saved.

enum Doing { LIES, STANDS, STROLLS, COMES, SITS, IS_STROKED, FOLLOWS, GOES_HOME }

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
const PATH_EVERY := 0.6
## The body in each way of being: height, slope (degrees, + front up), fore feet
## ahead, hind feet ahead, how far the hind foot lies down (degrees), hind height.
const STANDING := [0.0, 0.0, 0.0, 0.0, 0.0]
const SITTING := [-0.105, 37.0, 0.045, 0.125, 76.0]
const LYING := [-0.268, 0.0, 0.165, 0.150, 82.0]

@export var bark_1: AudioStream
@export var bark_2: AudioStream
@export var whine: AudioStream
@export var pant: AudioStream

var doing := Doing.LIES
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
var _ground := NAN
var _steps_to_look := 0
var _gait := 0.0
var _stride := 0.0
var _body := LYING.duplicate()
var _sleep := 1.0
var _look := Vector2.ZERO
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

func can_be_stroked() -> bool:
	return doing != Doing.IS_STROKED and _sleep < 0.9 and _content <= 0.0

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
	var goal := 0.0                                      # how fast he would like to go
	match doing:
		Doing.LIES, Doing.STANDS, Doing.STROLLS:
			if away < SEES and _wait < 30.0:
				if _clock - _barked > BARKS_AGAIN:
					_barked = _clock
					_says(bark_1 if _rng.randf() < 0.6 else bark_2)
				doing = Doing.COMES
				_path_age = 99.0
			elif doing == Doing.STROLLS:
				goal = WALK
				if _walk_to(_way[-1] if not _way.is_empty() else position, 0.25, goal, delta):
					doing = Doing.STANDS
					_wait = _rng.randf_range(2.0, 5.0)
			elif _wait <= 0.0:
				if doing == Doing.LIES or _rng.randf() < 0.55:
					var there := _home + Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * _rng.randf_range(1.0, 3.6)
					_find_way(there)
					doing = Doing.STROLLS
				else:
					doing = Doing.LIES
					_wait = _rng.randf_range(14.0, 34.0)
		Doing.COMES:
			goal = TROT if away > 2.6 else WALK * 1.2
			if away > GONE:
				doing = Doing.STANDS
				_wait = 3.0
			elif chosen or away < STOPS_AT + 0.15 or _walk_to(_player.position, STOPS_AT, goal, delta):
				doing = Doing.SITS
				_wait = 0.0
		Doing.SITS:
			_turn_to(to, delta)
			if away > 3.4 and not chosen:
				doing = Doing.FOLLOWS if _company > 0.0 else Doing.COMES if away < SEES and _wait > -14.0 else Doing.GOES_HOME
			elif _wait < -26.0 and not chosen and _company <= 0.0:      # long enough: he lies down where he is
				doing = Doing.LIES
				_wait = 40.0
		Doing.IS_STROKED:
			_turn_to(to, delta)
			position = position.lerp(_player.position - to.normalized() * STROKED_AT, 1.0 - exp(-5.0 * delta)) if away > 0.2 else position
			if _wait <= 0.0:
				doing = Doing.SITS
				_company = KEEPS_COMPANY
				_content = CONTENT_FOR
		Doing.FOLLOWS:
			goal = clampf((away - FOLLOWS_AT) * 1.9, 0.0, RUN)
			if _company <= 0.0 or position.distance_to(_home) > FAR_FROM_HOME or away > 22.0:
				_company = 0.0
				doing = Doing.GOES_HOME
				_path_age = 99.0
			elif away < FOLLOWS_AT + 0.35:
				_turn_to(to, delta)
				goal = 0.0
				if _pace < 0.1 and _wait < -2.5:
					doing = Doing.SITS
					_wait = 0.0
			else:
				_wait = 0.0
				_walk_to(_player.position, FOLLOWS_AT, goal, delta)
		Doing.GOES_HOME:
			goal = TROT * 0.75
			if _walk_to(_home, 0.4, goal, delta):
				doing = Doing.STANDS
				_wait = 4.0
			elif away < 2.0 and _clock - _barked > BARKS_AGAIN:
				doing = Doing.COMES
	if doing in [Doing.LIES, Doing.STANDS, Doing.SITS, Doing.IS_STROKED]:
		goal = 0.0
	_company = maxf(0.0, _company - delta)
	_content = maxf(0.0, _content - delta)
	_pace = move_toward(_pace, goal, delta * 4.5)
	_joy = move_toward(_joy, 1.0 if doing == Doing.IS_STROKED else 0.55 if doing in [Doing.COMES, Doing.SITS, Doing.FOLLOWS] else 0.0, delta * 1.6)
	_sleep = move_toward(_sleep, 1.0 if doing == Doing.LIES and _wait > 0.0 else 0.0, delta * (0.5 if doing == Doing.LIES else 2.2))
	var panting := _joy > 0.5 and (doing in [Doing.IS_STROKED, Doing.SITS])
	if panting and not _breath.playing:
		_breath.play()
	elif not panting and _breath.playing and _breath.get_playback_position() > 2.0:
		_breath.stop()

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

## A step nearer to there (in the area); true once he is within `near` of it.
func _walk_to(there: Vector3, near: float, pace: float, delta: float) -> bool:
	if Vector2(there.x - position.x, there.z - position.z).length() < near:
		return true
	if _path_age > PATH_EVERY:
		_find_way(there)
	while _way.size() > 1 and Vector2(_way[0].x - position.x, _way[0].z - position.z).length() < 0.15:
		_way.remove_at(0)
	if _way.is_empty():
		return true
	var to := _way[0] - position
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() < 0.08:
		return true
	_turn_to(flat, delta)
	var step := minf(minf(_pace, pace) * delta, flat.length())
	position += flat.normalized() * step
	return false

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

func _turn_to(way: Vector3, delta: float) -> void:
	if way.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), 1.0 - exp(-6.0 * delta))

# ------------------------------------------------------------------ his body
func _pose(delta: float) -> void:
	var seated := doing in [Doing.SITS, Doing.IS_STROKED] and _pace < 0.15
	var want: Array = LYING if doing == Doing.LIES and _pace < 0.1 else SITTING if seated else STANDING
	for i in 5:
		_body[i] = lerpf(_body[i], want[i], 1.0 - exp(-(4.6 if want != LYING else 2.6) * delta))
	_stride = move_toward(_stride, clampf(_pace / 1.5, 0.0, 1.0), delta * 3.0)
	var length := lerpf(0.26, 0.62, clampf(_pace / RUN, 0.0, 1.0))      # of one step (m): the feet hold the ground
	_gait = fmod(_gait + _pace * delta / (length * 2.0), 1.0)
	var breath := sin(_clock * (2.1 + 16.0 * smoothstep(0.5, 1.0, _joy) * (1.0 if _breath.playing else 0.0)))
	var bob := absf(sin(_gait * TAU)) * 0.016 * _stride
	var slope := deg_to_rad(_body[1]) - 0.03 * sin(_gait * TAU * 2.0) * _stride
	var drop := float(_body[0]) + bob
	var middle: Vector3 = _rest["body"]
	_skeleton.set_bone_pose_position(_bones["body"], middle + Vector3(0, drop, 0))
	_skeleton.set_bone_pose_scale(_bones["belly"], Vector3(1.0 + 0.022 * breath, 1.0 + 0.016 * breath, 1.0))
	_skeleton.set_bone_pose_scale(_bones["chest"], Vector3(1.0 + 0.010 * breath, 1.0, 1.0))
	var sway := 0.05 * _wag_now() * _glad
	_set_bone("body", -slope, 0.0, sway * 0.5)
	for side: String in ["l", "r"]:
		var half := 0.0 if side == "l" else 0.5
		_fore(side, middle, slope, drop, _foot(_gait + half, length), sway)
		_hind(side, middle, slope, drop, _foot(_gait + half + 0.5, length), sway)
	_head_and_tail(slope, breath, delta)

## Where a foot is in its step: how far ahead, and how high (m).
func _foot(at: float, length: float) -> Vector2:
	var u := fposmod(at, 1.0)
	if u < 0.5:                                          # on the ground, going back under him
		return Vector2(lerpf(0.5, -0.5, u * 2.0) * length, 0.0) * _stride
	var f := (u - 0.5) * 2.0
	return Vector2(lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, f)) * length, sin(f * PI) * 0.075) * _stride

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
		if to.z > -0.6:
			aim = Vector2(clampf(atan2(to.x, to.z), -0.95, 0.95), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.3, 0.62))
	_look = _look.lerp(aim * (1.0 - _sleep), 1.0 - exp(-4.0 * delta))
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
