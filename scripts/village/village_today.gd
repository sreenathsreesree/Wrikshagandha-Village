extends Node
class_name VillageToday

## Ties the day together: who waits where, what follows from what is done, the walk to
## the lake, the night. It decides nothing for the player; it only sees to it that the
## village keeps its own hours and notices.

signal page_is_due(id: String)

## The Keeper ends the evening at this hour, once his story is told.
const CLOSES := 19.45
## A story that ends after this hour is the last one tonight.
const LAST_STORY := 18.9
const SEES_ALL := 9.0
const NOBODY := "You did not hurry today. And look how much of it there was."
const FOUND_YOU := "So it found your door. It has not done that in a long time."
## How he closes the other evenings, each in its turn.
const CLOSINGS := ["The rice did not hurry, and the moon did not hurry. And here we all are.", "A day is like a pot. You only see its shape when you put it down.", "You sat well today. The tree noticed. It does not say so to everybody."]
const THERE_THEY_GO := "Listen. They are already going down to the water. Go with them."
const A_LEAF_LAMP := "A leaf lamp, still wet. The flower in it does not grow in this village."
const DOWN := "Now go down to the water. Everyone is going. Take your lamp."
const SIT_HERE := "Sit here, sit here! He is going to tell one!"
const COME_ON := "Everyone is going to the water! Come on!"
const NEXT_TO_MINE := "Put yours next to mine. Then they will not be lonely."
const ONE_MORE := "One more! On the other side! Who put that one?"
const NOT_OURS := "That one is not ours, little one. Nobody lives over there."
const SOMEBODY := "Somebody does."
const TAKE_A_LIGHT := "Take a light home with you. Tonight every door has one."
const GO_HOME := "Go home now, all of you. The frogs also want to say something."
## Before the next Lamp Night, by how many days it is away.
const MOON_GROWS := {1: "Tomorrow is Lamp Night. Look at the moon, she is almost ready.", 2: "Two more nights, and the lamps go out on the lake again.", 6: "It is quiet after a feast. I like that part too."}
## So long the light waits on the shore for one's own lamp (s).
const LAKE_WAITS := 260.0
const YOUR_COT := "Your cot is out under the stars tonight. The dog knows the way."
## The middle of the lake.
const LAKE := Vector3(48.0, 0.75, 37.0)
const HILLTOP := Vector3(34.0, 11.4, -50.0)
const SEE_MEERA := "Go and see Meera when you have had your water. In the morning, her doorstep is the prettiest thing here."

var shell: Node
var area: BlockoutArea
var player: VillagePlayer
var day: VillageDay
var talks: BlockoutStories
var stories: BlockoutStories
## Says words on the screen: who, and what.
var say: Callable
var friends: Array[VillageFriend] = []
var pattern: VillagePattern
var pattern_work: VillagePatternWork
var row: VillageRiceRow
var rice_work: VillageRiceWork
var lamps: VillageLamps
var over_the_lake: VillageLakeView
var night: VillageNight
var dog: VillageDog
var elder: VillageElder
var malli: BlockoutHost
var _anu: VillagePerson
var _meera: VillagePerson
var _sat := 0.0
var _closing := false
var _was_last := false
var _swung := 0.0
var _answering := false
var _gift: VillageSmallThing
var festival: VillageFestival
var _home_light: VillageHomeLight
var _lake_waited := 0.0

func setup() -> void:
	name = "Today"
	var life := area.get_node("Life")
	_anu = life.get_node("Anu") as VillagePerson
	_meera = life.get_node("Meera") as VillagePerson
	elder = life.get_node("TheBanyanKeeper") as VillageElder
	dog = life.get_node("Dog") as VillageDog
	malli = area.get_node("Welcome/Malli") as BlockoutHost
	for f: Node in area.get_node("Friends").get_children():
		var friend := f as VillageFriend
		friends.append(friend)
		friend.said.connect(_on_friend_said)
		friend.gave.connect(_on_keepsake)
		friend.live(day, player)
	_the_pattern()
	_the_rice()
	_the_lamps()
	_the_festival()
	_the_night()
	_the_shelf()
	_the_gift()
	var flies := VillageFireflies.new()
	flies.name = "Fireflies"
	area.add_child(flies)
	flies.live(area, player)
	day.new_morning.connect(_on_new_morning)
	talks.told.connect(_on_his_story_told)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_look_round)
	add_child(clock)

