extends VillageChapter
class_name VillageChapterTwo

## “Those who said no”: one after another one asks them what they miss, and lends a hand
## with what they do. Nobody is told to light anything. Five lamps burn again, and the
## village begins to put something on.

const MEERAS_DOOR := Vector2(-1.4, -26.4)
const KUMAR_STANDS := Vector2(25.6, 10.4)
const RAVI_STANDS := Vector2(0.4, 10.6)

# ------------------------------------------------------------------ 6
func _lines() -> void:
	var s := story
	s.put("meera", MEERAS_DOOR.x, MEERAS_DOOR.y, Vector3(0.6, 0, 1.0))
	s.title()
	s.music.play("warm", 4.0)
	await s.meet("meera", "Go to Meera's house, behind the great tree. She is awake before the sun.")
	await talk([["meera", "Good morning. Did the house let you sleep? It is a kind house, but it talks at night.", "tender"]])
	if await choose(["What are you drawing?", "Why is it so small?"]) == 0:
		await talk([["meera", "The morning. Every day, before the sun is up. So that it knows where to come in.", "amused"]])
	else:
		await talk([["meera", "You noticed. Nobody else has.", "low"]])
	s.music.play("quiet", 3.0)
	await talk([
		["meera", "On the last Lamp Night I drew from this door to the middle of the lane. The largest of my life.", "plain"],
		["meera", "I wanted them to see it from over there. Across the whole lake! Can you imagine?", "amused"],
		["meera", "In the morning everybody had walked over it, and no light had come. Since then I draw small.", "sad"]])
	if await choose(["Show me how it goes.", "Then today it will be large."]) == 0:
		await talk([["meera", "The powder follows your finger. From dot to dot. Do not think. Your hand knows more than you.", "plain"]])
	else:
		await talk([["meera", "Large? In front of everybody? Then it must be your hand. Mine has forgotten how.", "wonder"]])
	await over()
	s.music.play("warm", 3.0)
	VillageStory.allows = ["pattern"]
	var done := [false]
	s.today.pattern_work.finished.connect(func() -> void: done[0] = true, CONNECT_ONE_SHOT)
	s.as_in_the_day("pattern")
	await until(func() -> bool: return done[0] and not s.today.pattern_work.is_open())
	VillageStory.allows = []
	s.quiet()
	s.put("meera", MEERAS_DOOR.x, MEERAS_DOOR.y)
	await s.before("meera")
	await talk([
		["meera", "Oh. That is not small.", "wonder"],
		["meera", "Leave it. Let them walk round it.", "firm"]])
	s.put("anu", 2.6, -24.6)
	await talk([
		["anu", "Mother! Can I make one too? And one at Granny's door? And at everybody's?", "call"],
		["meera", "At everybody's.", "tender"]])
	s.music.play("", 2.0)
	s.dress(3)
	await s.show(Vector3(-10.6, 4.2, -20.4), Vector3(-15.7, 2.7, -24.9), 2.4, Vector3(-0.2, 0, 0))
	await s.show(Vector3(21.0, 4.3, 9.6), Vector3(25.2, 2.4, 5.1), 2.2, Vector3(0.2, 0, 0))
	await s.show(Vector3(18.6, 5.0, -25.4), Vector3(23.3, 3.3, -29.6), 2.2, Vector3(0.2, 0, 0))
	s.give("shell")
	await s.lamp(3, "Meera's lamp burns again")
	await over()
	s.let_go(["meera", "anu"])

