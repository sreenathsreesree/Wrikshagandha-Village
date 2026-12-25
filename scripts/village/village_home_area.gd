extends GameArea
class_name VillageHomeArea

## Inside the player's small house. World content only. The light comes from
## the window: brighter by day, and after dusk the lamp in its niche takes
## over. The hour is the one the village shows (time waits while indoors, as
## in the game's other house).

@onready var _window: SpotLight3D = $WindowLight
@onready var _lamp: OmniLight3D = $Lamp
@onready var _flame: Node3D = $Lamp/Flame
@onready var _fill: OmniLight3D = $Fill
@onready var _sound: VillageSound = $Sound
@onready var _environment: WorldEnvironment = $WorldEnvironment

const DAY_AMBIENT := Color(1.0, 0.90, 0.76)
const NIGHT_AMBIENT := Color(0.42, 0.38, 0.46)

func attach_player(player: Node3D) -> void:
	_sound.listen(player as Player)

func _enter_tree() -> void:
	_set_light.call_deferred()

func _set_light() -> void:
	var fraction := TimePreview.presented(WorldClock.get_fraction())
	var hour := fraction * 24.0
	_sound.apply_time(fraction)
	var day := smoothstep(5.4, 7.2, hour) * (1.0 - smoothstep(17.2, 18.9, hour))
	_window.light_energy = 9.0 * day
	_fill.light_energy = lerpf(0.10, 0.75, day)
	_lamp.light_energy = lerpf(2.6, 0.5, day)
	_flame.visible = true
	var env := _environment.environment
	env.ambient_light_color = NIGHT_AMBIENT.lerp(DAY_AMBIENT, day)
	env.ambient_light_energy = lerpf(0.42, 0.95, day)
