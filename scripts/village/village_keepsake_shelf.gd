extends Node3D
class_name VillageKeepsakeShelf

## One's own shelf: each child is one keepsake, by its name, there once it was given.

func _ready() -> void:
	show_them("")
	VillageKeepsakes.on_change(show_them)

func show_them(_id: String) -> void:
	var mine := VillageKeepsakes.all()
	for one in get_children():
		(one as Node3D).visible = mine.has(String(one.name).to_snake_case())
