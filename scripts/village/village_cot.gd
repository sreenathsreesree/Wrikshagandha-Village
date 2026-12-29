extends VillageSeat
class_name VillageCot

## The cot in one's own yard, under the open sky. Once it is dark one can lie down on
## it, and that is the end of the day (VillageNight).

const FROM := 19.6

func _ready() -> void:
	super()
	clip = "lie"

func is_night() -> bool:
	return VillageDay.hour() >= FROM

func _get_interaction_verbs() -> Array[Verb]:
	var none: Array[Verb] = []
	return super() if is_night() and not VillageStory.forbids("sleep") else none
