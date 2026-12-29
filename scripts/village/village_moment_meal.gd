extends VillageMoment
class_name VillageMomentMeal

## At noon everybody eats together, on the ground under the great tree, from leaves.
## Whoever comes in time goes along the row with the rice (VillageServeWork); then they
## sit down where a place was kept, and it is one of the others who gives to them. If one
## does not come, a leaf is folded over some of it and lies beside the Keeper's place.

## In the order of the leaves (Meal/Far1..6, Near1..6); one place is empty: one's own.
const FAR := ["Kumar", "Ravi", "Villager2", "Villager3", "Villager5", "Villager"]
const NEAR := ["Anu", "Villager6", "Villager7", "", "Meera", "Villager4"]
const TO_LEAF := 0.62
const TO_SERVER := 1.38
## [called, how much is right, first, when it is enough], from the kitchen's end on.
const GUESTS := [
	["Aunty", 0.60, "Is it hot? It is hot. Good.", "Enough, enough! Leave room for the sweet."],
	["Granny", 0.34, "Only a little. I have been full since I was sixty.", "Stop, stop! Who is going to eat all that?"],
	["The crier", 0.95, "I have shouted since sunrise. Do not be shy with it.", "One spoon more. And one more. Now it is good."],
	["Uncle", 0.62, "", "That is plenty. Bless your hand."],
	["Ravi", 0.70, "Let me see. Yes. That is my field, on a leaf.", "Enough. Now it has come home."],
	["Kumar", 0.66, "Make it round on top. I like to look at round things.", "Good. One could put that on a shelf."],
]
const COME_AND_EAT := "Come and eat! Everybody is under the great tree!"
const TAKE_THE_BOWL := "There you are! Here, take the bowl. Today everybody gives, and everybody gets."
const NOW_YOU := "And now you. Sit. Nobody eats standing on this day."
const FOR_YOU := "This is for you. Say when. No? Then I decide."
## What is said while they eat: [who, called, words].
const TALK := [
	["Ravi", "Ravi", "Last year this rice stood behind you, in the mud, up to my knees."],
	["Villager5", "Granny", "Slowly, slowly. The leaf is not running away."],
	["Villager3", "The crier", "It is quiet. Listen. That is what good food sounds like."],
	["Anu", "Anu", "When you are finished we play! You have to look for us!"],
]
const KEPT := "Still a little warm, folded in its leaf. Somebody thought of me."
const EATS_FOR := 44.0

enum { GATHERS, SERVES, WAITS_FOR_ONE, EATS, UP }

var row: VillageServeRow
var seat: VillageMealPlace
var work: VillageServeWork
var kept: VillageSmallThing
var leaves: Node3D
var _phase := GATHERS
var _since := 0.0
var _said := 0
var _greeted := false
var _sat := false
var _is_kept := false
var _down := {}
## What Meera gives with, along the other row.
var _bowl: MeshInstance3D
var _ladle: MeshInstance3D

func setup() -> void:
	id = "meal"
	hours = Vector2(11.95, 13.15)
	patience = 150.0
	called = "Everybody eats"
	place = Vector3(0.0, festival.square.y + 0.6, 0.3)
	leaves = festival.finery.meal
	row = festival.area.get_node("Seats/ServeRow") as VillageServeRow
	seat = festival.area.get_node("Seats/MealPlace") as VillageMealPlace
	kept = festival.area.get_node("Festival/KeptForYou") as VillageSmallThing
	row.player = festival.player
	row.is_ready = func() -> bool: return state == State.CALLS and _phase == GATHERS and how_many_sit() >= 9
	seat.is_ready = func() -> bool: return state == State.GOES_ON and _phase in [WAITS_FOR_ONE, EATS] and not _sat
	kept.is_there = func() -> bool: return _is_kept
	kept.touched.connect(_on_kept_touched)
	work = VillageServeWork.new()
	work.row = row
	work.player = festival.player
	work.hud = festival.today.shell.hud
	work.moment = self
	work.next_door = _meera_serves
	add_child(work)
	work.setup()
	work.finished.connect(_everybody_has)
	festival.player.animation_state_changed.connect(_on_player_state)
	_bowl = MeshInstance3D.new()
	_bowl.mesh = preload("res://assets/village/blockout/serving_bowl.res")
	_ladle = MeshInstance3D.new()
	_ladle.mesh = preload("res://assets/village/blockout/ladle.res")
	for m: MeshInstance3D in [_bowl, _ladle]:
		m.visible = false
		festival.area.add_child(m)
	set_process(false)

