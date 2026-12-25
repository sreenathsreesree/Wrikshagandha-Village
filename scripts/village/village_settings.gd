extends RefCounted
class_name VillageSettings

## Two small choices for the village slice, kept in their own file
## (user://village.cfg) so the game's save and its format are untouched:
## which newcomer is played, and whether the frame rate is shown.

const FILE := "user://village.cfg"
const SECTION := "village"

static var newcomer: String = "woman"
static var show_frame_rate: bool = false
static var _loaded := false

## Told of any change to either choice (Callables; a freed owner is dropped).
static var _listeners: Array[Callable] = []

static func on_change(listener: Callable) -> void:
	_listeners.append(listener)

static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	var who: Variant = file.get_value(SECTION, "newcomer", newcomer)
	if who is String and who in ["woman", "man"]:
		newcomer = who
	show_frame_rate = file.get_value(SECTION, "show_frame_rate", false) == true

static func set_newcomer(who: String) -> void:
	newcomer = who
	_store()

static func set_show_frame_rate(shown: bool) -> void:
	show_frame_rate = shown
	_store()

static func _store() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "newcomer", newcomer)
	file.set_value(SECTION, "show_frame_rate", show_frame_rate)
	file.save(FILE)
	_listeners = _listeners.filter(func(l: Callable) -> bool: return l.is_valid())
	for listener in _listeners:
		listener.call()
