extends Node
class_name VillageStory

## Part One, “The Night of Lamps” (founder, 28 December 2026: the missions one by one, not
## tied to one day; a proper beginning; “make it like a professional game”). One mission
## follows the other. Each has a name, a call, a way, something to do with one's hands, and
## something in the village that is different afterwards. Between them one walks about as
## one likes, and nothing runs away: the light stands still until the story goes on.
##
## Here is what every mission needs: where the story stands (kept in VillageNotes), the
## one thing to do now (the “i” and the wind ask for it), people brought to their places,
## and the picture before one's eyes. What happens in each of them is told in
## VillageChapterOne to VillageChapterFour. When it is over the village is free, and its
## days go by themselves again.

signal went_on(mission: int)

const KEPT := "story"
const CHAPTERS := [
	["Chapter One", "A light comes back", "Three nights before the full moon"],
	["Chapter Two", "Those who said no", "Two nights before the full moon"],
	["Chapter Three", "Let them see us", "The night before the full moon"],
	["Chapter Four", "Lamp Night", "The night of the full moon"]]
## Each mission: its name, its chapter, the hour, where one is when one comes back to it,
## how many of the nine lamps burn before it, and what it is about (for the journey's page).
const MISSIONS := [
	{"id": "road", "name": "The red road", "chapter": 0, "hour": 6.75, "at": Vector2(14.6, 58.0), "lamps": 0, "about": "I found a leaf lamp in the river, and I walked up to where it came from."},
	{"id": "run", "name": "Run!", "chapter": 0, "hour": 7.1, "at": Vector2(13.4, 27.5), "lamps": 0, "about": "Anu knows a short way. It is not short."},
	{"id": "nobody", "name": "Nobody answered", "chapter": 0, "hour": 7.4, "at": Vector2(3.0, 2.5), "lamps": 0, "about": "Seven years ago the lamps asked, and no light answered."},
	{"id": "flowers", "name": "Five flowers", "chapter": 0, "hour": 9.0, "at": Vector2(3.0, 2.5), "lamps": 1, "about": "Every day Malli ties one garland too many."},
	{"id": "roof", "name": "A roof in the rice", "chapter": 0, "hour": 17.3, "at": Vector2(3.0, 2.5), "lamps": 2, "about": "An empty house, and a light where nobody lives."},
	{"id": "lines", "name": "White lines", "chapter": 1, "hour": 7.3, "at": Vector2(-31.6, 17.6), "lamps": 2, "about": "Meera used to draw across the whole lane."},
	{"id": "mangoes", "name": "Runaway mangoes", "chapter": 1, "hour": 9.4, "at": Vector2(0.5, -22.5), "lamps": 3, "about": "The yellowest one is not for me."},
	{"id": "kiln", "name": "The cold kiln", "chapter": 1, "hour": 12.6, "at": Vector2(8.0, -18.0), "lamps": 4, "about": "Kumar burned nine hundred lamps for that night."},
	{"id": "row", "name": "One row of rice", "chapter": 1, "hour": 15.2, "at": Vector2(20.5, 11.0), "lamps": 5, "about": "Ravi says that he does not hum."},
	{"id": "arm", "name": "An arm for Granny", "chapter": 1, "hour": 17.5, "at": Vector2(3.0, 8.0), "lamps": 6, "about": "She did not wave when her sister went."},
	{"id": "hidden", "name": "Three hidden children", "chapter": 2, "hour": 8.3, "at": Vector2(-31.6, 17.6), "lamps": 7, "about": "Everybody remembers Lamp Night, only they do not."},
	{"id": "high", "name": "As high as the hill", "chapter": 2, "hour": 14.6, "at": Vector2(-6.0, -44.0), "lamps": 8, "about": "A kite can see the other side."},
	{"id": "voice", "name": "The lost voice", "chapter": 2, "hour": 16.6, "at": Vector2(3.0, 2.5), "lamps": 8, "about": "The crier called until the morning, and then he had no voice."},
	{"id": "cow", "name": "Flowers for Gauri", "chapter": 3, "hour": 7.6, "at": Vector2(-31.6, 17.6), "lamps": 9, "about": "On Lamp Night even the cows are dressed."},
	{"id": "meal", "name": "Everybody eats", "chapter": 3, "hour": 12.0, "at": Vector2(9.0, 3.0), "lamps": 9, "about": "One long row, and a leaf for whoever comes late."},
	{"id": "flame", "name": "The first light", "chapter": 3, "hour": 17.65, "at": Vector2(3.0, 6.5), "lamps": 9, "about": "Whoever came last lights the first one."},
	{"id": "ring", "name": "One place in the ring", "chapter": 3, "hour": 18.36, "at": Vector2(3.0, 6.5), "lamps": 9, "about": "Nobody counts the steps."},
	{"id": "ask", "name": "Are you there?", "chapter": 3, "hour": 19.5, "at": Vector2(3.0, 6.5), "lamps": 9, "about": "We asked. And then it was quiet."},
	{"id": "home", "name": "A light to take home", "chapter": 3, "hour": 20.6, "at": Vector2(21.5, 19.0), "lamps": 9, "about": "For my own door."}]
