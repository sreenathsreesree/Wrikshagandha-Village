extends BlockoutHost
class_name VillageElder

## The Banyan Keeper. Nobody knows his name. By day he goes slowly round the
## great tree with his stick, stops, and looks up into it; in the heat of the
## day, and from evening on, he sits on his stone. He stops for whoever comes
## near and greets them once, hand to the heart. When someone sits down in the
## circle he goes to his stone and talks, for as long as they stay
## (BlockoutStories, keeper_talks.tres). He asks for nothing and gives no tasks.
##
## Everything about words is BlockoutHost's; this adds legs. He is moved along
## the circle's own floor, which is level, and up the one step to his stone.
## His body is temporary (tools/art/village/keeper) until his own sheet comes.

## All in the tree's own space, round its middle (z towards the red road).
const ROUND := 7.2
## Where he stops, in degrees round the tree (90 is before his stone), and for how long (s).
const STOPS := [[150.0, 14.0], [118.0, 10.0], [62.0, 12.0], [22.0, 16.0], [62.0, 9.0], [118.0, 12.0]]
const BEFORE := Vector2(0.62, 6.35)
const PLACE := Vector2(0.62, 4.10)
## The way up: to the step, onto it, and onto the stone (distance from the tree, height).
const RISE := [[5.72, 0.0], [5.50, 0.28], [5.24, 0.28], [4.98, 0.60], [0.0, 0.60]]
const PACE := 0.80
## The speed at which the walking clip's feet stand still on the ground (m/s).
const CLIP_PACE := 0.96
const TURNING := 3.2
const STOPS_WITHIN := 3.6
const GOES_ON_BEYOND := 5.0
const SITTING_DOWN := 1.7
## He hears, and is heard, by those who sit this near his stone (m).
const HEARD_WITHIN := 14.5
## The hours he sits in any case: the heat of the day, and evening until morning.
const NOON := Vector2(11.0, 15.0)
const EVENING := Vector2(17.4, 29.0)
const LOOKS_UP := -0.42

## His lamp: one flame, from the time he sits down in the evening until the morning.
const LAMP := 1.5
const LAMP_HOURS := Vector2(17.6, 29.6)

enum Doing { WALKS, STANDS, GOES_TO_SIT, SITS_DOWN, SITS, GETS_UP }

@export var lamp: Node3D

## The bare earth by the player's house: he has a seed for it (VillageSeedBed).
@export var bed: VillageSeedBed
## He keeps to his stone (VillageStory).
var stays := false
## What the village does together (VillageToday).
var festival: VillageFestival
var _of_the_seed := ""
var tree := Vector3.ZERO
var _doing := Doing.STANDS
var _stop := 0
var _way: Array[Vector2] = []
var _wait := 3.0
var _faces := 0.0
var _held := false
var _hour := -1.0
var _listener_gone := 0.0
## How far before him, and how much lower, one stands to talk with him.
var _ahead := Vector2(0.95, 0.0)

func _ready() -> void:
	tree = get_parent().get_node(^"../Square").position
	eyes = 1.52
	sees_within = STOPS_WITHIN
	bent = 0.0
	super()
	_animation.playback_default_blend_time = BLEND
	_put(_on_round(STOPS[0][0]))
	_set_talk(false)

func _physics_process(delta: float) -> void:
	super(delta)
	var hour := TimePreview.presented(WorldClock.get_fraction()) * 24.0
	if absf(hour - _hour) > 0.4 and (hour > EVENING.x or hour < EVENING.y - 24.0) and _hour >= 0.0 and _doing != Doing.SITS:
		_sit_at_once()                                   # the clock was put on
	_hour = hour
	_live(delta)
	_tend_the_lamp(delta)

## A seat from which his talk is heard: in the circle, on his side of the tree.
func hears(seat: Node3D) -> bool:
	return Vector2(seat.global_position.x - tree.x - PLACE.x, seat.global_position.z - tree.z - PLACE.y).length() < HEARD_WITHIN and String(seat.get_parent().get_parent().name) == "GatheringCircle"

func can_tell() -> bool:
	return _doing == Doing.SITS

func is_walking() -> bool:
	return _doing in [Doing.WALKS, Doing.GOES_TO_SIT] and not _held

