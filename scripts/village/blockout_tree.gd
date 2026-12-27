extends Interactable
class_name BlockoutTree

## The foot of the great tree: where a garland is hung, when one is carried.

@export var garland: BlockoutGarland

func _ready() -> void:
	remove_on_harvest = false

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if garland != null and garland.step == "carrying":
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if garland == null or garland.step != "carrying":
		return false
	garland.hang()
	await get_tree().create_timer(1.6).timeout
	return true

func update_proximity(_t: float) -> void:
	pass
