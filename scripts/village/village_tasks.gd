extends Node
class_name VillageTasks

## What there is to do now, where it is, and how it is done (founder, 28 December 2026:
## "press that I … it should show what to do now in current task"). One task at a time is
## the current one, and it is told in steps that change with what is really so: go there;
## you are there, touch the hand; now do it like this. Nothing here runs a clock or takes
## anything away: another task can be chosen at any time (VillageTasksPage), and whoever
## only wants to walk about simply does not press the button.
##
## It keeps no list of its own of what was done: the day knows (VillageDay), and so do the
## friends, the moments and the lamps. It only looks at them, four times a second.

## Another task, or another step of the same one.
signal changed(is_another: bool)
signal was_done(id: String)

enum How { DONE, OPEN, LATER, GONE }

const KEPT := "tasks"
const LOOKS_EVERY := 0.25
## So far one has to have walked to know how (m).
const KNOWS_HOW := 2.5
## Within so far (m) one is not sent to another flower on the way to one.
const KEEPS_TO_IT := 16.0
## Somebody sits as near as this to a seat (m): it is taken.
const TAKEN_WITHIN := 0.9
## So long before they sit down round the tree one is sent there (h).
const GATHER_EARLY := 0.12
## From this hour the evening is proposed, and no more what can be done at any time.
const EVENING := 18.4
## The day's tasks in their order, then what can be done at any hour.
const FIRST_DAY := ["walk", "water", "malli", "garland"]
const EVERY_DAY := ["pattern", "cows", "rice", "meal", "kept", "pot", "seek", "kite", "flame", "dance", "gathering", "lamp", "home_light", "sleep"]
const ANY_TIME := ["seed", "tree", "dog", "boat", "swing", "story", "cow", "still", "hill"]
## For these everybody waits: when their time comes they are the current one, unless one has
## chosen otherwise since.
const WAITED_FOR := ["meal", "flame", "dance", "gathering", "lamp", "home_light"]
const ON_THE_WAY := ["granny", "mangoes", "errand", "stone", "riddle"]
const NAMES := {
	"walk": "Walk and look around", "water": "Drink water at the flower shop", "malli": "Talk with Malli", "garland": "A garland for the great tree",
	"pattern": "Draw the pattern at Meera's door", "cows": "Dress Gauri the cow", "rice": "Plant rice with Ravi", "meal": "Eat with everybody", "kept": "The food they kept for you",
	"pot": "Make a pot with Kumar", "seek": "Play hide and seek", "kite": "Fly a kite", "flame": "Light the first lamp", "dance": "Dance in the ring",
	"gathering": "The Keeper's evening story", "lamp": "Set your lamp on the lake", "home_light": "Bring a light home", "sleep": "Sleep under the stars",
	"seed": "Plant a little tree", "tree": "Water your little tree", "dog": "Stroke the dog", "boat": "Boat ride", "swing": "Sit on the swing",
	"story": "Malli's stories", "cow": "Feed a cow", "still": "Sit still a while", "hill": "Climb the hill", "talk": "Listen to the Keeper",
	"granny": "Walk with Granny", "mangoes": "Catch the mangoes", "errand": "A pot for Meera", "stone": "The secret stone", "riddle": "Uncle's riddle"}
## When it is, for whatever has not begun.
const WHEN := {"garland": "after you talk with Malli", "pattern": "in the morning", "cows": "in the morning", "rice": "in the morning", "meal": "at noon", "pot": "after noon", "seek": "in the afternoon", "kite": "in the afternoon",
	"flame": "at sunset", "dance": "when the lamps are lit", "gathering": "in the evening", "lamp": "after the story", "home_light": "after the lamps", "sleep": "at night"}
## Whoever sits down here has begun with it.
const SEATS := {"Boat": "boat", "Swing": "swing", "MealPlace": "meal", "ServeRow": "meal", "KiteField": "kite", "DanceRing": "dance", "Pattern": "pattern", "RiceRow": "rice", "Wheel": "pot", "Cot": "sleep"}
const WALK := "Slide your left thumb on the screen to walk. Slide your right thumb to look round."
const GET_UP := "You are sitting. Press “Stand up” at the bottom left, then you can go on."
const GO_WITH_THEM := "Everybody goes down to the lake now. Press “Stand up” at the bottom left and go with them."
const HEAR := "Press “Next” to hear the rest."
const ROUND := "The round arrow at the right goes on. Stand up when you like."

