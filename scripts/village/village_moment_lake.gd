extends VillageMoment
class_name VillageMomentLake

## Everybody is at the lake with their lamps (VillageLamps). If one is somewhere else,
## Anu comes back for one, once: nobody shall miss this for not having known.

var _since := 0.0

func setup() -> void:
	id = "lake"
	hours = Vector2(VillageLamps.FROM + 0.02, VillageLamps.LATEST)

func _call() -> void:
	_since = 0.0

func _while_calling(seconds: float) -> void:
	_since += seconds
	var lamps := festival.today.lamps
	if not lamps.can_set_mine():
		end(false)
		return
	place = festival.area.to_local(lamps.offer.global_position)
	if _since > 38.0 and not has_messenger() and _message.is_empty() and not one_is_near(24.0) and not festival.is_busy() and festival.day.once("fetched_to_the_lake"):
		send(festival.person("Anu"), "Anu", VillageToday.COME_ON)

func holds_time(_now: float) -> bool:
	return false                                         # the shore waits by itself (VillageToday)

func _was_told() -> void:
	_let_the_messenger_go()

func _let_the_messenger_go() -> void:                    # and back to her place on the shore
	var anu := _messenger
	super()
	if anu != null and festival.today.lamps.is_time() and not festival.today.lamps.is_over():
		var where: Array = festival.today.lamps.stands["Anu"]
		anu.in_a_hurry = true
		anu.be_at(where[0], where[1])
