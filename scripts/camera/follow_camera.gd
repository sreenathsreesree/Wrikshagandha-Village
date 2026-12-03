extends Node3D
class_name FollowCamera

## Smoothly follows a target (the player) at a fixed elevated offset — the
## 2.5D "camera" module, kept independent of Player so the camera never
## spins with the player's facing direction and never needs to know the
## target's concrete type (it estimates velocity itself by differentiating
## position, rather than reading a CharacterBody3D.velocity property).
##
## Adds a small velocity-based look-ahead (so the world in front of the
## player's movement is a little more visible), a gentle FOV widen at
## speed, and a fixed screen-space offset so the player sits in a
## comfortable exploration-camera position rather than dead-center.

@export var target: Node3D
@export var follow_speed: float = 6.5
@export var look_ahead_distance: float = 1.0
@export var look_ahead_speed_reference: float = 4.3
@export var base_fov: float = 50.0
@export var fov_boost: float = 2.0

## Camera3D's built-in framing offset (viewport-space, not a 3D move) —
## keeps the player a little below and off dead-center so more of the
## world ahead is visible, without touching the actual camera position.
@export var screen_offset := Vector2(0.0, 0.08)

## The camera stick (M1): degrees per second at full deflection — the
## sensitivity — turning the view (all the way round) and tilting it within
## the standing pitch limits. Standing only; seated, the orbit has its drag.
@export var stick_yaw_degrees_per_second: float = 120.0
@export var stick_pitch_degrees_per_second: float = 60.0

@onready var _camera: Camera3D = get_node_or_null("SpringArm3D/Camera3D") as Camera3D
@onready var _spring_arm: SpringArm3D = get_node_or_null("SpringArm3D") as SpringArm3D

## Zoom (M03.5) is the spring arm's length — the camera's distance from the
## point it follows (11 m in the scene). Pinch and mouse wheel both come
## through zoom_by() (wired by Main from InputManager.zoom_requested), and
## set_zoom_distance() is the only place the length changes: always within
## these limits (provisional, proposal P-03 — tune at the playtest).
const ZOOM_MIN_DISTANCE := 7.0
const ZOOM_MAX_DISTANCE := 15.0
## Seated view turning (D-62, R3): degrees of yaw per canvas pixel of a
## one-finger drag. The world follows the finger: a drag to the right turns
## the view to the left.
const SEATED_YAW_DEGREES_PER_PIXEL := 0.15
## Seated orbit (2026-12-03): the same drag's vertical part tilts the view —
## the spring arm's pitch, from high above (looking down) to below the pivot
## (looking up) — the world following the finger: a drag down tilts the view up.
const SEATED_PITCH_DEGREES_PER_PIXEL := 0.12
const SEATED_PITCH_MIN_DEGREES := -80.0
const SEATED_PITCH_MAX_DEGREES := 15.0
## Seated pan (2026-12-03): a two-finger drag moves the point the camera looks
## at — sideways and up or down — never the player; this many metres per
## canvas pixel per metre of camera distance, within these limits.
const SEATED_PAN_PER_PIXEL := 0.0016
const SEATED_PAN_RADIUS := 4.0
const SEATED_PAN_UP := 2.5
const SEATED_PAN_DOWN := 1.0
## Standing pitch limits for the camera stick (M1): from steep (looking down)
## to shallow, never so low that the standing camera (which ignores
## geometry, D-29) dips into the ground.
const STANDING_PITCH_MIN_DEGREES := -70.0
const STANDING_PITCH_MAX_DEGREES := -20.0
## Seated camera collision (2026-12-03): only while seated, the arm is shortened
## so the camera never passes into the world (physics layer 1: ground, terrain,
## buildings, trees, walls) — a sphere swept from the pivot. It comes in quickly
## and goes back out gently. Standing, the camera ignores geometry (D-29).
const COLLISION_RADIUS := 0.45
const COLLISION_MIN_DISTANCE := 0.8
const COLLISION_IN_SPEED := 18.0
const COLLISION_OUT_SPEED := 3.0
## Seated, the first orbit or pan eases the spot's framing offset (a lens
## shift that would carry a low camera into the ground) to the centre over
## this long, so the orbit is centred on the player and the collision sees the
## real camera; the release brings the spot's framing back with the base.
const FRAMING_CENTRE_SECONDS := 0.5

