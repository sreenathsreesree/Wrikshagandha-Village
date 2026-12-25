extends Interactable
class_name VillageTulasi

## Pouring a little water for the tulasi, as is done each morning. The plant
## answers, softly; nothing is collected, earned or counted.

@onready var _water: CPUParticles3D = $Water
@onready var _sound: AudioStreamPlayer3D = $Pour
@export var plant: Node3D

var _busy := false

func _ready() -> void:
	remove_on_harvest = false

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if not _busy:
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _busy:
		return false
	_busy = true
	_water.restart()
	_water.emitting = true
	_sound.play()
	await get_tree().create_timer(1.5).timeout
	_busy = false
	return true