## In which order the nine at the foot of the tree take fire: from the middle out.
const ORDER := [4, 3, 5, 2, 6, 1, 7, 0, 8]
const TALKS_AT := 1.75
const SPOKEN := 0.1

## The story leads: the clock, the calendar and everybody's own invitations wait for it.
static var on := false
## No story and no title at all: the village's own days, from the first moment (for tests).
static var free_life := false
## What the story has opened just now, by the names of the moments, the works and the seats.
static var allows: Array = []
static var lamp_night := false

var shell: Node
var today: VillageToday
var festival: VillageFestival
var area: BlockoutArea
var player: VillagePlayer
var day: VillageDay
var camera: FollowCamera
var film: VillageFilm
var cards: VillageCards
var music: VillageMusic
var hands: VillageInHands
var garland: BlockoutGarland
var mission := 0
## The one thing to do now.
var words := ""
var there := ""
var within := 4.5
var where: Callable
## One of the day's own things is to be done: the words for it are VillageTasks'.
var _by := ""
var _step := 0
var _chapters: Array[Node] = []
var _laid: MeshInstance3D

static func forget() -> void:
	on = false
	allows = []
	lamp_night = false

static func forbids(what: String) -> bool:
	return on and not allows.has(what)

static func has_begun() -> bool:
	return VillageNotes.kept(KEPT).has("mission")

static func is_over() -> bool:
	return bool(VillageNotes.kept(KEPT).get("over", false))

func setup(of_shell: Node) -> void:
	name = "Story"
	shell = of_shell
	today = shell.today
	festival = today.festival
	area = today.area
	player = today.player
	day = today.day
	camera = shell.follow_camera
	garland = area.get_node("Welcome/Garland") as BlockoutGarland
	film = VillageFilm.new()
	film.area = area
	film.player = player
	film.camera = camera
	film.signs = [shell.hud, shell._map, shell.village_hud, shell.task_sign, shell.task_sign.way]
	film.after = _say_what_was_written
	add_child(film)
	film.setup()
	cards = VillageCards.new()
	add_child(cards)
	cards.setup()
	music = VillageMusic.new()
	add_child(music)
	hands = VillageInHands.new()
	hands.player = player
	area.add_child(hands)
	_laid = MeshInstance3D.new()                         # the lamp from over there, once it stands with the nine
	_laid.mesh = preload("res://assets/village/blockout/keepsake_their_lamp.res")
	_laid.scale = Vector3.ONE * 1.25
	_laid.visible = false
	area.add_child(_laid)
	for c: Script in [VillageChapterOne, VillageChapterTwo, VillageChapterThree, VillageChapterFour]:
		var chapter: Node = c.new()
		chapter.set("story", self)
		add_child(chapter)
		_chapters.append(chapter)
	day.before_the_world.append_array([film, cards])

