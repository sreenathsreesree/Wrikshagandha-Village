extends VillageChapter
class_name VillageChapterFour

## “Lamp Night”: the whole day leads to the water. They dress the cow, they eat from
## leaves, the one who came last lights the first lamp, they dance. Then they ask. What
## answers, answers late.

const SHORE := Vector3(23.4, 0.8, 20.9)

func _moment(id: String) -> VillageMoment:
	var m := story.festival.moment(id)
	VillageStory.allows = [id]
	m.call_now()
	story.as_in_the_day(id)
	await until(func() -> bool: return m.state == VillageMoment.State.OVER)
	story.quiet()
	return m

# ------------------------------------------------------------------ 14
func _cow() -> void:
	var s := story
	s.music.play("theme", 4.0)
	await wait(1.4)
	await s.comes("anu")
	await s.before("anu")
	await talk([
		["anu", "Wake up! It is today! It is today!", "call"],
		["anu", "The moon is not up yet, but everybody else is!", "amused"]])
	await over()
	s.title()
	s.release(s.p("anu"))
	s.festival.crier._set_out(0)
	await _moment("cows")
	await wait(2.0)

# ------------------------------------------------------------------ 15
func _meal() -> void:
	var s := story
	s.title()
	s.music.play("warm", 4.0)
	await until(func() -> bool: return VillageDay.hour() > 11.9)
	await _moment("meal")
	await wait(4.5)
	s.p("aunty").taken = true
	s.p("aunty").be_at(s.p("aunty").position)
	await s.comes("aunty", false, 9.0)
	await s.before("aunty")
	await talk([
		["aunty", "That leaf at the end stays there. Nobody clears it away.", "firm"],
		["aunty", "It is for him. One never knows. He always came when the food was cold.", "tender"]])
	await over()
	s.release(s.p("aunty"))

# ------------------------------------------------------------------ 16
func _flame() -> void:
	var s := story
	s.goal("Walk about a little. The evening comes.", null)
	s.music.play("", 4.0)
	await until(func() -> bool: return VillageDay.hour() > 17.55)
	s.title()
	await _moment("flame")

# ------------------------------------------------------------------ 17
func _ring() -> void:
	var s := story
	s.title()
	await _moment("dance")
	await wait(6.0)

# ------------------------------------------------------------------ 18
func _ask() -> void:
	var s := story
	var lamps := s.today.lamps
	var keeper := s.today.elder
	lamps.festival = true
	lamps.answers = false
	keeper.stays = true
	if keeper._doing != VillageElder.Doing.SITS:
		keeper._sit_at_once()
	if VillageDay.hour() > 19.45:
		s.day.put_clock(19.2 * 60.0)
	s.goal("The Keeper is on his stone. Go to him.", keeper, "", 4.0)
	await until(func() -> bool: return s.far_from(at("keeper")) < 5.5)
	s.quiet()
	s.music.play("quiet", 3.0)
	await s.before("keeper")
	await talk([
		["keeper", "Seven years. And here you all are.", "tender"],
		["keeper", "I do not know whether anybody will answer. I have never known it.", "low"],
		["keeper", "Now go down to the water. Everyone is going. Take your lamp.", "tender"]])
	await over()
	s.title()
	keeper.stays = false
	VillageStory.allows = ["lamp"]
	s.music.play("theme", 4.0)
	s.day.glide_to(19.52, 4.0)
	await until(lamps.is_time)
	var mine := [false]
	lamps.mine_was_set.connect(func() -> void: mine[0] = true, CONNECT_ONE_SHOT)
	s.as_in_the_day("lamp")
	await until(func() -> bool: return mine[0])
	s.quiet()
	await wait(2.0)
	VillageStory.allows = []
	await _they_wait()

func _out() -> Vector3:
	var lake := story.area.to_global(VillageToday.LAKE)
	var way := lake - story.area.to_global(SHORE)
	way.y = 0.0
	return way.normalized()

