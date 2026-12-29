extends Node3D
class_name VillageCow

## A cow of the goshala. She is moved joint by joint here, not by a recorded
## clip, so no two moments repeat: she breathes, chews the cud, flicks an ear or
## the tail at a fly, shifts her weight, turns to look at whoever comes near,
## lowers her head to the manger when there is grass, and leans into a stroke.
## Alive scenery: no collider, nothing counted, nothing saved.

signal finished_eating

@export var coat: Material
## Bigger head and no horns for a calf.
@export var calf: bool = false
@export var chewing: AudioStream
@export var bell: AudioStream

const SEES := 6.5
const AWAKE_WITHIN := 34.0
const EATS_FOR := 15.0
const ENJOYS_FOR := 4.0
## Joint angles (degrees) that bring the muzzle down into the manger.
const DOWN := {"neck_1": 56.0, "neck_2": 8.0, "head": -30.0}

## She stands there to be dressed (VillageMomentCows): that comes before stroking her.
var is_waiting_for_finery := false
var _skeleton: Skeleton3D
var _bones := {}
var _rng := RandomNumberGenerator.new()
var _player: Node3D
var _clock := 0.0
var _down := 0.0
var _look := 0.0
var _lift := 0.0
var _pleased := 0.0
var _chew := 0.0
var _eating := 0.0
var _enjoying := 0.0
var _grass: Node3D
var _ear := {"l": 0.0, "r": 0.0}
var _ear_wait := 1.0
var _swish := 0.0
var _swish_wait := 2.0
var _stamp := 0.0
var _stamp_leg := "l"
var _stamp_wait := 9.0
var _glance := 0.0
var _glance_goal := 0.0
var _glance_wait := 3.0
var _munch: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D

func _ready() -> void:
	_rng.seed = hash(name)
	_clock = _rng.randf_range(0.0, 40.0)
	_skeleton = find_child("Skeleton3D", true, false) as Skeleton3D
	for i in _skeleton.get_bone_count():
		_bones[_skeleton.get_bone_name(i)] = i
	(_skeleton.get_node("Body") as MeshInstance3D).set_surface_override_material(0, coat)
	if calf:
		_skeleton.set_bone_pose_scale(_bones["head"], Vector3.ONE * 1.18)
		for s in ["l", "r"]:
			_skeleton.set_bone_pose_scale(_bones["horn_" + s], Vector3.ONE * 0.22)
			_skeleton.set_bone_pose_scale(_bones["ear_" + s], Vector3.ONE * 1.15)
	_munch = _voice(chewing, -9.0)
	_bell = _voice(bell, -13.0)

