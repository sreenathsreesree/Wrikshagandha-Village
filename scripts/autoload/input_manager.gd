extends Node

## Single source of truth for player intent. The virtual joystick and the
## keyboard (desktop fallback) both feed move_vector; Player reads it.
##
## The world itself is the control. A tap on the game world is resolved
## here, the same way in every movement mode:
##   1. the GUI keeps its own touches (joystick zone, buttons, seed picker,
##      screens) — only unhandled input reaches the world;
##   2. a ray against Interactables: if one is hit — or, for small objects,
##      one lies within TAP_SELECT_TOLERANCE of the tapped ground point —
##      interact_target_requested names that exact object (Player walks to
##      it and runs its normal interact() once it's in interaction range);
##   3. a tap on the player itself (its body, or the ground within
##      PLAYER_TAP_RADIUS of its feet) is the deliberate stop:
##      stop_requested — cancels a tap-started walk and any pending
##      interaction;
##   4. otherwise a ray against the world, snapped onto the navigation mesh:
##      move_target_requested gives the destination.
## movement_mode (Joystick / Tap to Move) only chooses whether the joystick
## is available; taps work in both. Joystick or keyboard input always takes
## over from a tap-started walk (see Player).
##
## Taps are read in _unhandled_input, so anything the GUI consumes never
## reaches the world: HUD buttons, the seed picker and every open screen all
## stop their own touches. Desktop: the project emulates touch from the
## mouse, so a click (and a drag) takes the same path.
##
## The floating joystick (D-58) owns no screen area — it is drawn, not
## touched — so a short touch anywhere on the world is still a tap. In
## Joystick mode a single finger that lands on the left
## JOYSTICK_ZONE_FRACTION of the screen starts as an ordinary tap; once it
## has moved farther than TAP_MAX_MOVE it can no longer be one and becomes
## the joystick's: no longer a tap or a pinch finger, reported through
## joystick_started / joystick_moved / joystick_ended (the VirtualJoystick
## draws it and writes set_move_vector). Other fingers keep tapping and
## pinching while it is held. A second finger before that point makes a
## pinch, as always. Switching mode, losing focus, or a new press with the
## joystick's touch index (its release was lost) ends it.
##
## Dual joystick (M1, 2026-12-03): in Joystick mode a lone finger landing on
## the other (right) side of the screen becomes the camera stick the same way
## — a tap until it has moved past TAP_MAX_MOVE, then camera_stick_started /
## _moved / _ended (a second VirtualJoystick draws it and writes
## set_look_vector; look_vector_changed carries it to the camera). Both
## sticks can be held at once, each finger leaving the other's side free;
## taps, pinches and buttons work as before. While seated (joystick off) the
## camera stick is off too: the seated orbit keeps its own drag. Movement is
## relative to the view: move_vector is the sticks' and keys' direction turned
## by the camera's heading (set_view_yaw, from the camera), so up always walks
## away from the camera.
##
## Zoom (M03.5): two fingers on the world pinch — the change in their
## distance becomes zoom_requested(factor) — and the mouse wheel does the
## same on desktop. Once two fingers are down nothing is a tap (the pivot
## finger of a pinch must never walk the player); a single finger, or the
## joystick's own touches, never zoom. Main hands zoom_requested to the
## camera, which clamps it.

enum MovementMode { JOYSTICK, TAP_TO_MOVE }

signal interact_target_requested(target: Interactable)
signal move_target_requested(destination: Vector3)
signal stop_requested
signal movement_mode_changed(mode: MovementMode)
## factor < 1 = closer (zoom in), > 1 = farther (zoom out); the camera clamps.
signal zoom_requested(factor: float)
## The floating joystick's finger (D-58), in screen (canvas) pixels: where it
## first touched (the centre movement is measured from) and where it is now.
signal joystick_started(origin: Vector2, position: Vector2)
signal joystick_moved(position: Vector2)
signal joystick_ended
## The camera stick's finger (M1), as the joystick's; and the camera stick's
## (smoothed) deflection when it changes, for the camera.
signal camera_stick_started(origin: Vector2, position: Vector2)
signal camera_stick_moved(position: Vector2)
signal camera_stick_ended
signal look_vector_changed(vector: Vector2)
## A lone finger on the world that has moved past a tap (and is not the
## joystick's) moved by `relative` canvas pixels: the seated camera turns by
## it (D-62 R3); standing, nothing listens to it.
signal world_dragged(relative: Vector2)
## Two fingers on the world moved: their midpoint moved by `relative` canvas
## pixels (2026-12-03), reported alongside the pinch's zoom; the seated camera
## pans by it; standing, nothing listens to it.
signal world_panned(relative: Vector2)