func _they_wait() -> void:
	var s := story
	var lamps := s.today.lamps
	var shore := s.area.to_global(SHORE)
	var out := _out()
	var side := out.cross(Vector3.UP)
	await s.cards.dark(true, 0.45)
	for p in lamps.people:                               # whoever is still on the way is there now
		if lamps.stands.has(String(p.name)) and not (p.has_come() and not p.is_sitting()):
			p.taken = true
			var where: Array = lamps.stands[String(p.name)]
			p.put_at(where[0], where[1])
	for p in lamps.people:
		p.keeps_looking = true
		p.be_at(p.position, out)
	for i in 18:
		var at_ := SHORE + s.area.global_basis.inverse() * (out * (4.0 + 1.35 * i) + side * (9.0 * sin(i * 2.4)))
		lamps.set_afloat(at_, out * 0.2)
	s.film.begin("")
	s.cards.dark(false, 0.9)
	s.film.look(shore - out * 3.0 + side * 1.4 + Vector3.UP * 3.0, shore + out * 12.0, 50.0, 0.0, out * 0.30 + Vector3.UP * 0.12)
	await s.film.hold(6.5)
	await talk([["", "All the lamps are on the water. We are here, they say.", "", "stay"]])
	s.film.look(shore + out * 7.0 + side * 2.6 + Vector3.UP * 0.9, shore + Vector3.UP * 1.1, 36.0, 0.0, side * -0.10)
	await s.film.hold(3.6)
	var c := s.film.face_of("crier")
	_shot_of("crier", out)
	await s.film.hold(1.6)
	await talk([["crier", "Are you there?", "call", "stay"]])
	s.music.play("", 2.0)
	var far := lamps.to_global(lamps.far_place())
	s.film.look(shore + out * 6.0 + Vector3.UP * 1.6, far, 34.0, 0.0, out * 0.12)
	await s.film.hold(5.0)
	await talk([["", "The water says nothing. The other side lies there, dark.", "", "stay"]])
	_shot_of("anu", out)
	await talk([["anu", "Nobody says anything.", "low", "stay"]])
	_shot_of("kumar", out)
	await talk([["kumar", "Well. We have asked.", "sad", "stay"]])
	s.film.look(shore - out * 6.5 + side * 3.6 + Vector3.UP * 2.6, shore + Vector3.UP * 0.9, 44.0, 0.0, -out * 0.10)
	for who: String in ["kumar", "uncle", "ravi", "neighbour"]:
		var p := s.p(who)
		p.carries_a_lamp = false
		p.in_a_hurry = false
		p.be_at(p.position - out * 5.0 + side * randf_range(-1.5, 1.5), -out)
		await wait(0.5)
	await s.film.hold(2.4)
	_shot_of("granny", out)
	await talk([
		["granny", "I am staying. This time I am staying.", "firm", "stay"]])
	s.p("granny").act(&"greet", 3.2)
	await s.film.hold(3.0)
	s.film.look(shore + out * 9.0 + Vector3.UP * 1.5, far, 30.0, 0.0, out * 0.20)
	await s.film.hold(3.6)
	lamps.shows_far = true
	await wait(1.4)
	s.cards.plays(preload("res://assets/village/sounds/lamp.ogg"))
	s.music.play("lamps", 1.2)
	await s.film.hold(2.6)
	_shot_of("anu", out)
	s.p("anu").act(&"cheer", 1.7)
	await talk([["anu", "There! There! There!", "call", "stay"]])
	lamps.waves = 1.1
	s.film.look(shore + out * 14.0 + Vector3.UP * 1.5, far, 15.0, 0.0, out * 0.30)
	await talk([["meera", "They are there.", "wonder", "stay"]])
	await s.film.hold(1.6)
	await talk([["", "And whoever holds it, waves.", "", "stay"]])
	_shot_of("granny", out)
	await talk([["granny", "She always came late. Always!", "tender", "stay"]])
	for who: String in ["kumar", "uncle", "ravi", "neighbour"]:
		var p := s.p(who)
		var where: Array = lamps.stands[String(p.name)]
		p.be_at(where[0], where[1])
	s.film.look(shore + out * 8.0 - side * 2.6 + Vector3.UP * 1.2, shore + Vector3.UP * 1.0, 40.0, 0.0, side * 0.14)
	for who: String in ["anu", "boy", "girl", "meera", "malli", "aunty", "crier", "ravi", "kumar"]:
		if who != "malli":
			_cheers(who)
	await s.film.hold(3.4)
	await talk([["ravi", "Listen. They sing. That is the end of the song.", "wonder", "stay"]])
	s.film.look(shore - out * 1.5 + side * 1.0 + Vector3.UP * 3.4, shore + out * 26.0 + Vector3.UP * 0.6, 52.0, 0.0, out * 0.25 + Vector3.UP * 0.22)
	await s.film.hold(9.0)
	s.day.did("lamp")
	s.today.page_is_due.emit("lake_of_lamps")
	s.today.page_is_due.emit("other_light")
	await over()

