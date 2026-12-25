extends Node3D
class_name VillageGoshala

## The goshala: hands the player to whatever here answers to them, once, and
## lets go of any grass still held when they leave the village.

var _player: VillagePlayer

func attend(player: VillagePlayer) -> void:
	_player = player
	for node in find_children("*", "Area3D", true, false):
		if node.has_method(&"attend"):
			node.call(&"attend", player)

func _exit_tree() -> void:
	if _player != null and is_instance_valid(_player):
		_player.hold_grass(false)