## Says something to everybody, from where he sits; how long it takes (s).
func says_to_all(words: String) -> float:
	said.emit(words)
	return tells(words)

# ------------------------------------------------------------------ the seed
func _is_wanted() -> bool:
	return super() or _of_the_seed == "seed"

func _choose_words() -> void:
	_of_the_seed = bed.what_he_says() if bed != null else ""
	super()
	if _of_the_seed != "":
		var all := definition.dialogue.lines
		all.append_array((load(VillageSeedBed.LINES % _of_the_seed) as DialogueDefinition).lines)
		definition.dialogue.lines = all

## Meeting him, the seed is enough; the time of day is for another time.
func _add_the_time_of_day(all: PackedStringArray) -> void:
	if _met or _of_the_seed == "":
		super(all)

func panel_opened(panel: SpeechPanel) -> void:
	super(panel)
	if _of_the_seed == "seed":
		panel._end_text = "Take the seed"
		panel._show_line()

func _on_talked(speaker: Node, completed: bool) -> void:
	if speaker == talk and completed and bed != null and _of_the_seed != "":
		bed.was_said(_of_the_seed)
	super(speaker, completed)

# ------------------------------------------------------------------ what he does
func _live(delta: float) -> void:
	var player := _find_player() as Player
	var away := _flat_distance(player.global_position) if player != null else INF
	var to_sit := _wants_to_sit(player, delta)
	_held = _speaking or (_doing in [Doing.WALKS, Doing.STANDS] and not to_sit and away < (GOES_ON_BEYOND if _held else STOPS_WITHIN)) or (talk.is_tap_selected() and _doing in [Doing.WALKS, Doing.STANDS])
	match _doing:
		Doing.WALKS, Doing.STANDS:
			if to_sit and not _held:
				_begin_to_sit()
			elif _held:
				_turn_to(Vector2(player.global_position.x - position.x, player.global_position.z - position.z), delta)
			elif _doing == Doing.WALKS:
				if _walk(delta):
					_doing = Doing.STANDS
					_wait = float(STOPS[_stop][1])
			else:
				_turn_to(Vector2(tree.x - position.x, tree.z - position.z), delta)
				_wait -= delta
				if _wait <= 0.0:
					_stop = (_stop + 1) % STOPS.size()
					_go_round_to(float(STOPS[_stop][0]))
					_doing = Doing.WALKS
		Doing.GOES_TO_SIT:
			if not _held and _walk(delta):
				_doing = Doing.SITS_DOWN
				_wait = SITTING_DOWN
		Doing.SITS_DOWN:
			_turn_to(Vector2(0.0, 1.0), delta)
			_wait -= delta
			if _wait <= 0.0:
				_doing = Doing.SITS
				eyes = 0.72
				voice.position.y = eyes
				sees_within = 8.5
				_set_talk(true)
		Doing.SITS:
			_turn_to(Vector2(0.0, 1.0), delta)
			if not to_sit and not _speaking and _talks_for <= 0.0:
				_doing = Doing.GETS_UP
				_wait = SITTING_DOWN
				eyes = 1.52
				voice.position.y = eyes
				sees_within = STOPS_WITHIN
				_set_talk(false)
		Doing.GETS_UP:
			_wait -= delta
			if _wait <= 0.0:
				_way = [BEFORE]
				_go_round_to(float(STOPS[_stop][0]))
				_doing = Doing.WALKS

func _sit_at_once() -> void:
	_way.clear()
	_put(PLACE)
	_faces = 0.0
	visual.rotation.y = 0.0
	_doing = Doing.SITS_DOWN
	_wait = 0.0

func _begin_to_sit() -> void:
	_way.clear()
	_go_round_to(90.0)
	_way.append_array([BEFORE, PLACE] as Array[Vector2])
	_doing = Doing.GOES_TO_SIT

func _wants_to_sit(player: Player, delta: float) -> bool:
	var hour := TimePreview.presented(WorldClock.get_fraction()) * 24.0
	if stays or (hour > NOON.x and hour < NOON.y) or hour > EVENING.x or hour < EVENING.y - 24.0:
		return true
	var sat := player != null and player.get_animation_state() == Player.AnimState.SEATED and Vector2(player.global_position.x - tree.x, player.global_position.z - tree.z).length() < 16.0
	_listener_gone = 0.0 if sat else _listener_gone + delta
	return sat or (_listener_gone < 9.0 and _doing in [Doing.SITS_DOWN, Doing.SITS])

