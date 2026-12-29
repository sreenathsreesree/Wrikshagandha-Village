extends Node3D
class_name VillagePerson

## One of the village's people: goes round their own places by day, waiting a
## while at each; towards evening they come, one by one, to the great tree, sit
## down where they always sit, and listen to the Banyan Keeper until it is late
## (founder, 27 December 2026). Whoever passes near is looked at. Some of them wait
## for one at their own work for a while and say a few words (VillageFriend). Later
## in the evening everybody goes down to the lake (VillageLamps). Their bodies are temporary (tools/art/village/villagers).

## Places to go round, in the area: x, z, and how long to stay (s).
@export var stops: PackedVector3Array = PackedVector3Array()
@export var pace: float = 1.05
## Where they sit in the evening: a point on what is sat on, and the way they look.
@export var evening_place: Transform3D
## On the ground cross-legged, else on something of a seat's height.
@export var on_the_ground: bool = false
@export var model: Node3D
@export var clips: AnimationLibrary
@export var child: bool = false
## Their skin and clothes, one for each part of the body's shape.
@export var wears: Array[Material] = []
## Their house: before its steps, and at its door (in the area); INF for none.
@export var home_front: Vector3 = Vector3.INF
@export var home_door: Vector3 = Vector3.INF

## They come between these hours, each a little apart, and go home after the last.
const COMES_WITHIN := 1.0
## From this hour on (later on a festival evening, when there is more to do first).
static var sits_from := 16.9
const LEAVES := 19.5
## The clock was put to another time: they are where they belong at once.
const JUMP := 0.4
const WALK_CLIP := 1.30
## The running clip's own speed (m/s), for the full-size body.
const RUN_CLIP := 3.45
const RUNS_AT := 3.1
const SEAT_IN_CLIP := 0.46
const NEAR := 3.4
const AWAKE_WITHIN := 62.0
const PATH_EVERY := 4.0
## So far (m) they leave the paths to stand where they were asked to: into the water of a field, to the edge of the lake.
const OFF_THE_PATHS := 5.0

enum Doing { WAITS, GOES, COMES_TO_SIT, SITS }

var _doing := Doing.WAITS
var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _neck := -1
var _head := -1
var _rng := RandomNumberGenerator.new()
var _next := 0
var _wait := 0.0
var _way := PackedVector3Array()
var _path_age := 0.0
var _ground := NAN
var _look_down := 0
var _hour := -1.0
var _mine := 0.0
var _yaw := 0.0
var _faces := 0.0
var _player: Node3D
var _elder: VillageElder
var _owed := 0.0
var _tick := 0
var _size := 1.0
## Somewhere they were asked to be, and which way to look there (VillageFriend, VillageLamps).
var _asked_to := Vector3.INF
## Everybody is going, and nobody wants to be the last.
var in_a_hurry := false
## Running, not walking.
var runs := false
var _looks := Vector3.ZERO
var _stands_there := false
var _off_the_paths := false
var _hands := [-1, -1]
## A light in both palms, on the way and standing.
var carries_a_lamp := false
## Another way of standing or walking for a while (a clip's name), for whoever asks it of them.
var stands_as := &""
var walks_as := &""
## Busy with a moment of the day (VillageFestival): nobody else calls them away.
var taken := false
## Led step by step by whoever has them dance or serve: where they are is not their own affair.
var led := false
## They look where they were asked to, whoever comes near.
var keeps_looking := false
var _homeward := 0                                       # 1 on the way, 2 up to the door, 3 inside
var _act := &""
var _act_left := 0.0
var voice: VillageVoice

