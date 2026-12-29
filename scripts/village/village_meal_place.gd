extends VillageSeat
class_name VillageMealPlace

## One's own place in the row, once everybody has been served.

var is_ready: Callable

func _get_interaction_verbs() -> Array[Verb]:
	var none: Array[Verb] = []
	return super() if is_ready.is_valid() and bool(is_ready.call()) else none
