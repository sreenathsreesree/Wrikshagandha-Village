extends Node3D
class_name VillageRoom

## The inside of the player's house (founder's request, 26 December 2026: "can
## we do seamless entry and exit"). It is part of the village: the double door
## opens as the player comes near, they walk in, they walk out. Nothing loads,
## nothing has to be tapped.
##
## Everything indoors follows one number, depth(): 0 out in the yard, 1 a step
## past the threshold. The camera comes close with it (VillageCamera), the
## light gets used to the shade, the birds sound farther away.

signal depth_changed(depth: float)

## The floor inside the walls (x and z of the village), and where the doorway
## stands in the front wall.
const FLOOR := Rect2(-3.45, -5.93, 6.9, 4.17)
const DOORWAY := Vector3(0.0, 0.54, -1.68)
const HALF_DOOR := 0.68
## Going in: from the middle of the arugu (0) to a step inside (1).
const FROM_Z := -0.35
const TO_Z := -2.45
## The floor stands this high; someone below it is in the yard, not at the door.
const FLOOR_LEVEL := 0.3
## The leaves open for someone this near the doorway, and close behind them
## farther off than this.
const OPENS_WITHIN := 2.3
const CLOSES_BEYOND := 3.6
## Folded right back against the wall inside, out of everybody's way.
const OPEN_ANGLE := 3.02
const DOOR_SPEED := 4.6
## How much of the sky's light is left once the eyes are used to the shade.
const INDOOR_SKY := 0.80

@export var creak: AudioStream

@onready var _left: Node3D = $LeafLeft
@onready var _right: Node3D = $LeafRight
@onready var _model: MeshInstance3D = $Model
@onready var _day_fill: OmniLight3D = $DayFill
@onready var _window: SpotLight3D = $WindowLight
@onready var _lamp: OmniLight3D = $Lamp
@onready var _door_sound: AudioStreamPlayer3D = $DoorSound

var depth := 0.0
var _player: Node3D
var _open := 0.0
var _opening := false
var _daylight := 1.0

func _ready() -> void:
	_shade_the_floor(false)

func attend(player: Node3D) -> void:
	_player = player

## How far in a point of the village is: 0 outside, 1 indoors.
func depth_at(point: Vector3) -> float:
	if point.y < FLOOR_LEVEL or point.z < FLOOR.position.y - 0.2 or absf(point.x) > -FLOOR.position.x + 0.1:
		return 0.0
	var inward := smoothstep(FROM_Z, TO_Z, point.z) if point.z > TO_Z else 1.0
	if point.z > FLOOR.end.y:                  # still on the arugu: only in front of the door
		inward *= 1.0 - smoothstep(HALF_DOOR, HALF_DOOR + 0.9, absf(point.x))
	return inward

## How far from `point` (inside) one can go along `direction` before the walls,
## keeping `margin` off them. With `through_door`, straight out of the open door
## counts as room too.
func space(point: Vector3, direction: Vector3, margin: float, through_door: bool) -> float:
	var walls := FLOOR.grow(-margin)
	var far := INF
	if absf(direction.x) > 0.001:
		far = minf(far, ((walls.end.x if direction.x > 0.0 else walls.position.x) - point.x) / direction.x)
	if absf(direction.z) > 0.001:
		var to := ((walls.end.y if direction.z > 0.0 else walls.position.y) - point.z) / direction.z
		var across := point.x + direction.x * to
		if not through_door or direction.z < 0.0 or absf(across) > HALF_DOOR - margin or absf(direction.x) > 0.20 * direction.z:
			far = minf(far, to)
	return maxf(far, 0.0)

func holds(point: Vector3) -> bool:
	return point.y > FLOOR_LEVEL and FLOOR.grow(0.1).has_point(Vector2(point.x, point.z))

## Hears the day (0..1), as the rest of the village does.
func apply_time(fraction: float) -> void:
	var hour := fposmod(fraction, 1.0) * 24.0
	_daylight = smoothstep(5.4, 7.2, hour) * (1.0 - smoothstep(17.4, 18.9, hour))
	_light_up()

func _light_up() -> void:
	_day_fill.light_energy = 0.75 * _daylight
	_day_fill.visible = _daylight > 0.02
	_window.light_energy = 3.4 * _daylight
	_window.visible = _daylight > 0.02
	_lamp.light_energy = lerpf(2.3, 0.55, _daylight)

## The house's walls are being seen through from behind: the room steps aside too.
func set_aside(aside: bool) -> void:
	_model.visible = not aside
	_left.visible = not aside
	_right.visible = not aside

## What stands in the room throws a shadow only while someone is there to see it.
func _shade_the_floor(on: bool) -> void:
	_model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		return
	var at := to_local(_player.global_position)
	var now := depth_at(at)
	if now != depth:
		if (now > 0.0) != (depth > 0.0):
			_shade_the_floor(now > 0.0)
		depth = now
		depth_changed.emit(depth)
	var away := Vector2(at.x - DOORWAY.x, at.z - DOORWAY.z).length()
	var near := at.y > FLOOR_LEVEL - 0.25
	var want := holds(at) or (near and away < (CLOSES_BEYOND if _opening else OPENS_WITHIN))
	if want != _opening:
		_opening = want
		_door_sound.pitch_scale = 1.12 if want else 0.98
		_door_sound.play()
	var next := move_toward(_open, 1.0 if _opening else 0.0, delta * DOOR_SPEED * (0.35 + 0.65 * sin(PI * clampf(_open, 0.08, 0.92))) * 0.5)
	if next != _open:
		_open = next
		var turn := smoothstep(0.0, 1.0, _open) * OPEN_ANGLE
		_left.rotation.y = turn
		_right.rotation.y = PI - turn