func _voice(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.stream = stream
	v.volume_db = db
	v.unit_size = 3.0
	v.max_distance = 14.0
	v.position = Vector3(0, 1.1, 1.2)
	add_child(v)
	return v

func is_eating() -> bool:
	return _eating > 0.0

## Grass was put in the manger before her; it dwindles as she eats.
func eat(grass: Node3D) -> void:
	_grass = grass
	_eating = EATS_FOR
	_enjoying = 0.0

func enjoy() -> void:
	_enjoying = ENJOYS_FOR
	_ring()

func _ring() -> void:
	_bell.pitch_scale = _rng.randf_range(0.94, 1.06) * (1.25 if calf else 1.0)
	_bell.play()

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(global_position) > AWAKE_WITHIN:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(InputManager.PLAYER_GROUP) as Node3D
	_clock += delta
	_feel(delta)
	_pose()

## What she is doing, eased from one thing to the next.
func _feel(delta: float) -> void:
	var munching := false
	if _eating > 0.0:
		_eating -= delta
		munching = _down > 0.85
		if is_instance_valid(_grass):
			_grass.scale = Vector3.ONE * clampf(_eating / EATS_FOR * 1.15, 0.05, 1.0)
		if _eating <= 0.0:
			if is_instance_valid(_grass):
				_grass.queue_free()
			_ring()
			finished_eating.emit()
	_enjoying = maxf(0.0, _enjoying - delta)
	# she comes down to eat, lifting her head a moment now and then
	var up_a_moment := _eating > 1.5 and fmod(_eating, 6.2) < 1.3
	_down = move_toward(_down, 1.0 if _eating > 0.0 and not up_a_moment else 0.0, delta * 0.95)
	_pleased = move_toward(_pleased, 1.0 if _enjoying > 0.0 else 0.0, delta * 1.4)
	if munching != _munch.playing:
		_munch.playing = munching
	_chew += delta * (8.6 if _eating > 0.0 else 6.4)
	# turning to whoever is near
	var want := _glance
	var near := false
	if _player != null and _player.is_inside_tree():
		var to := to_local(_player.global_position)
		if Vector2(to.x, to.z).length() < SEES / scale.x and to.z > -0.2:
			want = clampf(rad_to_deg(atan2(to.x, to.z - 0.7)), -46.0, 46.0)
			near = true
	_look = lerpf(_look, want * (1.0 - _down), 1.0 - exp(-2.6 * delta))
	_lift = lerpf(_lift, 1.0 if near else 0.0, 1.0 - exp(-2.0 * delta))
	_glance_wait -= delta
	if _glance_wait <= 0.0:
		_glance_wait = _rng.randf_range(3.0, 8.0)
		_glance_goal = _rng.randf_range(-16.0, 16.0)
	_glance = lerpf(_glance, _glance_goal, 1.0 - exp(-1.2 * delta))
	# flies: an ear, the tail, a hoof
	_ear_wait -= delta
	if _ear_wait <= 0.0:
		_ear_wait = _rng.randf_range(0.7, 4.0)
		_ear["l" if _rng.randf() < 0.5 else "r"] = 1.0
	for s: String in _ear:
		_ear[s] = maxf(0.0, _ear[s] - delta * 2.6)
	_swish_wait -= delta
	if _swish_wait <= 0.0:
		_swish_wait = _rng.randf_range(2.5, 7.0)
		_swish = 1.0
	_swish = maxf(0.0, _swish - delta * 0.42)
	_stamp_wait -= delta
	if _stamp_wait <= 0.0:
		_stamp_wait = _rng.randf_range(9.0, 24.0)
		_stamp = 1.0
		_stamp_leg = "l" if _rng.randf() < 0.5 else "r"
	_stamp = maxf(0.0, _stamp - delta * 1.1)

func _pose() -> void:
	var breath := sin(_clock * 1.55)
	var k := smoothstep(0.0, 1.0, _down)
	var tug := sin(_clock * 3.1) * maxf(0.0, sin(_clock * 0.9)) * k
	var drowse := (1.0 - k) * (1.0 - _lift) * 7.0
	_skeleton.set_bone_pose_scale(_bones["belly"], Vector3(1.0 + 0.020 * breath, 1.0 + 0.012 * breath, 1.0))
	var lean := 0.9 * sin(_clock * 0.23) + 0.5 * sin(_clock * 0.61)
	_turn("body", 0.0, 0.0, lean)
	for s in ["l", "r"]:
		_turn("fore_1_" + s, 0.0, 0.0, -lean)
		_turn("hind_1_" + s, 0.0, 0.0, -lean)
		_turn("fore_2_" + s, 0.0, 0.0, 0.0)
	var up := sin(minf(1.0, _stamp) * PI)
	_turn("fore_1_" + _stamp_leg, -13.0 * up, 0.0, -lean)
	_turn("fore_2_" + _stamp_leg, 38.0 * up, 0.0, 0.0)
	var pleased := smoothstep(0.0, 1.0, _pleased)
	_turn("neck_1", DOWN["neck_1"] * k + drowse + 1.2 * breath + 10.0 * pleased - 3.0 * _lift + 1.5 * tug, _look * 0.34, 0.0)
	_turn("neck_2", DOWN["neck_2"] * k + drowse * 0.5 + 4.0 * pleased, _look * 0.30, 0.0)
	_turn("head", DOWN["head"] * k + 1.5 * sin(_clock * 0.7) - 6.0 * pleased + 5.0 * tug, _look * 0.34 + 5.0 * sin(_clock * 1.9) * pleased, 9.0 * pleased * sin(_clock * 1.3))
	# the jaw goes round, not just up and down; she rests between mouthfuls
	var busy := 1.0 if _eating > 0.0 else smoothstep(-0.35, 0.1, sin(_clock * 0.31))
	_turn("jaw", (4.0 + 4.0 * sin(_chew)) * busy, 4.5 * cos(_chew) * busy, 0.0)
	for s: String in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var flick: float = sin(_ear[s] * PI * 4.0) * _ear[s]
		_turn("ear_" + s, 0.0, sg * (14.0 * pleased - 10.0 * _lift) + sg * 24.0 * flick, sg * (-8.0 - 6.0 * pleased + 3.0 * sin(_clock * 0.8 + sg)) + 16.0 * flick)
	var sway := 5.0 * sin(_clock * 0.9) + 44.0 * sin(_clock * 5.2) * _swish
	_turn("tail_1", -6.0 * _swish, 0.0, sway * 0.55)
	_turn("tail_2", 0.0, 0.0, (4.0 * sin(_clock * 0.9 - 0.6) + 40.0 * sin(_clock * 5.2 - 0.7) * _swish) * 0.7)
	_turn("tail_3", 0.0, 0.0, (4.0 * sin(_clock * 0.9 - 1.1) + 40.0 * sin(_clock * 5.2 - 1.3) * _swish) * 0.7)
	_turn("tuft", 0.0, 0.0, 30.0 * sin(_clock * 5.2 - 1.9) * _swish)
	_turn("garland", -0.35 * DOWN["neck_1"] * k + 1.5 * sin(_clock * 1.4), 0.0, 1.0 * sin(_clock * 1.1))
	_turn("bell", -0.6 * DOWN["neck_1"] * k + 3.0 * sin(_clock * 2.2) + 8.0 * tug, 0.0, 3.0 * sin(_clock * 1.7) + 6.0 * lean * 0.3)

## Degrees about her own axes: + nods down, + turns to her left, + tips.
func _turn(bone: String, nod: float, turn: float, tip: float) -> void:
	_skeleton.set_bone_pose_rotation(_bones[bone], Quaternion.from_euler(Vector3(deg_to_rad(nod), deg_to_rad(turn), deg_to_rad(tip))))
