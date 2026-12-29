extends RefCounted
class_name VillageKeepsakes

## The small things people of the village give, or the village itself (founder, 27
## December 2026: something to come away with, not coins). Each is given once, stands
## on one's own shelf and has a page in the journal ("k_..."). Nothing counts them.

const KEPT := "keepsakes"
const ALL := ["thread", "shell", "rice", "lamp", "leaf", "stone", "red_thread", "feather", "their_lamp"]

static var _listeners: Array[Callable] = []

static func on_change(listener: Callable) -> void:
	_listeners.append(listener)

static func all() -> Array:
	return (VillageNotes.kept(KEPT).get("all", []) as Array).filter(func(id: Variant) -> bool: return ALL.has(id))

static func has(id: String) -> bool:
	return all().has(id)

static func keep(id: String) -> bool:
	var now := all()
	if now.has(id) or not ALL.has(id):
		return false
	now.append(id)
	VillageNotes.keep(KEPT, {"all": now})
	_listeners = _listeners.filter(func(l: Callable) -> bool: return l.is_valid())
	for l in _listeners:
		l.call(id)
	return true
