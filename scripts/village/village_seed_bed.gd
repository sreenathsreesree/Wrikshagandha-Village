extends Interactable
class_name VillageSeedBed

## A round of bare earth by the player's house (founder, 27 December 2026). The
## Banyan Keeper gives a seed; it is put in the ground here, and may be given water
## once a day, a real day. Each watering it is a little larger, and it stays so. A
## day without water does it no harm: it waits. Nothing counts the days or asks for
## them. After seven it is a young tree in flower.

signal planted
signal sprouted
signal watered
signal grown
signal said(words: String)

const SEED := "keeper_seed"
const NOTES := "little_tree"
const LINES := "res://data/dialogues/keeper_%s.tres"
const PUTS_IN := 2.3
const POURS_FOR := 2.4
const GROWS := 1.8
## He has seen it when it is so many waterings old.
const HE_NOTICES := 3
const AFTER := ["A crack in the earth, and something green in it.", "Two leaves have become four.", "It stands by itself now.", "It is as high as your knee.", "A small bird has already looked at it.", "It has begun to give a little shade.", "It is in flower. Somebody will sit here one day."]
const LATER := "It drinks, and moves a little. That may have been the wind."

## The plant after no water, one, two ... seven.
@export var stages: Array[Mesh] = []
@export var plant: MeshInstance3D
@export var wet: Node3D
@export var pot: Mesh
@export var drops: CPUParticles3D
@export var pour: AudioStreamPlayer3D

var _player: VillagePlayer
var _busy := false
var _waters := -1
var _day := ""
var _told := false

func _ready() -> void:
	remove_on_harvest = false

func attend(player: VillagePlayer) -> void:
	_player = player
	var kept := VillageNotes.kept(NOTES)
	_waters = int(kept.get("waters", -1))
	_day = str(kept.get("day", ""))
	_told = bool(kept.get("told", false))
	_show()
	var clock := Timer.new()                             # midnight may pass while one is here
	clock.wait_time = 20.0
	clock.autostart = true
	clock.timeout.connect(_offer)
	add_child(clock)
	VillageNotes.on_goods_change(_offer)
	_offer()

func is_planted() -> bool:
	return _waters >= 0

func waterings() -> int:
	return maxi(_waters, 0)

func can_be_watered() -> bool:
	return is_planted() and _day != VillageDay.today

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if not _busy and _player != null and not _player.hands_are_full() and (can_be_watered() or (not is_planted() and VillageNotes.count(SEED) > 0)):
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _busy or _player == null:
		return false
	_busy = true
	if is_planted():
		await _water()
	else:
		await _plant()
	_busy = false
	_offer()
	return true

func _plant() -> void:
	_player.stroke()                                     # down on one knee, a hand at the earth
	await get_tree().create_timer(PUTS_IN).timeout
	VillageNotes.let_go(SEED)
	_waters = 0
	_store()
	_show()
	plant.scale = Vector3(0.3, 0.05, 0.3)
	create_tween().tween_property(plant, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	AmbientAudioManager.play_harvest_sound()
	planted.emit()
	await get_tree().create_timer(VillagePlayer.STROKES_FOR - PUTS_IN).timeout
	_player.set_movement_locked(false)
	said.emit("It is in the ground. Now a little water.")

func _water() -> void:
	_player.set_movement_locked(true)
	_player.hold_garland(pot)
	await get_tree().create_timer(0.7).timeout
	var from := _player.global_position + Vector3.UP * 1.22 - _player.visual.global_basis.z * 0.55
	var way := global_position - from
	drops.global_position = from
	drops.direction = Vector3(way.x, 0.35, way.z).normalized()
	drops.initial_velocity_min = maxf(0.4, Vector2(way.x, way.z).length() / 0.52)
	drops.initial_velocity_max = drops.initial_velocity_min * 1.08
	drops.emitting = true
	pour.play()
	if VillageChoices.of("vibrate"):
		Input.vibrate_handheld(20)
	await get_tree().create_timer(POURS_FOR).timeout
	drops.emitting = false
	_day = VillageDay.today
	_waters += 1
	_store()
	_player.hold_garland(null)
	wet.visible = true
	_player.set_movement_locked(false)
	_grow()
	said.emit(AFTER[_waters - 1] if _waters <= AFTER.size() else LATER)
	watered.emit()
	if _waters == 1:
		sprouted.emit()
	elif _waters == stages.size() - 1:
		grown.emit()

## A new morning: the earth is dry again.
func new_day(_number: int) -> void:
	wet.visible = false
	_offer()

func _grow() -> void:
	if _waters >= stages.size():
		return
	var before := stages[_waters - 1].get_aabb().size.y
	plant.mesh = stages[_waters]
	var now := maxf(plant.mesh.get_aabb().size.y, 0.01)
	plant.scale = Vector3.ONE * clampf(before / now, 0.15, 1.0)
	create_tween().tween_property(plant, "scale", Vector3.ONE, GROWS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _show() -> void:
	plant.visible = is_planted()
	if is_planted():
		plant.mesh = stages[mini(_waters, stages.size() - 1)]
	wet.visible = is_planted() and _day == VillageDay.today

func _store() -> void:
	VillageNotes.keep(NOTES, {"waters": _waters, "day": _day, "told": _told})

func _offer() -> void:
	set_meta(VillagePrompts.WORDS, "Water the little tree" if is_planted() else "Plant the seed")
	if not _busy:
		wet.visible = is_planted() and _day == VillageDay.today

# ------------------------------------------------------------------ what the Keeper has to do with it
## Which of his words belong to it now, or "".
func what_he_says() -> String:
	if not is_planted():
		return "seed" if VillageNotes.count(SEED) <= 0 else ""
	return "grown" if waterings() >= HE_NOTICES and not _told else ""

func was_said(what: String) -> void:
	if what == "seed":
		VillageNotes.gather(SEED, "the Banyan Keeper")
	elif what == "grown":
		_told = true
		_store()

## It lies still: only its tag shows it is near.
func update_proximity(_t: float) -> void:
	pass
