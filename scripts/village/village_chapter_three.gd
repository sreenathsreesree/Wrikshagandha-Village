extends VillageChapter
class_name VillageChapterThree

## “Let them see us”: the children, who have never seen a Lamp Night, want one. A kite looks
## over the lake, and brings news that runs through the village by itself. And the crier,
## who lost his voice over one single question, finds it again.

## Where the drum is beaten, in this order: the place, whose word comes back, and where they stand.
const DOORS := [
	[Vector2(-13.6, -22.4), "granny", "I heard it. I am old, not deaf. What does one wear?", Vector2(-15.2, -23.8)],
	[Vector2(1.4, -23.6), "meera", "Tomorrow? Then nobody walks over my pattern tomorrow. Tell them!", Vector2(0.6, -25.8)],
	[Vector2(21.6, 12.0), "kumar", "Nine hundred! Tell them I said nine hundred! The kiln is full!", Vector2(23.6, 11.0)],
	[Vector2(12.4, 23.4), "malli", "Tomorrow night? Tomorrow night! I need more thread!", Vector2.ZERO]]
const AT_THE_TREE := Vector2(1.2, 7.8)

# ------------------------------------------------------------------ 11
func _hidden() -> void:
	var s := story
	s.put("anu", -0.4, 8.6, Vector3(-1, 0, 0.3))
	s.put("boy", 0.8, 9.6, Vector3(-1, 0, 0))
	s.put("girl", -1.4, 9.8, Vector3(-1, 0, 0))
	s.title()
	s.music.play("warm", 4.0)
	await s.meet("anu", "The children wait for you at the great tree. They look as if they had a plan.")
	await talk([
		["boy", "Is it true? About the lamps?", "wonder"],
		["girl", "Nobody tells us. They always say: later. Later is never.", "sad"],
		["anu", "If you find all three of us, we tell you a secret. A real one!", "amused"]])
	await over()
	s.music.play("run", 1.5)
	VillageStory.allows = ["seek"]
	var m := s.festival.moment("seek") as VillageMomentSeek
	m.state = VillageMoment.State.CALLS
	m._asked = true
	m.begin()
	s.as_in_the_day("seek")
	await until(func() -> bool: return m.state == VillageMoment.State.OVER)
	s.quiet()
	s.music.play("", 2.0)
	await wait(2.4)
	VillageStory.allows = []
	await until(func() -> bool: return not s.today.is_talking())
	await wait(4.2)
	for who: String in ["boy", "girl"]:
		s.p(who).taken = true
	await s.comes("anu")
	var here := s.area.to_local(one().global_position)
	var to_her := (s.p("anu").position - here).normalized()
	for side: Array in [["boy", 0.55], ["girl", -0.55]]:
		var spot := here + to_her.rotated(Vector3.UP, side[1]) * 1.9
		s.put(side[0], spot.x, spot.z)
	await s.before("anu")
	s.music.play("quiet", 3.0)
	await talk([
		["girl", "Do you want to see my stone? It is a secret stone.", "wonder"],
		["boy", "Not that secret! The other one.", "firm"],
		["boy", "We have never seen a Lamp Night. Everybody remembers it. We cannot even remember it.", "sad"],
		["anu", "So we made a lamp. Alone. Out of a leaf. It sank.", "low"]])
	if await choose(["Tomorrow night you will see one.", "Show me how you folded it."]) == 0:
		await talk([["girl", "Promise? With the stone?", "wonder"]])
	else:
		await talk([["boy", "First you fold it here. Then here. Then it sinks.", "amused"]])
	await talk([["anu", "We want to carry one. All three of us. And they cannot say no to three!", "call"]])
	s.give("stone")
	s.day.did("stone")
	s.music.play("", 2.0)
	await s.lamp(8, "The children's lamp burns")
	await over()
	s.let_go(["anu", "boy", "girl"])