var _last_target_position: Vector3
var _has_last_position: bool = false
## The current area's bounds for the camera's focus (M03.4), set by Main when
## an area loads — replaced, or cleared, on every area change.
var _bounds: Rect2
var _has_bounds: bool = false
## The settle (D-49, D1): one transaction from the first settle() until a
## release has finished. The base — the distance and framing offset before
## it — is captured only when a transaction starts, so a settle during a
## release continues from where the camera is and still restores the
## original base. Pinch and wheel zoom are ignored while it eases (settling
## or releasing); between the two — seated — they stay within the zoom range
## settle() was given (D-62), and the release still restores the base.
## Seated, a drag also orbits the view about the player (this node's yaw,
## D-62 R3 — all the way round for a 180° limit — and the spring arm's
## pitch, 2026-12-03), a two-finger drag pans the point it looks at, and the
## camera is kept out of the world (seated collision). Every settle and
## release eases yaw, pitch and pan back to the base the transaction captured.
var _settle_active: bool = false
var _base_distance: float = 0.0
var _base_offset := Vector2.ZERO
var _settle_tween: Tween
var _settle_zoom_range := Vector2(ZOOM_MIN_DISTANCE, ZOOM_MAX_DISTANCE)
var _base_yaw: float = 0.0
var _settle_yaw_limit: float = 0.0
## The seated orbit's pitch (the spring arm's rotation.x) and pan, captured and
## restored by the same transaction as the yaw.
var _base_pitch: float = 0.0
var _pan := Vector3.ZERO
## The camera distance the player chose (the zoom); the arm is this, or less
## while a seated obstruction holds it in (_clear_distance; INF = clear).
var _zoom_distance: float = 11.0
var _clear_distance: float = INF
var _cast_shape := SphereShape3D.new()
var _framing_tween: Tween
## The camera's heading changed (M1): movement keeps to the view.
signal view_yaw_changed(yaw: float)
## The camera stick's deflection (M1), from set_look_vector().
var _look := Vector2.ZERO
## A settle transaction has ended: the release finished at the exact base
## (at once for release(0.0)). D-62: Main gives movement back only now.
signal settle_ended

func _ready() -> void:
	_cast_shape.radius = COLLISION_RADIUS
	if _spring_arm:
		_zoom_distance = _spring_arm.spring_length
	if _camera:
		_camera.h_offset = screen_offset.x
		_camera.v_offset = screen_offset.y

func _physics_process(delta: float) -> void:
	if target == null:
		return

	_apply_look(delta)
	var target_position := target.global_position
	if not _has_last_position:
		_last_target_position = target_position
		_has_last_position = true

	var velocity_estimate := (target_position - _last_target_position) / maxf(delta, 0.0001)
	_last_target_position = target_position

	var horizontal_speed := Vector2(velocity_estimate.x, velocity_estimate.z).length()
	var speed_ratio := clampf(horizontal_speed / look_ahead_speed_reference, 0.0, 1.0)

	var look_ahead := Vector3.ZERO
	if horizontal_speed > 0.15:
		look_ahead = Vector3(velocity_estimate.x, 0.0, velocity_estimate.z).normalized() * look_ahead_distance * speed_ratio

	var desired_position := _clamp_to_bounds(target_position + look_ahead + _pan)
	var smoothing := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(desired_position, smoothing)
	_update_collision(delta)

	if _camera:
		var fov_smoothing := 1.0 - exp(-3.0 * delta)
		_camera.fov = lerp(_camera.fov, base_fov + speed_ratio * fov_boost, fov_smoothing)

