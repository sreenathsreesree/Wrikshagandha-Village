extends Player
class_name VillagePlayer

## The Player with two paces (founder's request, 26 December 2026): an easy
## walk, and a run, changed by one button (VillageGaitButton). Everything else
## is the game's own controller: the same stick, taps, sitting and interacting;
## only how fast a full push goes is different. Footsteps fall when the feet do.
##
## In the goshala the player can also carry an armful of grass. It is only held:
## nothing goes into the bag, nothing is counted or saved.

signal pace_changed(running: bool)
signal grass_changed(holding: bool)
signal gave
signal garland_changed(shape: Mesh)
signal strokes
signal acted(act: StringName)
signal lamp_changed(holding: bool)
signal posed(clip: StringName)

const WALK_SPEED := 1.65
const RUN_SPEED := 4.10
## How quickly one pace becomes the other (m/s each second).
const PACE_CHANGE := 5.0
## Ground covered by one step (m): walking, running.
const STEP := Vector2(0.70, 1.24)
## Going down on one knee to stroke an animal, and up again (s).
const STROKES_FOR := 4.6
## Somebody stands in the way of a walk by touch: how long one goes round them after the last
## touch, how long to push at nothing before trying the other side (s), and how many times.
const ROUND_FOR := 0.7
const STALLS_AFTER := 0.5
const SIDES_TRIED := 4
## A point of the way this near to somebody cannot be reached (m).
const STANDS_ON := 0.95

var running: bool = false
var holding_grass: bool = false
## The garland carried to the great tree (BlockoutGarland), or null.
var garland: Mesh
## A small lamp in both palms (VillageLampOffer).
var holds_a_lamp: bool = false
## It is the story's own lamp (VillageInHands).
var holds_for_the_story := false
## Something soft is in the arms: nobody runs with it.
var goes_slowly := false
var _pace: float = WALK_SPEED
var _to_next_step: float = 0.2
var _in_the_way: Node3D
var _round := 0.0
var _side := 0.0
var _stalled := 0.0
var _tried := 0

func set_running(on: bool) -> void:
	if running == on:
		return
	running = on
	pace_changed.emit(on)

func hold_grass(on: bool) -> void:
	if holding_grass == on:
		return
	holding_grass = on
	grass_changed.emit(on)

func hold_garland(shape: Mesh) -> void:
	garland = shape
	garland_changed.emit(shape)

## Both arms are taken: nothing else can be picked up.
func hands_are_full() -> bool:
	return holding_grass or garland != null or holds_a_lamp

func hold_lamp(on: bool) -> void:
	holds_a_lamp = on
	lamp_changed.emit(on)

## Leans in and lets go of the grass (the character plays it).
func give() -> void:
	gave.emit()

## Kneels and strokes whoever is before them (the character plays it); no steps meanwhile.
func stroke() -> void:
	set_movement_locked(true)
	strokes.emit()

## Does something once ("offer", "greet"; in the field "plant"): the character plays it.
func act(what: StringName) -> void:
	acted.emit(what)

## Stays in a way of standing (a clip that goes round) until told otherwise ("").
func pose(clip: StringName) -> void:
	posed.emit(clip)

func _physics_process(delta: float) -> void:
	_pace = move_toward(_pace, RUN_SPEED if running and not goes_slowly else WALK_SPEED, PACE_CHANGE * delta)
	super(delta)

func _shape_input(move_vector: Vector2) -> Vector3:
	return super(move_vector) * (_pace / MAX_SPEED)

func _navigation_direction() -> Vector3:
	return _round_somebody(super() * (_pace / MAX_SPEED), get_physics_process_delta_time())

## The way found knows walls and water, not people: whoever stands on it is walked round,
## on the side one is already nearer to. Past them, or stopped by a corner, a new way is
## found from here. (By stick one slides past by oneself.)
func _round_somebody(way: Vector3, delta: float) -> Vector3:
	if way == Vector3.ZERO:
		_round = 0.0
		_stalled = 0.0
		_tried = 0
		return way
	for i in get_slide_collision_count():
		var who := get_slide_collision(i).get_collider() as CharacterBody3D
		if who != null:
			if who != _in_the_way or _round <= 0.0:
				_side = 0.0
			_in_the_way = who
			_round = ROUND_FOR
			break
	var stopped := false
	_stalled = _stalled + delta if _actual_horizontal_speed() < 0.2 else 0.0
	if _stalled > STALLS_AFTER:
		_stalled = 0.0
		_tried += 1
		stopped = true
		if _tried > SIDES_TRIED:
			_stop_navigation()
			return Vector3.ZERO
	var off := Vector3.ZERO
	if _round > 0.0 and is_instance_valid(_in_the_way):
		off = _flat(global_position - _in_the_way.global_position)
		var end := nav_agent.get_final_position()
		if _flat(end - _in_the_way.global_position).length() < STANDS_ON:
			_finish_navigation()                             # they stand where one was going
			return Vector3.ZERO
		if _flat(nav_agent.get_next_path_position() - _in_the_way.global_position).length() < STANDS_ON:
			way = _flat(end - global_position).normalized() * way.length()
	if off.length() < 0.01 or way.dot(off) > 0.0:           # nobody, or past them already
		if _round > 0.0 or stopped:
			_round = 0.0
			nav_agent.target_position = nav_agent.target_position
		return way
	_round -= delta
	var along := Vector3(-off.z, 0.0, off.x).normalized()
	if _side == 0.0:
		_side = 1.0 if along.dot(way) >= 0.0 else -1.0
	elif stopped:
		_side = -_side
	return (along * _side + off.normalized() * 0.25).normalized() * way.length()

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

func _update_footsteps(delta: float, speed: float) -> void:
	if speed <= 0.3:
		_to_next_step = 0.2
		return
	_to_next_step -= speed * delta
	if _to_next_step <= 0.0:
		_to_next_step = lerpf(STEP.x, STEP.y, clampf((speed - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0.0, 1.0))
		AmbientAudioManager.play_footstep_sound()