func _say_what_was_written() -> void:
	var w: BlockoutWidgets = shell.widgets
	if w._later != "":
		var id := w._later
		w._later = ""
		w.note_written(id)

# ------------------------------------------------------------------ how it goes on
## From the beginning: the days, the garlands and the nine lamps are as they were before
## one came. What one has gathered, written and been given stays one's own.
func begin_anew() -> void:
	VillageNotes.keep("day", {"number": 1, "minute": VillageDay.DAWN, "done": [], "told": {}, "feast_from": 4})
	VillageNotes.keep("days", {})
	VillageNotes.keep_garland({})
	VillageNotes.keep(KEPT, {"mission": 0})
	VillageNotes.keep("tasks", {})
	shell.tasks._knows_walking = false
	shell.tasks._walked = 0.0
	garland.step = ""
	garland._show_the_tree([])

func begin() -> void:
	on = true
	mission = clampi(int(VillageNotes.kept(KEPT).get("mission", 0)), 0, MISSIONS.size() - 1)
	_go_on()

func keep() -> void:
	VillageNotes.keep(KEPT, {"mission": mission, "over": mission >= MISSIONS.size()})

func now_is() -> Dictionary:
	return MISSIONS[mini(mission, MISSIONS.size() - 1)]

func _go_on() -> void:
	var comes_back := true
	while mission < MISSIONS.size():
		var m: Dictionary = MISSIONS[mission]
		keep()
		await _prepare(m, comes_back)
		comes_back = false
		went_on.emit(mission)
		await _chapters[m.chapter].call("_" + str(m.id))
		quiet()
		mission += 1
	keep()
	VillageCalendar.first = CHAPTERS.size()
	on = false
	allows = []
	lamp_night = false
	music.play("", 6.0)
	festival.begin_the_day()
	today._what_day_it_is()
	day.save()
	shell.tasks.look()

func _is_first_of_its_chapter() -> bool:
	return mission == 0 or MISSIONS[mission - 1].chapter != MISSIONS[mission].chapter

func _prepare(m: Dictionary, comes_back: bool) -> void:
	allows = []
	var opens := _is_first_of_its_chapter()
	if opens or comes_back:
		await cards.dark(true, 0.6 if not cards.is_dark() else 0.01)
	lamp_night = int(m.chapter) == 3
	if opens or comes_back:
		day.number = int(m.chapter) + 1
		day.put_clock(float(m.hour) * 60.0)
		player.hold_garland(null)
		hands.let_go()
		player.stand()
		player.goes_slowly = false
		player.set_running(mission > 0)
		festival.begin_the_day()
		today.lamps._on_new_morning(day.number)
		today._what_day_it_is()
		for p: VillagePerson in festival.people():
			release(p)
			p.come_out()
		put_one_at(m.at)
	elif float(m.hour) > VillageDay.hour() + 0.02:
		day.glide_to(float(m.hour), 5.0)
	burn(int(m.lamps))
	dress(int(m.lamps))
	music.play("" if opens else music.now)
	if opens and not (m.id == "road" and not bool(VillageNotes.kept(KEPT).get("over", false)) and mission == 0):
		await cards.chapter(CHAPTERS[m.chapter][0], CHAPTERS[m.chapter][1], CHAPTERS[m.chapter][2])
	if (opens or comes_back) and m.id != "road":
		await wait(0.4)
		shell.show_the_village()
		cards.dark(false, 1.6)

## One stands there, and the view behind one.
func put_one_at(at: Vector2, looks := Vector3.ZERO) -> void:
	var spot := Transform3D(Basis(), area.to_global(on_ground(at.x, at.y)) + Vector3.UP * 0.05)
	var way := looks if looks != Vector3.ZERO else area.to_global(festival.square) - spot.origin
	way.y = 0.0
	player.place_at(spot.looking_at(spot.origin + way.normalized()))
	camera._set_yaw(atan2(-way.x, -way.z))
	camera.snap_to_target()

func title() -> void:
	var m := now_is()
	cards.mission(CHAPTERS[m.chapter][1], m.name)