## A tap, not a drag: released close to where it started, and quickly.
const TAP_MAX_MOVE := 24.0
const TAP_MAX_MSEC := 450
const RAY_LENGTH := 100.0
## A tapped world point becomes the nearest walkable (navigation-mesh)
## point if one is this close — so a tap right beside a rock or tree, where
## the mesh keeps the player's radius clear, still walks up to it. Farther
## (the top of a big obstacle, off the world's edge) is ignored.
const WALKABLE_SNAP_HORIZONTAL := 1.0
const WALKABLE_SNAP_VERTICAL := 0.6
## Small objects (flowers, mushrooms) have small collision shapes; a tap
## that lands on the ground within this distance of one selects it. About a
## fingertip's typical miss on the ground at the default camera; the same
## for every object (M02.4 audit: kept).
const TAP_SELECT_TOLERANCE := 0.45
## Tapping the ground this close to the player's feet counts as tapping
## the player (a deliberate stop), not as a one-step walk.
const PLAYER_TAP_RADIUS := 0.6
## The group the Player joins, so a tap can recognise it.
const PLAYER_GROUP := &"player"
## Stands in for a touch index when a real mouse is used without touch
## emulation.
const MOUSE_TAP_INDEX := -100
## One mouse-wheel notch changes the camera distance by this factor.
const WHEEL_ZOOM_STEP := 1.1
## The floating joystick starts only from this left part of the screen (D-58).
const JOYSTICK_ZONE_FRACTION := 0.5
## No touch (touch indices are never negative).
const NO_TOUCH := -1
## Keyboard movement actions (project.godot [input]: WASD + arrow keys).
const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const MOVE_UP := &"move_up"
const MOVE_DOWN := &"move_down"

## What Player moves by: the joystick's and the keyboard's contributions
## combined (clamped to length 1), so both share one movement path.
var move_vector: Vector2 = Vector2.ZERO
## The camera stick's deflection (M1): x turns the view, y tilts it.
var look_vector: Vector2 = Vector2.ZERO
## Joystick stays the default until Tap to Move has been play-tested.
var movement_mode: MovementMode = MovementMode.JOYSTICK

## touch index -> [start position, start msec] for presses the GUI didn't take.
var _tap_starts: Dictionary = {}
var _mouse_emulates_touch: bool = false
var _joystick_vector: Vector2 = Vector2.ZERO
var _tap_select_shape: SphereShape3D
var _keyboard_vector: Vector2 = Vector2.ZERO
## touch index -> current position, for every finger on the world (not the
## GUI), and the two-finger distance a pinch is measured from (0 = none).
var _world_touches: Dictionary = {}
var _pinch_distance: float = 0.0
## The finger that may yet become the joystick (still a tap or pinch finger)
## and where it touched down; the finger that is the joystick.
var _joystick_candidate: int = NO_TOUCH
var _joystick_origin: Vector2 = Vector2.ZERO
var _joystick_index: int = NO_TOUCH
## The camera stick's candidate finger, where it touched down, and its finger.
var _camera_candidate: int = NO_TOUCH
var _camera_origin: Vector2 = Vector2.ZERO
var _camera_index: int = NO_TOUCH
## The camera's heading (its yaw), which move_vector is turned by.
var _view_yaw: float = 0.0
## Off while seated (D-62 R3, set by Main): no finger becomes the joystick, so
## a drag anywhere is a world drag.
var _joystick_enabled: bool = true
## The lone world finger that has dragged past a tap's reach (NO_TOUCH: none):
## a drag until it lifts — every move is reported, coming back too — and,
## while the joystick is off (seated), never a tap. Cleared when that finger
## is pressed or lifted, or when the number of world fingers is not one.
var _drag_index: int = NO_TOUCH

