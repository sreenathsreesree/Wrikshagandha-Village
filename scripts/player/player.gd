extends CharacterBody3D
class_name Player

## Moves the player from InputManager.move_vector (written by the on-screen
## joystick), with acceleration/deceleration and a smoothly-turning visual
## body. Interaction is touch-to-interact: InputManager raycasts a tap and
## names the Interactable that was touched; the player walks toward it and
## interacts the moment it's inside InteractionZone — the same interaction
## range the zone has always defined, for every kind of Interactable. The
## zone also toggles each Interactable's indicator as it enters/leaves range
## and feeds it a live proximity value, so approaching something builds
## anticipation before the harvest itself.
##
## Two sources feed the same movement code: InputManager.move_vector
## (joystick and keyboard), or a tap-started walk, where the
## NavigationAgent3D's path supplies the direction instead. Either way the
## body moves with the same acceleration and move_and_slide(), so obstacles
## block it exactly the same. Joystick/keyboard input always wins over a
## walk; a new tap replaces it.
##
## Animation hook (for future character rigs): one gameplay state —
## IDLE / WALK / INTERACT / SEATED — readable with get_animation_state() and
## announced by animation_state_changed only when it changes. It is derived
## from what the player is actually doing (real speed, the real interact()
## call) and never feeds back into movement or interaction. The current
## procedural bob/squash/facing is independent of it, except that SEATED
## settles the visual a little lower and wider (a placeholder until rigs).
## With a rig (2026-12-03: the PlayerCharacter under Visual, which reads this
## hook) procedural_body_motion is off: the facing turn stays, the bob,
## squash and seated drop are the rig's clips' to show instead.
##
## Sitting (D-57, E1): sit(spot) walks the player to the spot with the
## ordinary navigation — no teleport — and, on arriving, faces the spot's
## forward and enters SEATED; stand() leaves it. Generic: the player knows
## nothing of rest spots, cameras or the HUD (Main coordinates them) and
## sitting is never saved. While seated (D-56, D-62): joystick and keyboard
## movement are ignored — they neither stand nor move the player; tapping
## the player stands; a ground tap is ignored; tapping the seat it sits on
## changes nothing; tapping another object stands and carries on with it.
## Main stands the player for the Stand Up button with stand(), and keeps
## directional movement locked (set_movement_locked) until the camera has
## fully restored, since screen-up only maps to the usual world direction
## then. seat_ended reports when a sit attempt or a seated spell is over.

const MAX_SPEED := 4.3
const ACCELERATION := 15.0
const DECELERATION := 19.0
const TURN_SPEED := 11.0
const GRAVITY := 12.0
const BOB_HEIGHT := 0.035
const BOB_SPEED := 8.5
const SQUASH_AMOUNT := 0.045
const FOOTSTEP_INTERVAL := 0.32
const INTERACTION_RADIUS := 2.2
## Tap to Move eases off over the last stretch so arriving isn't a hard stop.
const ARRIVAL_SLOWDOWN_DISTANCE := 1.2
const ARRIVAL_MIN_SPEED := 0.35
## A path that stops making progress (pressed against something the mesh
## didn't know about) is dropped after this long.
const NAVIGATION_STUCK_SECONDS := 1.0
const NAVIGATION_STUCK_SPEED := 0.25
const DEAD_ZONE := 0.12
## Closer than this (horizontally) to the object being interacted with,
## there's no meaningful direction to face, so the facing is kept.
const FACE_TARGET_MIN_DISTANCE := 0.05

## Shapes the raw joystick deflection before it becomes a target speed.
## >1 gives finer, easier control near the center of the joystick (slow,
## precise movement) while still reaching full speed at full deflection —
## without the joystick itself needing to know anything about this.
const INPUT_RESPONSE_CURVE := 1.2

