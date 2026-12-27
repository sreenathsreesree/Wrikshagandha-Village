extends Interactable
class_name BlockoutWater

## Drinking at the wayside shelter: the brass cup leaves its place on the
## stand, water pours, and the cup comes back. A small kindness taken; it
## gives no item and counts nothing.

signal drunk

@export var cup: Node3D
@export var host: BlockoutHost

const DRINK_SECONDS := 2.6
const RISE := 0.16

@onready var _pour: AudioStreamPlayer3D = $Pour

var _busy := false
var _player: VillagePlayer

func _ready() -> void:
	remove_on_harvest = false

func attend(player: VillagePlayer) -> void:
	_player = player

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if not _busy:
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _busy:
		return false
	_busy = true
	if _player != null and not _player.hands_are_full():
		_player.give()                      # leans in to the pots
	_pour.play()
	var rest := cup.position
	var tween := create_tween()
	tween.tween_property(cup, "position:y", rest.y + RISE, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(cup, "visible", false, 0.0)
	tween.tween_interval(DRINK_SECONDS)
	tween.tween_property(cup, "visible", true, 0.0)
	tween.tween_property(cup, "position:y", rest.y, 0.5).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_busy = false
	drunk.emit()
	if host != null:
		host.water_was_taken()
	return true
