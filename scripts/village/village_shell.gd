extends "res://scripts/main.gd"

## The game's shell (Main), starting in the village. (The first area's node is
## called "Meadow" because Main looks for its starting area by that name.) Everything Main does it
## still does; this only adds what the village slice needs around it:
## - the village is an ordinary area (data/areas/) with the player's house in
##   it, walked into without a break; the Meadow is a walk away, the same scene, not edited: while it is entered
##   from here it is given one more way out, back to the village;
## - a lower, closer camera in the village, where the arugu, the people and the
##   sky are worth seeing; the Meadow keeps its own;
## - a calm screen in the village (VillageHud);
## - the first morning: the light starts at 7:30 AM instead of noon.

const VILLAGE := "village"
const MEADOW := "meadow"
const MORNING_MINUTES := 450
## Camera: distance and pitch per area, as the player finds them.
const VIEW := {VILLAGE: [7.2, -15.5], MEADOW: [11.0, -42.0]}
## Where the Meadow's extra way out stands, by the lane at its southern edge.
const MEADOW_GATE := Vector3(4.2, 0.0, 8.6)

const MeadowGate := preload("res://scenes/village/MeadowGate.tscn")

@onready var village_hud: VillageHud = $VillageHud

func _ready() -> void:
	VillageSettings.load_once()
	if TimePreview.fixed and TimePreview.minutes == TimePreview.DEFAULT_MINUTES:
		TimePreview.set_minutes(MORNING_MINUTES)
	get_viewport().msaa_3d = Viewport.MSAA_2X
	super()
	village_hud.setup(hud, player, get_viewport())
	AreaRouter.area_changed.connect(_on_area_changed)
	_on_area_changed(area.area_id)
	follow_camera.snap_to_target()

## As Main, and the character learns what it is about to sit on.
func _on_sit_requested(rest_spot: RestSpot) -> void:
	var seat := rest_spot as VillageSeat
	(player.get_node("Visual/Character") as VillageCharacter).sitting_on = seat
	(follow_camera as VillageCamera).sitting_view = seat.get_view_yaw() if seat != null else NAN
	super(rest_spot)

func _on_area_changed(area_id: String) -> void:
	(follow_camera as VillageCamera).room = area.get_node_or_null(^"Room") as VillageRoom
	if VIEW.has(area_id):
		follow_camera.release(0.0)
		(follow_camera as VillageCamera).close = area_id != MEADOW
		follow_camera.set_zoom_distance(VIEW[area_id][0])
		follow_camera._set_yaw(0.0)
		follow_camera._set_pitch(deg_to_rad(VIEW[area_id][1]))
	village_hud.enter_area(area_id, area_id == VILLAGE)
	if area_id == MEADOW and area.get_node_or_null(^"MeadowGate") == null:
		var gate := MeadowGate.instantiate() as Node3D
		gate.name = "MeadowGate"
		area.add_child(gate)
		gate.position = MEADOW_GATE