var shell: Node
var today: VillageToday
var day: VillageDay
var festival: VillageFestival
var player: VillagePlayer
var area: BlockoutArea
var talks: BlockoutStories
var stories: BlockoutStories
var speech: SpeechPanel
## The current task and the step it is at.
var current := ""
var step := ""
var _chosen := ""
var _aside: Array[String] = []
var _main := ""
## Those for which everybody waits, open when one last looked.
var _was_open := {}
var _knows_walking := false
var _walked := 0.0
var _was_at := Vector3.INF
var _has_met := true
var _busy_with := ""
## What now() says, as one last looked: the maps and the sign ask with every frame.
var _now := {}
## The flower one is sent to, until it is picked.
var _flower: BlockoutGather
var _seats: Array[RestSpot] = []

func setup(of_shell: Node) -> void:
	name = "Tasks"
	shell = of_shell
	today = shell.today
	day = today.day
	festival = today.festival
	player = today.player
	area = today.area
	talks = today.talks
	stories = today.stories
	speech = shell.hud.speech_panel
	_has_met = today.malli._met
	_knows_walking = _has_met or bool(VillageNotes.kept(KEPT).get("walks", false))
	day.something_was_done.connect(_on_done)
	day.new_morning.connect(_on_new_morning)
	for id: String in WAITED_FOR:
		_was_open[id] = state_of(id) == How.OPEN
	var clock := Timer.new()
	clock.wait_time = LOOKS_EVERY
	clock.autostart = true
	clock.timeout.connect(look)
	add_child(clock)

func _on_new_morning(_day: int) -> void:
	_chosen = ""
	_main = ""
	_aside.clear()

func _on_done(id: String) -> void:
	if NAMES.has(id) and not VillageStory.on:
		was_done.emit(id)

# ------------------------------------------------------------------ which one
func look() -> void:
	_learns_to_walk()
	if VillageStory.on:                                  # one thing after another: the story knows which
		_as_the_story_says()
		return
	if not _has_met and today.malli._met:
		_has_met = true
		day.once("met_malli")
		was_done.emit("malli")
	for id: String in WAITED_FOR:                        # a new one calls: it comes before what was chosen earlier
		var open := applies(id) and state_of(id) == How.OPEN
		if open and not _was_open[id]:
			_chosen = ""
		_was_open[id] = open
	var was := current
	var was_step := step
	current = _pick()
	_now = about(current)
	step = str(_now.step)
	if current != was or step != was_step:
		changed.emit(current != was)

func _as_the_story_says() -> void:
	_has_met = _has_met or today.malli._met
	var was := step
	_now = shell.story.now()
	current = str(_now.id)
	step = str(_now.step)
	_busy_with = ""
	if step != was:
		changed.emit(true)

func _learns_to_walk() -> void:
	if _knows_walking:
		return
	var here := player.global_position
	if _was_at.is_finite() and here.distance_to(_was_at) < 2.0:
		_walked += here.distance_to(_was_at)
	_was_at = here
	if _walked > KNOWS_HOW or _has_met:
		_knows_walking = true
		var kept := VillageNotes.kept(KEPT)
		kept["walks"] = true
		VillageNotes.keep(KEPT, kept)
		if not VillageStory.on:
			was_done.emit("walk")

## Whatever was set aside comes back when nothing else is left; the last one of them last.
func _pick() -> String:
	var it := _pick_one()
	if it == "" and _aside.size() > 1:
		_aside = [_aside[-1]]
		it = _pick_one()
	if it == "" and not _aside.is_empty():
		_aside.clear()
		it = _pick_one()
	return it

