extends Node3D
class_name VillagePerson

## One of the village's people: goes round their own places by day, waiting a
## while at each; towards evening they come, one by one, to the great tree, sit
## down where they always sit, and listen to the Banyan Keeper until it is late
## (founder, 27 December 2026). Whoever passes near is looked at. They cannot be
## talked with yet. Their bodies are temporary (tools/art/village/villagers).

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

## They come between these hours, each a little apart, and go home after the last.
const COMES := Vector2(16.9, 17.9)
const LEAVES := 21.2
## The clock was put to another time: they are where they belong at once.
const JUMP := 0.4
const WALK_CLIP := 1.30
const SEAT_IN_CLIP := 0.46
const NEAR := 3.4
const AWAKE_WITHIN := 62.0
const PATH_EVERY := 4.0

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

func is_sitting() -> bool:
	return _doing == Doing.SITS

func _process(delta: float) -> void:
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
	var comes := lerpf(COMES.x, COMES.y, _mine)
	var evening := hour >= comes and hour < LEAVES + 0.4 * _mine
	if _hour < 0.0 or absf(hour - _hour) > JUMP:
		_put_where_i_belong(evening)
	_hour = hour
	_path_age += delta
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

func _sit(blend: float) -> void:
	_doing = Doing.SITS
	_play("ground" if on_the_ground else "sitting", blend)

func _put_where_i_belong(evening: bool) -> void:
	_ground = NAN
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
	if _animation.current_animation != clip:
		_animation.play(clip, blend, pace / (WALK_CLIP * _size) if clip == &"walk" else _rng.randf_range(0.9, 1.1))

# ------------------------------------------------------------------ their way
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
	if _someone_is_in_the_way(flat.normalized()):
		_play("idle")
		_find_footing(delta)
		return false
	_play("walk")
	_turn_to(flat, delta)
	position += flat.normalized() * minf(pace * delta, flat.length())
	_find_footing(delta)
	return false

func _someone_is_in_the_way(way: Vector3) -> bool:
	if _find_player() == null:
		return false
	var to := _player.global_position - global_position
	to.y = 0.0
	return to.length() < 0.95 and to.normalized().dot(way) > 0.55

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
