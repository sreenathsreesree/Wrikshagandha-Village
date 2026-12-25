extends Node
class_name VillagePromptOffer

## Put under any Interactable: gives it its words (see VillagePrompts).
@export var words: String = ""
@export var height: float = 1.2

func _ready() -> void:
	var thing := get_parent() as Interactable
	if thing != null:
		VillagePrompts.offer(thing, words, height)