# ------------------------------------------------------------------ 12
func _high() -> void:
	var s := story
	var m := s.festival.moment("kite") as VillageMomentKite
	s.put("boy", -7.4, -48.6, Vector3(1, 0, 1.4))
	s.title()
	s.music.play("warm", 4.0)
	await s.meet("boy", "The boy waits in the open field, north of the houses. He has a kite.")
	await talk([
		["boy", "From up there one can see the other side! My kite has seen it. It does not tell me.", "wonder"],
		["boy", "Here, tie this on. A red thread. Then everybody knows that it is ours.", "plain"]])
	await over()
	s.release(s.p("boy"))
	VillageStory.allows = ["kite"]
	m.work.for_the_story = true
	m.call_now()
	s.as_in_the_day("kite")
	var smoke: Array[Node3D] = []
	for at_: Vector3 in FAR_ROOFS:
		var one_ := VillageSmoke.far_off(26.0, at_.x * 0.37)
		s.area.add_child(one_)
		one_.position = at_
		smoke.append(one_)
	await until(func() -> bool: return m.work.is_open() and m.work._there and m.work._up_there > 0.55)
	s.music.play("lamps", 4.0)
	s.bark("boy", "What does it see? What does it see?")
	await wait(3.6)
	m.work.looks_at = s.area.to_global((FAR_ROOFS[0] + FAR_ROOFS[1]) * 0.5 + Vector3.UP * 5.0)
	m.work.say_above("Trees. A shore. And between the trees, smoke.")
	await wait(5.0)
	m.work.say_above("Somebody over there is cooking.")
	await wait(5.0)
	m.work.say_above("")
	m.work.looks_at = Vector3.INF
	m.work._come_down()
	await wait(3.4)
	m.work._let_it_go()
	s.cards.plays(preload("res://assets/village/sounds/strings.wav"))
	s.bark("boy", "The string! It is going over the water!")
	await until(func() -> bool: return not m.work.is_open())
	s.quiet()
	m.work.for_the_story = false
	await wait(0.8)
	m.end(true)
	m._down()
	VillageStory.allows = []
	s.put("boy", s.area.to_local(one().global_position).x + 1.6, s.area.to_local(one().global_position).z + 0.7)
	await s.before("boy")
	await talk([["boy", "Did you see them? Are there people?", "wonder"]])
	if await choose(["There was smoke.", "Somebody is cooking there."]) == 0:
		await talk([["boy", "Smoke? Where there is smoke, there is food. Where there is food, there is a mother!", "call"]])
	else:
		await talk([["boy", "Then they eat! Then they are there! They are there!", "call"]])
	await talk([["boy", "I must tell it to everybody! Everybody!", "call"]])
	s.music.play("run", 1.0)
	s.bring("boy", -8.0, -24.0, Vector3.BACK, true)
	await over()
	await wait(5.0)
	s.release(s.p("boy"))
	for q in smoke:
		q.queue_free()

## Between the trees of the far shore.
const FAR_ROOFS := [Vector3(80.0, 4.0, 52.0), Vector3(74.0, 4.0, 60.0)]

