extends Node3D
class_name BlockoutGarland

## The last garland of the day (founder's approval, 27 December 2026). Malli
## says one is still missing for the great tree. Whoever likes brings five
## flowers, any five; she ties them while they sit with her; they carry the
## garland to the banyan and lay it at its foot, and small lamps are lit there. It
## stays there. Nothing asks for it, counts it or runs out: it can be left at
## any step and taken up again another day (VillageNotes "garland").

signal hung

const FLOWERS := 5
## She ties for this long if nobody sits with her (s).
const TYING := 50.0
## How long after one was hung she speaks of another (s), or the next day.
const ANOTHER := 900.0
const KINDS := ["jasmine", "marigold", "mixed"]
const LINES := "res://data/dialogues/malli_%s.tres"
const LAMP_APART := 0.35
## How large a flame is drawn.
const FLAME := 0.14
const STEPS := ["", "asked", "tying", "ready", "carrying"]

@export var host: BlockoutHost
@export var tree: Interactable
## The garland as it is carried: one mesh for each of KINDS.
@export var carried: Array[Mesh] = []
## At the foot of the trunk: the places, each holding one shape for each of KINDS.
@export var places: Array[Node3D] = []
@export var flames: Array[Node3D] = []
@export var glow: OmniLight3D
## The small clay lamps: only there once a garland is.
@export var lamps: Node3D
@export var lap: Node3D

var step := ""
var kind := "mixed"
var _player: VillagePlayer
var _left := 0.0
var _rested := 0.0
var _said_after := true
var _reminded := false

func attend(player: VillagePlayer) -> void:
	_player = player
	host.garland = self
	var kept := VillageNotes.garland()
	step = str(kept.get("step", ""))
	kind = str(kept.get("kind", "mixed"))
	if not step in STEPS or not kind in KINDS:
		step = ""
		kind = "mixed"
	if step == "tying":
		step = "ready"
	if step == "carrying":
		_player.hold_garland(carried[KINDS.find(kind)])
	_rested = ANOTHER if str(kept.get("day", "")) != VillageNotes.today() else 0.0
	_show_the_tree(kept.get("hung", []))
	if not (kept.get("hung", []) as Array).is_empty():
		for f in flames:
			f.visible = true
		lamps.visible = true
		glow.light_energy = glow.get_meta(&"full", 1.6)
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)
	_offer()

func _tick() -> void:
	_rested += 1.0
	if step == "tying":
		_left -= 1.0
		lap.scale = Vector3.ONE * lerpf(1.18, 0.55, clampf(_left / TYING, 0.0, 1.0))
		if _left <= 0.0:
			finish_tying()
	_offer()

func finish_tying() -> void:
	if step == "tying":
		lap.scale = Vector3.ONE
		_go_to("ready")

func flowers_in_the_bag() -> int:
	var n := 0
	for id in VillageGoods.flowers():
		n += VillageNotes.count(id)
	return n

## What Malli would say now because of the garland, or "" when it is not about that.
func what_she_says(met: bool) -> String:
	match step:
		"":
			if not _said_after:
				return "after"
			return "ask" if _rested >= ANOTHER else ""
		"asked":
			return "give" if flowers_in_the_bag() >= FLOWERS else "" if _reminded else "remind"
		"tying":
			return "tying"
		"ready":
			return "take"
	return ""

## The last button of what she says.
func last_word(said: String) -> String:
	return {"give": "Give flowers", "take": "Take it"}.get(said, SpeechPanel.END_TEXT)

## The words over her head.
func over_her() -> String:
	if step == "asked" and flowers_in_the_bag() >= FLOWERS:
		return "Give flowers"
	return "Take the garland" if step == "ready" else "Talk"

func was_said(said: String) -> void:
	_reminded = said == "remind"                       # every other time she speaks of something else
	match said:
		"ask":
			_go_to("asked")
		"give":
			kind = _tie_from_the_bag()
			_left = TYING
			_player.give()
			AmbientAudioManager.play_harvest_sound()
			_go_to("tying")
		"take":
			_player.hold_garland(carried[KINDS.find(kind)])
			_go_to("carrying")
		"after":
			_said_after = true

## Takes five flowers, first of what there is most; its look is what most of them were.
func _tie_from_the_bag() -> String:
	var used := {}
	for i in FLOWERS:
		var most := ""
		for id: String in VillageGoods.flowers():
			if VillageNotes.count(id) > 0 and (most == "" or VillageNotes.count(id) > VillageNotes.count(most)):
				most = id
		if most == "":
			break
		VillageNotes.let_go(most)
		used[most] = int(used.get(most, 0)) + 1
	for id: String in ["jasmine", "marigold"]:
		if int(used.get(id, 0)) >= 3:
			return id
	return "mixed"

## At the tree: it leaves the hands and lies at the roots; one lamp after another.
func hang() -> void:
	if step != "carrying":
		return
	_player.give()
	await get_tree().create_timer(VillageCharacter.LETS_GO_AT).timeout
	_player.hold_garland(null)
	var all: Array = (VillageNotes.garland().get("hung", []) as Array).duplicate()
	all.append(kind)
	if all.size() > places.size():
		all = all.slice(all.size() - places.size())
	VillageNotes.keep_garland({"step": "", "kind": kind, "hung": all, "day": VillageNotes.today()})
	step = ""
	_rested = 0.0
	_said_after = false
	_show_the_tree(all)
	_offer()
	hung.emit()
	if VillageStory.on:                                  # there the nine have their own time
		return
	lamps.visible = true
	for f in flames:
		await get_tree().create_timer(LAMP_APART).timeout
		f.visible = true
		f.scale = Vector3.ONE * FLAME * 0.2
		create_tween().tween_property(f, "scale", Vector3.ONE * FLAME, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		create_tween().tween_property(glow, "light_energy", float(glow.get_meta(&"full", 1.6)), 0.6)

func _show_the_tree(all: Array) -> void:
	for i in places.size():
		for shape: Node3D in places[i].get_children():
			shape.visible = i < all.size() and shape.name == str(all[i]).capitalize()

func _go_to(next: String) -> void:
	step = next
	var kept := VillageNotes.garland()
	kept["step"] = step
	kept["kind"] = kind
	VillageNotes.keep_garland(kept)
	_offer()

func _offer() -> void:
	host.talk.set_meta(VillagePrompts.WORDS, over_her())
	host.choose_words()