func _pick_one() -> String:
	_busy_with = _in_the_middle_of()
	if _busy_with != "":
		return _busy_with
	if not _knows_walking and _chosen == "":
		return "walk"
	var here := _asks_here()
	if here != "" and not _aside.has(here):
		return here
	if _chosen != "" and applies(_chosen) and state_of(_chosen) == How.OPEN:
		return _chosen
	for id: String in WAITED_FOR:
		if _is_offered(id):
			return id
	if _is_offered("seek") and bool(festival.moment("seek").get("_asked")):
		return "seek"
	if _main != "" and _is_offered(_main) and (not ANY_TIME.has(_main) or _now.get("id", "") == _main and bool(_now.near)):
		return _main                                     # what can be done at any hour gives way to what has its hour
	for id in order():
		if _is_offered(id) and not (ANY_TIME.has(id) and VillageDay.hour() > EVENING):
			_main = id
			return id
	return ""

func _is_offered(id: String) -> bool:
	return not _aside.has(id) and applies(id) and state_of(id) == How.OPEN

## The day's tasks in the order in which they are proposed.
func order() -> Array[String]:
	var all: Array[String] = []
	if not today.malli._met or day.was_told("met_malli"):
		all.append_array(FIRST_DAY)
		all.append_array(EVERY_DAY)
		all.append_array(ANY_TIME)
	else:                                                # one knows the village: first the little tree by the house
		all.append("tree")
		all.append_array(EVERY_DAY)
		all.append_array(["garland", "water"])
		all.append_array(ANY_TIME.filter(func(id: String) -> bool: return id != "tree"))
	return all

## This one, please; whatever calls just now can wait.
func choose(id: String) -> void:
	_chosen = id
	_aside.erase(id)
	look()

## Not this one now: the next in the day's order.
func something_else() -> void:
	if not has_another():
		return
	_aside.append(current)
	_chosen = ""
	_main = ""
	look()

## Is there another one to offer?
func has_another() -> bool:
	return _busy_with == "" and current != "walk" and order().any(func(id: String) -> bool: return id != current and applies(id) and state_of(id) == How.OPEN)

## What one has in one's hands at this moment, whatever was meant to be next.
func _in_the_middle_of() -> String:
	for work: Array in [[today.pattern_work, "pattern"], [today.rice_work, "rice"], [shell.pottery, "pot"]]:
		if work[0].is_open():
			return work[1]
	for w: VillageCloseWork in festival.works():
		if w.is_open():
			return {"ServeWork": "meal", "KiteWork": "kite"}.get(String(w.name), "dance")
	for id: String in ["seek", "flame"]:
		if festival.moment(id).state == VillageMoment.State.GOES_ON:
			return id
	if festival.moment("cows").has_one():
		return "cows"
	if today.over_the_lake.is_open() or today._answering or today.lamps.mine_is_set() and not day.has_done("lamp"):
		return "lamp"
	if player.get_animation_state() != Player.AnimState.SEATED:
		return ""
	var seat: String = shell.seat_name()
	if seat == "MealPlace" and festival.moment("meal").state == VillageMoment.State.OVER:
		return ""                                        # they have all got up
	if SEATS.has(seat):
		return SEATS[seat]
	if seat.begins_with("Still"):
		return "still"
	if seat == "WithMalli":
		return "story" if stories.is_telling() else {"tying": "garland", "ready": ""}.get(today.malli.garland.step, "story")
	if bool(talks.is_seat.call()):
		if today._closing and not talks.is_telling():
			return ""                                    # his last word is said: down to the lake, or home
		return "gathering" if _is_evening() else "talk"
	return ""

func _is_evening() -> bool:
	return VillageDay.hour() > 17.2 and VillageDay.hour() < 20.4

## Somebody has come up to one and asks for something.
func _asks_here() -> String:
	var small := festival.small
	if not ON_THE_WAY.has(small._now) or small._step < 1 or small._step > 3 or small._now == "granny" and small._step == 3 or small._now in ["mangoes", "stone", "riddle"] and small._step > 1:
		return ""
	return small._now

# ------------------------------------------------------------------ how it stands with each
## Does today have it at all?
func applies(id: String) -> bool:
	if day.has_done(id):
		return true
	match id:
		"walk":
			return not _knows_walking
		"malli":
			return not today.malli._met or day.was_told("met_malli")
		"garland":
			return today.malli.garland.step != "" or not today.malli._met or today.malli.garland.what_she_says(true) == "ask"
		"cows", "meal", "seek", "kite", "flame", "dance":
			return VillageCalendar.holds(day.number, id)
		"kept":
			return bool(festival.moment("meal").get("_is_kept"))
		"lamp", "home_light":
			return VillageCalendar.is_lamp_night(day.number)
		"seed":
			return not _bed().is_planted()
		"tree":
			return _bed().can_be_watered()
		"hill":
			return not VillageKeepsakes.has("feather")
	return true

