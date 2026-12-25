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

const WALK_SPEED := 1.60
const RUN_SPEED := 3.95
## How quickly one pace becomes the other (m/s each second).
const PACE_CHANGE := 5.0
## Ground covered by one step (m): walking, running.
const STEP := Vector2(0.72, 1.32)

var running: bool = false
var holding_grass: bool = false
var _pace: float = WALK_SPEED
var _to_next_step: float = 0.2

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

## Leans in and lets go of the grass (the character plays it).
func give() -> void:
	gave.emit()

func _physics_process(delta: float) -> void:
	_pace = move_toward(_pace, RUN_SPEED if running else WALK_SPEED, PACE_CHANGE * delta)
	super(delta)

func _shape_input(move_vector: Vector2) -> Vector3:
	return super(move_vector) * (_pace / MAX_SPEED)

func _navigation_direction() -> Vector3:
	return super() * (_pace / MAX_SPEED)

func _update_footsteps(delta: float, speed: float) -> void:
	if speed <= 0.3:
		_to_next_step = 0.2
		return
	_to_next_step -= speed * delta
	if _to_next_step <= 0.0:
		_to_next_step = lerpf(STEP.x, STEP.y, clampf((speed - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0.0, 1.0))
		AmbientAudioManager.play_footstep_sound()