## The loaded area's bounds (M03.4): the point the camera follows stays
## inside this X/Z rectangle. Given once per area load, never polled.
func set_bounds(bounds: Rect2) -> void:
	_bounds = bounds
	_has_bounds = true

func clear_bounds() -> void:
	_has_bounds = false

## Straight onto the target (inside the bounds) — at start and after an area
## change, so the camera never glides across the map; the next frame's
## look-ahead starts fresh instead of reading the jump as speed.
func snap_to_target() -> void:
	if target == null:
		return
	global_position = _clamp_to_bounds(target.global_position)
	_has_last_position = false

func _clamp_to_bounds(point: Vector3) -> Vector3:
	if not _has_bounds:
		return point
	point.x = clampf(point.x, _bounds.position.x, _bounds.end.x)
	point.z = clampf(point.z, _bounds.position.y, _bounds.end.y)
	return point

## factor < 1 brings the camera closer, > 1 moves it away; clamped. During a
## settle transaction it is the seated zoom instead (_zoom_seated).
func zoom_by(factor: float) -> void:
	if _settle_active:
		_zoom_seated(factor)
		return
	if _spring_arm == null or not is_finite(factor) or factor <= 0.0:
		return
	set_zoom_distance(_zoom_distance * factor)

## Seated zoom (D-62): ignored while the settle or release eases; otherwise
## kept within the transaction's zoom range. It never touches the base, so
## the release restores the pre-sit distance whatever the pinch did.
func _zoom_seated(factor: float) -> void:
	if _settle_tween != null or _spring_arm == null or not is_finite(factor) or factor <= 0.0:
		return
	set_zoom_distance(clampf(_zoom_distance * factor, _settle_zoom_range.x, _settle_zoom_range.y))

## Within [ZOOM_MIN_DISTANCE, ZOOM_MAX_DISTANCE]; during a settle transaction
## the seated range may reach closer (its own minimum).
func set_zoom_distance(distance: float) -> void:
	if _spring_arm == null:
		return
	var nearest := minf(ZOOM_MIN_DISTANCE, _settle_zoom_range.x) if _settle_active else ZOOM_MIN_DISTANCE
	_zoom_distance = clampf(distance, nearest, ZOOM_MAX_DISTANCE)
	_apply_arm_length()

func get_zoom_distance() -> float:
	return _zoom_distance if _spring_arm else 0.0

## The one writer of the spring arm's length: the zoom, or less while a
## seated obstruction holds the camera in.
func _apply_arm_length() -> void:
	_spring_arm.spring_length = minf(_zoom_distance, _clear_distance)

## Seated only: sweeps a small sphere from the pivot along the arm and eases
## the arm in to the first hit (quickly) or back out to the zoom (gently).
## Standing it does nothing but let go of a hold left from the last sit.
func _update_collision(delta: float) -> void:
	if _spring_arm == null:
		return
	if not _settle_active:
		if _clear_distance != INF:
			_clear_distance = INF
			_apply_arm_length()
		return
	var allowed := _unobstructed_distance()
	var current := minf(_clear_distance, _zoom_distance)
	var speed := COLLISION_IN_SPEED if allowed < current else COLLISION_OUT_SPEED
	var eased := lerpf(current, allowed, 1.0 - exp(-speed * delta))
	_clear_distance = INF if eased >= _zoom_distance - 0.001 else eased
	_apply_arm_length()

func _unobstructed_distance() -> float:
	var query := _world_query(_spring_arm.global_position)
	query.motion = _spring_arm.global_transform.basis.z.normalized() * _zoom_distance
	var hit := get_world_3d().direct_space_state.cast_motion(query)
	if hit.size() < 1:
		return _zoom_distance
	return clampf(hit[0] * _zoom_distance, COLLISION_MIN_DISTANCE, _zoom_distance)