func _ready() -> void:
	_mouse_emulates_touch = bool(ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false))

## Called by the virtual joystick every frame with its (smoothed) deflection.
func set_move_vector(vector: Vector2) -> void:
	_joystick_vector = vector
	_update_move_vector()

func _update_move_vector() -> void:
	move_vector = (_joystick_vector + _keyboard_vector).limit_length(1.0).rotated(-_view_yaw)

## The camera's heading (M1), from the camera whenever it turns: movement keeps
## to the view (up = away from the camera), even mid-step.
func set_view_yaw(yaw: float) -> void:
	if not is_finite(yaw):
		return
	_view_yaw = yaw
	_update_move_vector()

## Called by the camera stick's view every frame with its (smoothed) deflection.
func set_look_vector(vector: Vector2) -> void:
	if vector == look_vector or not vector.is_finite():
		return
	look_vector = vector
	look_vector_changed.emit(vector)

func set_movement_mode(mode: MovementMode) -> void:
	if mode == movement_mode:
		return
	movement_mode = mode
	_end_joystick()
	_end_camera_stick()
	_joystick_vector = Vector2.ZERO
	_update_move_vector()
	movement_mode_changed.emit(mode)

func set_tap_to_move(enabled: bool) -> void:
	set_movement_mode(MovementMode.TAP_TO_MOVE if enabled else MovementMode.JOYSTICK)

func is_tap_to_move() -> bool:
	return movement_mode == MovementMode.TAP_TO_MOVE

func get_movement_mode_name() -> String:
	return "tap_to_move" if is_tap_to_move() else "joystick"

## Player settings saved by SaveManager (not game progress).
func get_settings_data() -> Dictionary:
	return {"movement_mode": get_movement_mode_name()}

func apply_settings_data(data: Dictionary) -> void:
	var mode_name := String(data.get("movement_mode", "joystick"))
	set_tap_to_move(mode_name == "tap_to_move")

## Keyboard movement (desktop fallback), event-driven: on any movement key
## press/release, the keyboard vector is re-read from the actions' actual
## state. Read in _input, and never consumed, so a focused HUD button can't
## swallow a key release and leave the player walking.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	if event.is_action(MOVE_LEFT) or event.is_action(MOVE_RIGHT) or event.is_action(MOVE_UP) or event.is_action(MOVE_DOWN):
		_keyboard_vector = Input.get_vector(MOVE_LEFT, MOVE_RIGHT, MOVE_UP, MOVE_DOWN)
		_update_move_vector()

## Losing window focus can swallow key releases; never keep walking on a
## key that's no longer known to be held.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_keyboard_vector = Vector2.ZERO
		_end_joystick()
		_end_camera_stick()
		_update_move_vector()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.index == _joystick_index:
			# Its release, or a new press on its index (the release was lost).
			_end_joystick()
			if not touch.pressed:
				return
		if touch.index == _camera_index:
			_end_camera_stick()
			if not touch.pressed:
				return
		_track_touch(touch.index, touch.pressed, touch.position)
		if _world_touches.size() >= 2:
			# A second finger: this is a pinch, not a tap — for every finger.
			_tap_starts.clear()
			_joystick_candidate = NO_TOUCH
			_camera_candidate = NO_TOUCH
			return
		_track_joystick_candidate(touch.index, touch.pressed, touch.position)
		_track_camera_candidate(touch.index, touch.pressed, touch.position)
		_track_tap(touch.index, touch.pressed, touch.position)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _joystick_index:
			joystick_moved.emit(drag.position)
		elif drag.index == _joystick_candidate and drag.position.distance_to(_joystick_origin) > TAP_MAX_MOVE:
			_start_joystick(drag.index, drag.position)
		elif drag.index == _camera_index:
			camera_stick_moved.emit(drag.position)
		elif drag.index == _camera_candidate and drag.position.distance_to(_camera_origin) > TAP_MAX_MOVE:
			_start_camera_stick(drag.index, drag.position)
		else:
			_track_drag(drag.index, drag.position)
			_track_pan(drag.index, drag.position)
			_track_pinch(drag.index, drag.position)
	elif event is InputEventMouseButton and _is_wheel(event as InputEventMouseButton):
		var wheel: InputEventMouseButton = event
		if wheel.pressed:
			zoom_requested.emit(1.0 / WHEEL_ZOOM_STEP if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else WHEEL_ZOOM_STEP)
	elif event is InputEventMouseButton and not _mouse_emulates_touch:
		# Only a real mouse: touch-emulated mouse events (Android) are
		# already handled as the touches they came from.
		var click: InputEventMouseButton = event
		if click.button_index == MOUSE_BUTTON_LEFT and click.device != InputEvent.DEVICE_ID_EMULATION:
			_track_tap(MOUSE_TAP_INDEX, click.pressed, click.position)

