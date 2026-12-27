extends GameArea
class_name VillageArea

## The Telugu village (2026-12-25, vertical slice): a small home, a neighbour's
## chuttillu, a well, a paddy and a lotus pond. World content only, exactly
## like the Meadow: Main owns the player, camera and HUD and hands the player
## over once. It uses the game's own WorldSimulation (clock, weather, birds,
## the Time of Day setting) but paints its light itself (VillageLight), so the
## simulation is given no sun or sky of its own to paint.

@onready var world_simulation: WorldSimulation = $WorldSimulation
@onready var light: VillageLight = $Light
@onready var sound: VillageSound = $Sound
@onready var room: VillageRoom = $Room

func _ready() -> void:
	super()
	for building: String in TURNED:
		_placed[building] = Transform3D(Basis(Vector3.UP, deg_to_rad(TURNED[building][1])), TURNED[building][0]).affine_inverse()
	light.apply_time(TimePreview.presented(WorldClock.get_fraction()))
	sound.apply_time(TimePreview.presented(WorldClock.get_fraction()))
	room.apply_time(TimePreview.presented(WorldClock.get_fraction()))

func attach_player(player: Node3D) -> void:
	_player = player
	sound.listen(player as Player)
	($Goshala as VillageGoshala).attend(player as VillagePlayer)
	room.attend(player)
	if not room.depth_changed.is_connected(_on_depth_changed):
		room.depth_changed.connect(_on_depth_changed)
	world_simulation.configure(player, null, null)
	world_simulation.time_of_day.time_updated.connect(_on_time_updated)
	_on_time_updated(world_simulation.time_of_day.day_fraction)

func _on_time_updated(day_fraction: float) -> void:
	light.apply_time(day_fraction, world_simulation.weather_controller.get_rain_intensity())
	sound.apply_time(day_fraction)
	room.apply_time(day_fraction)

## Stepping indoors: the eyes get used to the shade, the outdoors sounds
## farther off, and it does not rain on the bed.
func _on_depth_changed(depth: float) -> void:
	light.sky_share = lerpf(1.0, VillageRoom.INDOOR_SKY, depth)
	sound.indoors = depth
	(world_simulation.get_node("Rain") as Node3D).visible = depth < 0.6
	var character := _player.get_node_or_null(^"Visual/Character") as VillageCharacter
	if character != null:
		character.set_shade(depth)

# --- The houses give way ---------------------------------------------------------

## Each building's walls (area coordinates) and its materials: while a line
## from the camera to the player passes through the walls, the building above
## knee height fades out, and back in when it is no longer in the way.
const WALLS := {
	"house": AABB(Vector3(-3.75, 0.3, -6.25), Vector3(7.5, 3.1, 4.7)),
	"hut": AABB(Vector3(11.6, 0.2, -16.7), Vector3(4.4, 2.3, 4.4)),
	"goshala": AABB(Vector3(3.7, 1.9, 11.6), Vector3(4.8, 1.6, 7.6)),
}
## The houses of the square stand turned towards the banyan: where each one is,
## its turn in degrees (tools/art/village/layout.py), and its walls as if it
## were not turned.
const TURNED := {
	"sheet": [Vector3(-9.6, 0.0, -47.6), 48.0, AABB(Vector3(-3.7, 1.0, -3.3), Vector3(7.4, 3.3, 4.85))],
	"midde": [Vector3(12.6, 0.0, -48.4), -46.0, AABB(Vector3(-4.8, 0.5, -3.6), Vector3(8.6, 3.4, 5.2))],
	"potter": [Vector3(15.4, 0.0, -34.4), -84.0, AABB(Vector3(-2.7, 0.3, -3.3), Vector3(5.4, 2.6, 3.9))],
	"weaver": [Vector3(-11.6, 0.0, -33.0), 80.0, AABB(Vector3(-3.5, 0.5, -3.3), Vector3(7.0, 3.2, 4.0))],
}
## The white house can be climbed. From this high on its stair, and on its
## terrace, it stays whole under the feet and only its upper room gives way.
const CLIMBING := 0.7
const UPPER_ROOM := AABB(Vector3(0.4, 3.5, -3.5), Vector3(3.4, 2.6, 3.5))
const CUT_HEIGHT := 0.95
const CUT_HEIGHT_TERRACE := 3.75
const PARTS := {"goshala": ["goshala_roof"], "sheet": ["sheet"]}
const CUT_SPEED := 5.0
const MATERIAL := "res://assets/village/materials/village_%s.tres"

var _cut := {}
var _placed := {}
var _climbing := false
var _player: Node3D

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _player == null or not _player.is_inside_tree():
		return
	var from := to_local(camera.global_position)
	var to := to_local(_player.global_position + Vector3.UP)
	for building: String in WALLS:
		var hidden := _in_the_way(WALLS[building], from, to)
		if building == "house" and room.depth_at(to_local(_player.global_position)) > 0.05:
			hidden = false                       # they are in it, or on the way in
		if _give_way(building, hidden, delta) and building == "house":
			room.set_aside(_cut[building] > 0.35)
	for building: String in TURNED:
		var turned: Transform3D = _placed[building]
		var walls: AABB = TURNED[building][2]
		if building == "midde":
			var above := (turned * to).y > CLIMBING + 1.0 and walls.grow(0.6).has_point(Vector3((turned * to).x, 1.0, (turned * to).z))
			if above != _climbing:
				_climbing = above
				for part: String in ["midde", "midde_roof"]:
					(load(MATERIAL % part) as ShaderMaterial).set_shader_parameter("cut_height", CUT_HEIGHT_TERRACE if above else CUT_HEIGHT)
			if above:
				walls = UPPER_ROOM
		_give_way(building, _in_the_way(walls, turned * from, turned * to), delta)

func _in_the_way(walls: AABB, from: Vector3, to: Vector3) -> bool:
	return walls.has_point(from) or walls.intersects_segment(from, to) != null

## Eases a building towards hidden or whole; says whether anything changed.
func _give_way(building: String, hidden: bool, delta: float) -> bool:
	var before: float = _cut.get(building, 0.0)
	var amount := move_toward(before, 1.0 if hidden else 0.0, CUT_SPEED * delta)
	if amount == before:
		return false
	_cut[building] = amount
	for part: String in PARTS.get(building, [building, building + "_roof"]):
		(load(MATERIAL % part) as ShaderMaterial).set_shader_parameter("cut", amount)
	return true
