extends Interactable
class_name VillageCowCare

## Standing at the manger before a cow: with grass in your arms you give it to
## her, without it you stroke her. No food bar, no reward; she is simply glad.

@export var cow: VillageCow
## Where the grass lands, from this point.
@export var manger: Marker3D

const GRASS := preload("res://assets/village/meshes/grass_bundle.res")

var _player: VillagePlayer

func _ready() -> void:
	remove_on_harvest = false

func attend(player: VillagePlayer) -> void:
	_player = player
	player.grass_changed.connect(func(_holding: bool) -> void: _choose_words())
	cow.finished_eating.connect(_choose_words)
	_choose_words()

func _choose_words() -> void:
	set_meta(VillagePrompts.WORDS, "Give grass" if _player.holding_grass and not cow.is_eating() else "Stroke")

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if _player != null and not (cow.is_waiting_for_finery and not _player.holding_grass):
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _player == null:
		return false
	if not _player.holding_grass or cow.is_eating():
		cow.enjoy()
		await get_tree().create_timer(0.6).timeout
		return true
	_player.give()
	await get_tree().create_timer(VillageCharacter.LETS_GO_AT).timeout
	var grass := MeshInstance3D.new()
	grass.mesh = GRASS
	manger.add_child(grass)
	cow.eat(grass)
	_player.hold_grass(false)
	_choose_words()
	return true