## A lone finger landing on the joystick's side of the screen, in Joystick
## mode with no joystick held, may become the joystick; lifting it first
## leaves it a tap.
func _track_joystick_candidate(index: int, pressed: bool, screen_position: Vector2) -> void:
	if not pressed:
		if index == _joystick_candidate:
			_joystick_candidate = NO_TOUCH
		return
	_joystick_candidate = NO_TOUCH
	if movement_mode != MovementMode.JOYSTICK or _joystick_index != NO_TOUCH or not _joystick_enabled:
		return
	if screen_position.x < get_viewport().get_visible_rect().size.x * JOYSTICK_ZONE_FRACTION:
		_joystick_candidate = index
		_joystick_origin = screen_position

## The same on the other side for the camera stick (M1): Joystick mode, not
## seated, no camera stick held.
func _track_camera_candidate(index: int, pressed: bool, screen_position: Vector2) -> void:
	if not pressed:
		if index == _camera_candidate:
			_camera_candidate = NO_TOUCH
		return
	_camera_candidate = NO_TOUCH
	if movement_mode != MovementMode.JOYSTICK or _camera_index != NO_TOUCH or not _joystick_enabled:
		return
	if screen_position.x >= get_viewport().get_visible_rect().size.x * JOYSTICK_ZONE_FRACTION:
		_camera_candidate = index
		_camera_origin = screen_position

## The camera candidate moved past a tap: the camera stick's from now on, no
## longer a tap or a world (pinch) finger.
func _start_camera_stick(index: int, screen_position: Vector2) -> void:
	_camera_candidate = NO_TOUCH
	_camera_index = index
	_tap_starts.erase(index)
	_world_touches.erase(index)
	camera_stick_started.emit(_camera_origin, screen_position)

## Lets go of the camera stick (and any finger that might have become it).
func _end_camera_stick() -> void:
	_camera_candidate = NO_TOUCH
	if _camera_index == NO_TOUCH:
		return
	_camera_index = NO_TOUCH
	camera_stick_ended.emit()

## The candidate moved past a tap: it is the joystick's from now on, and no
## longer a tap or a world (pinch) finger. (A candidate is always the only
## finger on the world, so there is no pinch to restart.)
func _start_joystick(index: int, screen_position: Vector2) -> void:
	_joystick_candidate = NO_TOUCH
	_joystick_index = index
	_tap_starts.erase(index)
	_world_touches.erase(index)
	joystick_started.emit(_joystick_origin, screen_position)

## Lets go of the joystick (and any finger that might have become it).
func _end_joystick() -> void:
	_joystick_candidate = NO_TOUCH
	if _joystick_index == NO_TOUCH:
		return
	_joystick_index = NO_TOUCH
	joystick_ended.emit()

## Turns the joystick off (letting go of one held) or back on (D-62 R3).
func set_joystick_enabled(enabled: bool) -> void:
	_joystick_enabled = enabled
	if not enabled:
		_end_joystick()
		_end_camera_stick()

