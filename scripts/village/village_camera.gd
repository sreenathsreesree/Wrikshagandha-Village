extends FollowCamera
class_name VillageCamera

## The game's camera with a little more freedom in the village: it may come
## closer and look nearer to level, because here the sky, the trees and the
## people's faces are worth seeing. Elsewhere (close off) it is FollowCamera
## exactly.
##
## Indoors it follows the player through the door and stays with them inside
## the walls (VillageRoom.depth): nearer, a wider lens, lower. It never leaves
## the room through a wall; when one is close behind, it comes round to where
## there is space. Walking keeps its direction while the view turns by itself,
## until the thumb lets go or turns.

const CLOSE_NEAREST := 4.2
const CLOSE_PITCH_MAX_DEGREES := -5.0

const ROOM_DISTANCE := 2.7
const ROOM_NEAREST := 1.7
const ROOM_FARTHEST := 3.3
const ROOM_PITCH_DEGREES := -9.0
const ROOM_PITCH_MIN_DEGREES := -34.0
const ROOM_PITCH_MAX_DEGREES := 6.0
const ROOM_FOV := 62.0
## The lens as a ball, so it never cuts into a wall.
const ROOM_LENS := 0.17
## With less room behind than this the view turns, towards at least so much.
const TIGHT := 1.7
const ROOMY := 2.3
const TURN_SPEED := 2.9
## It thinks this far ahead of where the player is going (s).
const AHEAD := 0.55
## Hard against a wall it looks over the shoulder from a little higher.
const RISE := 0.45
## The view is the player's own for a while after they have turned it.
const HANDS_OFF := 1.4

## Looking up: the arm stops at level, so that the lens never goes into the
## ground, and from there the lens itself tilts up, to the sky (founder, 27
## December 2026). Setting off again, the view comes down by itself.
const LEVEL_DEGREES := 2.0
const SKY_DEGREES := 62.0
const TILT_FOLLOWS := 9.0
const COMES_DOWN := 0.55
const COMES_DOWN_AFTER := 1.3

## How far to the side the talk is watched from (radians).
const BESIDE := 0.52

var close: bool = false
## The house's room, while its area is here.
var room: VillageRoom
## The way to look while sitting (a yaw), for a seat whose view is worth
## turning to; NAN keeps the way the player was looking.
var sitting_view: float = NAN

var _depth := 0.0
var _room_zoom := ROOM_DISTANCE
var _outdoor_pitch := 0.0
var _outdoor_fov := 0.0
var _outdoor_zoom := NAN
var _turning_to := NAN
var _turn_pace := 0.0
var _hands := 0.0
## How open the way through the door is to the lens: 1 going in or out.
var _doorway := 1.0
var _owed := false
var _held_direction := Vector2.ZERO
var _lens := SphereShape3D.new()
var _pivot_height := 1.4
var _tilt := 0.0
var _since_look := 0.0

func _ready() -> void:
	super()
	_lens.radius = ROOM_LENS
	_outdoor_fov = base_fov
	_pivot_height = _spring_arm.position.y
	settle_ended.connect(_on_room_settle_ended)

## Comes round so that whoever the player is talking to is seen beside them and
## not behind their back. The player's own turning always wins.
func look_past_to(point: Vector3) -> void:
	if not close or target == null or _settle_active or _depth > 0.0:
		return
	var way := point - target.global_position
	if Vector2(way.x, way.z).length() < 0.5:
		return
	var straight := atan2(-way.x, -way.z)
	var off := wrapf(rotation.y - straight, -PI, PI)
	if absf(off) < BESIDE or absf(off) > 2.0 * BESIDE:
		_turning_to = straight + (BESIDE * 1.15 if off >= 0.0 else -BESIDE * 1.15)

## Indoors or out: which zoom the player's fingers change, and which is told.
func is_indoors() -> bool:
	return _depth > 0.5

func get_zoom_distance() -> float:
	return _room_zoom if is_indoors() and not _settle_active else super()

func zoom_by(factor: float) -> void:
	if is_indoors() and not _settle_active and is_finite(factor) and factor > 0.0:
		_room_zoom = clampf(_room_zoom * factor, ROOM_NEAREST, ROOM_FARTHEST)
		return
	super(factor)

func set_zoom_distance(distance: float) -> void:
	if not close or _settle_active or _spring_arm == null:
		super(distance)
		return
	_zoom_distance = clampf(distance, CLOSE_NEAREST, ZOOM_MAX_DISTANCE)
	_apply_arm_length()

## The distance wanted now, before any wall has its say.
func _wanted_distance() -> float:
	return _zoom_distance if _settle_active else lerpf(_zoom_distance, _room_zoom, _depth)

func _apply_arm_length() -> void:
	_spring_arm.spring_length = minf(_wanted_distance(), _clear_distance)

