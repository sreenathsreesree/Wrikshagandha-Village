extends Node3D
class_name VillagePotShelf

## Where the pots one made stand, before the player's own house: the children are
## the places, the newest pot in the first.

const SEEN_FROM := 45.0

func _ready() -> void:
	show_them()

func show_them() -> void:
	var all := VillagePot.kept()
	for i in get_child_count():
		var place := get_child(i) as Node3D
		for old in place.get_children():
			place.remove_child(old)
			old.queue_free()
		if i >= all.size():
			continue
		var pot := MeshInstance3D.new()
		pot.name = "Pot"
		pot.mesh = VillagePot.shape(all[all.size() - 1 - i])
		pot.material_override = VillagePot.paint(false)
		pot.visibility_range_end = SEEN_FROM
		place.add_child(pot)