## A lone world finger past a tap: reports how far it moved since its last
## position (read before _track_pinch stores the new one). Once past a tap's
## reach it is the drag (_drag_index); seated, its tap start is dropped so a
## look-around that comes back near where it began is never a tap.
func _track_drag(index: int, screen_position: Vector2) -> void:
	if _world_touches.size() != 1 or not _world_touches.has(index):
		return
	if index != _drag_index:
		if not _tap_starts.has(index) or screen_position.distance_to(_tap_starts[index][0]) <= TAP_MAX_MOVE:
			return
		_drag_index = index
		if not _joystick_enabled:
			_tap_starts.erase(index)
	var previous: Vector2 = _world_touches[index]
	world_dragged.emit(screen_position - previous)

## One of exactly two world fingers moved (read before _track_pinch stores
## its new position): the midpoint of the two moves by half of its move.
func _track_pan(index: int, screen_position: Vector2) -> void:
	if _world_touches.size() != 2 or not _world_touches.has(index):
		return
	var previous: Vector2 = _world_touches[index]
	world_panned.emit((screen_position - previous) / 2.0)

func _is_wheel(event: InputEventMouseButton) -> bool:
	return event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN

## Fingers on the world come and go; whenever the set changes, a pinch
## starts again from the current distance, so a finger added or lifted
## never makes the zoom jump. Only exactly two fingers pinch.
func _track_touch(index: int, pressed: bool, screen_position: Vector2) -> void:
	if pressed:
		_world_touches[index] = screen_position
	else:
		_world_touches.erase(index)
	_pinch_distance = _two_finger_distance()
	if index == _drag_index or _world_touches.size() != 1:
		_drag_index = NO_TOUCH

func _track_pinch(index: int, screen_position: Vector2) -> void:
	if not _world_touches.has(index):
		return
	_world_touches[index] = screen_position
	var distance := _two_finger_distance()
	if _pinch_distance > 0.0 and distance > 0.0:
		# Fingers apart (distance grows) -> factor < 1 -> closer.
		zoom_requested.emit(_pinch_distance / distance)
	_pinch_distance = distance

func _two_finger_distance() -> float:
	if _world_touches.size() != 2:
		return 0.0
	var points := _world_touches.values()
	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	return a.distance_to(b)

func _track_tap(index: int, pressed: bool, screen_position: Vector2) -> void:
	if pressed:
		_tap_starts[index] = [screen_position, Time.get_ticks_msec()]
		return
	if not _tap_starts.has(index):
		return
	var start: Array = _tap_starts[index]
	_tap_starts.erase(index)
	var start_position: Vector2 = start[0]
	var start_msec: int = start[1]
	if screen_position.distance_to(start_position) > TAP_MAX_MOVE:
		return
	if Time.get_ticks_msec() - start_msec > TAP_MAX_MSEC:
		return
	_handle_tap(screen_position)

## Rays from the camera through the tapped point. Run on the next physics
## frame, where the space state is safe to query — a one-off await per tap,
## not a per-frame check.
func _handle_tap(screen_position: Vector2) -> void:
	await get_tree().physics_frame
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := camera.project_ray_origin(screen_position)
	var to := from + camera.project_ray_normal(screen_position) * RAY_LENGTH
	var space := camera.get_world_3d().direct_space_state

	# Interactables first (areas only, so terrain and props can't block or
	# be picked).
	var query := PhysicsRayQueryParameters3D.create(from, to, PhysicsLayers.INTERACTABLES)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var target := _find_interactable(hit.get("collider") as Node)
		if target:
			interact_target_requested.emit(target)
			return

	# Then the world: the first solid surface under the tap.
	var ground_query := PhysicsRayQueryParameters3D.create(from, to, PhysicsLayers.WORLD)
	var ground_hit := space.intersect_ray(ground_query)
	if ground_hit.is_empty():
		return
	var tapped_point: Vector3 = ground_hit.get("position", Vector3.ZERO)
	# Tapping the player itself means "stop". (The player's body is on the
	# world layer, so the ray can hit it directly.)
	if _is_player_tap(ground_hit.get("collider") as Node, tapped_point):
		stop_requested.emit()
		return
	# A near miss on a small object still means that object.
	var near_target := _interactable_near(space, tapped_point)
	if near_target:
		interact_target_requested.emit(near_target)
		return
	var destination: Variant = _walkable_point(camera.get_world_3d().navigation_map, tapped_point)
	if destination != null:
		move_target_requested.emit(destination)