# ------------------------------------------------------------------ the one thing to do now
## `at`: a place in the area, a Node3D, or something that says where (in the world).
func goal(says: String, at: Variant = null, beside := "", near := 4.5) -> void:
	words = says
	there = beside
	within = near
	_by = ""
	_step += 1
	if at is Callable:
		where = at
	elif at is Node3D:
		where = func() -> Vector3: return (at as Node3D).global_position if is_instance_valid(at) else Vector3.INF
	elif at is Vector3:
		where = func() -> Vector3: return area.to_global(at)
	else:
		where = Callable()
	on_ones_feet()
	shell.tasks.look()

## The same thing to do, said anew: how many are left.
func says_now(says: String) -> void:
	words = says

## What is to be done now is one of the village's own things, and it is told as on any other day.
func as_in_the_day(id: String) -> void:
	quiet()
	_by = id
	shell.tasks.look()

func quiet() -> void:
	_by = ""
	words = ""
	there = ""
	where = Callable()
	_step += 1

## For the “i” (VillageTasks.now()).
func now() -> Dictionary:
	if _by != "":
		var said: Array = shell.tasks.call("_" + _by)
		return {"id": "story", "name": now_is().name, "step": "story %d %s" % [_step, said[0]], "words": said[1], "at": said[2] if said.size() > 2 else Vector3.INF, "near": bool(said[3]) if said.size() > 3 else false}
	var at: Vector3 = where.call() if where.is_valid() else Vector3.INF
	var near := at.is_finite() and VillageFestival.flat(at, player.global_position) < within
	if player.get_animation_state() == Player.AnimState.SEATED and shell.seat_name() == "Boat":
		return {"id": "story", "name": now_is().name, "step": "story %d boat" % _step, "words": "Somebody waits for you in the village. Let the boat come back to the steps, then press “Stand up”.", "at": Vector3.INF, "near": false}
	if words != "" and player.get_animation_state() == Player.AnimState.SEATED:
		return {"id": "story", "name": now_is().name, "step": "story %d sits" % _step, "words": VillageTasks.GET_UP, "at": Vector3.INF, "near": false}
	return {"id": "story" if words != "" else "", "name": now_is().name, "step": "story %d" % _step, "words": there if near and there != "" else words if words != "" else "Look round a little. The story goes on in a moment.", "at": at, "near": near and there != ""}

func until(what: Callable) -> void:
	while not bool(what.call()):
		await get_tree().create_timer(SPOKEN).timeout

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func far_from(at: Vector3) -> float:
	return VillageFestival.flat(player.global_position, at)

func reach(says: String, at: Variant, near: float) -> void:
	goal(says, at)
	await until(func() -> bool: return far_from(where.call()) < near and not film.is_open())

## Something is there to touch, with these words on the hand, until it is touched. It goes
## where `at` goes.
func touch(says: String, at: Variant, on_the_hand: String, high := 1.6, near := 2.4, beside := "") -> void:
	goal(says, at, beside if beside != "" else "Touch the hand at the right: “%s”." % on_the_hand, 4.0)
	var thing := VillageSmallThing.make(on_the_hand, near, high)
	area.add_child(thing)
	thing.is_there = func() -> bool: return true
	var done := [false]
	thing.touched.connect(func() -> void: done[0] = true)
	while not done[0]:
		thing.global_position = where.call()
		await get_tree().create_timer(SPOKEN).timeout
	thing.queue_free()
	quiet()

## Go to somebody and speak with them: the film begins.
func meet(who: String, says: String, on_the_hand := "Talk") -> void:
	var one := film.node_of(who)
	await touch(says, func() -> Vector3: return one.global_position, on_the_hand, 1.55 if who in ["malli", "keeper"] else 1.95, 2.6)
	await before(who)

## Whoever still sits gets up first.
func on_ones_feet() -> void:
	if player.get_animation_state() == Player.AnimState.SEATED and shell.seat_name() != "Boat":
		player.stand()
		await until(func() -> bool: return player.get_animation_state() != Player.AnimState.SEATED)
		await wait(1.5)

