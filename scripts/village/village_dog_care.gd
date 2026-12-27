extends Interactable
class_name VillageDogCare

## Near the dog: go down on one knee and stroke him. No reward and no meter; he is
## simply glad, and keeps you company for a while.

signal stroked

@export var dog: VillageDog

var _player: VillagePlayer

func _ready() -> void:
	remove_on_harvest = false
	set_meta(BlockoutPrompts.STANDS_BACK, 0.85)

func attend(player: VillagePlayer) -> void:
	_player = player
	dog.attend(player, self)

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if _player != null and dog.can_be_stroked() and not _player.hands_are_full():
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _player == null or not dog.can_be_stroked():
		return false
	_player.stroke()
	dog.is_stroked_for(VillagePlayer.STROKES_FOR - 0.5)
	if VillageChoices.of("vibrate"):
		Input.vibrate_handheld(20)
	await get_tree().create_timer(VillagePlayer.STROKES_FOR).timeout
	if is_instance_valid(_player):
		_player.set_movement_locked(false)
	stroked.emit()
	return true
