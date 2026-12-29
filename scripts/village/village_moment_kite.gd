extends VillageMoment
class_name VillageMomentKite

## In the afternoon the wind is right, and there are kites over the open ground north
## of the houses: they are seen from everywhere. One of them is for whoever comes.

const FLIERS := ["Villager2", "Villager7", "Villager6", "Anu"]
## Where they stand round one's own place: along the wind and across it (m).
const STANDS := [Vector2(-1.5, 6.4), Vector2(1.8, 3.1), Vector2(-1.0, -3.0), Vector2(1.2, -6.0)]
const COME := "The wind is good now! Come to the field, I have one kite more than hands!"
const TAKE_IT := "Hold it like this. Not tight. It wants to go up, you only tell it where."
const GAVE_BACK := "You did not drop it even once. I drop it always."
const LET_GO := "It is going over the water! Somebody over there will find it."

var kites: VillageKites
var field: VillageKiteField
var work: VillageKiteWork
var _greeted := false
var _since := 0.0
var _up := {}
var _have := false

func setup() -> void:
	id = "kite"
	hours = Vector2(14.55, 16.9)
	called = "Kites"
	field = festival.area.get_node("Seats/KiteField") as VillageKiteField
	place = festival.area.to_local(field.global_position)
	kites = VillageKites.new()
	kites.name = "KitesInTheWind"
	festival.area.add_child(kites)
	kites.lay(festival.finery.kites)
	field.is_ready = func() -> bool: return is_on() and not _have and not work.is_open() and not _up.is_empty()
	work = VillageKiteWork.new()
	work.field = field
	work.kites = kites
	work.moment = self
	work.player = festival.player
	work.hud = festival.today.shell.hud
	add_child(work)
	work.setup()
	work.finished.connect(_on_finished)

func _call() -> void:
	_greeted = false
	_since = 0.0

func _stand(i: int) -> Vector3:
	var across := VillageKites.WIND.cross(Vector3.UP)
	var at := place + VillageKites.WIND * (STANDS[i] as Vector2).x + across * (STANDS[i] as Vector2).y
	at.y = festival.area.ground_at(at.x, at.z)
	return at

## Whoever is free of them comes and lets one up.
func _gather() -> void:
	for i in FLIERS.size():
		var p := festival.person(FLIERS[i])
		if _up.has(p.name) or p == _messenger:
			continue
		if not p.taken and not festival.is_with_one(p):
			bring(p, _stand(i), VillageKites.WIND)
		elif p.taken and p.has_come() and VillageFestival.flat(p.position, _stand(i)) < 0.7:
			_up[p.name] = i
			p.in_a_hurry = false
			p.stands_as = &"fly"
			kites.fly(i + 1, p.right_hand, 19.0 + 4.5 * ((i * 2) % 3), [0.30, 0.13, -0.16, -0.34][i], [0.86, 0.66, 0.92, 0.72][i])

func _while_calling(seconds: float) -> void:
	_since += seconds
	_gather()
	_welcome()
	if not _greeted and not has_messenger() and _message.is_empty() and _since > 40.0 and not one_is_near(22.0) and not festival.is_busy() and festival.day.once("come_and_fly"):
		var boy := festival.person("Villager6")
		if _up.has(boy.name):
			kites.take_down(int(_up[boy.name]) + 1)
			_up.erase(boy.name)
			boy.stands_as = &""
		if not boy.taken or VillageFestival.flat(boy.position, place) < 9.0:
			send(boy, "The boy", COME)

func _welcome() -> void:
	if not _greeted and one_is_near(7.0) and not festival.is_busy() and not _up.is_empty():
		_greeted = true
		var nearest: VillagePerson = festival.person(str(_up.keys().front()))
		for n: StringName in _up:
			if n == &"Villager6":
				nearest = festival.person(n)
		if nearest.name == &"Villager6":
			festival.says(nearest, "The boy", TAKE_IT)

func has_one() -> bool:
	return work.is_open()

func _go_on(_seconds: float) -> void:
	_gather()
	if VillageDay.hour() >= hours.y and not work.is_open():
		_down()
		end(false)

func _on_finished(was_let_go: bool) -> void:
	festival.day.did(id)
	_have = true
	var boy := festival.person("Villager6")
	if VillageFestival.flat(boy.position, place) < 9.0:
		festival.says(boy, "The boy", LET_GO if was_let_go else GAVE_BACK)
	else:
		festival.hears(LET_GO if was_let_go else GAVE_BACK, "The boy")
	await wait(20.0)
	_have = false                                        # once more, if one likes

func _down() -> void:
	for n: StringName in _up:
		kites.take_down(int(_up[n]) + 1)
	_up.clear()
	for n: String in FLIERS:
		var p := festival.person(n)
		if p.taken and VillageFestival.flat(p.position, place) < 12.0:
			let_go(p)

func _without_one() -> void:
	_let_the_messenger_go()
	_down()

func _tidy() -> void:
	_have = false
	_greeted = false
	if kites != null:
		_down()
		kites.take_all_down()
