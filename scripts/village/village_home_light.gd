extends Interactable
class_name VillageHomeLight

## The step before one's own door, on Lamp Night: the light brought back from the lake is
## set down there and burns until morning, as before every other door.

signal was_set

const LETS_GO := 1.75
const WHOLE := 3.4

var offer: VillageLampOffer
var flames: VillageFlames
var which := 0
var player: VillagePlayer
var _busy := false

func _ready() -> void:
	remove_on_harvest = false

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if offer != null and offer.takes_home and not _busy:
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _get_interaction_verbs().is_empty():
		return false
	_busy = true
	player.set_movement_locked(true)
	player.act(&"offer")
	await get_tree().create_timer(LETS_GO).timeout
	offer.takes_home = false
	flames.light(which)
	AmbientAudioManager.play_harvest_sound()
	await get_tree().create_timer(0.7).timeout
	flames.light(which - 1)                              # and the other takes its light from it
	await get_tree().create_timer(WHOLE - LETS_GO - 0.7).timeout
	player.set_movement_locked(false)
	_busy = false
	was_set.emit()
	return true

func update_proximity(_t: float) -> void:
	pass