## Gameplay state for animation. INTERACT lasts exactly as long as the
## touched object's own interact() runs (a discovery's harvest beat; an
## instant farm-plot action), or until that object leaves the tree.
## SEATED lasts from arriving at a sit() spot until stand().
enum AnimState { IDLE, WALK, INTERACT, SEATED }
signal animation_state_changed(state: AnimState, previous: AnimState)
## A sit attempt or a seated spell is over: was_seated is false when the
## walk to the seat was given up before arriving.
signal seat_ended(was_seated: bool)
## WALK starts above the first speed and ends below the second (actual
## horizontal speed, m/s) — the gap stops IDLE/WALK flicker while easing
## to a stop or nudging the joystick.
const WALK_START_SPEED := 0.35
const WALK_STOP_SPEED := 0.15
## Arriving at a sit() spot: the walk must end this close (horizontally) to
## it, or the sit is given up (the spot was out of reach).
const SEAT_ARRIVAL_TOLERANCE := 0.5
## The seated cue: the visual settles this far down and this much wider.
const SEATED_VISUAL_DROP := 0.1
const SEATED_SQUASH := 0.12

## The placeholder's procedural bob, squash and seated drop on Visual; off for
## an animated rig, whose clips move the body themselves.
@export var procedural_body_motion: bool = true

@onready var interaction_zone: Area3D = $InteractionZone
@onready var visual: Node3D = $Visual
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

var _nearby_interactables: Array[Interactable] = []
var _facing_angle: float = 0.0
var _bob_time: float = 0.0
var _footstep_timer: float = 0.0
## One-shot interactables (discoveries) already harvested and animating
## away — a second tap on the same one mid-animation must not harvest it
## twice. Dropped automatically once the object is freed.
var _spent_interactables: Array[Interactable] = []
var _navigating: bool = false
var _navigation_stuck_time: float = 0.0
## The Interactable a tap asked for, while walking to it: interacted with
## the moment it enters InteractionZone (see _on_interaction_zone_area_entered).
var _approach_target: Interactable
var _animation_state: AnimState = AnimState.IDLE
## The object whose interact() is running (INTERACT), and a serial so a
## finished or superseded interaction can't end a newer one.
var _interaction_target: Interactable
var _interaction_serial: int = 0
## The object a tap chose, showing its Indicator as feedback from the tap
## until its interaction starts or the walk is cancelled or replaced.
var _selected_target: Interactable
## The spot a sit() is walking to, while the walk lasts (_seat_pending), and
## whatever asked for it (an opaque source: a repeated request from it
## neither restarts nor cancels the walk).
var _seat_spot: Transform3D
var _seat_pending: bool = false
var _seat_source: Object
## Joystick/keyboard movement is ignored while this is set (D-62): set by
## whoever coordinates the player (Main), e.g. until a camera restore ends.
var _movement_locked: bool = false

func _ready() -> void:
	interaction_zone.area_entered.connect(_on_interaction_zone_area_entered)
	interaction_zone.area_exited.connect(_on_interaction_zone_area_exited)
	InputManager.interact_target_requested.connect(_on_interact_target_requested)
	InputManager.move_target_requested.connect(_on_move_target_requested)
	InputManager.stop_requested.connect(_on_stop_requested)
	add_to_group(InputManager.PLAYER_GROUP)
	InputManager.movement_mode_changed.connect(_on_movement_mode_changed)
	_facing_angle = visual.rotation.y