func _process(_delta: float) -> void:
	var meera := festival.person("Meera")
	var serves := meera.stands_as == &"serve_wait"
	_bowl.visible = serves
	_ladle.visible = serves
	if serves:
		VillageServeWork.in_hands(meera._skeleton, meera.global_basis.orthonormalized() * Basis(Vector3.UP, PI), _bowl, _ladle)
	elif _phase == UP or state == State.NOT_YET:
		set_process(false)

func _leaf(far: bool, i: int) -> Node3D:
	return leaves.get_node("%s%d" % ["Far" if far else "Near", i + 1]) as Node3D

func _rice(far: bool, i: int) -> Node3D:
	return _leaf(far, i).get_node("Rice") as Node3D

func _sits_at(far: bool, i: int) -> Vector3:
	return _leaf(far, i).position - Vector3(0, 0, TO_LEAF if far else -TO_LEAF)

## One has served, and one's own leaf is still empty.
func is_my_leaf_waiting() -> bool:
	return state == State.GOES_ON and _phase == WAITS_FOR_ONE and not _sat

func how_many_sit() -> int:
	return _down.size()

## The kitchen is there from the late morning on; nobody sees it being carried.
func look(now: float, seconds: float) -> void:
	super(now, seconds)
	var there := now > 10.4 and now < 15.5
	if leaves.visible != there and not festival.finery.is_seen(festival.area.to_global(place)):
		leaves.visible = there

func _call() -> void:
	leaves.visible = true
	_phase = GATHERS
	_since = 0.0
	_greeted = false
	_everybody_comes()

func _everybody_comes() -> void:
	for far: bool in [true, false]:
		var names: Array = FAR if far else NEAR
		for i in 6:
			var p := festival.person(names[i])
			if p == null or _down.has(p.name):
				continue
			if not p.taken and not festival.is_with_one(p):
				bring(p, _sits_at(far, i), Vector3(0, 0, 1.0 if far else -1.0))
			elif p.taken and p != _messenger and p.has_come() and VillageFestival.flat(p.position, _sits_at(far, i)) < 0.5 and not (p.name == &"Meera" and state == State.CALLS and not _greeted):
				_down[p.name] = true
				p.in_a_hurry = false
				_leaf(far, i).visible = true
				p.sit_down_here(true)
				if _phase == EATS:
					_heap(_rice(far, i), 0.6)
					_starts_late(p)

func _starts_late(p: VillagePerson) -> void:
	await wait(2.0)
	if _down.has(p.name) and _phase == EATS:
		p.stands_as = &"eat"

func _while_calling(seconds: float) -> void:
	_since += seconds
	_everybody_comes()
	if not _greeted and one_is_near(8.5) and not festival.is_busy() and how_many_sit() > 5:
		_greeted = true
		festival.says(festival.person("Meera"), "Meera", TAKE_THE_BOWL)
	elif not has_messenger() and _message.is_empty() and _since > 45.0 and not one_is_near(18.0) and not festival.is_busy() and festival.day.once("come_and_eat"):
		var anu := festival.person("Anu")
		if _down.has(anu.name):
			_down.erase(anu.name)
			anu.sit_down_here(false)
			await wait(1.7)
		send(anu, "Anu", COME_AND_EAT)

func _was_told() -> void:                                # and back to her own leaf
	var anu := _messenger
	_messenger = null
	anu.be_at(_sits_at(false, 0), Vector3.FORWARD)

# ------------------------------------------------------------------ one goes along the row
func _begin() -> void:
	_phase = SERVES
	_since = 0.0
	var all := []
	for k in 6:
		var i := 5 - k
		all.append([festival.person(FAR[i]), GUESTS[k][0], GUESTS[k][1], GUESTS[k][2], GUESTS[k][3], _rice(true, i)])
	work.guests = all
	var meera := festival.person("Meera")
	if _down.erase(meera.name):
		meera.sit_down_here(false)
		await wait(1.7)
	meera.stands_as = &"serve_wait"
	set_process(true)
	meera.be_at(_across(5), Vector3.BACK)

## Where whoever serves the near row stands.
func _across(i: int) -> Vector3:
	return _sits_at(false, i) - Vector3(0, 0, TO_SERVER)

func _meera_serves(which: int) -> void:
	var i := 5 - which
	var meera := festival.person("Meera")
	meera.be_at(_across(i), Vector3.BACK)
	if NEAR[i] in ["", "Meera"]:
		return
	await wait(1.0)
	meera.act(&"serve", 1.4)
	await wait(0.7)
	_heap(_rice(false, i), 0.6)