func _ready() -> void:
	_rng.seed = hash(name)
	_mine = _rng.randf()
	_wait = _rng.randf_range(0.5, 6.0)
	_next = _rng.randi_range(0, maxi(0, stops.size() - 1))
	_size = model.scale.x
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var body := _skeleton.get_node(^"Body") as MeshInstance3D
	for i in wears.size():
		body.set_surface_override_material(i, wears[i])
	_neck = _skeleton.find_bone("neck_01")
	_head = _skeleton.find_bone("Head")
	_hands = [_skeleton.find_bone("middle_01_l"), _skeleton.find_bone("middle_01_r")]
	if child:
		_skeleton.set_bone_pose_scale(_head, Vector3.ONE * 1.26)
	_animation = AnimationPlayer.new()
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	model.add_child(_animation)
	_animation.root_node = NodePath("..")
	_animation.add_animation_library("", clips)
	_animation.play("idle")
	_animation.seek(_rng.randf() * 3.0, true)
	_faces = rotation.y

## Sitting somewhere, wherever it is: they speak without getting up for it.
func is_down() -> bool:
	return _doing == Doing.SITS or stands_as in [&"ground", &"eat", &"hide"]

func is_sitting() -> bool:
	return _doing == Doing.SITS

## Go there (a place in the area) and wait, looking that way; INF lets them go again.
func be_at(place: Vector3, looks: Vector3 = Vector3.ZERO) -> void:
	if place.is_finite() and _asked_to.is_finite() and place.distance_to(_asked_to) < 0.02:
		_looks = looks
		return
	var a_step := _stands_there and place.is_finite() and Vector2(place.x - position.x, place.z - position.z).length() < 1.3
	_asked_to = place
	_looks = looks
	if not place.is_finite() and _doing in [Doing.SITS, Doing.COMES_TO_SIT]:
		return                                           # already where the evening has them
	if a_step:                                           # a step to the side or back: no need to turn round for it
		return
	_stands_there = false
	_off_the_paths = false
	_path_age = 99.0
	if not place.is_finite():
		_doing = Doing.WAITS
		_wait = 2.0

## At once, for when the clock was put on.
func put_at(place: Vector3, looks: Vector3) -> void:
	be_at(place, looks)
	_ground = NAN
	position = Vector3(place.x, place.y + 0.3, place.z)
	_faces = atan2(looks.x, looks.z)
	rotation.y = _faces

func has_come() -> bool:
	return _stands_there

## Between the two palms, in the world: a small lamp is carried there (VillageLamps).
func palms() -> Vector3:
	return _skeleton.global_transform * ((_skeleton.get_bone_global_pose(_hands[0]).origin + _skeleton.get_bone_global_pose(_hands[1]).origin) * 0.5) + Vector3.UP * 0.035

## The hand a string is held in, in the world.
func right_hand() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_hands[1]).origin

## Home for the night: along the lanes, up to the door, and in.
func go_home() -> void:
	if _homeward > 0 or not home_front.is_finite():
		return
	_homeward = 1
	stands_as = &""
	var in_ := home_door - home_front
	be_at(home_front, Vector3(in_.x, 0, in_.z))

## At once, for when the clock was put on or one comes back late.
func be_inside() -> void:
	if home_front.is_finite():
		_homeward = 3
		visible = false
		carries_a_lamp = false
		_asked_to = Vector3.INF
		position = home_door

func is_home() -> bool:
	return _homeward == 3

## A new morning: out of the door and to the day's own places.
func come_out() -> void:
	if _homeward == 0:
		return
	if _homeward == 3:
		position = home_front
		_ground = NAN
	_homeward = 0
	visible = true
	carries_a_lamp = false
	in_a_hurry = false
	_doing = Doing.WAITS
	_wait = _rng.randf_range(0.5, 5.0)
	be_at(Vector3.INF)

func _homewards() -> void:
	if _homeward == 1 and _stands_there:
		_homeward = 2
		be_at(home_door, home_door - home_front)
		_off_the_paths = true
		_stands_there = false
	elif _homeward == 2 and (_stands_there or Vector2(home_door.x - position.x, home_door.z - position.z).length() < 0.35):
		be_inside()

## Does something with the body for so long (s): "greet", "talk", "plant", "offer".
func act(clip: StringName, seconds: float) -> void:
	_act = clip
	_act_left = seconds
	_play(clip, 0.25)

