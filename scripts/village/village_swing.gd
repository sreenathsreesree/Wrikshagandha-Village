extends VillageSeat
class_name VillageSwing

## The swing under the tree: a seat that moves. Sat on, it is set going by
## itself, a little higher each time, as one does without thinking; left, it
## swings on alone and slowly comes to rest. The one who sits is carried with it.

## The beam's middle: the ropes and the board hang from it.
@export var pivot: Node3D
@export var creak: AudioStream
## From the beam down to the board's top (m).
@export var ropes: float = 1.92

const GRAVITY := 9.8
## How far it goes (radians), and how quickly it gets there.
const HIGH := 0.50
const PUSH := 0.62
const REST := 0.16

var _angle := 0.02
var _speed := 0.0
var _taken := false
var _sound: AudioStreamPlayer3D

func _ready() -> void:
	super()
	carries = true
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = creak
	_sound.volume_db = -17.0
	_sound.unit_size = 3.0
	_sound.max_distance = 12.0
	_sound.position.y = 2.4
	add_child(_sound)

func set_occupied(on: bool) -> void:
	super(on)
	_taken = on

func _physics_process(delta: float) -> void:
	if not _taken and absf(_angle) < 0.004 and absf(_speed) < 0.004:
		return
	var was := _speed
	_speed += -GRAVITY / ropes * sin(_angle) * delta
	var reach := sqrt(_angle * _angle + _speed * _speed * ropes / GRAVITY)      # how far it would go now
	if _taken:
		if reach < 0.03:
			_speed += 0.10 * delta
		_speed += signf(_speed) * PUSH * clampf(HIGH - reach, -0.4, 0.4) * delta
	else:
		_speed -= _speed * REST * delta
	_angle += _speed * delta
	pivot.rotation.x = _angle
	if was * _speed < 0.0 and reach > 0.12:
		_sound.pitch_scale = randf_range(0.9, 1.1)
		_sound.play()

## Where one sits now, and how far one leans with the ropes.
func get_sitting_transform() -> Transform3D:
	return Transform3D(get_seat_transform().basis, pivot.global_transform * Vector3(0.0, -ropes, 0.0))

func get_tilt() -> float:
	return -_angle
