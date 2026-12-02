extends Node3D
class_name GameArea

## One swappable piece of world content (M08.1): the Meadow, the home
## interior, any later area. Main owns the player, camera and HUD and swaps
## areas in and out; an area only describes itself. area_id names its
## AreaDefinition (res://data/areas/), where everything Main needs to know
## about the area as a destination lives — never in a script.
##
## Tap-to-move walks on the area's own navigation mesh, built from its
## static colliders: baked once at load on a background thread, skipped if
## a mesh was baked into the scene in the editor or the area has none.

@export var area_id: String = ""

func _ready() -> void:
	_bake_navigation()

## Called by Main once, when this instance first enters the shell: anything
## in the area that follows the player is handed it here. A restored
## (parked) area is never attached twice. Nothing to do by default.
func attach_player(_player: Node3D) -> void:
	pass

## Every NavigationRegion3D directly under the area is baked the same way (the
## Meadow has two since the Stage A terrain: its own flat ground, and the terrain
## west of it with a climb fit for smooth slopes; their bake boxes meet at x -32).
func _bake_navigation() -> void:
	for child in get_children():
		var navigation_region := child as NavigationRegion3D
		if navigation_region == null or navigation_region.navigation_mesh == null:
			continue
		if navigation_region.navigation_mesh.get_polygon_count() > 0:
			continue
		navigation_region.bake_navigation_mesh(true)