func friend(thing: String) -> VillageFriend:
	for f in friends:
		if f.thing == thing:
			return f
	return null

func is_open() -> bool:
	return pattern_work.is_open() or rice_work.is_open() or over_the_lake.is_open() or night.is_open() or _is_at_a_moment()

func _is_at_a_moment() -> bool:
	return festival != null and festival.works().any(func(w: VillageCloseWork) -> bool: return w.is_open())

func _on_friend_said(who: String, words: String) -> void:
	say.call(words, who)

func _says(p: VillagePerson, who: String, words: String) -> float:
	say.call(words, who)
	return p.says(words)

# ------------------------------------------------------------------ morning
func _the_pattern() -> void:
	pattern = area.get_node("Seats/Pattern") as VillagePattern
	pattern.live(day)
	pattern_work = VillagePatternWork.new()
	pattern_work.pattern = pattern
	pattern_work.player = player
	pattern_work.hud = shell.hud
	add_child(pattern_work)
	pattern_work.setup()
	pattern_work.finished.connect(_on_pattern_finished)

func _on_pattern_finished() -> void:
	day.did("pattern")
	page_is_due.emit("morning_pattern")
	friend("pattern").done()

func _the_rice() -> void:
	row = area.get_node("Seats/RiceRow") as VillageRiceRow
	row.live(day, player, shell.transition_fade)
	rice_work = VillageRiceWork.new()
	rice_work.row = row
	rice_work.ravi = friend("rice")
	rice_work.camera = shell.follow_camera
	rice_work.player = player
	rice_work.hud = shell.hud
	add_child(rice_work)
	rice_work.setup()
	rice_work.finished.connect(_on_rice_finished)

func _on_rice_finished() -> void:
	day.did("rice")
	page_is_due.emit("rice_row")
	friend("rice").done()

func pot_was_made() -> void:
	day.did("pot")
	friend("pot").done()

# ------------------------------------------------------------------ evening
func _the_lamps() -> void:
	lamps = area.get_node("LakeLamps") as VillageLamps
	var folk: Array[VillagePerson] = []
	for p: Node in area.get_node("Life").get_children():
		if p is VillagePerson:
			folk.append(p as VillagePerson)
	lamps.live(day, player, folk)
	lamps.mine_was_set.connect(_on_my_lamp)
	lamps.other_light_seen.connect(_on_other_light)
	over_the_lake = VillageLakeView.new()
	over_the_lake.player = player
	over_the_lake.camera = shell.follow_camera
	over_the_lake.lake = LAKE
	over_the_lake.signs = [shell.hud, shell._map, shell.widgets, shell.village_hud.prompts]
	add_child(over_the_lake)
	over_the_lake.setup()

## What there is to do together, and who comes to say so.
func _the_festival() -> void:
	festival = VillageFestival.new()
	add_child(festival)
	festival.setup(self)
	elder.festival = festival
	_home_light = area.get_node("Festival/MyDoorLight") as VillageHomeLight
	_home_light.offer = lamps.offer
	_home_light.flames = festival.finery.doors
	_home_light.player = player
	_home_light.was_set.connect(_on_home_light)
	day.something_was_done.connect(_on_something_done)
	lamps.went_home.connect(_on_somebody_went_home)
	_what_day_it_is()
	if VillageDay.hour() > 20.0 and (lamps.is_over() or not lamps.festival):
		for p in lamps.people:                           # come back late: they have been asleep for some time
			p.be_inside()

