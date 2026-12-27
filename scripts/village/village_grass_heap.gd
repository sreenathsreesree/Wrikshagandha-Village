extends Interactable
class_name VillageGrassHeap

## The morning's cut grass, on its mat by the goshala. There is always enough.

var _player: VillagePlayer

func _ready() -> void:
	remove_on_harvest = false

func attend(player: VillagePlayer) -> void:
	_player = player

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if _player != null and not _player.hands_are_full():
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _player == null or _player.hands_are_full():
		return false
	_player.hold_grass(true)
	return true
