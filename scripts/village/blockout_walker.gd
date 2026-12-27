extends Node3D
class_name BlockoutWalker

## A block that stands for a person or an animal: a person goes round their
## places and waits at each, an animal strays about where it belongs. It only
## shows where life will be; it cannot be talked to.

## Places to go round, in the area (x, z) and how long to stay (s). Empty: an animal.
@export var stops: PackedVector3Array = PackedVector3Array()
@export var pace: float = 1.0
@export var roam: float = 0.0

const TURN := 4.0
const FOOTING_EVERY := 6

var _home: Vector3
var _target: Vector3
var _wait := 0.0
var _next := 0
var _frame := 0
var _y := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_home = position
	_target = position
	_y = position.y
	_rng.seed = hash(name)
	_frame = _rng.randi_range(0, FOOTING_EVERY)
	_wait = _rng.randf_range(0.5, 4.0)

func _physics_process(delta: float) -> void:
	var way := Vector2(_target.x - position.x, _target.z - position.z)
	if way.length() > 0.12:
		var step := way.normalized() * minf(pace * delta, way.length())
		position.x += step.x
		position.z += step.y
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), 1.0 - exp(-TURN * delta))
		_frame += 1
		if _frame % FOOTING_EVERY == 0:
			_y = (get_parent().get_parent() as BlockoutArea).ground_at(position.x, position.z)
		position.y = lerpf(position.y, _y, 1.0 - exp(-10.0 * delta))
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if stops.is_empty():
		var there := Vector2.from_angle(_rng.randf() * TAU) * roam * sqrt(_rng.randf())
		_target = Vector3(_home.x + there.x, 0.0, _home.z + there.y)
		_wait = _rng.randf_range(2.0, 9.0)
	else:
		_target = Vector3(stops[_next].x, 0.0, stops[_next].y)
		_wait = stops[_next].z
		_next = (_next + 1) % stops.size()