func _bed() -> VillageSeedBed:
	return area.get_node("LittleTree/Bed") as VillageSeedBed

func state_of(id: String) -> int:
	var at := VillageDay.hour()
	if id == "meal" and day.has_done(id):                # one has served; one's own leaf is still waiting
		return How.OPEN if (festival.moment(id) as VillageMomentMeal).is_my_leaf_waiting() else How.DONE
	if day.has_done(id):
		return How.DONE
	match id:
		"walk":
			return How.DONE if _knows_walking else How.OPEN
		"malli":
			return How.DONE if today.malli._met else How.OPEN
		"garland":
			return How.OPEN if today.malli._met else How.LATER
		"pattern", "rice", "pot":
			var f := today.friend(id)
			return How.LATER if at < f.hours.x else How.OPEN if f.is_waiting() or f.with_me else How.GONE
		"cows", "meal", "seek", "kite", "flame", "dance":
			match festival.moment(id).state:
				VillageMoment.State.CALLS, VillageMoment.State.GOES_ON:
					return How.OPEN
				VillageMoment.State.NOT_YET:
					return How.LATER if at < festival.moment(id).hours.y + 0.3 else How.GONE
			return How.GONE
		"gathering":
			return How.LATER if at < VillagePerson.sits_from - GATHER_EARLY else How.GONE if at > VillageToday.CLOSES + 0.1 or today._closing else How.OPEN
		"lamp":
			return How.OPEN if today.lamps.can_set_mine() or _they_go_down() else How.LATER if at < VillageLamps.FROM else How.GONE
		"home_light":
			return How.OPEN if day.has_done("lamp") else How.GONE if today.lamps.is_over() else How.LATER
		"sleep":
			return How.OPEN if today.night.cot.is_night() else How.LATER
		"story":
			return How.OPEN if at < 17.2 else How.GONE
		"boat", "dog", "swing", "cow":
			return How.OPEN if at < 18.6 else How.GONE
	return How.OPEN

## The next of the day that has not begun, or "".
func next_one() -> String:
	for id in order():
		if WHEN.has(id) and applies(id) and state_of(id) == How.LATER:
			return id
	return ""

# ------------------------------------------------------------------ what to do now
## The current task as it stands: its name, the step, the words for it, where it is (in the
## world, or INF), and whether one is there: as it was a moment ago.
func now() -> Dictionary:
	if _now.is_empty():
		look()
	return _now

func about(id: String) -> Dictionary:
	if id == "":
		return _nothing()
	var all := {"id": id, "name": NAMES[id], "step": "", "words": "", "at": Vector3.INF, "near": false}
	var state := state_of(id) if not ON_THE_WAY.has(id) and id != "talk" else How.OPEN
	if id != _busy_with and state != How.OPEN:
		all.step = "not now"
		all.words = _not_now(id, state)
		return all
	var said: Array = call("_" + id) if has_method("_" + id) else ["", ""]
	all.step = said[0]
	all.words = said[1]
	all.at = said[2] if said.size() > 2 else Vector3.INF
	all.near = bool(said[3]) if said.size() > 3 else false
	if speech.visible and id != "walk" and all.near:
		all.words = HEAR
	elif _busy_with == "" and player.get_animation_state() == Player.AnimState.SEATED:
		all.step = "sits"
		all.words = GO_WITH_THEM if id == "lamp" else GET_UP
	return all

func _nothing() -> Dictionary:
	var next := next_one()
	var words := "Walk about as you like. The village is yours."
	if next != "":
		words = "Nothing is waiting for you just now. Next comes: %s, %s." % [NAMES[next], WHEN[next]]
	return {"id": "", "name": "A free moment", "step": "free " + next, "words": words, "at": Vector3.INF, "near": false}

func _not_now(id: String, state: int) -> String:
	if state == How.LATER:
		return "Not yet. It begins %s." % WHEN.get(id, "later today")
	return "Done for today." if state == How.DONE else "It is over for today. It comes again another day."

