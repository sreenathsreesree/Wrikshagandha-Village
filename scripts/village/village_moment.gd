extends Node
class_name VillageMoment

## One of the day's larger happenings (VillageFestival): it has its hours, its place and
## the people who belong to it. When its time comes they gather and call; it begins when
## one comes. It waits for whoever is late, and the day waits with it, for a while; after
## that it takes place without one, and something of it is kept for one.

enum State { NOT_YET, CALLS, GOES_ON, OVER }

signal began(moment: VillageMoment)
signal ended(moment: VillageMoment, with_one: bool)

var id := ""
## When people come together for it, and when it can wait no longer unless the day does.
var hours := Vector2.ZERO
## How long the day waits for one, once it is late (s).
var patience := 0.0
## Where it is, in the area, and what the map calls it.
var place := Vector3.ZERO
var called := ""
var festival: VillageFestival
var state := State.NOT_YET
var _waited := 0.0
## Somebody who goes and tells one: who, called what, what they say.
var _messenger: VillagePerson
var _message := []
var _on_the_way := 0.0

func setup() -> void:
	pass

## Twice a second.
func look(now: float, seconds: float) -> void:
	match state:
		State.NOT_YET:
			if now >= hours.x and now < hours.y and not festival.day.has_done(id):
				state = State.CALLS
				_waited = 0.0
				_call()
		State.CALLS:
			if now >= hours.y and not VillageStory.on:   # the story waits for one, however long
				_waited += seconds
				if _waited > patience:
					state = State.OVER
					_without_one()
					ended.emit(self, false)
					return
			_while_calling(seconds)
			_messenger_goes(seconds)
		State.GOES_ON:
			_go_on(seconds)

## Whatever the hour (VillageStory).
func call_now() -> void:
	if state in [State.CALLS, State.GOES_ON]:
		return
	state = State.CALLS
	_waited = 0.0
	_call()

func is_on() -> bool:
	return state in [State.CALLS, State.GOES_ON]

## Is one in the middle of it, so that nobody else should call just now?
func has_one() -> bool:
	return state == State.GOES_ON

## Shall the light wait?
func holds_time(now: float) -> bool:
	return is_on() and now >= hours.y

func begin() -> void:
	if state != State.CALLS:
		return
	state = State.GOES_ON
	began.emit(self)
	_begin()

func end(with_one := true) -> void:
	if state == State.OVER:
		return
	state = State.OVER
	if with_one:
		festival.day.did(id)
	ended.emit(self, with_one)

func new_day() -> void:
	state = State.NOT_YET
	_waited = 0.0
	_let_the_messenger_go()
	_tidy()

# ------------------------------------------------------------------ somebody comes and says it
const FINDS_WITHIN := 3.4
const TOO_FAR := 28.0
const STARTS_AT := 15.0
const GIVES_UP := 75.0

## They go to wherever one is and say it; then _was_told().
func send(who: VillagePerson, called_: String, words: String) -> void:
	_messenger = who
	_message = [called_, words]
	_on_the_way = 0.0
	who.taken = true
	who.in_a_hurry = true
	if VillageFestival.flat(who.global_position, festival.player.global_position) > TOO_FAR:
		var at := festival.out_of_sight(STARTS_AT)
		if at.is_finite():
			who.put_at(at, Vector3.BACK)

func has_messenger() -> bool:
	return _messenger != null

func _messenger_goes(seconds: float) -> void:
	if _messenger == null or _message.is_empty():
		return
	_on_the_way += seconds
	var one := festival.area.to_local(festival.player.global_position)
	var from := _messenger.position - one
	from.y = 0.0
	if from.length() > FINDS_WITHIN:
		if _on_the_way > GIVES_UP:
			_let_the_messenger_go()
		else:
			_messenger.be_at(one + from.normalized() * (FINDS_WITHIN - 0.8), -from)
		return
	_messenger.be_at(_messenger.position, -from)
	if festival.is_busy():                               # not in the middle of something else
		return
	var who := _messenger
	var words := _message
	_message = []
	who.act(&"greet", 1.2)
	await wait(0.7)
	await wait(festival.says(who, words[0], words[1]) + 0.3)
	_was_told()

## They have said it: back to where they belong, unless the moment has another use for them.
func _was_told() -> void:
	_let_the_messenger_go()

func _let_the_messenger_go() -> void:
	if _messenger == null:
		return
	_messenger.in_a_hurry = false
	_messenger.taken = false
	_messenger.be_at(Vector3.INF)
	_messenger = null
	_message = []

## They come there; from far off the first part of the way is not walked, if nobody sees it.
func bring(p: VillagePerson, at: Vector3, looks: Vector3, within := 24.0) -> void:
	p.taken = true
	p.in_a_hurry = true
	var map := festival.area.get_world_3d().navigation_map
	var way := NavigationServer3D.map_get_path(map, p.global_position, NavigationServer3D.map_get_closest_point(map, festival.area.to_global(at)), true)
	var rest := within
	for i in range(way.size() - 1, 0, -1):
		var step := way[i].distance_to(way[i - 1])
		if step > rest:
			var nearer := way[i].lerp(way[i - 1], rest / step)
			if not festival.finery.is_seen(p.global_position) and not festival.finery.is_seen(nearer):
				p.put_at(festival.area.to_local(nearer), way[i] - nearer)
			break
		rest -= step
	p.be_at(at, looks)

func let_go(p: VillagePerson) -> void:
	p.taken = false
	p.in_a_hurry = false
	p.walks_as = &""
	p.stands_as = &""
	p.be_at(Vector3.INF)

## Is one near its place?
func one_is_near(within: float) -> bool:
	return VillageFestival.flat(festival.player.global_position, festival.area.to_global(place)) < within

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

# what each of them says for itself
func _call() -> void:
	pass

func _while_calling(_seconds: float) -> void:
	pass

func _begin() -> void:
	pass

func _go_on(_seconds: float) -> void:
	pass

func _without_one() -> void:
	pass

func _tidy() -> void:
	pass