## Eases the distance (through set_zoom_distance(), so within the zoom
## limits) and the existing screen-space framing offset (Camera3D's h/v
## offset) to these values over `seconds`. The follow, look-ahead, bounds
## and FOV are untouched; nothing rotates. Starting a transaction captures
## the base; during one (even mid-release) the base stays as captured.
## `zoom_range` bounds pinch and wheel once the settle has eased in, and
## `yaw_limit_degrees` the seated turning either side of the base yaw, which
## every settle eases back to (D-62).
func settle(distance: float, framing_offset: Vector2, zoom_range: Vector2, yaw_limit_degrees: float, seconds: float) -> void:
	if _camera == null or _spring_arm == null:
		return
	if not _settle_active:
		_settle_active = true
		_base_distance = get_zoom_distance()
		_base_offset = Vector2(_camera.h_offset, _camera.v_offset)
		_base_yaw = rotation.y
		_base_pitch = _spring_arm.rotation.x
	_settle_zoom_range = zoom_range
	_settle_yaw_limit = deg_to_rad(yaw_limit_degrees)
	_ease_to(distance, framing_offset, seconds, false)

## Eases back to exactly the captured base, then ends the transaction;
## seconds <= 0 restores at once. No-op without a transaction.
func release(seconds: float) -> void:
	if not _settle_active:
		return
	_ease_to(_base_distance, _base_offset, seconds, true)

## Replaces any running ease, starting from the current values.
func _ease_to(distance: float, framing_offset: Vector2, seconds: float, ending: bool) -> void:
	if _settle_tween != null:
		_settle_tween.kill()
		_settle_tween = null
	if _framing_tween != null:
		_framing_tween.kill()
		_framing_tween = null
	if seconds <= 0.0:
		_finish_ease(distance, framing_offset, ending)
		return
	_settle_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_settle_tween.tween_method(set_zoom_distance, get_zoom_distance(), distance, seconds)
	_settle_tween.tween_property(_camera, "h_offset", framing_offset.x, seconds)
	_settle_tween.tween_property(_camera, "v_offset", framing_offset.y, seconds)
	_settle_tween.tween_method(_set_yaw, rotation.y, _base_yaw, seconds)
	_settle_tween.tween_method(_set_pitch, _spring_arm.rotation.x, _base_pitch, seconds)
	_settle_tween.tween_method(_set_pan, _pan, Vector3.ZERO, seconds)
	_settle_tween.chain().tween_callback(_finish_ease.bind(distance, framing_offset, ending))

## The exact end values (never left to interpolation), and the end of the
## transaction after a release.
func _finish_ease(distance: float, framing_offset: Vector2, ending: bool) -> void:
	_settle_tween = null
	set_zoom_distance(distance)
	_camera.h_offset = framing_offset.x
	_camera.v_offset = framing_offset.y
	_set_yaw(_base_yaw)
	_set_pitch(_base_pitch)
	_set_pan(Vector3.ZERO)
	if ending:
		_settle_active = false
		settle_ended.emit()

## A one-finger drag on the world (D-62 R3), in canvas pixels: seated (a
## transaction whose ease has finished) it orbits the view about the player —
## across, the yaw (all the way round when the spot's yaw limit is 180°, else
## within it of the base yaw); up and down, the pitch, within its limits.
## Otherwise — standing, settling or releasing — it is ignored.
func orbit_by(drag: Vector2) -> void:
	if not _settle_active or _settle_tween != null or not drag.is_finite():
		return
	_centre_framing()
	var turn := rotation.y - _base_yaw + deg_to_rad(drag.x * SEATED_YAW_DEGREES_PER_PIXEL)
	if _settle_yaw_limit >= PI:
		turn = wrapf(turn, -PI, PI)
	else:
		turn = clampf(turn, -_settle_yaw_limit, _settle_yaw_limit)
	_set_yaw(_base_yaw + turn)
	var pitch := _spring_arm.rotation.x + deg_to_rad(drag.y * SEATED_PITCH_DEGREES_PER_PIXEL)
	_set_pitch(clampf(pitch, deg_to_rad(SEATED_PITCH_MIN_DEGREES), deg_to_rad(SEATED_PITCH_MAX_DEGREES)))