## Says it aloud, with the hands; how long it takes (s).
func says(words: String) -> float:
	if voice == null:
		voice = VillageVoice.of(String(name).to_lower(), 1.5 * _size)
		add_child(voice)
	var takes := voice.say(words)
	if takes <= 0.0:
		takes = 1.5 + words.length() * 0.055
	if _animation.has_animation(&"talk") and not is_down():
		act(&"talk", takes)
	return takes

func _process(delta: float) -> void:
	if _homeward == 3:
		return
	if _homeward > 0:
		_homewards()
	var lens := get_viewport().get_camera_3d()
	var far := lens.global_position.distance_to(global_position) if lens != null else 0.0
	_live(delta)
	# farther off they are drawn moving a little less often
	_owed += delta
	_tick += 1
	if far > AWAKE_WITHIN or _tick % (1 if far < 14.0 else 2 if far < 28.0 else 4) != 0:
		return
	_animation.advance(_owed)
	if child:
		_skeleton.set_bone_pose_scale(_head, Vector3.ONE * 1.26)
	_look(_owed)
	_owed = 0.0

func _live(delta: float) -> void:
	var hour := TimePreview.presented(WorldClock.get_fraction()) * 24.0
	var comes := sits_from + (COMES_WITHIN if sits_from < 18.0 else 0.06) * _mine
	var evening := hour >= comes and hour < LEAVES + 0.05 * _mine
	if _hour < 0.0 or absf(hour - _hour) > JUMP:
		_put_where_i_belong(evening)
	_hour = hour
	_path_age += delta
	if led:
		_find_footing(delta)
		_beat(delta)
		return
	if taken and _doing in [Doing.SITS, Doing.COMES_TO_SIT] and _asked_to.is_finite():
		_doing = Doing.WAITS                             # called away from their seat
		_ground = NAN
	if _asked_to.is_finite() and not (_doing == Doing.SITS and evening):
		_be_there(delta)
		return
	match _doing:
		Doing.WAITS:
			_wait -= delta
			if evening:
				_doing = Doing.COMES_TO_SIT
				_path_age = 99.0
			elif _wait <= 0.0 and stops.size() > 1:
				_next = (_next + 1) % stops.size()
				_doing = Doing.GOES
				_path_age = 99.0
		Doing.GOES:
			if evening:
				_doing = Doing.COMES_TO_SIT
				_path_age = 99.0
			elif _walk_to(Vector3(stops[_next].x, position.y, stops[_next].y), 0.35, delta):
				_wait = stops[_next].z
				if _wait > 0.0:
					_doing = Doing.WAITS
					_play("idle")
				else:
					_next = (_next + 1) % stops.size()
					_path_age = 99.0
		Doing.COMES_TO_SIT:
			var before := evening_place.origin + (Vector3.ZERO if on_the_ground else evening_place.basis.z * 0.75)
			if _walk_to(before, 0.25, delta):
				_sit(1.1)
		Doing.SITS:
			var target := evening_place.origin - Vector3(0, 0.0 if on_the_ground else SEAT_IN_CLIP * _size, 0)
			position = position.lerp(target, 1.0 - exp(-3.2 * delta))
			_turn_to(evening_place.basis.z, delta)
			if not evening:
				_doing = Doing.WAITS
				_wait = 2.0
				_ground = NAN
				_play("idle", 1.0)