## As FollowCamera, and the view comes round to the seat's own on the way down;
## standing up again, it stays there.
func settle(distance: float, framing_offset: Vector2, zoom_range: Vector2, yaw_limit_degrees: float, seconds: float) -> void:
	var beginning := not _settle_active
	if beginning and is_indoors():
		_outdoor_zoom = _zoom_distance
		_zoom_distance = _room_zoom
	super(distance, framing_offset, zoom_range, yaw_limit_degrees, seconds)
	if beginning and close and _settle_active and not is_nan(sitting_view):
		_base_yaw = rotation.y + wrapf(sitting_view - rotation.y, -PI, PI)
		_ease_to(distance, framing_offset, seconds, false)

func _on_room_settle_ended() -> void:
	if not is_nan(_outdoor_zoom):
		_zoom_distance = _outdoor_zoom
		_outdoor_zoom = NAN

## The one writer of the pitch, as in FollowCamera; beyond level it is the lens that tilts.
func _set_pitch(pitch: float) -> void:
	var level := deg_to_rad(LEVEL_DEGREES)
	_tilt = maxf(0.0, pitch - level) if close and not is_indoors() else 0.0
	super(pitch - _tilt)

## Where one looks, up or down: the arm's slope and the lens's own tilt.
func get_look_pitch() -> float:
	return _spring_arm.rotation.x + _tilt

func orbit_by(drag: Vector2) -> void:
	var before := get_look_pitch()
	super(drag)
	if not close or not _settle_active or _settle_tween != null or not drag.is_finite():
		return
	_since_look = 0.0
	_set_pitch(clampf(before + deg_to_rad(drag.y * SEATED_PITCH_DEGREES_PER_PIXEL), deg_to_rad(SEATED_PITCH_MIN_DEGREES), deg_to_rad(SKY_DEGREES)))

func _tilt_the_lens(delta: float) -> void:
	_since_look += delta
	var body := target as CharacterBody3D
	if _tilt > 0.0 and not _settle_active and _since_look > COMES_DOWN_AFTER and body != null and Vector2(body.velocity.x, body.velocity.z).length() > 0.6:
		_set_pitch(get_look_pitch() - minf(_tilt, COMES_DOWN * delta))
	_camera.rotation.x = lerpf(_camera.rotation.x, _tilt, 1.0 - exp(-TILT_FOLLOWS * delta))

func _physics_process(delta: float) -> void:
	_go_in_or_out()
	super(delta)
	_tilt_the_lens(delta)
	if _depth > 0.0:
		# the point it follows leads less and keeps up better in a small room
		var here := target.global_position + _pan if target != null else global_position
		global_position = global_position.lerp(here, _depth * (1.0 - exp(-9.0 * delta)))

func _go_in_or_out() -> void:
	var now := room.depth if close and room != null and is_instance_valid(room) and room.is_inside_tree() else 0.0
	if now == _depth or _spring_arm == null:
		return
	if _depth == 0.0:
		_outdoor_pitch = _spring_arm.rotation.x
	if not _settle_active:
		_set_pitch(_spring_arm.rotation.x + (now - _depth) * (deg_to_rad(ROOM_PITCH_DEGREES) - _outdoor_pitch))
		if now == 0.0:
			_set_pitch(clampf(_spring_arm.rotation.x, deg_to_rad(STANDING_PITCH_MIN_DEGREES), deg_to_rad(CLOSE_PITCH_MAX_DEGREES)))
	# coming in with the view across the door: look into the room
	if now > _depth and _depth < 0.35 and now >= 0.35 and absf(wrapf(rotation.y, -PI, PI)) > 0.6 and not _settle_active:
		_turning_to = 0.0
	_depth = now
	base_fov = lerpf(_outdoor_fov, ROOM_FOV, _depth)
	_apply_arm_length()

func _update_collision(delta: float) -> void:
	if _settle_active:
		_spring_arm.position.y = _pivot_height
		super(delta)
		return
	if _depth <= 0.35:
		_doorway = 1.0
		# out in the open: whatever a wall held in is let out gently
		_spring_arm.position.y = _pivot_height
		if _depth <= 0.0 and _clear_distance == INF and is_nan(_turning_to) and not _owed:
			return
		if _hands > 0.0:
			_hands = maxf(0.0, _hands - delta)
			_turning_to = NAN
		_turn(delta)
		if _clear_distance != INF:
			var out := lerpf(_clear_distance, _wanted_distance(), 1.0 - exp(-3.2 * delta))
			_clear_distance = INF if out > _wanted_distance() - 0.05 else out
		_apply_arm_length()
		return
	_turn_to_space(delta)
	var wanted := _wanted_distance()
	# in the doorway itself the walls count only as much as one is already in
	var allowed := lerpf(wanted, _space(rotation.y, wanted, _spring_arm.global_position), smoothstep(0.45, 0.97, _depth))
	var current := minf(_clear_distance, wanted)
	var eased := lerpf(current, allowed, 1.0 - exp(-(11.0 if allowed < current else 3.5) * delta))
	_clear_distance = INF if eased >= wanted - 0.002 else eased
	_apply_arm_length()
	_spring_arm.position.y = _pivot_height + RISE * smoothstep(1.5, 0.5, eased) * _depth

