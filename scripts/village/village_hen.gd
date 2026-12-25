extends Node3D
class_name VillageHen

## A hen about the yard: pecks, looks up, wanders a few steps, and hurries off
## when someone comes too close. Purely alive scenery: no collider, no save,
## and it stays near where it was placed.

@export var roam: float = 2.4
@export var tint: Color = Color(1, 1, 1)
## Places it will not walk into, (x, z, radius) in the area's coordinates.
const KEEP_OUT := [Vector3(2.75, 3.0, 0.95), Vector3(-4.6, 2.7, 1.25), Vector3(0.0, -3.0, 4.6), Vector3(13.8, -14.5, 3.0), Vector3(8.6, 6.2, 5.6)]
const STROLL := 0.45
const HURRY := 2.3
const SHY := 1.5

var _home: Vector3
var _goal: Vector3
var _speed := 0.0
var _wait := 0.0
var _beat := 0.0
var _rng := RandomNumberGenerator.new()
var _player: Node3D
@onready var _body: Node3D = $Body

func _ready() -> void:
	_home = position
	_goal = position
	_rng.seed = hash(name)
	_wait = _rng.randf_range(0.5, 3.0)
	rotation.y = _rng.randf_range(0.0, TAU)

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(InputManager.PLAYER_GROUP) as Node3D
	if _player != null and _player.is_inside_tree():
		var away := global_position - _player.global_position
		away.y = 0.0
		if away.length() < SHY and _speed < HURRY:
			_goal = _allowed(position + (away.normalized() if away.length() > 0.05 else Vector3.RIGHT).rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7)) * 2.2)
			_speed = HURRY
	_beat += delta
	var step := _goal - position
	step.y = 0.0
	if _speed > 0.0 and step.length() > 0.06:
		var ahead := step.normalized()
		position += ahead * minf(_speed * delta, step.length())
		rotation.y = lerp_angle(rotation.y, atan2(-ahead.x, -ahead.z), 1.0 - exp(-9.0 * delta))
		_body.position.y = absf(sin(_beat * (9.0 + _speed * 4.0))) * 0.018
		_body.rotation.x = sin(_beat * (9.0 + _speed * 4.0)) * 0.10
		return
	if _speed > 0.0:
		_speed = 0.0
		_wait = _rng.randf_range(1.5, 5.0)
	_wait -= delta
	# peck, peck, look up
	var t := fmod(_beat, 2.6)
	var dip := maxf(sin(t * 9.0), 0.0) if t < 1.4 else 0.0
	_body.rotation.x = lerpf(_body.rotation.x, -dip * 0.75, 1.0 - exp(-18.0 * delta))
	_body.position.y = 0.0
	if _wait <= 0.0:
		_goal = _allowed(_home + Vector3(_rng.randf_range(-roam, roam), 0.0, _rng.randf_range(-roam, roam)))
		_speed = STROLL

func _allowed(point: Vector3) -> Vector3:
	var off := point - _home
	off.y = 0.0
	point = _home + off.limit_length(roam + 1.2)
	for k: Vector3 in KEEP_OUT:
		var d := Vector2(point.x - k.x, point.z - k.y)
		if d.length() < k.z:
			d = (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * k.z
			point = Vector3(k.x + d.x, point.y, k.y + d.y)
	point.y = _home.y
	return point