## The film begins with them, and one stands at a good distance to talk.
func before(who: String, far := TALKS_AT) -> void:
	await on_ones_feet()
	var one := film.node_of(who)
	var from := player.global_position - one.global_position
	from.y = 0.0
	if who == "malli":
		from = (one as BlockoutHost).talk.global_position - one.global_position
		far = maxf(from.length() + 0.45, 1.9)
	elif who == "keeper":
		from = Vector3(from.x * 0.4, 0.0, maxf(from.z, 1.0))
		far = 2.9
	if from.length() < 0.2:
		from = Vector3.BACK
	var spot := NavigationServer3D.map_get_closest_point(area.get_world_3d().navigation_map, one.global_position + from.normalized() * far)
	film.begin(who)
	if absf(from.length() - far) > 0.3 and VillageFestival.flat(spot, player.global_position) < 4.0:
		var t := create_tween()
		t.tween_property(player, "global_position", Vector3(spot.x, maxf(spot.y, player.global_position.y - 0.3), spot.z), 0.55).set_trans(Tween.TRANS_SINE)
	await wait(0.75)
	film.face(one.global_position)

# ------------------------------------------------------------------ people
func p(who: String) -> VillagePerson:
	return film.node_of(who) as VillagePerson

func on_ground(x: float, z: float) -> Vector3:
	var map := area.get_world_3d().navigation_map
	return area.to_local(NavigationServer3D.map_get_closest_point(map, area.to_global(Vector3(x, 2.6, z))))

## They go there and wait, looking that way (or at one).
func bring(who: String, x: float, z: float, looks := Vector3.ZERO, runs := false) -> void:
	var one := p(who)
	one.taken = true
	one.runs = runs
	one.in_a_hurry = not runs
	var at := on_ground(x, z)
	one.be_at(at, looks if looks != Vector3.ZERO else area.to_local(player.global_position) - at)

## They are there at once: only when nobody looks.
func put(who: String, x: float, z: float, looks := Vector3.ZERO) -> void:
	var one := p(who)
	one.taken = true
	one.runs = false
	one.stands_as = &""
	var at := on_ground(x, z)
	one.put_at(at, looks if looks != Vector3.ZERO else area.to_local(player.global_position) - at)

func release(one: VillagePerson) -> void:
	one.taken = false
	one.runs = false
	one.keeps_looking = false
	one.in_a_hurry = false
	one.stands_as = &""
	one.walks_as = &""
	one.be_at(Vector3.INF)

func let_go(all: Array) -> void:
	for who: String in all:
		release(p(who))

## Said in passing, over the picture as it is; how long it takes (s).
func bark(who: String, says: String) -> float:
	shell._say(says, VillageFilm.CAST[who][1])
	return film.says(who, says)

## They come running to one from where one does not look, and stand before one.
func comes(who: String, runs := true, far := 14.0) -> void:
	if shell.seat_name() == "Boat":                      # out on the lake nobody can come to one
		await until(func() -> bool: return player.get_animation_state() != Player.AnimState.SEATED)
	await on_ones_feet()
	var one := p(who)
	one.taken = true
	if VillageFestival.flat(one.global_position, player.global_position) > far + 4.0:
		var at := festival.out_of_sight(far)
		if at.is_finite():
			one.put_at(at, Vector3.BACK)
	one.runs = runs
	var tries := 0.0
	while VillageFestival.flat(one.global_position, player.global_position) > 2.6 and tries < 25.0:
		var here := area.to_local(player.global_position)
		var from := one.position - here
		from.y = 0.0
		one.be_at(here + from.normalized() * 1.7, -from)
		await wait(0.2)
		tries += 0.2
	one.runs = false
	one.be_at(one.position, area.to_local(player.global_position) - one.position)

