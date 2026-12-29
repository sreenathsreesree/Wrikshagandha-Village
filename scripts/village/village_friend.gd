extends Node
class_name VillageFriend

## One of the village's people at their own work, who has room for company: for a few
## hours of the day they are where that work is, greet whoever comes near with palms
## together, and say what they are about to do; come along or walk past. Afterwards
## they say what they think of it, give a small thing to keep, once, and mention who
## is worth a visit next. Words are heard and read; nothing is listed as a duty.

signal invited(id: String, person: VillagePerson)
signal said(who: String, words: String)
signal gave(keepsake: String)

const NEAR := 5.6
const GONE := 11.0
const AGAIN := 75.0
const BREATH := 0.55

@export var person: VillagePerson
@export var called: String = ""
## What it is in the day (VillageDay.THINGS).
@export var thing: String = ""
@export var hours := Vector2(6.0, 12.0)
## Where they wait, in the area, and the way they look there.
@export var place := Vector3.ZERO
@export var looks := Vector3.FORWARD
@export_multiline var invites: String = ""
## Said as one begins, and when it is done.
@export_multiline var begins: String = ""
@export_multiline var thanks: String = ""
@export_multiline var gives: String = ""
@export var keepsake: String = ""
@export_multiline var points_on: String = ""
## What they say on the days after the first, one line for each day in turn.
@export_multiline var invites_again: String = ""
@export_multiline var thanks_again: String = ""

var day: VillageDay
var player: Player
var _since := AGAIN
var _was_near := false
var _speaking := false
var _holds := false
## At work beside one: where they stand is the work's own affair (VillageRiceWork).
var with_me := false

func live(of_day: VillageDay, of_player: Player) -> void:
	day = of_day
	player = of_player
	var clock := Timer.new()
	clock.wait_time = 0.25
	clock.autostart = true
	clock.timeout.connect(_look_round)
	add_child(clock)

## Is it their hour, and is it still to be done today?
func is_waiting() -> bool:
	var now := VillageDay.hour()
	return now >= hours.x and now < hours.y and not day.has_done(thing)

## The first time ever: what they give has not been given yet.
func is_first() -> bool:
	return not VillageKeepsakes.has(keepsake)

func _todays(first: String, later: String) -> String:
	if is_first() or later == "":
		return first
	var all := later.split("\n", false)
	return all[day.number % all.size()]

func _look_round() -> void:
	_since += 0.25
	if VillageStory.on:                                  # who waits where is the story's to say
		_holds = false
		return
	if _speaking or with_me or person.taken:
		return
	if not is_waiting():
		if _holds:                                       # let go once; later somebody else may call them (VillageLamps)
			_holds = false
			person.be_at(Vector3.INF)
		return
	_holds = true
	person.be_at(place, looks)
	var away := person.global_position.distance_to(player.global_position)
	if away > GONE:
		_was_near = false
	if away < NEAR and not _was_near and person.has_come() and _since >= AGAIN and player.get_animation_state() != Player.AnimState.SEATED:
		_was_near = true
		_since = 0.0
		_invite()

func _invite() -> void:
	_speaking = true
	person.act(&"greet", 2.6)
	await get_tree().create_timer(1.1).timeout
	if player.get_animation_state() != Player.AnimState.SEATED:
		await say(_todays(invites, invites_again))
		invited.emit(thing, person)
	_speaking = false

func say(words: String) -> void:
	if words == "":
		return
	said.emit(called, words)
	await get_tree().create_timer(person.says(words) + BREATH).timeout

func begin() -> void:
	with_me = true
	if VillageStory.on:
		return
	_holds = true
	person.be_at(place, looks)
	if is_first():
		say(begins)

## One got up before it was done.
func leave() -> void:
	with_me = false
	if VillageStory.on:
		return
	person.be_at(place, looks)

## It is done: a word, a small thing to keep the first time ever, and where to go next.
func done() -> void:
	if VillageStory.on:                                  # what they say then is in its film
		with_me = false
		return
	_speaking = true
	if not with_me:
		person.be_at(place, looks)
	var first := is_first()
	await say(_todays(thanks, thanks_again))
	if keepsake != "" and not VillageKeepsakes.has(keepsake):
		VillageKeepsakes.keep(keepsake)
		gave.emit(keepsake)
		await say(gives)
	if first:
		await say(points_on)
	_speaking = false
	with_me = false
	_since = 0.0
	_was_near = true