func _be_there(delta: float) -> void:
	if not _stands_there:
		_doing = Doing.GOES
		var rest := Vector3(_asked_to.x - position.x, 0.0, _asked_to.z - position.z)
		if rest.length() < OFF_THE_PATHS and _off_the_paths:                     # the last steps, off the paths
			_stands_there = rest.length() < 0.10
			if not _stands_there:
				position += rest.limit_length(_pace() * delta)
				_turn_to(rest, delta)
				_play("walk")
				_find_footing(delta)
		else:
			var at_the_end := _walk_to(_asked_to, 0.22, delta)
			_off_the_paths = rest.length() < OFF_THE_PATHS and (at_the_end or _way.size() == 1 and _path_age < 90.0 and Vector2(_way[0].x - position.x, _way[0].z - position.z).length() < 0.3)
			_stands_there = at_the_end and rest.length() >= OFF_THE_PATHS       # as near as there is a way
		if _stands_there:
			_play("idle")
		return
	_doing = Doing.WAITS
	var off := Vector3(_asked_to.x - position.x, 0.0, _asked_to.z - position.z)
	if off.length() > 0.02 and (_act != &"plant" or _act_left < 0.35):
		position += off.limit_length(0.9 * delta)
	_find_footing(delta)
	if _act_left > 0.0:
		_act_left -= delta
		if _act_left <= 0.0:
			_play("idle", 0.4)
	else:
		_play("idle", 0.4)
	var near := stands_as == &"" and not keeps_looking and _find_player() != null and _player.global_position.distance_to(global_position) < 4.2 and _act != &"plant"
	var way := _player.global_position - global_position if near else _looks
	way.y = 0.0
	if way.length() > 0.1:
		_turn_to(way, delta * 0.7)

## In the ring: in time with the others, whatever the clip.
func _beat(delta: float) -> void:
	if _act_left > 0.0:
		_act_left -= delta
	elif stands_as != &"" and _animation.current_animation != stands_as:
		_animation.play(stands_as, 0.35, 1.0)

func lead(on: bool) -> void:
	led = on
	_act_left = 0.0

## Put exactly here for this frame (in the area), looking that way.
func step_to(at: Vector3, way: Vector3) -> void:
	position.x = at.x
	position.z = at.z
	if is_nan(_ground):
		position.y = at.y
	_faces = atan2(way.x, way.z)
	rotation.y = _faces

func keep_time(seconds: float) -> void:
	if _animation.current_animation == stands_as and _animation.has_animation(stands_as):
		var long := _animation.get_animation(stands_as).length
		if absf(wrapf(_animation.current_animation_position - fmod(seconds, long), -long * 0.5, long * 0.5)) > 0.05:
			_animation.seek(fmod(seconds, long), false)

## Down on the ground where they stand, and up again.
func sit_down_here(on: bool) -> void:
	if on == (stands_as in [&"ground", &"eat"]):
		return
	stands_as = &"ground" if on else &""
	act(&"ground_down" if on else &"ground_up", 1.85 if on else 1.65)

func _sit(blend: float) -> void:
	_doing = Doing.SITS
	_play("ground" if on_the_ground else "sitting", blend)

func _put_where_i_belong(evening: bool) -> void:
	_ground = NAN
	if _asked_to.is_finite() and not evening:
		put_at(_asked_to, _looks)
		return
	if evening:
		_sit(0.0)
		position = evening_place.origin - Vector3(0, 0.0 if on_the_ground else SEAT_IN_CLIP * _size, 0)
		_faces = atan2(evening_place.basis.z.x, evening_place.basis.z.z)
		rotation.y = _faces
	elif _doing == Doing.SITS or _hour < 0.0:
		if not stops.is_empty():
			position = Vector3(stops[_next].x, position.y + 0.6, stops[_next].y)
			_wait = _rng.randf_range(0.5, 6.0)
		_doing = Doing.WAITS
		_play("idle", 0.0)
	_animation.advance(_rng.randf_range(0.0, 3.0))

func _play(clip: StringName, blend := 0.35) -> void:
	var walks := clip == &"walk"
	if walks:
		clip = walks_as if walks_as != &"" else &"lamp_walk" if carries_a_lamp else &"jog" if runs else &"walk"
	elif clip == &"idle":
		clip = stands_as if stands_as != &"" else &"lamp" if carries_a_lamp else &"idle"
	if _animation.current_animation != clip:
		_animation.play(clip, blend, _pace() / ((RUN_CLIP if clip == &"jog" else WALK_CLIP) * _size) if walks else _rng.randf_range(0.9, 1.1))