## What is written into the journal when it has taken place.
const WRITTEN := {"meal": "one_long_row", "seek": "hide_and_seek", "kite": "a_kite", "flame": "first_flame", "dance": "the_ring", "home_light": "light_home"}

func _on_something_done(id: String) -> void:
	if WRITTEN.has(id):
		page_is_due.emit(WRITTEN[id])

func _on_home_light() -> void:
	day.did("home_light")

## A light at their own door too, once they are there.
func _on_somebody_went_home(who: VillagePerson) -> void:
	if who.name == &"Meera" and _flat(who.global_position, player.global_position) < 16.0 and not day.has_done("home_light"):
		_says(_meera, "Meera", TAKE_A_LIGHT)

## What kind of night it will be: the moon, whose story, and everybody out of the door.
func _what_day_it_is() -> void:
	var feast := VillageCalendar.is_lamp_night(day.number)
	area.light.moon = 1.0 if feast else 0.0
	talks.tonight = "talk_shores" if feast and not day.was_told("two_shores") else ""
	_lake_waited = 0.0

## After the last story, on a night like any other: everybody goes home.
func _good_night() -> void:
	if VillageStory.on and VillageStory.lamp_night or VillageDay.hour() < VillagePerson.LEAVES + 0.03 or VillageCalendar.is_lamp_night(day.number) and not lamps.is_over() and VillageDay.hour() < 21.9:
		return
	for p in lamps.people:
		if p.is_home() or p.led:
			continue
		if VillageDay.hour() > 21.95 and _flat(p.global_position, player.global_position) > 14.0:
			p.be_inside()                                # late, and nobody sees it
		elif not lamps.festival:
			p.taken = false
			p.go_home()

func _on_my_lamp() -> void:
	if VillageStory.on:                                  # it shows this night in its own way
		return
	await get_tree().create_timer(1.9).timeout
	over_the_lake.begin()
	await get_tree().create_timer(4.6).timeout
	day.did("lamp")
	page_is_due.emit("lake_of_lamps")

func _on_other_light() -> void:
	if VillageStory.on:
		return
	_answering = true
	over_the_lake.look_at_light(lamps.to_global(lamps.far_place()))
	await get_tree().create_timer(3.4).timeout
	await get_tree().create_timer(_says(_anu, "Anu", ONE_MORE) + 1.0).timeout
	await get_tree().create_timer(_says(_meera, "Meera", NOT_OURS) + 1.4).timeout
	await get_tree().create_timer(_says(_anu, "Anu", SOMEBODY) + 1.0).timeout
	over_the_lake.end()
	page_is_due.emit("other_light")
	await get_tree().create_timer(7.0).timeout
	if _flat(player.global_position, _meera.global_position) < 14.0 and day.once("your_cot"):
		_says(_meera, "Meera", YOUR_COT)
	_answering = false

func _the_night() -> void:
	var page := VillageDayPage.new()
	page.day = day
	add_child(page)
	night = VillageNight.new()
	night.cot = area.get_node("Seats/Cot") as VillageCot
	night.day = day
	night.player = player
	night.camera = shell.follow_camera
	night.hud = shell.hud
	night.page = page
	add_child(night)
	night.setup()

## The shelf before one's own house: a look at it opens the book where they are kept.
func _the_shelf() -> void:
	var look := area.get_node("Keepsakes/Look") as VillageSmallThing
	look.is_there = func() -> bool: return not VillageKeepsakes.all().is_empty()
	look.touched.connect(_on_shelf_looked_at)

func _on_shelf_looked_at() -> void:
	var book: VillageJournalPage = shell.widgets.journal
	book.open_at("keepsake")

## The morning after the other light was seen, something lies beside the cot. Nobody in
## the village has put it there.
func _the_gift() -> void:
	_gift = area.get_node("Cot/NotOneOfOurs") as VillageSmallThing
	_gift.is_there = _it_lies_there
	_gift.touched.connect(_on_gift_found)
	_show_the_gift()

