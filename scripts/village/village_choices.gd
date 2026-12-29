extends RefCounted
class_name VillageChoices

## Everything the settings board lets one choose (founder's request, 27
## December 2026), kept in a file of its own (user://village_screen.cfg): the
## game's save and its format are untouched. A choice that is missing or
## spoilt in the file is simply the usual one. Who plays and whether the frame
## rate is shown stay where they were (VillageSettings).

const FILE := "user://village_screen.cfg"
const SECTION := "choices"
const USUAL := {
	"sharpness": 100, "shadows": "full", "green": "full", "frames": 60, "brightness": 100, "smooth": true,
	"everything": 100, "nature": 100, "things": 100, "voices": 100, "music": 100, "mono": false,
	"always_run": false, "look_speed": 100, "look_flip": false, "button_size": 100, "vibrate": true,
	"text": 100, "line_ground": false, "line_seconds": 5, "calm": false, "little_map": true, "tags": true, "notes": true, "reminders": true,
}
## What each number may be, and the words each word may be.
const WITHIN := {"sharpness": [50, 100], "frames": [30, 60], "brightness": [70, 130], "everything": [0, 100], "nature": [0, 100], "things": [0, 100], "voices": [0, 100], "music": [0, 100],
	"look_speed": [40, 200], "button_size": [80, 125], "text": [100, 130], "line_seconds": [3, 12],
	"shadows": ["none", "near", "full"], "green": ["less", "medium", "full"]}
## Three looks for the picture, each a few of the choices above at once.
const LOOKS := {
	"light": {"sharpness": 75, "shadows": "near", "green": "less"},
	"balanced": {"sharpness": 90, "shadows": "near", "green": "medium"},
	"beautiful": {"sharpness": 100, "shadows": "full", "green": "full"},
}

static var _now := {}
static var _listeners: Array[Callable] = []

## Told the name of the choice that changed ("" for all of them).
static func on_change(listener: Callable) -> void:
	_listeners.append(listener)

static func of(what: String) -> Variant:
	_load_once()
	return _now[what]

static func choose(what: String, value: Variant) -> void:
	_load_once()
	if not _is_good(what, value) or _now[what] == value:
		return
	_now[what] = value
	_store()
	_tell(what)

## The look that matches the picture's choices now, or "" for one's own.
static func look() -> String:
	for called: String in LOOKS:
		if (LOOKS[called] as Dictionary).keys().all(func(k: String) -> bool: return of(k) == LOOKS[called][k]):
			return called
	return ""

static func choose_look(called: String) -> void:
	for k: String in LOOKS[called]:
		choose(k, LOOKS[called][k])

static func put_back() -> void:
	_now = USUAL.duplicate()
	_store()
	_tell("")

static func _is_good(what: String, value: Variant) -> bool:
	if not USUAL.has(what) or typeof(value) != typeof(USUAL[what]):
		return false
	if value is String:
		return value in WITHIN[what]
	return value is bool or (int(value) >= int(WITHIN[what][0]) and int(value) <= int(WITHIN[what][1]))

static func _load_once() -> void:
	if not _now.is_empty():
		return
	_now = USUAL.duplicate()
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	for what: String in USUAL:
		var value: Variant = file.get_value(SECTION, what, USUAL[what])
		if _is_good(what, value):
			_now[what] = value

static func _store() -> void:
	var file := ConfigFile.new()
	for what: String in _now:
		file.set_value(SECTION, what, _now[what])
	file.save(FILE)

static func _tell(what: String) -> void:
	_listeners = _listeners.filter(func(l: Callable) -> bool: return l.is_valid())
	for listener in _listeners:
		listener.call(what)