## Far off it is "go there"; there, it is what to do. [step, words, where, is one there?]
func _go(at: Vector3, within: float, far: String, there: String, key := "") -> Array:
	var near := VillageFestival.flat(player.global_position, at) < within and absf(player.global_position.y - at.y) < 4.0
	return [key, there if near else far, at, near]

## Something the hand can use: go there; then what to stand at, and the very words the hand
## will say, for other things may lie beside it; then, when it says them, that it is now.
func _use(thing: Node3D, within: float, far: String, beside: String, key := "", where := Vector3.INF) -> Array:
	var says := str(thing.get_meta(VillagePrompts.WORDS, ""))
	var at := where if where.is_finite() else (thing as RestSpot).get_seat_transform().origin if thing is RestSpot else thing.global_position
	var all := _go(at, within, far, "%s Touch the hand when it says “%s”." % [beside, says], key)
	if shell.village_hud.prompts.get_target() == thing:
		all[1] = "Now touch the hand at the right: “%s”." % says
		all[3] = true
	return all

func _place(called: String) -> Vector3:
	return (area.get_node(called) as Node3D).global_position

func _walk() -> Array:
	return ["", WALK]

func _water() -> Array:
	return _use(area.get_node("Welcome/Water"), 5.0, "Go to Malli's flower shop. Follow the wind.", "Go close to the brass water pots.")

func _malli() -> Array:
	return _use(today.malli.talk, 4.5, "Go to Malli. She sits in the flower shop.", "Stand before Malli.")

func _garland() -> Array:
	var g := today.malli.garland
	var her := today.malli.talk
	match g.step:
		"asked":
			var n := g.flowers_in_the_bag()
			if n >= BlockoutGarland.FLOWERS:
				return _use(her, 4.5, "You have five flowers. Take them to Malli at the flower shop.", "Stand before Malli.", "give")
			var flower := _nearest_flower()
			if flower == null:
				return ["pick", "Pick five flowers, of any kind. You have %d. More will open in a little while." % n]
			return _use(flower, 4.0, "Pick five flowers, of any kind. You have %d of 5." % n, "You have %d of 5. Go close to this one." % n, "pick")
		"tying":
			if shell.seat_name() == "WithMalli":
				return ["tying", "Malli is tying the garland. Sit and listen until it is ready."]
			return _go(_place("Seats/WithMalli"), 6.0, "Malli is tying your garland. Go back to the flower shop.", "Malli is tying the garland. Wait a little, or sit down beside her.", "tying")
		"ready":
			return _use(her, 4.5, "The garland is ready. Fetch it from Malli.", "The garland is ready.", "ready")
		"carrying":
			return _use(g.tree, 6.0, "Carry the garland to the great tree in the middle of the village.", "Go to the foot of the tree.", "carrying")
	return _use(her, 4.5, "Go to Malli at the flower shop. She has something to ask you.", "Stand before Malli.", "ask")

## The one that is nearest to walk to, not across the water.
func _nearest_flower() -> BlockoutGather:
	if _flower != null and not _flower._gone and VillageFestival.flat(_flower.global_position, player.global_position) < KEEPS_TO_IT:
		return _flower
	var all: Array[BlockoutGather] = []
	for thing: Node in get_tree().get_nodes_in_group(&"village_gather"):
		var g := thing as BlockoutGather
		if g != null and not g._gone and VillageGoods.ALL[g.what][2] == "flower":
			all.append(g)
	var here := player.global_position
	all.sort_custom(func(a: BlockoutGather, b: BlockoutGather) -> bool: return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	_flower = null
	var least := INF
	for g: BlockoutGather in all.slice(0, 6):
		var map := area.get_world_3d().navigation_map
		var beside := NavigationServer3D.map_get_closest_point(map, g.global_position)
		if VillageFestival.flat(beside, g.global_position) > BlockoutPrompts.NEAR - 0.3:
			continue                                     # out in the water
		var far := VillageWay.length_of(NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, here), beside, true))
		if far < least:
			least = far
			_flower = g
	return _flower