func _it_lies_there() -> bool:
	if VillageStory.on:
		return VillageStory.allows.has("gift")
	return day.number > 1 and VillageNotes.has_seen("other_light") and not VillageKeepsakes.has("their_lamp")

func _show_the_gift() -> void:
	(_gift.get_node("Drawn") as Node3D).visible = _it_lies_there()

func _on_gift_found() -> void:
	if VillageStory.on:
		return
	give("their_lamp")
	_show_the_gift()
	say.call(A_LEAF_LAMP, "")

func _closing_words() -> String:
	if day.number == 1:
		return NOBODY
	if VillageKeepsakes.has("their_lamp") and not VillageNotes.kept("said").has("found_you"):
		VillageNotes.keep("said", {"found_you": true})
		return FOUND_YOU
	return CLOSINGS[day.number % CLOSINGS.size()]

func _on_new_morning(_number: int) -> void:
	_what_day_it_is()
	for p in lamps.people:
		p.come_out()
	festival.begin_the_day()
	_closing = false
	_was_last = false
	_sat = 0.0
	dog.new_day()
	_show_the_gift()

func _on_keepsake(id: String) -> void:
	page_is_due.emit("k_" + id)

func give(id: String) -> void:
	if VillageKeepsakes.keep(id):
		page_is_due.emit("k_" + id)

# ------------------------------------------------------------------ what is going on now
func _look_round() -> void:
	var now := VillageDay.hour()
	var here := player.global_position
	if VillageStory.on:
		_good_night()
		_let_him_show(now)
		return
	var seated := player.get_animation_state() == Player.AnimState.SEATED
	if now < 11.0 and malli._met and not malli.is_talking() and _flat(here, malli.global_position) > 5.0 and _flat(here, malli.global_position) < 13.0 and not day.has_done("pattern") and not is_talking() and day.once("see_meera"):
		say.call(SEE_MEERA, "Malli")
		malli._talks_for = maxf(3.0, malli.voice.say(SEE_MEERA))
	if now > 17.0 and now < CLOSES and not seated and _anu.is_sitting() and _flat(here, _anu.global_position) < 9.0 and not is_talking() and day.once("sit_here"):
		_says(_anu, "Anu", SIT_HERE)
	_the_gathering(now, seated)
	_swung = _swung + 0.5 if seated and shell.seat_name() == "Swing" else 0.0
	if _swung > 5.0:
		day.did("swing")
	if _flat(area.to_local(here), HILLTOP) < 5.0:
		give("feather")
	if lamps.is_time() and not seated and _flat(here, _anu.global_position) < 8.0 and not _answering:
		if lamps.can_set_mine() and _anu.has_come() and day.once("next_to_mine"):
			_says(_anu, "Anu", NEXT_TO_MINE)
		elif not _anu.has_come() and day.once("come_on"):
			_says(_anu, "Anu", COME_ON)
	_let_him_show(now)
	_good_night()
	lamps.offer.takes_home = lamps.festival and lamps.is_over() and day.has_done("lamp") and not day.has_done("home_light")
	if lamps.can_set_mine() and now > 20.45:
		_lake_waited += 0.5 if _flat(here, lamps.offer.global_position) < 45.0 else 1.4

func is_talking() -> bool:
	return talks.is_telling() or stories.is_telling() or elder.is_talking()

func _the_gathering(now: float, seated: bool) -> void:
	if now < 17.2 or now > 20.4:
		_sat = 0.0
		return
	var with_them: bool = seated and not is_open() and shell.seat_name() != "DanceRing" and elder.can_tell() and _flat(player.global_position, elder.global_position) < 15.0
	if with_them and _sat == 0.0 and now < CLOSES:
		_see_everybody()
	_sat = _sat + 0.5 if with_them else 0.0
	talks.stays_wide = with_them
	if _sat > 22.0 and not day.has_done("gathering"):
		day.did("gathering")
	if (now > CLOSES or _was_last) and not _closing and _flat(player.global_position, elder.global_position) < 22.0 and elder.can_tell() and not talks.is_telling():
		_closing = true
		_close_the_evening(with_them)

