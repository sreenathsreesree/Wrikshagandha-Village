extends GameArea
class_name BlockoutArea

## The slice's level with its buildings and props in plain blocks (founder's
## request, 26 December 2026), laid out after their concept picture, to walk
## about in and judge before a real model is made. Plants, water, hens and the
## cow shed are the finished ones. It uses the village's own light, clock, weather and sounds, and stands beside
## the village and the Meadow without touching either. Built from
## tools/art/village/blockout/level_map.py.

## The water in the rice fields; it wears the same sky as the pond.
@export var field_water: ShaderMaterial

@onready var world_simulation: WorldSimulation = $WorldSimulation
@onready var light: VillageLight = $Light
@onready var sound: VillageSound = $Sound

func _ready() -> void:
	super()
	_on_time_updated(TimePreview.presented(WorldClock.get_fraction()))

func attach_player(player: Node3D) -> void:
	sound.listen(player as Player)
	($Goshala as VillageGoshala).attend(player as VillagePlayer)
	($Welcome/Water as BlockoutWater).attend(player as VillagePlayer)
	($Welcome/Garland as BlockoutGarland).attend(player as VillagePlayer)
	($Life/Dog/Care as VillageDogCare).attend(player as VillagePlayer)
	($LittleTree/Bed as VillageSeedBed).attend(player as VillagePlayer)
	for thing: Node in get_tree().get_nodes_in_group(&"village_gather"):
		(thing as BlockoutGather).attend(player as VillagePlayer)
	world_simulation.configure(player, null, null)
	world_simulation.time_of_day.time_updated.connect(_on_time_updated)
	_on_time_updated(world_simulation.time_of_day.day_fraction)

func _on_time_updated(day_fraction: float) -> void:
	light.apply_time(day_fraction, world_simulation.weather_controller.get_rain_intensity())
	sound.apply_time(day_fraction)
	if field_water != null:
		for sky in [&"sky_low", &"sky_high"]:
			field_water.set_shader_parameter(sky, light.water.get_shader_parameter(sky))

## The ground's height (y) at a point, for whoever is set down or walks about.
func ground_at(x: float, z: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(to_global(Vector3(x, 40.0, z)), to_global(Vector3(x, -10.0, z)), PhysicsLayers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return to_local(hit.position).y if hit.has("position") else 0.0
