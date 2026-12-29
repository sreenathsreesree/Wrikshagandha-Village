extends Node3D
class_name VillageFinery

## What the village puts on for Lamp Night: a string of mango leaves and marigolds before
## every door, a pattern on the swept earth, small lamps on the steps, a round of them
## under the great tree. On any other day none of it is there. It is hung in the course
## of the morning, never before one's eyes: one looks round, and another door is ready.

@export var arches: Array[Node3D] = []
@export var patterns: Array[Node3D] = []
## The houses in the order of the arches and of the lamps, two before each door.
@export var houses: String = ""
@export var door_lamps: PackedVector3Array
@export var rim_lamps: PackedVector3Array
@export var bowl: Mesh
@export var big_pattern: MeshInstance3D
@export var meal: Node3D
@export var kites: Array[Node3D] = []
## Behind the corners of the houses and behind the hay: where a child fits.
@export var hides: PackedVector3Array

const HUNG_BY := Vector2(6.9, 10.6)
## These are ready before one comes: the road, the flower shop, one's own door.
const FIRST := ["shelter", "player_house"]

var doors: VillageFlames
var rim: VillageFlames
var middle: VillageFlames
var player: Node3D
var on := false
var _names := PackedStringArray()

func live(of_player: Node3D) -> void:
	player = of_player
	_names = houses.split(" ", false)
	doors = _flames(door_lamps, 0.15)
	rim = _flames(rim_lamps, 0.17)
	var few := PackedVector3Array()
	for i in 9:
		var a := TAU * (i - 1) / 8.0
		few.append(big_pattern.position + (Vector3(cos(a), 0, sin(a)) * 2.55 if i > 0 else Vector3.ZERO))
	middle = _flames(few, 0.19)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_look_round)
	add_child(clock)

func _flames(places: PackedVector3Array, tall: float) -> VillageFlames:
	var f := VillageFlames.new()
	add_child(f)
	f.lay(places, bowl, tall)
	return f

## A festival day begins, or one like any other.
func dress(festive: bool) -> void:
	on = festive
	for f: VillageFlames in [doors, rim, middle]:
		f.put_out_at_once()
		f.visible = festive
	middle.visible = false
	big_pattern.visible = false
	meal.visible = false
	for k in kites:
		k.visible = false
	for i in arches.size():
		arches[i].visible = festive and (i >= _names.size() or _names[i] in FIRST or VillageDay.hour() > HUNG_BY.y)
	for q in patterns:
		q.visible = festive and VillageDay.hour() > HUNG_BY.y

## In Part One each lamp that burns again brings some of it back: the strings over the
## lane, the patterns, the leaves over every door, the clay lamps on the steps.
func for_the_story(lamps: int) -> void:
	on = false
	for i in arches.size():
		arches[i].visible = lamps >= (2 if i >= _names.size() or _names[i] == "shelter" else 4)
	for q in patterns:
		q.visible = lamps >= 3
	for f: VillageFlames in [doors, rim]:
		f.visible = lamps >= 5
	if lamps < 9:
		middle.visible = false
		big_pattern.visible = false
		meal.visible = false

func _look_round() -> void:
	if not on:
		return
	var now := VillageDay.hour()
	for i in arches.size():
		if not arches[i].visible and now > lerpf(HUNG_BY.x, HUNG_BY.y, float(i) / arches.size()) and not is_seen(arches[i].global_position):
			arches[i].visible = true
	for i in patterns.size():
		if not patterns[i].visible and now > lerpf(HUNG_BY.x, HUNG_BY.y, (i + 0.5) / patterns.size()) and not is_seen(patterns[i].global_position):
			patterns[i].visible = true

## Before one's eyes, or so near that one would notice.
func is_seen(at: Vector3) -> bool:
	var far := at.distance_to(player.global_position)
	if far < 9.0:
		return true
	var lens := get_viewport().get_camera_3d()
	return far < 60.0 and lens != null and lens.is_position_in_frustum(at + Vector3.UP)

func light_door(house: String) -> void:
	var i := _names.find(house)
	if i >= 0:
		doors.light(i * 2)
		doors.light(i * 2 + 1)

func door_of(house: String) -> int:
	return _names.find(house) * 2
