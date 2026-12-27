extends Node
class_name BlockoutTuning

## Carries out what the settings board says (VillageChoices): in the picture,
## the sound, the camera, the buttons and the words. It hears of each change
## once and does only that; nothing here runs every frame.

const NATURE := &"Nature"
const THINGS := &"Things"
const MUSIC := &"Music"
const GREEN := {"less": 0.45, "medium": 0.70, "full": 1.0}
const THINNED := ["Grass", "Reed", "Paddy", "Marigold"]
const SHADOW_NEAR := 24.0

var shell: Node
var area: BlockoutArea
var hud: VillageHud
var camera: FollowCamera
var player: VillagePlayer
var widgets: BlockoutWidgets

var _shadow_far := 60.0
var _bright := 1.0
var _look_speed := Vector2(120, 60)
var _ahead := 1.0
var _boost := 2.0

## The two groups of sound; made here, before anything of the village sounds.
static func make_buses() -> void:
	for called in [NATURE, THINGS, MUSIC, VillageVoice.BUS]:
		if AudioServer.get_bus_index(called) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, called)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")

func begin() -> void:
	_shadow_far = area.light.sun.directional_shadow_max_distance
	_bright = area.light.world_environment.environment.tonemap_exposure
	_look_speed = Vector2(camera.stick_yaw_degrees_per_second, camera.stick_pitch_degrees_per_second)
	_ahead = camera.look_ahead_distance
	_boost = camera.fov_boost
	_sort_the_sounds()
	VillageChoices.on_change(_on_choice)
	_on_choice("")

func _exit_tree() -> void:
	AmbientAudioManager.ui_feedback_sound = null
	AmbientAudioManager.harvest_sound = null

func _on_choice(what: String) -> void:
	for each: String in ([what] if what != "" else VillageChoices.USUAL.keys()):
		_do(each, VillageChoices.of(each))

func _do(what: String, value: Variant) -> void:
	match what:
		"sharpness":
			hud.sharpest = float(value) / 100.0
			hud.sharpen()
		"smooth":
			hud.watching = value
			hud.sharpen()
		"shadows":
			area.light.shadows = value != "none"
			area.light.sun.directional_shadow_max_distance = SHADOW_NEAR if value == "near" else _shadow_far
		"green":
			_thin_out(GREEN[value])
		"frames":
			Engine.max_fps = value
		"brightness":
			area.light.world_environment.environment.tonemap_exposure = _bright * float(value) / 100.0
		"everything":
			_loudness(&"Master", value)
		"nature":
			_loudness(NATURE, value)
		"things":
			_loudness(THINGS, value)
		"music":
			_loudness(MUSIC, value)
		"voices":
			_loudness(VillageVoice.BUS, value)
		"mono":
			_one_ear(value)
		"always_run":
			player.set_running(value)
		"look_speed", "look_flip":
			var share := float(VillageChoices.of("look_speed")) / 100.0
			camera.stick_yaw_degrees_per_second = _look_speed.x * share
			camera.stick_pitch_degrees_per_second = _look_speed.y * share * (-1.0 if VillageChoices.of("look_flip") else 1.0)
		"button_size", "little_map":
			widgets.arrange()
		"text":
			VillageSkin.reading = float(value) / 100.0
			VillageSkin.read_again(shell)
			hud.prompts.call(&"read_again")
		"line_ground":
			shell.call(&"set_line_ground", value)
		"calm":
			camera.look_ahead_distance = 0.0 if value else _ahead
			camera.fov_boost = 0.0 if value else _boost
		"tags":
			hud.prompts.modulate.a = 1.0 if value else 0.0

func _loudness(bus: StringName, value: int) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, value <= 0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(value / 100.0, 0.001)))

func _one_ear(on: bool) -> void:
	for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
		if AudioServer.get_bus_effect(0, i) is AudioEffectStereoEnhance:
			AudioServer.remove_bus_effect(0, i)
	if on:
		var both := AudioEffectStereoEnhance.new()
		both.pan_pullout = 0.0
		AudioServer.add_bus_effect(0, both)

func _sort_the_sounds() -> void:
	var sound := area.sound
	for p: Node in [sound._day_player, sound._night_player, sound.placed, AmbientAudioManager._rest_player, AmbientAudioManager._ambience_player]:
		if p != null:
			p.set(&"bus", NATURE)
	AmbientAudioManager._sfx_player.bus = THINGS
	for kind: String in ["AudioStreamPlayer3D", "AudioStreamPlayer"]:
		for p: Node in area.find_children("*", kind, true, false):
			if p.get(&"bus") == &"Master":
				p.set(&"bus", THINGS)
	AmbientAudioManager.ui_feedback_sound = preload("res://assets/village/sounds/tap.wav")
	AmbientAudioManager.harvest_sound = preload("res://assets/village/sounds/pick.wav")

## Fewer blades and stalks; those left stand spread out as before (the level's
## generator has mixed their order).
func _thin_out(share: float) -> void:
	for node: Node in area.get_node("Planted").get_children():
		var many := node as MultiMeshInstance3D
		if many != null and THINNED.any(func(n: String) -> bool: return node.name.begins_with(n)):
			many.multimesh.visible_instance_count = -1 if share >= 1.0 else int(ceil(many.multimesh.instance_count * share))