# ------------------------------------------------------------------ 7
func _mangoes() -> void:
	var s := story
	s.put("aunty", 11.0, -19.4, Vector3(-1, 0, 0))
	s.title()
	s.music.play("run", 2.0)
	var small := s.festival.small
	small.for_the_story("mangoes")
	await s.reach("Somebody comes down the lane with a basket on her head. It is very full.", s.p("aunty"), 5.0)
	s.goal("Wait a moment.", null)
	await until(func() -> bool: return small.is_on("mangoes") and small._step >= 1)
	s.goal("Catch the mangoes! They run away.", _nearest_mango, "Quick, before it runs! Touch the hand: “Pick up the mango”.", 2.2)
	await until(func() -> bool:
		var left := small._mangoes.filter(func(m: VillageSmallThing) -> bool: return m.visible).size()
		if left > 0:
			s.says_now("Catch the mangoes! They run away. %d to go." % left)
		return left == 0)
	s.quiet()
	await until(func() -> bool: return not small.is_on("mangoes"))
	s.music.play("quiet", 3.0)
	s.p("aunty").taken = true
	s.p("aunty").be_at(s.p("aunty").position)
	await s.before("aunty")
	if await choose(["Why not that one?", "Who is that one for?"]) == 0:
		await talk([["aunty", "Because it is promised. The yellowest one I keep back. Every year.", "low"]])
	else:
		await talk([["aunty", "You have sharp eyes. The yellowest one I keep back. Every year.", "low"]])
	await talk([
		["aunty", "My brother went over the water to build somebody a roof. Two days, he said.", "sad"],
		["aunty", "Two days! That was seven mango summers ago. He never could eat only one.", "amused"],
		["aunty", "So I keep the best one. Then it goes bad, and I cry a little, and I make pickle.", "sad"]])
	if await choose(["Keep it until the full moon.", "Perhaps he has mangoes there too."]) == 0:
		await talk([["aunty", "Until the full moon… Two more nights. Yes. It could hold two more nights.", "wonder"]])
	else:
		await talk([["aunty", "Not like mine. Nobody has mangoes like mine. He must be starving over there!", "firm"]])
	await talk([["aunty", "Then I want fresh leaves over every door! If he comes, he shall see that we know how it is done.", "firm"]])
	s.dress(4)
	s.music.play("", 2.0)
	await s.show(Vector3(-2.6, 4.0, -22.6), Vector3(0.3, 4.0, -29.7), 2.6, Vector3(0.2, 0, -0.1))
	await s.show(Vector3(2.4, 5.6, -36.4), Vector3(7.7, 5.4, -43.0), 2.4, Vector3(0.2, 0, 0))
	await s.lamp(4, "Aunty's lamp burns again")
	await over()
	s.let_go(["aunty"])

func _nearest_mango() -> Vector3:
	var all := story.festival.small._mangoes.filter(func(m: VillageSmallThing) -> bool: return m.visible)
	return (story.shell.tasks._nearest(all) as Node3D).global_position if not all.is_empty() else Vector3.INF