func _pattern() -> Array:
	if today.pattern_work.is_open():
		return ["draws", "Draw with one finger, from dot to dot. Then press “It is ready”." if not today.pattern_work._done else "It is beautiful. Press “Get up” at the right."]
	return _use(today.pattern, 5.0, "Go to Meera's house. She is at her door with the white powder.", "Go close to the dots on the ground.")

func _cows() -> Array:
	var m := festival.moment("cows") as VillageMomentCows
	if m._step >= VillageMomentCows.STEPS.size():
		return ["ready", "She is ready. Look at her, she knows it."]
	return _use(m._thing, 5.0, "Go to the cow shed. The boy has flowers for Gauri the cow.", "Stand before Gauri.", "cow %d" % m._step, area.to_global(m.place))

func _rice() -> Array:
	if today.rice_work.is_open():
		return ["plants", "Touch the water to plant. You have planted %d of %d." % [today.row._now, VillageRiceRow.MANY] if not today.rice_work._done else "The row is full. Press “Get up” below."]
	return _use(today.row, 5.0, "Go down to the rice field. Ravi is planting there.", "Go to the edge of the water.")

func _meal() -> Array:
	var m := festival.moment("meal") as VillageMomentMeal
	if m.work.is_open():
		return ["serves", "Hold a finger on the screen to give rice. Let go when they say it is enough."]
	if m.seat.is_occupied():
		return ["eats", "Eat, and listen to them. Stand up when you like."]
	if m.state == VillageMoment.State.GOES_ON:
		return _use(m.seat, 3.5, "Now it is your turn to eat. Go to the free leaf in the row.", "Go to the free leaf in the row.", "sit")
	if m.how_many_sit() >= 9:
		return _use(m.row, 5.0, "Everybody eats together under the great tree. Go there.", "Go to Meera at the end of the row.", "serve")
	return _go(m.row.get_seat_transform().origin, 5.0, "Everybody eats together under the great tree. Go there.", "Everybody is coming to sit down. Wait here a little, beside Meera.", "comes")

func _kept() -> Array:
	return _use(area.get_node("Festival/KeptForYou"), 5.0, "They kept some of the feast for you, at the foot of the great tree.", "It is folded in a leaf at the tree.")

func _pot() -> Array:
	if shell.pottery.is_open():
		return [["", "sits down", "shapes", "paints", "burns", "ready"][int(shell.pottery._step)], ["", "Kumar sets the wheel going.", "Shape the clay with a finger: out, in, or up. Then press “It is ready”.", "Choose what is painted on it. Then press “%s”." % ("Take it off the wheel" if shell.pottery.kiln_is_cold else "Into the kiln"), "It goes into the kiln. Wait a little.", "Your pot is ready. Press “Get up” to go on, or make another."][int(shell.pottery._step)]]
	return _use(shell.pottery.wheel, 5.0, "Go to Kumar's house, east of the great tree. He makes pots.", "Go to the wheel.")

func _seek() -> Array:
	var m := festival.moment("seek") as VillageMomentSeek
	if m.state == VillageMoment.State.GOES_ON:
		if m._counting:
			return ["counts", "Count to ten. No looking!"]
		if m._hidden.is_empty():
			return ["found", "You found all three!"]
		if m._found_it.has(shell.village_hud.prompts.get_target()):
			return ["finds", "There! Now touch the hand at the right: “Found you!”.", area.to_global(m.place), true]
		return _go(area.to_global(m.place), 6.0, "Find the children: %d still to find. They call “warm” when you are near." % m._hidden.size(), "Very warm! Look behind things here. Touch the hand when it says “Found you!”.", "finds")
	if m._asked:
		return _use(m._ask, 5.0, "Go to Anu. The children want to play with you.", "Go to Anu.", "asked")
	return ["comes", "The children want to play. They are running to you, wherever you are."]

func _kite() -> Array:
	var m := festival.moment("kite") as VillageMomentKite
	if m.work.is_open():
		return ["flies", "Draw a finger over the sky, and the kite follows. “Give it back” when you have had enough."]
	return _use(m.field, 6.0, "Go to the open ground north of the houses. The kites are up.", "Go in among the children.")