func _tend_the_lamp(delta: float) -> void:
	var hour := TimePreview.presented(WorldClock.get_fraction()) * 24.0
	var dark := hour > LAMP_HOURS.x or hour < LAMP_HOURS.y - 24.0
	if dark and _doing == Doing.SITS or not dark and lamp.visible:
		lamp.visible = dark
	if lamp.visible:
		var glow := lamp.get_node(^"Glow") as OmniLight3D
		glow.light_energy = move_toward(glow.light_energy, LAMP, delta * 1.2)

# ------------------------------------------------------------------ his steps
func _on_round(degrees: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(degrees)) * ROUND

## Along the circle to there, always by the side of his stone, in short straight steps.
func _go_round_to(degrees: float) -> void:
	var here := _here() if _way.is_empty() else _way[-1]
	var from := rad_to_deg(here.angle())
	var steps := maxi(1, int(ceilf(absf(degrees - from) / 9.0)))
	for k in steps:
		_way.append(_on_round(lerpf(from, degrees, float(k + 1) / steps)))

func _here() -> Vector2:
	return Vector2(position.x - tree.x, position.z - tree.z)

## One step on; true once he is there.
func _walk(delta: float) -> bool:
	if _way.is_empty():
		return true
	var way := _way[0] - _here()
	if way.length() < 0.10:
		_way.pop_front()
		return _way.is_empty()
	_turn_to(way, delta)
	_put(_here() + way.normalized() * minf(PACE * delta, way.length()))
	return false

func _put(at: Vector2) -> void:
	var high := 0.0
	if absf(at.x) < 1.3 and at.y > 0.0 and at.y < float(RISE[0][0]):
		for k in RISE.size() - 1:
			if at.y <= float(RISE[k][0]) and at.y >= float(RISE[k + 1][0]):
				high = lerpf(RISE[k][1], RISE[k + 1][1], (float(RISE[k][0]) - at.y) / (float(RISE[k][0]) - float(RISE[k + 1][0])))
	position = tree + Vector3(at.x, 0.60 + high, at.y)

func _turn_to(way: Vector2, delta: float) -> void:
	if way.length() > 0.02:
		_faces = lerp_angle(_faces, atan2(way.x, way.y), 1.0 - exp(-TURNING * delta))
		visual.rotation.y = _faces
		_place_talk()

## Where one stands to talk with him, and where the word hangs: before him, or below his stone.
func _set_talk(seated: bool) -> void:
	_ahead = Vector2(2.3, -0.55) if seated else Vector2(0.95, 0.0)
	(talk.get_child(0) as Node3D).position = Vector3(0.0, 0.4, 0.0)
	talk.set_meta(&"prompt_anchor", Vector3(0.0, 1.72 if seated else 2.0, -_ahead.x))
	_place_talk()

func _place_talk() -> void:
	talk.rotation.y = _faces
	talk.position = Vector3(sin(_faces) * _ahead.x, _ahead.y, cos(_faces) * _ahead.x)

# ------------------------------------------------------------------ his body
func _is_free() -> bool:
	if festival != null and festival.is_busy():
		return false                                     # everybody has their hands full: he looks on
	return _held or _doing == Doing.SITS

func _named(what: StringName) -> StringName:
	var seated := _doing in [Doing.SITS_DOWN, Doing.SITS]
	if is_walking():
		return &"walk"
	match what:
		&"greet": return &"sit_greet" if seated else &"stand_greet"
		&"talk": return &"sit_talk" if seated else &"stand_talk"
	return &"sit" if seated else &"stand"

func _play(clip: StringName) -> void:
	if _animation.current_animation == clip:
		return
	var blend := SITTING_DOWN * 0.85 if _doing in [Doing.SITS_DOWN, Doing.GETS_UP] else 0.45
	_animation.play(clip, blend, PACE / CLIP_PACE if clip == &"walk" else 1.0)

## Alone at one of his places he looks up into the tree.
func _look(at: Node3D, delta: float) -> void:
	bent = LOOKS_UP if _doing == Doing.STANDS and not _held else 0.0
	super(at if _held or _doing == Doing.SITS else null, delta)