## How far the lens can go from `from`, looking along `yaw`, before a wall or a
## post is in its way.
func _space(yaw: float, distance: float, from: Vector3) -> float:
	var back := (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _spring_arm.rotation.x)).z.normalized()
	var at := room.to_local(from)
	var free := room.space(at, back, ROOM_LENS + 0.06, false)
	if _doorway > 0.0:
		free = lerpf(minf(free, distance), minf(room.space(at, back, ROOM_LENS + 0.06, true), distance), _doorway)
	free = minf(distance, free)
	var query := _world_query(from)
	query.shape = _lens
	query.motion = back * free
	var hit := get_world_3d().direct_space_state.cast_motion(query) if free > 0.01 else PackedFloat32Array()
	return maxf(0.35, hit[0] * free) if hit.size() > 0 else maxf(0.35, free)

## Where the player's shoulder will be in a moment, kept inside the walls.
func _soon() -> Vector3:
	var here := (target.global_position if target != null else global_position) + Vector3.UP * _pivot_height
	var body := target as CharacterBody3D
	if body == null:
		return here
	var there := room.to_local(here + Vector3(body.velocity.x, 0.0, body.velocity.z) * AHEAD)
	var walls := VillageRoom.FLOOR.grow(-0.35)
	return room.to_global(Vector3(clampf(there.x, walls.position.x, walls.end.x), there.y, clampf(there.z, walls.position.y, walls.end.y)))

func _turn_to_space(delta: float) -> void:
	_doorway = move_toward(_doorway, 1.0 if _leaving() or _entering() else 0.0, delta * (4.0 if _leaving() else 0.9))
	_hands = maxf(0.0, _hands - delta)
	if _hands > 0.0:
		_turning_to = NAN
	elif _leaving():
		_turning_to = 0.0
	elif _depth > 0.9 and _space(rotation.y if is_nan(_turning_to) else _turning_to, ROOMY, _soon()) < TIGHT:
		var best := 0.0
		var most := 0.0
		for i in range(1, 10):
			for side: float in [1.0, -1.0]:
				var turn := deg_to_rad(20.0 * i) * side
				var space := _space(rotation.y + turn, ROOMY, _soon())
				if space > most + 0.15:
					most = space
					best = turn
			if most >= ROOMY - 0.05:
				break
		if best != 0.0 and most > TIGHT:
			_turning_to = rotation.y + best
	_turn(delta)

## Still coming in: the lens follows through the door. Once the player stands
## or goes about inside, it comes in after them and the doorway is a wall like
## the others.
func _entering() -> bool:
	var body := target as CharacterBody3D
	return body != null and body.velocity.z < -0.5 and room.to_local(body.global_position).z > -3.6

## On the way to the door: be in front of it, so the way out is open.
func _leaving() -> bool:
	var body := target as CharacterBody3D
	if body == null or body.velocity.z < 0.5 or absf(body.velocity.x) > body.velocity.z:
		return false
	var at := room.to_local(body.global_position)
	return absf(at.x) < 0.8 and at.z > -3.7

func _turn(delta: float) -> void:
	var turning := not is_nan(_turning_to)
	if turning:
		var left := wrapf(_turning_to - rotation.y, -PI, PI)
		_turn_pace = move_toward(_turn_pace, clampf(absf(left) * 3.2, 0.15, TURN_SPEED), delta * 9.0)
		var step := clampf(left, -_turn_pace * delta, _turn_pace * delta)
		if not _owed:
			_held_direction = InputManager.move_vector
		_owed = true
		rotation.y = wrapf(rotation.y + step, -PI, PI)
		if absf(left) < 0.02:
			_turning_to = NAN
			_turn_pace = 0.0
	_keep_heading()

## The view turned by itself: the thumb's direction means the same until it
## lets go, or points somewhere else.
func _keep_heading() -> void:
	if not _owed:
		return
	var now := InputManager.move_vector
	if now.length() < 0.12 or _held_direction.length() < 0.12 or absf(now.angle_to(_held_direction)) > 0.6:
		_owed = false
		_set_yaw(rotation.y)

func _apply_look(delta: float) -> void:
	if not close:
		super(delta)
		return
	if _settle_active or _look == Vector2.ZERO or _spring_arm == null:
		return
	_hands = HANDS_OFF
	_owed = false
	_set_yaw(wrapf(rotation.y - deg_to_rad(_look.x * stick_yaw_degrees_per_second * delta), -PI, PI))
	_since_look = 0.0
	var pitch := get_look_pitch() - deg_to_rad(_look.y * stick_pitch_degrees_per_second * delta)
	if is_indoors():
		_set_pitch(clampf(pitch, deg_to_rad(ROOM_PITCH_MIN_DEGREES), deg_to_rad(ROOM_PITCH_MAX_DEGREES)))
	else:
		_set_pitch(clampf(pitch, deg_to_rad(STANDING_PITCH_MIN_DEGREES), deg_to_rad(SKY_DEGREES)))