func _physics_process(delta: float) -> void:
	var direction := Vector3.ZERO
	if _animation_state != AnimState.SEATED and not _movement_locked:
		direction = _shape_input(InputManager.move_vector)
	if direction != Vector3.ZERO:
		_stop_navigation()
	elif _navigating:
		direction = _navigation_direction()

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var target_velocity := direction * MAX_SPEED
	var rate := ACCELERATION if direction.length_squared() > 0.0 else DECELERATION
	horizontal_velocity = horizontal_velocity.move_toward(target_velocity, rate * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z

	move_and_slide()

	var speed := horizontal_velocity.length()
	if _navigating:
		_update_navigation_progress(delta, speed)
	_update_movement_animation_state(_actual_horizontal_speed())
	_update_facing(direction, delta)
	_update_walk_bob(delta, speed)
	_update_footsteps(delta, speed)
	_update_nearby_proximity()

## Converts the raw (already 0..1, already dead-zoned by the joystick)
## input vector into a movement direction, applying a response curve to
## the magnitude only — direction is untouched, so diagonals stay
## correctly normalized regardless of the curve.
func _shape_input(move_vector: Vector2) -> Vector3:
	var magnitude := move_vector.length()
	if magnitude < DEAD_ZONE:
		return Vector3.ZERO
	var shaped_magnitude := pow(clamp(magnitude, 0.0, 1.0), INPUT_RESPONSE_CURVE)
	var shaped := move_vector.normalized() * shaped_magnitude
	return Vector3(shaped.x, 0.0, shaped.y)

func _update_facing(direction: Vector3, delta: float) -> void:
	if direction.length_squared() > 0.01:
		# Node3D's local forward is -Z, which a yaw of a turns to (-sin a, -cos a):
		# so sin(a)=-dx, cos(a)=-dz. (Before 2026-12-03 this read atan2(dx, -dz),
		# which mirrored any sideways facing — unseen on the round placeholder.)
		_facing_angle = atan2(-direction.x, -direction.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, _facing_angle, TURN_SPEED * delta)

func _update_walk_bob(delta: float, speed: float) -> void:
	if not procedural_body_motion:
		return
	var speed_ratio := clampf(speed / MAX_SPEED, 0.0, 1.0)
	if speed > 0.1:
		_bob_time += delta * BOB_SPEED * speed_ratio
		visual.position.y = abs(sin(_bob_time)) * BOB_HEIGHT
	else:
		_bob_time = 0.0
		var rest_height := -SEATED_VISUAL_DROP if _animation_state == AnimState.SEATED else 0.0
		visual.position.y = lerp(visual.position.y, rest_height, 10.0 * delta)

	# Subtle squash/stretch: a touch shorter and wider while accelerating
	# hard, a touch taller and thinner at full speed — smoothed so it never
	# snaps, and kept gentle so it reads as weight, not cartoon bounce.
	var target_stretch := speed_ratio * SQUASH_AMOUNT
	var target_scale := Vector3(1.0 - target_stretch * 0.5, 1.0 + target_stretch, 1.0 - target_stretch * 0.5)
	if _animation_state == AnimState.SEATED:
		target_scale = Vector3(1.0 + SEATED_SQUASH * 0.5, 1.0 - SEATED_SQUASH, 1.0 + SEATED_SQUASH * 0.5)
	visual.scale = visual.scale.lerp(target_scale, 8.0 * delta)

func _update_footsteps(delta: float, speed: float) -> void:
	if speed <= 0.3:
		_footstep_timer = 0.0
		return
	_footstep_timer -= delta * (speed / MAX_SPEED)
	if _footstep_timer <= 0.0:
		_footstep_timer = FOOTSTEP_INTERVAL
		AmbientAudioManager.play_footstep_sound()

func _update_nearby_proximity() -> void:
	if _nearby_interactables.is_empty():
		return
	var nearest := _find_nearest_interactable()
	if nearest == null:
		return
	var distance := global_position.distance_to(nearest.global_position)
	var t := 1.0 - clampf(distance / INTERACTION_RADIUS, 0.0, 1.0)
	nearest.update_proximity(t)

## The in-range object nearest the player — the one whose indicator gets
## the live proximity reaction when several (e.g. neighbouring farm plots)
## are in range at once. Interaction itself always goes to the object that
## was tapped (_on_interact_target_requested), never to "the nearest".
func _find_nearest_interactable() -> Interactable:
	var nearest: Interactable = null
	var nearest_distance := INF
	for interactable in _nearby_interactables:
		if not is_instance_valid(interactable):
			continue
		var distance := global_position.distance_to(interactable.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = interactable
	return nearest

func _on_interaction_zone_area_entered(area: Area3D) -> void:
	if not (area is Interactable):
		return
	var interactable: Interactable = area
	if not _nearby_interactables.has(interactable):
		_nearby_interactables.append(interactable)
		interactable.set_highlighted(true)
	if interactable == _approach_target:
		_stop_navigation()
		_interact_with(interactable)

func _on_interaction_zone_area_exited(area: Area3D) -> void:
	if not (area is Interactable):
		return
	var interactable: Interactable = area
	_nearby_interactables.erase(interactable)
	interactable.set_highlighted(false)

## A tap landed on this exact Interactable (see InputManager). Already in
## interaction range: interact now. Otherwise walk toward it (the path ends
## on the walkable ground nearest the object, so the player never needs to
## stand inside it) and interact when it enters InteractionZone. A tap on
## the seat being walked to (D3) or sat on (D-56) changes nothing.
func _on_interact_target_requested(target: Interactable) -> void:
	if not is_instance_valid(target):
		return
	if target == _seat_source and (_seat_pending or _animation_state == AnimState.SEATED):
		return
	stand()
	if _nearby_interactables.has(target):
		_stop_navigation()
		_set_selected_target(target)
		_interact_with(target)
		return
	_start_navigation(target.global_position)
	_approach_target = target
	_set_selected_target(target)

func _on_move_target_requested(destination: Vector3) -> void:
	if _animation_state == AnimState.SEATED:
		return
	_start_navigation(destination)
	if _navigating:
		_spawn_destination_marker(destination)

func _on_movement_mode_changed(_mode: int) -> void:
	_stop_navigation()

## Tapping the player: the deliberate stop. Ends a tap-started walk and
## drops any pending interaction (or sit); stands a seated player; harmless
## when already standing still.
func _on_stop_requested() -> void:
	stand()
	_stop_navigation()

# --- Sitting (D-57) ------------------------------------------------------------------

## Walks to `spot` with the ordinary navigation and sits there on arriving
## (see _finish_navigation). A repeated request from the same source while
## walking, or any request while seated, changes nothing.
func sit(spot: Transform3D, source: Object = null) -> void:
	if _animation_state == AnimState.SEATED:
		return
	if _seat_pending and source == _seat_source:
		return
	_start_navigation(spot.origin)
	_seat_spot = spot
	_seat_source = source
	_seat_pending = true

## Ignores joystick/keyboard movement while `locked` (D-62); a tap-started
## walk is unaffected. Generic: the caller decides when.
func set_movement_locked(locked: bool) -> void:
	_movement_locked = locked

## Leaves SEATED (no-op otherwise).
func stand() -> void:
	if _animation_state != AnimState.SEATED:
		return
	_seat_source = null
	_set_animation_state(AnimState.IDLE)
	seat_ended.emit(true)

## A walk ended without arriving at the seat: the sit is given up.
func _cancel_pending_seat() -> void:
	if not _seat_pending:
		return
	_seat_pending = false
	_seat_source = null
	seat_ended.emit(false)

## The walk reached its end. A pending sit is taken if the player really
## stands at the spot (else given up): the player turns to the spot's
## forward (-Z, the usual eased turn) and is SEATED.
func _finish_navigation() -> void:
	var seat := _seat_pending
	_seat_pending = false
	_stop_navigation()
	if not seat:
		return
	var offset: Vector3 = _seat_spot.origin - global_position
	offset.y = 0.0
	if offset.length() > SEAT_ARRIVAL_TOLERANCE:
		_seat_source = null
		seat_ended.emit(false)
		return
	var forward: Vector3 = -_seat_spot.basis.z
	forward.y = 0.0
	if forward.length() >= FACE_TARGET_MIN_DISTANCE:
		_facing_angle = atan2(-forward.x, -forward.z)
	_set_animation_state(AnimState.SEATED)

# --- Tap to Move -----------------------------------------------------------------

## A new tap simply replaces the destination — the path is recomputed from
## wherever the player is now, mid-walk or not.
func _start_navigation(destination: Vector3) -> void:
	_cancel_pending_seat()
	_approach_target = null
	_set_selected_target(null)
	nav_agent.target_position = destination
	_navigating = true
	_navigation_stuck_time = 0.0

func _stop_navigation() -> void:
	_cancel_pending_seat()
	_navigating = false
	_approach_target = null
	_set_selected_target(null)
	_navigation_stuck_time = 0.0

## Direction toward the next corner of the agent's path, scaled down over
## the last stretch. Called from _physics_process only while navigating.
## Without a navigation path (the mesh is still being built at load) the
## player heads straight for the target; move_and_slide() still stops it at
## obstacles, and the stall timeout ends the walk.
func _navigation_direction() -> Vector3:
	var next := nav_agent.get_next_path_position()
	var goal := nav_agent.get_final_position()
	if nav_agent.get_current_navigation_path().is_empty():
		next = nav_agent.target_position
		goal = next
		var remaining := next - global_position
		remaining.y = 0.0
		if remaining.length() <= nav_agent.target_desired_distance:
			_finish_navigation()
			return Vector3.ZERO
	elif nav_agent.is_navigation_finished():
		_finish_navigation()
		return Vector3.ZERO
	var to_next := next - global_position
	to_next.y = 0.0
	if to_next.length() < 0.01:
		return Vector3.ZERO
	var to_goal := goal - global_position
	to_goal.y = 0.0
	var pace := clampf(to_goal.length() / ARRIVAL_SLOWDOWN_DISTANCE, ARRIVAL_MIN_SPEED, 1.0)
	return to_next.normalized() * pace

## Giving up on a walk whose target vanished or that has stalled against
## something. (Reaching a tapped Interactable is handled by the zone's
## area_entered signal, not here.)
func _update_navigation_progress(delta: float, speed: float) -> void:
	if _approach_target != null and not is_instance_valid(_approach_target):
		_stop_navigation()
		return
	if speed < NAVIGATION_STUCK_SPEED:
		_navigation_stuck_time += delta
		if _navigation_stuck_time >= NAVIGATION_STUCK_SECONDS:
			_stop_navigation()
	else:
		_navigation_stuck_time = 0.0

## A quiet acknowledgement of where a tap will take the player: the same
## small, self-clearing burst the farm uses for dust, in a pale tint.
func _spawn_destination_marker(destination: Vector3) -> void:
	var burst := Interactable.HarvestBurstScene.instantiate() as HarvestBurst
	if burst == null:
		return
	burst.tint = Color(0.95, 0.95, 0.88, 1.0)
	burst.burst_radius = 0.22
	burst.vertical = 0.25
	burst.start_height = 0.03
	get_parent().add_child(burst)
	burst.global_position = destination

## The one place interact() is called, whichever way it was asked for.
## Awaited only to know when the interaction ends (for the INTERACT
## state); callers never wait on it.
func _interact_with(target: Interactable) -> void:
	_set_selected_target(null)
	# filter() returns an untyped Array: assign() keeps the typed list (a
	# plain "=" raised a script error and aborted every interaction once a
	# one-shot discovery had been collected). The element stays untyped so a
	# freed one can be tested.
	_spent_interactables.assign(_spent_interactables.filter(
		func(spent: Variant) -> bool: return is_instance_valid(spent)
	))
	if _spent_interactables.has(target) or not target.is_interaction_available():
		return
	_face_target(target)
	# Only stop tracking it if it's actually gone (or about to be) after
	# this interaction — a one-shot discovery with remove_on_harvest is
	# dropped before it starts so a second press/tap can't double-harvest
	# it mid-animation, but a persistent multi-state interactable (e.g. a
	# FarmPlot cycling through prepare/plant/water/harvest) must stay
	# tracked so the next tap keeps landing on it.
	if target.remove_on_harvest:
		_nearby_interactables.erase(target)
		_spent_interactables.append(target)
	var serial := _begin_interaction(target)
	# interact() may or may not await, depending on the object.
	@warning_ignore("redundant_await")
	await target.interact()
	_end_interaction(serial)

## Tap feedback on the object's own Indicator (Interactable.set_tap_selected):
## the old choice is released, the new one acknowledged. Re-tapping the same
## object acknowledges it again. Generic — any Interactable.
func _set_selected_target(target: Interactable) -> void:
	if target == null and _selected_target == null:
		return
	if _selected_target != null and is_instance_valid(_selected_target):
		_selected_target.set_tap_selected(false)
	_selected_target = target
	if target != null:
		target.set_tap_selected(true)

## Puts the player on a spot — e.g. an area entry marker when Main changes
## area (M03.2). Ends any tap-started walk and pending interaction (the same
## stop as tapping the player, standing a seated player), drops leftover
## momentum and faces the spot's forward (-Z), snapped rather than turned
## since it's a new place. Generic: knows nothing about areas.
func place_at(spot: Transform3D) -> void:
	_stop_navigation()
	velocity = Vector3.ZERO
	global_position = spot.origin
	stand()
	var forward: Vector3 = -spot.basis.z
	forward.y = 0.0
	if forward.length() < FACE_TARGET_MIN_DISTANCE:
		return
	# Node3D's local forward is -Z, which a yaw of a turns to (-sin a, -cos a):
	# so sin(a)=-dx, cos(a)=-dz. (Before 2026-12-03 this read atan2(dx, -dz),
	# which mirrored any sideways facing — unseen on the round placeholder.)
	_facing_angle = atan2(-forward.x, -forward.z)
	visual.rotation.y = _facing_angle

## Turn toward the object about to be interacted with — once, at the
## interaction boundary, never while walking. It only sets the facing that
## _update_facing() already eases the visual toward, so the turn is the
## same smooth one as movement, not a snap. From the target's position
## alone (whatever kind of object it is), horizontal only.
func _face_target(target: Interactable) -> void:
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	if to_target.length() < FACE_TARGET_MIN_DISTANCE:
		return
	# Node3D's local forward is -Z, which a yaw of a turns to (-sin a, -cos a):
	# so sin(a)=-dx, cos(a)=-dz. (Before 2026-12-03 this read atan2(dx, -dz),
	# which mirrored any sideways facing — unseen on the round placeholder.)
	_facing_angle = atan2(-to_target.x, -to_target.z)

# --- Animation state hook ------------------------------------------------------------

func get_animation_state() -> AnimState:
	return _animation_state

## The spot the current (or last) sit() was given — read by an animated rig to
## line its seated pose up with the seat. Never changes anything.
func get_seat_transform() -> Transform3D:
	return _seat_spot

## The only place the state changes and the only emitter of
## animation_state_changed. Describes gameplay; never changes it.
func _set_animation_state(state: AnimState) -> void:
	if state == _animation_state:
		return
	var previous := _animation_state
	_animation_state = state
	animation_state_changed.emit(state, previous)

## How fast the body actually moved in the last physics step (after
## collisions) — pushing against a rock isn't walking.
func _actual_horizontal_speed() -> float:
	var real := get_real_velocity()
	return Vector2(real.x, real.z).length()

## IDLE <-> WALK from actual horizontal speed (with hysteresis), evaluated in
## the existing physics step. INTERACT is left alone until it ends, SEATED
## until stand().
func _update_movement_animation_state(speed: float) -> void:
	if _animation_state == AnimState.INTERACT or _animation_state == AnimState.SEATED:
		return
	if _animation_state == AnimState.WALK:
		if speed < WALK_STOP_SPEED:
			_set_animation_state(AnimState.IDLE)
	elif speed > WALK_START_SPEED:
		_set_animation_state(AnimState.WALK)

func _begin_interaction(target: Interactable) -> int:
	_release_interaction_target()
	_interaction_serial += 1
	_interaction_target = target
	target.tree_exiting.connect(_on_interaction_target_exiting)
	_set_animation_state(AnimState.INTERACT)
	return _interaction_serial

## Ends the INTERACT state for this interaction only (an older one ending
## late is ignored), back to WALK if the player is moving, else IDLE.
func _end_interaction(serial: int) -> void:
	if serial != _interaction_serial or _interaction_target == null:
		return
	_release_interaction_target()
	if _animation_state == AnimState.SEATED:
		return
	var moving := _actual_horizontal_speed() >= WALK_STOP_SPEED
	_set_animation_state(AnimState.WALK if moving else AnimState.IDLE)

## The object vanished mid-interaction (e.g. its area unloaded): end it.
func _on_interaction_target_exiting() -> void:
	_end_interaction(_interaction_serial)

func _release_interaction_target() -> void:
	if _interaction_target != null and is_instance_valid(_interaction_target):
		if _interaction_target.tree_exiting.is_connected(_on_interaction_target_exiting):
			_interaction_target.tree_exiting.disconnect(_on_interaction_target_exiting)
	_interaction_target = null
