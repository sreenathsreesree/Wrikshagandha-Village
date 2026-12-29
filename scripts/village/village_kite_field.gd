extends VillageSeat
class_name VillageKiteField

## The place in the field where a kite is handed to one (VillageKiteWork): one stands
## there and looks up.

var is_ready: Callable

func _ready() -> void:
	super()
	on_the_ground = true

func _get_interaction_verbs() -> Array[Verb]:
	var none: Array[Verb] = []
	return super() if is_ready.is_valid() and bool(is_ready.call()) else none