## Sitting down among them, the view comes round to where he, the tree and all who
## have come are seen together.
func _see_everybody() -> void:
	if VillageChoices.of("calm"):
		return
	var out := player.global_position - area.to_global(elder.tree)
	var from_him := player.global_position - elder.global_position
	out.y = 0.0
	from_him.y = 0.0
	out = out.normalized() * 0.36 + from_him.normalized() * 0.93      # past one's own shoulder, to him
	var camera: FollowCamera = shell.follow_camera
	var from := camera.rotation.y
	var to := from + wrapf(atan2(out.x, out.z) - from, -PI, PI)
	await get_tree().create_timer(1.2).timeout
	if player.get_animation_state() != Player.AnimState.SEATED:
		return
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(camera._set_yaw, from, to, 4.0)
	t.tween_method(camera.set_zoom_distance, camera.get_zoom_distance(), SEES_ALL, 4.0)

func _on_his_story_told(id: String) -> void:
	if id == "talk_shores":
		day.once("two_shores")
		talks.tonight = ""
	_was_last = VillageDay.hour() > LAST_STORY and VillageDay.hour() < 20.4

func _close_the_evening(with_them: bool) -> void:
	talks.that_was_all()
	day.glide_to(VillagePerson.LEAVES - 0.01, 13.0)
	if with_them:
		await get_tree().create_timer(elder.says_to_all(_closing_words()) + 1.6).timeout
		give("leaf")
	await get_tree().create_timer(elder.says_to_all(_last_words()) + 0.5).timeout

## Down to the lake with everybody, or home.
func _last_words() -> String:
	if lamps.festival:
		return DOWN if day.number == 1 else THERE_THEY_GO
	return str(MOON_GROWS.get(VillageCalendar.days_until_lamp_night(day.number), GO_HOME))

## The clock waits while he is telling his story: nobody is called away from it.
func time_waits() -> bool:
	var now := VillageDay.hour()
	if VillageStory.on or festival.holds_time() or now > 20.45 and lamps.can_set_mine() and _lake_waited < LAKE_WAITS:
		return true
	return now > CLOSES - 0.15 and now < 20.2 and (talks.is_telling() or _closing and elder.is_talking())

## The dog, once a friend, knows where somebody is waiting for one.
func _let_him_show(now: float) -> void:
	if not VillageNotes.has_seen("dog"):
		return
	var asked: Vector3 = shell.tasks.now().at if shell.task_sign != null and shell.task_sign.was_asked_lately() else Vector3.INF
	if asked.is_finite():                                # one has just asked what to do now
		dog.lead_to(area.to_local(asked), "task " + shell.tasks.current)
		return
	if VillageStory.on:
		return
	for f in friends:
		if f.is_waiting() and f.person.has_come():
			dog.lead_to(f.place, f.thing)
			return
	var on := festival.what_is_on()
	if not on.is_empty() and _flat(area.to_global(on[0][1]), player.global_position) > 9.0:
		dog.lead_to(on[0][1], str(on[0][0]))
		return
	if lamps.offer.takes_home:
		dog.lead_to(_home_light.position, "home")
	elif now > 17.3 and now < CLOSES and not day.has_done("gathering"):
		dog.lead_to(elder.tree + Vector3(3.0, 0.6, 10.5), "gathering")
	elif lamps.can_set_mine():
		dog.lead_to(area.to_local(lamps.offer.global_position), "lamp")
	elif (day.has_done("lamp") or not lamps.festival and now > 20.0) and not _answering:
		dog.lead_to(area.to_local(night.cot.get_seat_transform().origin), "cot")

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
