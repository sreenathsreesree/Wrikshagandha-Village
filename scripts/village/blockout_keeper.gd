extends Node
class_name BlockoutKeeper

## Keeps the journal for the newcomer: looks round twice a second, and when
## they have come to a place, met someone or done something for the first time
## it writes that page (VillageNotes) and tells the screen. One page at a
## time, with a breath between, so walking past three things at once is never
## three signs at once.

signal written(id: String)

const LOOK_SECONDS := 0.5
const BREATH := 7.0
const SITS_FOR := 4.0
## Evening and night, in hours.
const EVENING := Vector2(17.4, 19.6)
const NIGHT := Vector2(20.0, 28.0)

var player: VillagePlayer
var area: BlockoutArea
## The seat one is on, by name (BlockoutShell).
var seat_name: Callable
## Nothing is written before the opening is over.
var awake := false

var _waiting: Array[String] = []
var _breath := 0.0
var _sat := 0.0

func begin() -> void:
	var clock := Timer.new()
	clock.wait_time = LOOK_SECONDS
	clock.autostart = true
	clock.timeout.connect(_look_round)
	add_child(clock)
	(area.get_node("Welcome/Water") as BlockoutWater).drunk.connect(happened.bind("water"))
	for cow: Node in area.get_node("Goshala").find_children("*", "Node3D", true, false):
		if cow is VillageCow:
			(cow as VillageCow).finished_eating.connect(happened.bind("fed_cow"))
	(area.get_node("Life/Dog/Care") as VillageDogCare).stroked.connect(happened.bind("dog"))
	var panel := get_tree().get_first_node_in_group(SpeechPanel.GROUP) as SpeechPanel
	if panel != null:
		panel.conversation_ended.connect(_on_talked)

func hour() -> float:
	return TimePreview.presented(WorldClock.get_fraction()) * 24.0

## Something took place: its page is written as soon as there is room.
func happened(id: String) -> void:
	if not VillageNotes.has_seen(id) and not _waiting.has(id):
		if id.begins_with("k_"):
			_waiting.push_back(id)                       # what was given comes after what took place
		else:
			_waiting.push_front(id)

func _on_talked(speaker: Node, _completed: bool) -> void:
	var host := area.get_node_or_null(^"Welcome/Malli") as BlockoutHost
	if host != null and speaker == host.talk:
		happened("malli")
	var old := area.get_node_or_null(^"Life/TheBanyanKeeper") as BlockoutHost
	if old != null and speaker == old.talk:
		happened("keeper")

func _look_round() -> void:
	_breath = maxf(0.0, _breath - LOOK_SECONDS)
	if not awake or player == null or not player.is_inside_tree():
		return
	if hour() < 11.0:
		happened("first_morning")
	_sat = _sat + LOOK_SECONDS if player.get_animation_state() == Player.AnimState.SEATED else 0.0
	if _sat >= SITS_FOR:
		happened("sitting")
		if seat_name.is_valid() and str(seat_name.call()) == "Swing":
			happened("on_swing")
	if _breath > 0.0:
		return
	var here := area.to_local(player.global_position)
	var at := Vector2(here.x, here.z)
	var id: String = _waiting.pop_front() if not _waiting.is_empty() else _what_is_here(at)
	if id != "" and VillageNotes.see(id, hour()):
		_breath = BREATH
		written.emit(id)

func _how_many_sit() -> int:
	return area.get_node("Life").get_children().filter(func(n: Node) -> bool: return n is VillagePerson and (n as VillagePerson).is_sitting()).size()

func _what_is_here(at: Vector2) -> String:
	var now := hour()
	if at.distance_to(Vector2(0, -8.6)) < 18.0 and now > EVENING.x and now < EVENING.y and not VillageNotes.has_seen("evening_tree"):
		return "evening_tree"
	if at.distance_to(Vector2(0, -8.6)) < 17.0 and now > EVENING.x and now < 21.0 and not VillageNotes.has_seen("gathering") and _how_many_sit() >= 7:
		return "gathering"
	if at.distance_to(Vector2(16, 34)) < 14.0 and (now > NIGHT.x or now < NIGHT.y - 24.0) and not VillageNotes.has_seen("night_lake"):
		return "night_lake"
	var best := ""
	var near := INF
	for id: String in VillagePages.ALL:
		var page: Array = VillagePages.ALL[id]
		if float(page[6]) <= 0.0 or VillageNotes.has_seen(id):
			continue
		var share := at.distance_to(Vector2(page[4], page[5])) / float(page[6])
		if share < 1.0 and share < near:
			near = share
			best = id
	return best