func _heap(rice: Node3D, much: float) -> void:
	if rice.visible:
		return
	rice.visible = true
	var full := Vector3(0.55 + 0.75 * much, 0.35 + 1.05 * much, 0.55 + 0.75 * much)
	rice.scale = full * 0.1
	create_tween().tween_property(rice, "scale", full, 0.8)

## Whoever has not been given to yet, by somebody else.
func _the_others_too() -> void:
	for far: bool in [true, false]:
		for i in 6:
			if (FAR if far else NEAR)[i] != "":
				_heap(_rice(far, i), 0.6)

func _everybody_has() -> void:
	if _phase != SERVES:
		return
	_phase = WAITS_FOR_ONE
	_since = 0.0
	_the_others_too()
	festival.day.did(id)
	await wait(1.2)
	if _phase == WAITS_FOR_ONE and not _sat:
		festival.says(festival.person("Meera"), "Meera", NOW_YOU)

func _on_player_state(now: int, _was: int) -> void:
	if now == Player.AnimState.SEATED and seat.is_occupied() and state == State.GOES_ON:
		_one_sits()

func _one_sits() -> void:
	_sat = true
	var meera := festival.person("Meera")
	if _phase == WAITS_FOR_ONE:
		meera.stands_as = &"serve_wait"
		meera.be_at(_across(3), Vector3.BACK)
		await wait(1.6)
		festival.says(meera, "Meera", FOR_YOU)
		await wait(1.2)
		meera.act(&"serve", 1.6)
		await wait(0.7)
	_leaf(false, 3).visible = true
	_heap(_rice(false, 3), 0.7)
	await wait(1.4)
	if _phase == WAITS_FOR_ONE:
		_they_eat()

func _they_eat() -> void:
	_phase = EATS
	_since = 0.0
	_said = 0
	for called_: StringName in _down:
		var p := festival.person(called_)
		if p.stands_as == &"ground":
			p.stands_as = &"eat"
	var meera := festival.person("Meera")
	meera.stands_as = &""
	meera.be_at(_sits_at(false, 4), Vector3.FORWARD)

func _go_on(seconds: float) -> void:
	_since += seconds
	_everybody_comes()                                   # whoever was late
	match _phase:
		SERVES:
			if not work.is_open() and _since > 8.0:      # one stepped away: somebody else goes on with it
				_everybody_has()
			elif work.is_open():
				_since = 0.0
		WAITS_FOR_ONE:
			if not _sat and _since > 40.0:
				_they_eat()
		EATS:
			if _said < TALK.size() and _since > 4.0 + 8.5 * _said:
				var t: Array = TALK[_said]
				_said += 1
				if one_is_near(12.0) and (t[0] != "Anu" or VillageCalendar.holds(festival.day.number, "seek")):
					festival.says(festival.person(t[0]), t[1], t[2])
			if _since > EATS_FOR:
				_phase = UP
				end()
				_everybody_up()

## One after another they get up, each with their leaf.
func _everybody_up() -> void:
	for far: bool in [true, false]:
		var names: Array = FAR if far else NEAR
		for i in 6:
			var p := festival.person(names[i])
			if p == null or not _down.has(p.name):
				continue
			_down.erase(p.name)
			p.sit_down_here(false)
			_leaf(far, i).visible = false
			_goes(p, 1.8)
			await wait(0.45)
	if not seat.is_occupied():
		_leaf(false, 3).visible = false

func _goes(p: VillagePerson, after: float) -> void:
	await wait(after)
	let_go(p)

func _without_one() -> void:
	_let_the_messenger_go()
	_the_others_too()
	for called_: StringName in _down:
		festival.person(called_).stands_as = &"eat"
	_phase = EATS
	_is_kept = true
	kept.visible = true
	await wait(EATS_FOR)
	if state == State.OVER and _phase == EATS:
		_phase = UP
		_everybody_up()

func _on_kept_touched() -> void:
	_is_kept = false
	festival.player.act(&"greet")
	await wait(0.8)
	kept.visible = false
	festival.hears(KEPT)
	festival.day.did("kept")

func _tidy() -> void:
	_phase = GATHERS
	_sat = false
	_is_kept = false
	kept.visible = false
	for called_: StringName in _down:
		var p := festival.person(called_)
		p.stands_as = &""
		p.taken = false
	_down.clear()
	leaves.visible = false
	for far: bool in [true, false]:
		for i in 6:
			_leaf(far, i).visible = false
			_rice(far, i).visible = false
