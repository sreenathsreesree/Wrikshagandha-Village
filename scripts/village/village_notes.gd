extends RefCounted
class_name VillageNotes

## What the newcomer has seen in the village, and what they have gathered
## there, kept in a file of its own (user://village_notes.cfg). The game's
## save, its items and its numbers are not touched: the bag and the journal
## show both side by side. Nothing here is a task, a score or a total to reach.

const FILE := "user://village_notes.cfg"
const MOST := 99

## id -> {"day": "27 December 2026", "hour": 6.75}
static var _seen := {}
## id -> how many one carries; id -> where the first was found.
static var _goods := {}
static var _where := {}
## The last garland: how far it is, what it is made of, which hang on the tree.
static var _garland := {}
## How often something was taken in turn (the stories, once all are known).
static var _turns := {}
## who -> {"at": seconds since 1970, "phase": the time of day}: when one last talked with them.
static var _talks := {}
## Small things of one's own that stay (the pots one made, the young tree): name -> Dictionary.
static var _kept := {}
static var _loaded := false
static var _listeners: Array[Callable] = []

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

## Told whenever something was gathered or let go.
static func on_goods_change(listener: Callable) -> void:
	_listeners.append(listener)

static func has_seen(id: String) -> bool:
	_load_once()
	return _seen.has(id)

## Writes it down the first time; false if it is there already.
static func see(id: String, hour: float) -> bool:
	_load_once()
	if _seen.has(id):
		return false
	var d := Time.get_date_dict_from_system()
	_seen[id] = {"day": "%d %s %d" % [d.day, MONTHS[int(d.month) - 1], d.year], "hour": hour}
	_store()
	return true

static func seen_ids() -> Array:
	_load_once()
	return _seen.keys()

## "27 December 2026, early morning"
static func when(id: String) -> String:
	var note: Dictionary = _seen.get(id, {})
	return "%s, %s" % [note.day, part_of_day(note.hour)] if note.size() == 2 else ""

static func part_of_day(hour: float) -> String:
	for step: Array in [[4.5, "night"], [6.0, "before sunrise"], [8.0, "early morning"], [11.5, "morning"], [14.5, "midday"], [17.0, "afternoon"], [19.2, "evening"]]:
		if hour < float(step[0]):
			return step[1]
	return "night"

static func count(id: String) -> int:
	_load_once()
	return int(_goods.get(id, 0))

static func gather(id: String, place: String) -> void:
	_load_once()
	_goods[id] = mini(count(id) + 1, MOST)
	if not _where.has(id):
		_where[id] = place
	_store()
	_tell()

static func let_go(id: String) -> void:
	_load_once()
	if count(id) <= 0:
		return
	_goods[id] = count(id) - 1
	if _goods[id] == 0:
		_goods.erase(id)
	_store()
	_tell()

static func garland() -> Dictionary:
	_load_once()
	return _garland.duplicate(true)

static func keep_garland(now: Dictionary) -> void:
	_garland = now.duplicate(true)
	_store()

static func turn(what: String) -> int:
	_load_once()
	return int(_turns.get(what, 0))

static func take_turn(what: String) -> void:
	_turns[what] = turn(what) + 1
	_store()

## One has just talked with them, at this time of day.
static func talked(who: String, phase: String) -> void:
	_load_once()
	_talks[who] = {"at": int(Time.get_unix_time_from_system()), "phase": phase}
	_store()

## Have they something new to say? At another time of day, or after a good while.
static func has_news(who: String, phase: String, soon: int, later: int) -> bool:
	_load_once()
	if not _talks.has(who):
		return true
	var since := int(Time.get_unix_time_from_system()) - int(_talks[who].at)
	return since < 0 or since >= later or (since >= soon and str(_talks[who].phase) != phase)

static func kept(what: String) -> Dictionary:
	_load_once()
	return (_kept.get(what, {}) as Dictionary).duplicate(true)

static func keep(what: String, now: Dictionary) -> void:
	_load_once()
	_kept[what] = now.duplicate(true)
	_store()

static func today() -> String:
	return Time.get_date_string_from_system()

static func found_at(id: String) -> String:
	_load_once()
	return str(_where.get(id, ""))

static func _load_once() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	for id: String in file.get_section_keys("seen") if file.has_section("seen") else PackedStringArray():
		var note: Variant = file.get_value("seen", id)
		if note is Dictionary and note.get("day") is String and note.get("hour") is float:
			_seen[id] = note
	for id: String in file.get_section_keys("goods") if file.has_section("goods") else PackedStringArray():
		var n: Variant = file.get_value("goods", id)
		if n is int and n > 0 and VillageGoods.ALL.has(id):
			_goods[id] = mini(n, MOST)
	for id: String in file.get_section_keys("where") if file.has_section("where") else PackedStringArray():
		_where[id] = str(file.get_value("where", id))

	var kept: Variant = file.get_value("garland", "now", {})
	if kept is Dictionary:
		_garland = kept
		if not _garland.get("hung", []) is Array:
			_garland.erase("hung")
	for what: String in file.get_section_keys("turns") if file.has_section("turns") else PackedStringArray():
		var n: Variant = file.get_value("turns", what)
		if n is int and n >= 0:
			_turns[what] = n
	for what: String in file.get_section_keys("kept") if file.has_section("kept") else PackedStringArray():
		var thing: Variant = file.get_value("kept", what)
		if thing is Dictionary:
			_kept[what] = thing
	for who: String in file.get_section_keys("talks") if file.has_section("talks") else PackedStringArray():
		var note: Variant = file.get_value("talks", who)
		if note is Dictionary and note.get("at") is int and note.get("phase") is String:
			_talks[who] = note

static func _store() -> void:
	var file := ConfigFile.new()
	for who: String in _talks:
		file.set_value("talks", who, _talks[who])
	for id: String in _seen:
		file.set_value("seen", id, _seen[id])
	for id: String in _goods:
		file.set_value("goods", id, _goods[id])
	for id: String in _where:
		file.set_value("where", id, _where[id])
	if not _garland.is_empty():
		file.set_value("garland", "now", _garland)
	for what: String in _turns:
		file.set_value("turns", what, _turns[what])
	for what: String in _kept:
		file.set_value("kept", what, _kept[what])
	file.save(FILE)

static func _tell() -> void:
	_listeners = _listeners.filter(func(l: Callable) -> bool: return l.is_valid())
	for listener in _listeners:
		listener.call()