# ------------------------------------------------------------------ their way
func _pace() -> float:
	return RUNS_AT if runs and pace < RUNS_AT else pace * 1.32 if in_a_hurry else pace

func _walk_to(there: Vector3, near: float, delta: float) -> bool:
	if Vector2(there.x - position.x, there.z - position.z).length() < near:
		return true
	if _path_age > PATH_EVERY:
		_path_age = _rng.randf_range(0.0, 1.0)
		var map := get_world_3d().navigation_map
		if NavigationServer3D.map_get_iteration_id(map) == 0:
			return false
		_way = NavigationServer3D.map_get_path(map, global_position, NavigationServer3D.map_get_closest_point(map, there), true)
	while _way.size() > 1 and Vector2(_way[0].x - position.x, _way[0].z - position.z).length() < 0.25:
		_way.remove_at(0)
	if _way.is_empty():
		return false
	var flat := Vector3(_way[0].x - position.x, 0.0, _way[0].z - position.z)
	if flat.length() < 0.12:
		return _way.size() <= 1
	var goes := _round_whoever_stands_there(flat.normalized())
	_play("walk")
	_turn_to(goes, delta)
	position += goes * minf(_pace() * delta, flat.length())
	_find_footing(delta)
	return false

## Nobody waits for the newcomer to step aside: they go round, on the nearer side.
func _round_whoever_stands_there(way: Vector3) -> Vector3:
	if _find_player() == null:
		return way
	var to := _player.global_position - global_position
	to.y = 0.0
	var far := to.length()
	if far > 1.5 or far < 0.01 or to.normalized().dot(way) < 0.35:
		return way
	var side := way.cross(Vector3.UP) * (-1.0 if to.dot(way.cross(Vector3.UP)) > 0.0 else 1.0)
	return (way * (0.35 if far > 0.8 else 0.0) + side * smoothstep(1.5, 0.7, far)).normalized() if far < 1.3 else (way + side * 0.4).normalized()

func _find_footing(delta: float) -> void:
	_look_down -= 1
	if _look_down <= 0:
		_look_down = 6
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.9, global_position + Vector3.DOWN * 2.0, PhysicsLayers.WORLD))
		if not hit.is_empty():
			_ground = hit.position.y - (global_position.y - position.y)
	if not is_nan(_ground):
		position.y = lerpf(position.y, _ground, 1.0 - exp(-11.0 * delta))

func _turn_to(way: Vector3, delta: float) -> void:
	_faces = lerp_angle(_faces, atan2(way.x, way.z), 1.0 - exp(-4.5 * delta))
	rotation.y = _faces

func _find_player() -> Node3D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(InputManager.PLAYER_GROUP) as Node3D
	return _player

## Towards the Keeper while he speaks, else towards whoever stands near.
func _look(delta: float) -> void:
	var want := 0.0
	var at: Node3D = null
	if _doing == Doing.SITS:
		if _elder == null:
			_elder = get_parent().get_node_or_null(^"TheBanyanKeeper") as VillageElder
		at = _elder
	if _doing != Doing.GOES and _find_player() != null and _player.global_position.distance_to(global_position) < NEAR and (_elder == null or not _elder.is_talking()):
		at = _player
	if at != null:
		var to := global_transform.affine_inverse() * at.global_position
		want = atan2(to.x, to.z)
		want = clampf(want, -0.95, 0.95) if absf(want) < 2.2 else 0.0
	elif child:
		want = 0.6 * sin(Time.get_ticks_msec() * 0.0006 + _mine * 20.0)
	_yaw = lerpf(_yaw, want, 1.0 - exp(-2.2 * delta))
	for share: Array in [[_neck, 0.4], [_head, 0.6]]:
		var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(share[0])).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(share[0], (above.inverse() * Quaternion(Vector3.UP, _yaw * float(share[1])) * above).normalized() * _skeleton.get_bone_pose_rotation(share[0]))