func _is_player_tap(collider: Node, point: Vector3) -> bool:
	if collider != null and collider.is_in_group(PLAYER_GROUP):
		return true
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if player == null:
		return false
	var offset := point - player.global_position
	return Vector2(offset.x, offset.z).length() <= PLAYER_TAP_RADIUS

## The currently-interactable object whose shape lies within
## TAP_SELECT_TOLERANCE of a tapped ground point and is closest to it
## (_tap_distance: to its shape, not its centre; ties by instance id so the
## choice never depends on query order), or null. Only used when no
## interactable was hit exactly.
func _interactable_near(space: PhysicsDirectSpaceState3D, point: Vector3) -> Interactable:
	if _tap_select_shape == null:
		_tap_select_shape = SphereShape3D.new()
		_tap_select_shape.radius = TAP_SELECT_TOLERANCE
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _tap_select_shape
	params.transform = Transform3D(Basis.IDENTITY, point)
	params.collision_mask = PhysicsLayers.INTERACTABLES
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var best: Interactable = null
	var best_distance := INF
	for result: Dictionary in space.intersect_shape(params, 8):
		var candidate := _find_interactable(result.get("collider") as Node)
		if candidate == null:
			continue
		var distance := _tap_distance(candidate, point)
		if distance < best_distance or (distance == best_distance and best != null \
				and candidate.get_instance_id() < best.get_instance_id()):
			best_distance = distance
			best = candidate
	return best

## Horizontal distance from a tapped point to an object's own collision
## shape — so a large object isn't out-ranked by a small one only because
## its centre is farther away. Round shapes (sphere, cylinder, capsule)
## count their radius; any other shape counts from its centre. Generic: it
## reads the shapes, never the kind of object.
func _tap_distance(candidate: Interactable, point: Vector3) -> float:
	var best := INF
	for child in candidate.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node == null or shape_node.shape == null or shape_node.disabled:
			continue
		var reach := 0.0
		if shape_node.shape is SphereShape3D:
			reach = (shape_node.shape as SphereShape3D).radius
		elif shape_node.shape is CylinderShape3D:
			reach = (shape_node.shape as CylinderShape3D).radius
		elif shape_node.shape is CapsuleShape3D:
			reach = (shape_node.shape as CapsuleShape3D).radius
		reach *= absf(shape_node.global_basis.get_scale().x)
		var offset := shape_node.global_position - point
		best = minf(best, maxf(Vector2(offset.x, offset.z).length() - reach, 0.0))
	if best == INF:
		var offset := candidate.global_position - point
		best = Vector2(offset.x, offset.z).length()
	return best

## The navigation-mesh point for a tapped world point, or null if there is
## no walkable surface close enough. Before the navigation mesh exists (it's
## built at load) the tapped point itself is used: the player then walks
## straight there, and collisions still stop it at obstacles.
func _walkable_point(map: RID, point: Vector3) -> Variant:
	if not NavigationServer3D.map_get_closest_point_owner(map, point).is_valid():
		return point
	var closest := NavigationServer3D.map_get_closest_point(map, point)
	var offset := closest - point
	if Vector2(offset.x, offset.z).length() > WALKABLE_SNAP_HORIZONTAL:
		return null
	if absf(offset.y) > WALKABLE_SNAP_VERTICAL:
		return null
	return closest

## The hit collider itself, or the Interactable it belongs to — if it can
## be interacted with right now. An unavailable Interactable (see
## Interactable.is_interaction_available(): a locked plot, a discovery
## mid-harvest) is ignored, so the tap falls through to the ground.
func _find_interactable(node: Node) -> Interactable:
	while node:
		if node is Interactable:
			var interactable := node as Interactable
			if not interactable.is_interaction_available():
				return null
			return interactable
		node = node.get_parent()
	return null
