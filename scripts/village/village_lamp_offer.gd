extends Interactable
class_name VillageLampOffer

## One's own lamp: carried down through the dark in both palms like everybody's, then
## down on a knee at the last step, and it is on the water. When it is over there is a
## light to take home (VillageHomeLight). If one has made a pot at Kumar's wheel today,
## it is that one, small, that burns.

signal was_set

const LETS_GO := 1.75
const WHOLE := 3.4

@export var in_the_hands: Node3D

## The other light has answered: this one is for one's own door.
var takes_home := false
var _lamps: VillageLamps
var _player: VillagePlayer
var _busy := false
var _light: OmniLight3D
var _skeleton: Skeleton3D
var _clock := 0.0
var _hands := [-1, -1]

func _ready() -> void:
	remove_on_harvest = false
	in_the_hands.visible = false
	set_process(false)

func attend(lamps: VillageLamps, player: VillagePlayer) -> void:
	_lamps = lamps
	_player = player
	var flame := MeshInstance3D.new()
	flame.mesh = VillageGlow.flame()
	flame.position.y = 0.045
	flame.scale = Vector3.ONE * 0.15
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	in_the_hands.add_child(flame)
	var air := VillageGlow.many(1, VillageGlow.air(0.95), true)
	in_the_hands.add_child(air)
	air.multimesh.visible_instance_count = 1
	air.multimesh.set_instance_transform(0, Transform3D(Basis(), Vector3(0, 0.12, 0)))
	air.multimesh.set_instance_color(0, Color(1.0, 0.56, 0.20, 0.30))
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.60, 0.27)
	_light.omni_range = 5.0
	_light.omni_attenuation = 1.3
	_light.position.y = 0.16
	in_the_hands.add_child(_light)
	set_process(true)

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if _lamps != null and not _busy and _lamps.can_set_mine() and not VillageStory.forbids("lamp"):
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _busy or _lamps == null:
		return false
	_busy = true
	_player.set_movement_locked(true)
	var out := (global_basis * Vector3.FORWARD).normalized()
	_player._facing_angle = atan2(-out.x, -out.z)
	_player.act(&"offer")
	await get_tree().create_timer(LETS_GO).timeout
	_lamps.set_mine(_lamps.to_local(in_the_hands.global_position + out * 0.12))
	AmbientAudioManager.play_harvest_sound()
	await get_tree().create_timer(WHOLE - LETS_GO).timeout
	_player.set_movement_locked(false)
	was_set.emit()
	_busy = false
	return true

func is_carried() -> bool:
	return in_the_hands.visible

## In both palms, on the way and while it is set down.
func _process(delta: float) -> void:
	if _player.holds_for_the_story:
		in_the_hands.visible = false
		return
	var carried := (_lamps.can_set_mine() or takes_home) and not _player.holding_grass and _player.garland == null and _player.get_animation_state() != Player.AnimState.SEATED
	if carried != _player.holds_a_lamp:
		_player.hold_lamp(carried)
	in_the_hands.visible = carried
	if not carried:
		return
	if _skeleton == null or not is_instance_valid(_skeleton):
		_skeleton = _player.get_node(^"Visual/Character").find_child("Skeleton3D", true, false) as Skeleton3D
		_hands = [_skeleton.find_bone("middle_01_l"), _skeleton.find_bone("middle_01_r")]
	_clock += delta
	var between := (_skeleton.get_bone_global_pose(_hands[0]).origin + _skeleton.get_bone_global_pose(_hands[1]).origin) * 0.5
	in_the_hands.global_position = _skeleton.global_transform * between + Vector3.UP * 0.035
	_light.light_energy = 0.62 + 0.08 * sin(_clock * 9.0) * sin(_clock * 3.7)

func update_proximity(_t: float) -> void:
	pass