func _flame() -> Array:
	var m := festival.moment("flame") as VillageMomentFlame
	if m.state == VillageMoment.State.GOES_ON:
		return ["burns", "Look: from your lamp all the others take their light."]
	return _use(m.first, 5.0, "Go to the great tree. Everybody waits for you to light the first lamp.", "Go to the first lamp, before the pattern.")

func _dance() -> Array:
	var m := festival.moment("dance") as VillageMomentDance
	if m.work.is_open():
		return ["dances", "Touch the screen to clap along. There is no wrong step."]
	if m._dances:
		return _use(m.ring, 6.0, "Go to the great tree. They are dancing in a ring.", "Go to the free place in the ring.")
	return _go(m.ring.get_seat_transform().origin, 6.0, "Go to the great tree. They want to dance in a ring.", "They are taking their places. In a moment the drum begins.")

func _gathering() -> Array:
	if talks.is_telling():
		return ["listens", "Listen to the Keeper's story. " + ROUND]
	if _busy_with == "gathering":
		return ["waits", "Stay seated a little. The Keeper has something more to say." if day.has_done("gathering") else "Stay seated. The Keeper begins in a moment."]
	var seat := _free_seat()
	if seat == null:
		return _go(area.to_global(today.elder.tree) + Vector3(0.0, 0.0, 9.0), 8.0, "Go to the great tree. Everybody sits down to hear the Keeper.", "Stay here with the others and listen.")
	return _use(seat, 4.0, "Go to the great tree. Everybody sits down to hear the Keeper.", "This place is free.")

## A place from which the Keeper is heard and where nobody sits.
func _free_seat() -> RestSpot:
	var best: RestSpot = null
	var least := INF
	if _seats.is_empty():
		for thing: Node in area.find_children("*", "Area3D", true, false):
			if thing is RestSpot and today.elder.hears(thing as Node3D):
				_seats.append(thing)
	for seat: RestSpot in _seats:
		var at := seat.get_seat_transform().origin
		if seat.is_queued_for_deletion() or festival.people().any(func(p: VillagePerson) -> bool: return VillageFestival.flat(p.global_position, seat.global_position) < TAKEN_WITHIN):
			continue
		var far := at.distance_squared_to(player.global_position)
		if far < least:
			least = far
			best = seat
	return best

## The last story is told: everybody is on the way to the lake.
func _they_go_down() -> bool:
	return today._closing and today.lamps.festival and VillageDay.hour() < VillageLamps.FROM

func _lamp() -> Array:
	if _they_go_down():
		return _go(today.lamps.offer.global_position, 5.0, "Everybody goes down to the lake now. Go with them.", "Wait here a little. The others are coming with their lamps.", "goes down")
	if _busy_with == "lamp" or not today.lamps.can_set_mine():
		return ["looks", "Look out over the water."]
	return _use(today.lamps.offer, 4.0, "Carry your lamp down to the lake, to the washing steps.", "Go down to the last step.")

func _home_light() -> Array:
	if today._home_light._busy:
		return ["looks", "Now a light burns at your door too."]
	if not today.lamps.offer.takes_home:
		return ["stays", "Stay by the water a little and look. Then take a light home."]
	return _use(today._home_light, 4.0, "Carry the light home, to your own door among the rice fields.", "Go to your door.", "home")

func _sleep() -> Array:
	if _busy_with == "sleep":
		return ["looks", "Look up at the stars."]
	return _use(today.night.cot, 4.0, "The day is over. Go home and lie down on your cot, when you like.", "Go to your cot; then a new day begins.")

func _seed() -> Array:
	if VillageNotes.count(VillageSeedBed.SEED) > 0:
		return _use(_bed(), 4.0, "You have a seed. Take it home: there is bare earth beside your house.", "Go to the bare earth.", "plants")
	return _use(today.elder.talk, 4.5, "Go to the Banyan Keeper at the great tree. He has something small for you.", "Go to the Keeper.", "asks")

func _tree() -> Array:
	return _use(_bed(), 4.0, "Your little tree beside your house would like some water.", "Go to the little tree.")

func _dog() -> Array:
	return _use(area.get_node("Life/Dog/Care"), 4.0, "Look for the village dog. He would like a friend.", "Go to him slowly.")

