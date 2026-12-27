extends Interactable
class_name BlockoutGather

## Something that can be picked: a flower on its bush, a leaf or a stone on
## the ground. One is taken with a small bow; it goes into the bag
## (VillageNotes), and after a while there is another. A thing with a body of
## its own (`lies`) is gone from the ground meanwhile; a bush has plenty.

signal gathered(what: String, from: Vector3)

const BURST := preload("res://scenes/interactables/HarvestBurst.tscn")
const TAKES := 0.75
const RESTS := 0.5

@export var what: String = ""
@export var place: String = ""
@export var lies: Node3D
@export var petals: Color = Color.WHITE
## How long until there is another (s).
@export var again: float = 150.0

var _gone := false
var _player: VillagePlayer

func _ready() -> void:
	remove_on_harvest = false
	add_to_group(&"village_gather")

func attend(player: VillagePlayer) -> void:
	_player = player

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if not _gone and _player != null and not _player.hands_are_full():
		verbs.append(Verb.COLLECT)
	return verbs

func interact() -> bool:
	if _gone or _player == null:
		return false
	_gone = true
	_player.give()
	await get_tree().create_timer(TAKES).timeout
	var from := to_global(get_meta(&"prompt_anchor", Vector3.UP * 0.6))
	AmbientAudioManager.play_harvest_sound()
	if VillageChoices.of("vibrate"):
		Input.vibrate_handheld(18)
	var burst := BURST.instantiate() as HarvestBurst
	burst.tint = Color(petals, 1.0)
	burst.tint_emission = 0.1
	burst.vertical = -0.4
	burst.burst_radius = 0.42
	burst.duration = 0.8
	get_parent().add_child(burst)
	burst.global_position = from
	if lies != null:
		lies.visible = false
	VillageNotes.gather(what, place)
	gathered.emit(what, from)
	_grow_back()
	await get_tree().create_timer(RESTS).timeout
	return true

func _grow_back() -> void:
	await get_tree().create_timer(again).timeout
	_gone = false
	if lies != null:
		lies.visible = true

## It lies still: only its tag shows it is near.
func update_proximity(_t: float) -> void:
	pass