func _shot_of(who: String, out: Vector3) -> void:
	var f := story.film.face_of(who)
	var side := out.cross(Vector3.UP)
	story.film.look(f + out * 1.75 + side * 0.65 - Vector3.UP * 0.05, f - Vector3.UP * 0.14, 32.0, 0.0, -out * 0.04)

func _cheers(who: String) -> void:
	await wait(randf_range(0.0, 0.9))
	story.p(who).act(&"cheer", 1.7)

# ------------------------------------------------------------------ 19
func _home() -> void:
	var s := story
	var lamps := s.today.lamps
	if not lamps.mine_is_set():                          # one has come back to it from the title
		lamps._mine_age = 999.0
	s.title()
	s.music.play("lamps", 3.0)
	lamps.waves = 0.0
	lamps.shows_far = true
	for p in lamps.people:
		p.keeps_looking = false
	lamps.all_go_home()
	lamps.offer.takes_home = true
	s.day.glide_to(20.7, 12.0)
	var home := [false]
	s.today._home_light.was_set.connect(func() -> void: home[0] = true, CONNECT_ONE_SHOT)
	s.as_in_the_day("home_light")
	await until(func() -> bool: return home[0])
	s.quiet()
	s.music.play("warm", 4.0)
	await wait(1.5)
	await VillageChapterOne.night(s, "Your own door has a light now. Lie down under the stars.")
	lamps.shows_far = false
	VillageStory.allows = ["gift"]
	s.today._show_the_gift()
	s.dress(9)
	s.music.play("", 1.0)
	await wait(1.2)
	s.cards.dark(false, 2.5)
	var gift := s.today._gift
	var bed := s.today.night.cot.get_sitting_transform()
	var lay := gift.global_position                      # on the edge of the bed, where one cannot miss it
	gift.global_position = bed.origin + Vector3(0.42, 0.03, 0.10)
	var found := [false]
	gift.touched.connect(func() -> void: found[0] = true, CONNECT_ONE_SHOT)
	s.goal("Something lies on the edge of your cot. It was not there last night.", gift, "Touch the hand at the right.", 3.0)
	await until(func() -> bool: return found[0])
	s.quiet()
	var thread := MeshInstance3D.new()
	thread.mesh = preload("res://assets/village/blockout/keepsake_red_thread.res")
	s.area.add_child(thread)
	thread.global_position = gift.global_position + Vector3(0.05, 0.02, 0.07)
	s.film.begin("")
	var g := gift.global_position
	s.film.look(g + Vector3(0.45, 0.55, 0.85), g + Vector3.UP * 0.03, 32.0, 1.6, Vector3(-0.02, -0.02, -0.03))
	s.music.play("quiet", 2.0)
	await talk([
		["", "A leaf lamp, still wet. The leaf is red, and the flower is blue.", "", "stay"],
		["", "Somebody has wound a thread round it. A red one.", "", "stay"]])
	s.music.play("lamps", 2.0)
	await talk([["", "It is the thread of your kite.", "", "stay"]])
	await s.film.hold(1.6)
	await s.comes("anu")
	s.film._with = "anu"
	s.film._side = Vector3.ZERO
	s.film.face(at("anu"))
	await talk([["anu", "What is it? What is it? Did they answer?", "call", "two"]])
	if await choose(["They found our kite.", "Look at the thread."]) == 0:
		await talk([["anu", "They found it! They found it! Then they know where we are!", "wonder"]])
	else:
		await talk([["anu", "That is ours! That is our thread! They have touched it!", "wonder"]])
	await talk([["anu", "Next time we send two!", "call"]])
	thread.queue_free()
	gift.global_position = lay
	VillageStory.allows = []
	s.today._show_the_gift()
	s.give("their_lamp")
	var shore := s.area.to_global(SHORE)
	var out := _out()
	s.film.look(shore + Vector3.UP * 2.6 - out * 2.0, shore + out * 30.0 + Vector3.UP * 2.0, 46.0, 0.0, out * 0.35 + Vector3.UP * 0.10)
	await s.film.hold(5.0)
	await s.cards.dark(true, 2.5)
	await s.cards.chapter("The end of Part One", "The Night of Lamps", "Somebody is there.")
	await s.cards.chapter("From now on", "The village is yours", "At every full moon the lamps go out on the lake again.")
	s.put_one_at(Vector2(-31.6, 17.6))
	await over()
	s.release(s.p("anu"))
	s.shell.show_the_village()
	s.cards.dark(false, 2.5)
