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

func _ready() -> void:
	super()
	light.apply_time(TimePreview.presented(WorldClock.get_fraction()))
	sound.apply_time(TimePreview.presented(WorldClock.get_fraction()))

func attach_player(player: Node3D) -> void:
	_player = player
	sound.listen(player as Player)
	($Goshala as VillageGoshala).attend(player as VillagePlayer)
	world_simulation.configure(player, null, null)
	world_simulation.time_of_day.time_updated.connect(_on_time_updated)
	_on_time_updated(world_simulation.time_of_day.day_fraction)

func _on_time_updated(day_fraction: float) -> void:
	light.apply_time(day_fraction, world_simulation.weather_controller.get_rain_intensity())
	sound.apply_time(day_fraction)

# --- The houses give way ---------------------------------------------------------

## Each building's walls (area coordinates) and its materials: while a line
## from the camera to the player passes through the walls, the building above
## knee height fades out, and back in when it is no longer in the way.
const WALLS := {
	"house": AABB(Vector3(-3.75, 0.3, -6.25), Vector3(7.5, 3.1, 4.7)),
	"hut": AABB(Vector3(11.6, 0.2, -16.7), Vector3(4.4, 2.3, 4.4)),
	"goshala": AABB(Vector3(3.7, 1.9, 11.6), Vector3(4.8, 1.6, 7.6)),
}
const CUT_SPEED := 5.0

var _cut := {"house": 0.0, "hut": 0.0, "goshala": 0.0}
var _player: Node3D

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _player == null or not _player.is_inside_tree():
		return
	var from := to_local(camera.global_position)
	var to := to_local(_player.global_position + Vector3.UP)
	for building: String in WALLS:
		var walls: AABB = WALLS[building]
		var hidden := walls.has_point(from) or walls.intersects_segment(from, to) != null
		var amount := move_toward(_cut[building], 1.0 if hidden else 0.0, CUT_SPEED * delta)
		if amount == _cut[building]:
			continue
		_cut[building] = amount
		for part: String in ([building, building + "_roof"] if building != "goshala" else ["goshala_roof"]):
			(load("res://assets/village/materials/village_%s.tres" % part) as ShaderMaterial).set_shader_parameter("cut", amount)