## A two-finger drag on the world (2026-12-03), in canvas pixels: seated (as
## orbit_by) it moves the point the camera looks at — sideways across the view
## and up or down — never the player, within the pan limits. The world follows
## the fingers; a step that would put the pivot inside the world is refused.
## Otherwise it is ignored.
func pan_by(drag: Vector2) -> void:
	if not _settle_active or _settle_tween != null or not drag.is_finite():
		return
	_centre_framing()
	var metres := _zoom_distance * SEATED_PAN_PER_PIXEL
	var pan := _pan - global_transform.basis.x * drag.x * metres + Vector3.UP * drag.y * metres
	var across := Vector2(pan.x, pan.z).limit_length(SEATED_PAN_RADIUS)
	var next := Vector3(across.x, clampf(pan.y, -SEATED_PAN_DOWN, SEATED_PAN_UP), across.y)
	if _pivot_blocked(next):
		return
	_set_pan(next)

## Whether the orbit's pivot, panned by `pan`, would sit inside the world (a
## rock, a tree, the ground): such a pan step is refused, so the camera never
## looks out from inside something.
func _pivot_blocked(pan: Vector3) -> bool:
	if target == null or not is_inside_tree():
		return false
	var query := _world_query(target.global_position + pan + _spring_arm.position)
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

## The camera's sphere at `point`, against the world layer only — never the
## target it follows (the player's own body is not in its way).
func _world_query(point: Vector3) -> PhysicsShapeQueryParameters3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _cast_shape
	query.transform = Transform3D(Basis(), point)
	query.collision_mask = PhysicsLayers.WORLD
	if target is CollisionObject3D:
		query.exclude = [(target as CollisionObject3D).get_rid()]
	return query

## Seated: eases the framing offset to the centre, once (see FRAMING_CENTRE_SECONDS).
func _centre_framing() -> void:
	if _framing_tween != null or (_camera.h_offset == 0.0 and _camera.v_offset == 0.0):
		return
	_framing_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_framing_tween.tween_property(_camera, "h_offset", 0.0, FRAMING_CENTRE_SECONDS)
	_framing_tween.tween_property(_camera, "v_offset", 0.0, FRAMING_CENTRE_SECONDS)
	_framing_tween.chain().tween_callback(_on_framing_centred)

func _on_framing_centred() -> void:
	_framing_tween = null

## The camera stick's deflection (M1), wired by Main from InputManager.
func set_look_vector(vector: Vector2) -> void:
	_look = vector if vector.is_finite() else Vector2.ZERO

## Standing only (no settle transaction): the stick turns the view — right
## looks right, all the way round — and tilts it — up looks up — within the
## standing limits, at the stick's speeds.
func _apply_look(delta: float) -> void:
	if _settle_active or _look == Vector2.ZERO or _spring_arm == null:
		return
	_set_yaw(wrapf(rotation.y - deg_to_rad(_look.x * stick_yaw_degrees_per_second * delta), -PI, PI))
	var pitch := _spring_arm.rotation.x - deg_to_rad(_look.y * stick_pitch_degrees_per_second * delta)
	_set_pitch(clampf(pitch, deg_to_rad(STANDING_PITCH_MIN_DEGREES), deg_to_rad(STANDING_PITCH_MAX_DEGREES)))

## The one writer of the camera's yaw (this node's rotation about Y); it
## tells movement the new heading (M1).
func _set_yaw(yaw: float) -> void:
	rotation.y = yaw
	view_yaw_changed.emit(yaw)

## The one writer of the camera's pitch (the spring arm's rotation about X).
func _set_pitch(pitch: float) -> void:
	_spring_arm.rotation.x = pitch

## The one writer of the seated pan.
func _set_pan(pan: Vector3) -> void:
	_pan = pan