# ------------------------------------------------------------------ 8
func _kiln() -> void:
	var s := story
	s.put("kumar", KUMAR_STANDS.x, KUMAR_STANDS.y, Vector3(-1, 0, -0.4))
	s.title()
	s.music.play("warm", 4.0)
	await s.meet("kumar", "Go to Kumar the potter, east of the great tree.")
	s.music.play("quiet", 3.0)
	await talk([
		["kumar", "If you have come about the lamps: no.", "firm"],
		["kumar", "Nine hundred I burned for that night. Nine hundred! And I counted them, broken, in the reeds.", "sad"]])
	if await choose(["Then teach me a pot. Only a pot.", "Your kiln looks lonely."]) == 0:
		await talk([["kumar", "Only a pot? A pot I can teach. Sit. Not there. There.", "amused"]])
	else:
		await talk([["kumar", "Lonely! It is a hole with bricks round it. Sit down, before you say more of such things.", "amused"]])
	await over()
	s.music.play("warm", 3.0)
	var pottery := s.shell.pottery as VillagePottery
	pottery.kiln_is_cold = true
	VillageStory.allows = ["pot"]
	var off := [false]
	pottery.taken_wet.connect(func() -> void: off[0] = true, CONNECT_ONE_SHOT)
	s.as_in_the_day("pot")
	await until(func() -> bool: return off[0] and not pottery.is_open())
	VillageStory.allows = []
	pottery.kiln_is_cold = false
	s.quiet()
	await wait(1.0)
	await s.before("kumar")
	await talk([
		["kumar", "It leans. I like it when they lean. It looks as if it listens.", "amused"],
		["kumar", "Carry it to Meera, wet as it is. If she says that it is a good pot, I light the fire. Not before.", "firm"],
		["kumar", "And slowly! It has not decided yet to be a pot.", "amused"]])
	await over()
	var clay := VillagePot.shape(pottery.wet, 0.0)
	clay.surface_set_material(0, VillagePot.paint(true))
	one().hold_garland(clay)
	one().goes_slowly = true
	s.put("meera", MEERAS_DOOR.x, MEERAS_DOOR.y, Vector3(0.6, 0, 1.0))
	s.put("uncle", 17.6, -3.0, Vector3(-1, 0, 0.3))
	s.put("girl", 12.4, -17.0, Vector3(0.3, 0, 1))
	_they_look_at_it()
	await s.touch("Carry the wet pot to Meera, round the great tree. Slowly: it is still soft.", s.p("meera"), "Give her the pot", 1.95, 2.6)
	one().goes_slowly = false
	await s.before("meera")
	one().hold_garland(null)
	s.day.did("errand")
	await talk([
		["meera", "From Kumar? He could have brought it himself. But then you would not have come.", "amused"],
		["meera", "It leans. It is the first one in a whole year that he let out of his yard.", "low"],
		["meera", "Tell him it is a good pot. Tell him that I said it loudly.", "amused"]])
	await s.cards.dark(true, 0.6)
	s.release(s.p("meera"))
	s.let_go(["uncle", "girl"])
	s.day.put_clock(14.4 * 60.0)
	s.put_one_at(Vector2(23.4, 12.0), Vector3(0.5, 0, -1))
	s.put("kumar", 24.6, 10.0, Vector3(-0.4, 0, 1))
	await wait(0.4)
	s.film._with = "kumar"
	s.film._side = Vector3.ZERO
	s.cards.dark(false, 0.9)
	await talk([["kumar", "Well? What did she say?", "low", "two"]])
	if await choose(["That it is a good pot.", "She said it loudly."]) == 0:
		await talk([["kumar", "Did she say it loudly?", "low"]])
	await talk([
		["kumar", "Loudly. Hm. Then stand back. This kiln has slept for seven years. It will cough.", "wonder"]])
	var kiln := pottery.wheel.glow
	s.film.look(kiln.global_position + Vector3(-2.6, 1.0, 3.0), kiln.global_position + Vector3(0, 0.2, 0), 40.0, 0.0, Vector3(0.12, 0, -0.10))
	create_tween().tween_property(kiln, "light_energy", 3.4, 2.4).set_trans(Tween.TRANS_BOUNCE)
	_smoke(kiln.global_position + Vector3(0, 0.9, 0))
	AmbientAudioManager.play_harvest_sound()
	await s.film.hold(3.0)
	await talk([["kumar", "There. There you are. Good morning, old one.", "tender"]])
	VillagePot.keep(pottery.wet)
	pottery.shelf.show_them()
	s.day.did("pot")
	s.give("lamp")
	s.dress(5)
	s.music.play("", 2.0)
	await s.lamp(5, "Kumar's lamp burns again")
	create_tween().tween_property(kiln, "light_energy", 0.0, 8.0)
	await over()
	s.release(s.p("kumar"))

## Whoever sees one go by with it has something to say.
func _they_look_at_it() -> void:
	for look: Array in [["uncle", "Is that a pot or a hat?"], ["girl", "It is looking at me!"]]:
		var tries := 0.0
		while story.far_from(at(look[0])) > 4.6 and one().garland != null and tries < 120.0:
			await wait(0.3)
			tries += 0.3
		if one().garland == null:
			return
		story.bark(look[0], look[1])

func _smoke(from: Vector3) -> void:
	var smoke := VillageSmoke.new()
	story.area.add_child(smoke)
	smoke.global_position = from
	smoke.rises(1.0, 26.0)

# ------------------------------------------------------------------ 9
func _row() -> void:
	var s := story
	s.put("ravi", RAVI_STANDS.x, RAVI_STANDS.y, Vector3(0.3, 0, -1))
	s.title()
	s.music.play("warm", 4.0)
	await s.meet("ravi", "Go to Ravi at the rice field, south of the great tree.")
	await talk([
		["ravi", "Careful, the edge is soft. Everything here is soft, only the work is not.", "amused"],
		["ravi", "I know why you come. Leave it. In the evening my back is broken, and I sleep. That is my festival.", "plain"]])
	if await choose(["Then I help you plant.", "What are you humming?"]) == 0:
		await talk([["ravi", "You? In these clothes? Well. Pull them up to the knee, and come.", "amused"]])
	else:
		await talk([["ravi", "Humming? I do not hum. Take a bundle, and come in.", "firm"]])
	await over()
	s.music.play("", 3.0)
	VillageStory.allows = ["rice"]
	var done := [false]
	s.today.rice_work.finished.connect(func() -> void: done[0] = true, CONNECT_ONE_SHOT)
	s.as_in_the_day("rice")
	await until(func() -> bool: return done[0] and not s.today.rice_work.is_open())
	VillageStory.allows = []
	s.quiet()
	await wait(1.4)
	s.put("ravi", RAVI_STANDS.x, RAVI_STANDS.y)
	await s.before("ravi")
	await talk([["ravi", "Wait. What was that? What we did just now, you with your hands, and I with my mouth?", "wonder"]])
	s.music.play("quiet", 3.0)
	await talk([
		["ravi", "That was the lamp song. From the beginning to the end.", "low"],
		["ravi", "My father sang it in this field, loudly, so that they heard it over there. And they sang it back.", "tender"],
		["ravi", "I thought that I had forgotten it. And my mouth has known it all day long.", "wonder"]])
	if await choose(["Sing it on Lamp Night.", "Somebody over there may know it too."]) == 0:
		await talk([["ravi", "I? Before people? Only if the frogs come too.", "amused"]])
	else:
		await talk([["ravi", "Then I had better practise the end.", "amused"]])
	s.give("rice")
	s.dress(6)
	s.music.play("", 1.5)
	await s.lamp(6, "Ravi's lamp burns again")
	await over()
	s.release(s.p("ravi"))
	s.music.play("theme", 5.0)