# ------------------------------------------------------------------ 13
func _voice() -> void:
	var s := story
	s.put("crier", -8.4, -20.6, Vector3(0.4, 0, -1))
	s.title()
	s.music.play("warm", 3.0)
	await s.meet("crier", "Everybody says it already: smoke, smoke. The crier stands behind the great tree, and says nothing.")
	s.music.play("quiet", 3.0)
	await talk([
		["crier", "Stop. I know what you want. Somebody must call it out.", "plain"],
		["crier", "That night I stood on the shore, and I called until the morning. Are you there? Are you there?", "sad"],
		["crier", "At sunrise my voice was gone. In spring it came back. But I do not give it that word any more.", "low"]])
	if await choose(["Then lend me the drum.", "I will do the calling."]) == 0:
		await talk([["crier", "The drum? It is heavier than it looks. It has always been.", "wonder"]])
	else:
		await talk([["crier", "You? With that small voice? Take the drum, child. It carries farther.", "amused"]])
	await talk([["crier", "At every door. They will know what it means.", "firm"]])
	await over()
	s.release(s.p("crier"))
	one().hold_garland(preload("res://assets/village/blockout/drum.res"))
	one().set_running(true)
	s.day.glide_to(17.9, 150.0)
	s.music.play("", 2.0)
	for k in DOORS.size():
		var d: Array = DOORS[k]
		if d[1] != "malli":
			s.put(d[1], (d[3] as Vector2).x, (d[3] as Vector2).y, Vector3(0.2, 0, 1))
		var spot := s.on_ground((d[0] as Vector2).x, (d[0] as Vector2).y)
		await s.touch("Beat the drum at every door: %s. %s." % ["it is the first of five" if k == 0 else "%d of 5 are done" % k, ["Granny's house", "Meera's house", "Kumar's yard", "Malli's shop"][k]], spot, "Beat the drum", 1.7, 3.0)
		await _beats(k)
		s.bark(d[1], d[2])
		await wait(2.6)
		if d[1] != "malli":
			s.p(d[1]).act(&"cheer", 1.7)
			_goes_after(d[1])
	s.put("crier", AT_THE_TREE.x - 2.6, AT_THE_TREE.y - 0.4, Vector3(1, 0, 0.2))
	await s.touch("Beat the drum once more, before the great tree.", s.on_ground(AT_THE_TREE.x, AT_THE_TREE.y), "Beat the drum", 1.7, 3.0)
	await _beats(4)
	one().hold_garland(null)
	await s.cards.dark(true, 0.5)
	s.put_one_at(AT_THE_TREE, Vector3(-1, 0, -0.5))
	var stand := {"crier": Vector2(-1.2, 6.4), "anu": Vector2(3.0, 6.2), "boy": Vector2(3.8, 7.2), "girl": Vector2(2.4, 5.4), "meera": Vector2(-3.4, 8.2), "kumar": Vector2(-4.0, 7.0), "ravi": Vector2(-2.6, 9.6), "granny": Vector2(4.4, 8.6), "aunty": Vector2(5.0, 5.8), "uncle": Vector2(-4.6, 9.2)}
	for who: String in stand:
		var to: Vector2 = stand[who]
		s.put(who, to.x, to.y, Vector3(-1.2 - to.x, 0, 6.4 - to.y) if who != "crier" else Vector3(0.4, 0, 1.0))
	s.day.put_clock(18.2 * 60.0)
	await wait(0.5)
	s.film.begin("")
	s.film._with = "crier"
	s.film._side = Vector3.ZERO
	s.film.face(at("crier"))
	s.cards.dark(false, 0.8)
	await talk([
		["crier", "Give it to me. No, not the drum. That word.", "low", "two"]])
	var c := s.film.face_of("crier")
	s.film.look(c + Vector3(0.9, -0.25, 1.9), c + Vector3.UP * 0.02, 34.0, 0.0, Vector3(-0.03, 0, -0.10))
	await s.film.hold(1.8)
	await talk([["crier", "Hear, hear! Tomorrow is Lamp Night! When it is dark, everybody to the lake! Everybody!", "call", "stay"]])
	s.film.look(s.area.to_global(Vector3(-7.0, 5.0, 14.5)), s.area.to_global(Vector3(0.2, 3.6, 6.4)), 46.0, 0.0, Vector3(0.16, 0.05, 0))
	for who: String in ["anu", "boy", "girl", "meera", "kumar", "ravi", "aunty", "uncle", "granny"]:
		_cheers(who)
	one().act(&"cheer")
	await s.film.hold(3.0)
	s.music.play("", 1.0)
	await s.lamp(9, "All nine burn")
	s.music.play("theme", 2.0)
	var keeper := s.today.elder
	keeper._sit_at_once()
	keeper.stays = true
	s.put_one_at(Vector2(0.4, -0.9), Vector3(0.2, 0, -3.0))
	s.put("anu", 2.0, 0.6, Vector3(-1.2, 0, -3.0))
	s.film._with = "keeper"
	await talk([
		["keeper", "Nine.", "wonder", "near"],
		["keeper", "I did not think that I would count so far again.", "tender", "over"],
		["anu", "And if nobody answers?", "low", "near"],
		["keeper", "Then we have asked, child. That is the half that is ours.", "tender", "near"]])
	await over()
	keeper.stays = false
	s.let_go(stand.keys())
	s.shell.show_the_village()
	s.day.glide_to(19.95, 14.0)
	await VillageChapterOne.night(s, "Go home, and lie down. Tomorrow is Lamp Night.")

func _beats(which: int) -> void:
	var drum := VillageDrumWork.new()
	add_child(drum)
	await drum.beats(story, which)
	drum.queue_free()

func _goes_after(who: String) -> void:
	await wait(3.0)
	if story.p(who).taken:
		story.release(story.p(who))

func _cheers(who: String) -> void:
	await wait(randf_range(0.0, 0.8))
	story.p(who).act(&"cheer", 1.7)