## They go ahead along these places (x, z), and one goes after them; they wait for one, and
## say these things on the way: [how far along (0 to 1), words].
func lead(who: String, says: String, way: Array, lines: Array, how := {}) -> void:
	var one := p(who)
	one.taken = true
	one.stands_as = &""
	goal(says, one, str(how.get("beside", "")), 5.0)
	var pace: float = one.pace
	var runs: bool = how.get("runs", false)
	var waits_beyond: float = how.get("waits", 7.0)
	var points: Array[Vector3] = []
	for at: Vector2 in way:
		points.append(on_ground(at.x, at.y))
	var whole := 0.0
	var last := one.position
	for at in points:
		whole += last.distance_to(at)
		last = at
	var gone := 0.0
	var said := 0
	var called := 0
	var quiet_for := 0.0
	var i := 0
	last = one.position
	while i < points.size():
		await wait(0.1)
		quiet_for += 0.1
		gone += VillageFestival.flat(last, one.position)
		last = one.position
		var behind := far_from(one.global_position)
		if behind > waits_beyond:
			one.be_at(one.position, area.to_local(player.global_position) - one.position)
			if quiet_for > 6.0 and how.has("calls"):
				quiet_for = 0.0
				bark(who, how.calls[called % how.calls.size()])
				called += 1
			await until(func() -> bool: return far_from(one.global_position) < waits_beyond * 0.7)
			continue
		one.runs = runs
		one.pace = float(how.get("fast", pace)) if runs and behind < 4.5 else float(how.get("slow", pace)) if runs else float(how.get("pace", pace))
		one.be_at(points[i], points[i] - one.position)
		if VillageFestival.flat(one.position, points[i]) < (1.3 if i < points.size() - 1 else 0.45):
			i += 1
		if said < lines.size() and gone / whole > float(lines[said][0]):
			quiet_for = 0.0
			var by: String = lines[said][2] if (lines[said] as Array).size() > 2 else who
			bark(by, lines[said][1])
			said += 1
	one.runs = false
	one.pace = pace
	one.be_at(one.position, area.to_local(player.global_position) - one.position)
	quiet()

# ------------------------------------------------------------------ what is different afterwards
func _flame(i: int) -> Node3D:
	return garland.flames[ORDER[i]]

## So many of the nine burn, without a word.
func burn(many: int) -> void:
	garland.lamps.visible = true
	for i in 9:
		_flame(i).visible = i < many
		_flame(i).scale = Vector3.ONE * BlockoutGarland.FLAME
	garland.glow.light_energy = float(garland.glow.get_meta(&"full", 1.6)) * many / 9.0
	_laid.visible = many > 0
	_laid.position = garland.flames[4].position + Vector3(0.36, -0.02, 0.10)

## One more burns: the picture goes there, wherever one is.
func lamp(which: int, says: String) -> void:
	if not film.is_open():
		film.begin("")
	var at := _flame(which - 1).global_position
	var out := at - area.to_global(festival.square)
	out.y = 0.0
	out = out.normalized()
	film.look(at + out * 2.5 + out.cross(Vector3.UP) * 0.7 + Vector3.UP * 0.42, at + Vector3.UP * 0.16, 33.0, 0.0, -out * 0.05)
	await wait(0.8)
	cards.lamp(which, says)
	await wait(0.5)
	var f := _flame(which - 1)
	f.visible = true
	f.scale = Vector3.ONE * BlockoutGarland.FLAME * 0.15
	create_tween().tween_property(f, "scale", Vector3.ONE * BlockoutGarland.FLAME * 1.25, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(garland.glow, "light_energy", float(garland.glow.get_meta(&"full", 1.6)) * which / 9.0, 1.0)
	await wait(3.3)

## What each lamp has brought back to the village.
func dress(many: int) -> void:
	festival.finery.for_the_story(many)

## A look at it: from there to there, for so long.
func show(from: Vector3, to: Vector3, seconds: float, slides := Vector3.ZERO, fov := 44.0) -> void:
	if not film.is_open():
		film.begin("")
	film.look(area.to_global(from), area.to_global(to), fov, 0.0, slides)
	await film.hold(seconds)

## Somebody has given one a small thing to keep.
func give(keepsake: String) -> void:
	today.give(keepsake)