# ------------------------------------------------------------------ 10
func _arm() -> void:
	var s := story
	s.put("granny", 1.4, 8.6, Vector3(0.4, 0, 1))
	s.p("granny").stands_as = &""
	s.goal("Walk about a little. The evening comes.", null)
	await wait(4.0)
	s.title()
	await s.meet("granny", "Granny stands alone at the edge of the great tree. Go to her.")
	s.music.play("quiet", 4.0)
	await talk([
		["granny", "You. The one with the lamp. Give me your arm, child. Only a little way.", "tender"],
		["granny", "I want to see something. No. I want to see whether it is still there.", "low"]])
	await over()
	s.day.glide_to(18.35, 55.0)
	await s.lead("granny", "Walk with Granny. Do not run ahead: she waits for you.", [Vector2(-3.5, 9.6), Vector2(-9.0, 12.6), Vector2(-7.4, 17.6), Vector2(2.0, 20.2), Vector2(9.0, 23.0), Vector2(14.0, 21.6), Vector2(19.4, 18.8), Vector2(22.4, 20.6)], [
		[0.05, "I have not walked this way for seven years. The stones have moved. Or I have."],
		[0.30, "My sister sat in the boat, with flowers up to here. She waved and waved."],
		[0.52, "And I stood there with my arms crossed. I was angry, you see."],
		[0.70, "Who goes away from such a village? Who goes away from me?"]],
		{"pace": 1.55, "waits": 5.5, "calls": ["Not so fast. I want to have something of it."]})
	await s.before("granny")
	var lake := s.area.to_global(VillageToday.LAKE)
	var g := at("granny")
	var out := (lake - g).normalized()
	s.film.look(g - out * 3.0 + out.cross(Vector3.UP) * 1.2 + Vector3.UP * 1.9, g + out * 8.0 + Vector3.UP * 0.7, 48.0, 0.0, out * 0.12)
	s.p("granny").be_at(s.p("granny").position, out)
	await talk([
		["granny", "There it is. It has not become smaller.", "low", "stay"],
		["granny", "And then the lamps did not answer, and I thought: now I can never wave back.", "sad", "stay"]])
	if await choose(["She may be old too.", "Wave now."]) == 0:
		await talk([
			["granny", "Old? My sister? Never. She is four years younger. That is nothing. That is a girl.", "amused"]])
	await talk([["granny", "Turn round, child. I want to do something foolish.", "tender"]])
	s.p("granny").be_at(s.p("granny").position, out)
	s.film.look(g + out * 2.0 + out.cross(Vector3.UP) * 1.3 + Vector3.UP * 1.35, g + Vector3.UP * 1.15, 36.0, 0.0, -out * 0.04)
	s.p("granny").act(&"greet", 3.4)
	await s.film.hold(3.6)
	await talk([
		["granny", "So. Now one of us has waved.", "tender", "stay"],
		["granny", "The house that you sleep in was hers. Leave the door open at night. She always came home late.", "tender"]])
	s.music.play("", 2.0)
	await s.lamp(7, "Granny's lamp burns again")
	await over()
	s.day.did("granny")
	s.release(s.p("granny"))
	s.day.glide_to(19.95, 12.0)
	s.music.play("theme", 5.0)
	await VillageChapterOne.night(s, "The day is over. Go home through the rice, and lie down on your cot.")