func _boat() -> Array:
	if _busy_with == "boat":
		return ["rides", "You have been round the lake. Press “Stand up” when you want to go on." if day.has_done("boat") else "Sit and look. The boat goes round the lake and comes back by itself."]
	return _use(area.get_node("Seats/Boat"), 5.0, "Go down to the lake. A boat is tied at the washing steps.", "Go to the boat.")

func _swing() -> Array:
	if _busy_with == "swing":
		return ["swings", "Press “Stand up” when you want to go on." if day.has_done("swing") else "Hold on, it goes higher by itself."]
	return _use(area.get_node("Seats/Swing"), 4.0, "There is a swing under the big tree behind Meera's house.", "Go to the swing.")

func _story() -> Array:
	if stories.is_telling():
		return ["listens", "Listen to Malli's story. " + ROUND]
	if _busy_with == "story":
		return ["waits", "Stay seated, and Malli tells another. Or stand up when you like." if day.has_done("story") else "Stay seated. Malli begins in a moment."]
	return _use(area.get_node("Seats/WithMalli"), 4.0, "Go to the flower shop and sit down beside Malli. She tells stories.", "Go to the seat beside Malli.")

func _talk() -> Array:
	return ["listens", "Listen to the Banyan Keeper. " + ROUND] if talks.is_telling() else ["waits", "Stay seated a little. The Keeper comes to his stone and talks."]

func _still() -> Array:
	if _busy_with == "still":
		return ["still", "That was good. Press “Stand up” when you want to go on." if day.has_done("still") else "Do nothing for a little while. Only listen to the village."]
	return _use(_nearest(range(1, 7).map(func(i: int) -> Node3D: return area.get_node("Seats/Still%d" % i))), 4.0, "Go to the great tree. There are quiet places on the ground round it.", "Go to the mark on the ground.")

func _nearest(all: Array) -> Node3D:
	var best: Node3D = null
	for thing: Node3D in all:
		if best == null or thing.global_position.distance_squared_to(player.global_position) < best.global_position.distance_squared_to(player.global_position):
			best = thing
	return best

func _cow() -> Array:
	var best := _nearest(area.get_node("Goshala").find_children("*", "Area3D", true, false).filter(func(thing: Node) -> bool: return thing is VillageCowCare and not (thing as VillageCowCare).cow.is_eating() if player.holding_grass else thing is VillageGrassHeap))
	if best == null:
		return ["", "The cows are eating. Look how glad they are."]
	if player.holding_grass:
		return _use(best, 3.5, "Carry the grass to a cow.", "Stand before the cow.", "gives")
	return _use(best, 3.5, "Go to the cow shed. The cut grass lies there.", "Go to the heap of grass.", "takes")

func _hill() -> Array:
	return _go(area.to_global(VillageToday.HILLTOP), 9.0, "Go up the hill in the north-east. From there you see the whole village.", "You are nearly there. Go to the very top.")

# ------------------------------------------------------------------ those who come up to one
func _granny() -> Array:
	var small := festival.small
	if small._step == 1:
		return _use(small._thing, 5.0, "Granny asks for your arm. Go to her.", "Go to Granny.", "asks")
	return ["walks", "Walk slowly beside Granny. Do not run ahead: she waits for you.", area.to_global(small._goal), true]

func _mangoes() -> Array:
	var all := festival.small._mangoes.filter(func(m: VillageSmallThing) -> bool: return m.visible)
	if all.is_empty():
		return ["", "All five are back in the basket."]
	return _use(_nearest(all), 3.0, "Aunty's mangoes rolled away. Pick them up: %d to go." % all.size(), "%d to go. Go close to this one." % all.size())

func _errand() -> Array:
	var small := festival.small
	if small._step == 1:
		return _use(small._thing, 5.0, "Kumar asks for help. Go to him.", "Go to Kumar.", "takes")
	return _use(small._thing, 5.0, "Carry the wet pot to Meera, slowly.", "Go to Meera.", "carries")

func _stone() -> Array:
	return _use(festival.small._thing, 5.0, "The little girl wants to show you something. Go to her.", "Go to the little girl.")

func _riddle() -> Array:
	return ["asks", "Touch the answer that you think is right."] if festival.small._plates != null else ["listens", "Listen to Uncle's riddle."]
