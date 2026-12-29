extends VillageChapter
class_name VillageChapterOne

## “A light comes back”: one comes up the red road with a leaf lamp that somebody across
## the lake has lit. Everybody is shaken by it, and everybody says no. The first of the nine
## lamps burns all the same, and Malli is the first who remembers aloud.

const TREE := Vector3(0.0, 3.4, -4.4)
## Anu's short way: once round the whole village.
const SHORT_WAY := [Vector2(19.0, 19.0), Vector2(22.8, 12.4), Vector2(17.6, 8.0), Vector2(16.8, -4.0), Vector2(15.6, -14.0), Vector2(8.6, -22.2), Vector2(-1.0, -24.6), Vector2(-11.5, -18.0), Vector2(-15.6, -6.0), Vector2(-12.0, 4.6), Vector2(-3.0, 9.0), Vector2(1.6, 6.4), Vector2(1.6, 2.4)]
## Round the Keeper's stone, when all have come: who, where, a little apart from each other.
const ROUND := {"ravi": Vector2(-3.4, 1.6), "meera": Vector2(-1.9, 2.9), "kumar": Vector2(-4.4, -0.2), "granny": Vector2(3.6, 1.7), "crier": Vector2(4.7, -0.2), "malli": Vector2(0, 0), "aunty": Vector2(-3.0, 4.0), "uncle": Vector2(4.3, 3.2), "boy": Vector2(5.6, 1.4)}

const DOWN_THE_ROAD := ["The red road", 34.0]

# ------------------------------------------------------------------ 1
func _road() -> void:
	var s := story
	s.hands.hold(preload("res://assets/village/blockout/keepsake_their_lamp.res"), 1.15)
	one().set_running(false)
	s.put_one_at(Vector2(14.6, 58.0), Vector3(-0.1, 0, -1))
	if not VillageNotes.kept(VillageStory.KEPT).has("tale"):
		var tale := VillageShadowTale.new()
		add_child(tale)
		await tale.plays(s)
		tale.queue_free()
	s.cards.at_once_dark()
	await s.cards.chapter(VillageStory.CHAPTERS[0][0], VillageStory.CHAPTERS[0][1], VillageStory.CHAPTERS[0][2])
	s.film.begin("")
	var me := one().global_position
	s.film.look(me + Vector3(0.9, 1.15, -2.6), me + Vector3(0.0, 1.22, 0.0), 32.0, 0.0, Vector3(-0.10, 0.0, 0.0))
	s.music.play("warm", 4.0)
	s.cards.dark(false, 2.2)
	await wait(1.2)
	await talk([["", "For eleven days you have walked up the river, with a small leaf lamp in your hands.", "", "stay"]])
	s.film.look(me + Vector3(-3.4, 2.6, 7.5), me + Vector3(-0.4, 1.7, -8.0), 46.0, 0.0, Vector3(0, 0.10, -0.25))
	await talk([["", "Somebody up here must know whose it is.", "", "stay"]])
	await over()
	s.shell.show_the_village()
	s.title()
	await s.reach("Walk into the village. The red road leads you, and the wind goes ahead of you.", Vector3(13.2, 2.0, 28.0), 6.0)
	s.quiet()
	await s.before("malli")
	await talk([
		["malli", "You have come a long way. Your feet say it before you do.", "tender"],
		["malli", "First water. Names can wait.", "firm"]])
	await over()
	var drunk := [false]
	var water := s.area.get_node("Welcome/Water") as BlockoutWater
	water.drunk.connect(func() -> void: drunk[0] = true, CONNECT_ONE_SHOT)
	s.goal("Drink from the brass pots at Malli's shop.", water, "Go close to the brass pots. Touch the hand at the right: “%s”." % str(water.get_meta(VillagePrompts.WORDS, "Drink water")))
	await until(func() -> bool: return drunk[0])
	s.quiet()
	s.music.play("", 3.0)
	await s.before("malli")
	await talk([["malli", "Slowly, slowly. It does not run away. And what do you carry there, like a small bird?", "amused"]])
	var lamp := s.hands.global_position
	var out := (at("malli") - lamp)
	out.y = 0.0
	s.film.look(lamp + out.normalized() * 0.75 + Vector3.UP * 0.42, lamp, 36.0, 0.0, Vector3.DOWN * 0.03)
	await s.film.hold(2.2)
	AmbientAudioManager.play_harvest_sound()
	s.music.play("quiet", 3.0)
	await talk([["malli", "Oh. No. No, that cannot be.", "wonder", "near"]])
	if await choose(["I found it in the river.", "Do you know what it is?"]) == 0:
		await talk([["malli", "In the river. So it came down with the water. All that way, and it did not sink.", "wonder"]])
	else:
		await talk([["malli", "Do I know? Child, I have folded a hundred of them. With these two hands.", "sad"]])
	await talk([
		["malli", "It is a leaf lamp. We set them on the lake, at the full moon. We have not done it for seven years.", "sad"],
		["malli", "But look at the leaf. It is red. And this blue flower… it does not grow here. Not one.", "wonder"],
		["malli", "It grows on the other side of the lake.", "low"],
		["malli", "Then somebody over there still lights a lamp.", "wonder", "near"],
		["malli", "The Keeper must see this. Now! Anu! Where is that girl when one needs her? Anu!", "call"]])
	s.today.malli._met = true
	s.day.did("water")
	s.festival.small._quiet = 0.0
	await over()

# ------------------------------------------------------------------ 2
func _run() -> void:
	var s := story
	s.hands.hold(preload("res://assets/village/blockout/keepsake_their_lamp.res"), 1.15)
	s.today.malli._met = true
	s.goal("Wait: somebody comes running.", null)
	await s.comes("anu")
	await s.before("anu")
	await talk([["anu", "I am here! I was not doing anything!", "call"]])
	await talk([
		["malli", "Take this traveller to the Keeper, under the great tree. Quickly!", "firm", "near"],
		["anu", "Quickly? I only know quickly. And I know a short way! Catch me!", "amused"]])
	await over()
	s.title()
	s.music.play("run", 0.6)
	one().set_running(true)
	s.shell._say("Run: the round button at the right changes between walking and running.")
	await s.lead("anu", "Run after Anu! She knows a short way.", SHORT_WAY, [
		[0.10, "Round the pots! Round the pots!", "kumar"],
		[0.24, "Mind the cow! She does not mind you!"],
		[0.42, "This is still the short way!"],
		[0.55, "Anu! The water pot is still empty!", "meera"],
		[0.60, "Later, Mother! It is important!"],
		[0.76, "Where is it burning?", "ravi"],
		[0.82, "Nowhere! Somewhere! We do not know yet!"]],
		{"runs": true, "fast": 4.0, "slow": 3.3, "waits": 13.0, "calls": ["Here! Over here!", "Granny is faster, and she is sitting down!", "You run like a cow cart!"]})
	s.music.play("", 1.5)
	await s.reach("Anu is at the great tree. Go up to her.", s.p("anu").position, 3.0)
	await s.before("anu")
	var caught := s.far_from(at("anu")) < 2.2
	await talk([["anu", "Nobody ever keeps up with me. Do not tell the boy." if caught else "I won. I always win. It is only short if one runs.", "amused"]])

# ------------------------------------------------------------------ 3
func _nobody() -> void:
	var s := story
	s.hands.hold(preload("res://assets/village/blockout/keepsake_their_lamp.res"), 1.15)
	var keeper := s.today.elder
	keeper._sit_at_once()
	keeper.stays = true
	s.put("anu", 2.0, 0.6, Vector3(-1.2, 0, -3.0))
	if not s.film.is_open():
		s.film.begin("")
	s.put_one_at(Vector2(0.4, -0.9), Vector3(0.2, 0, -3.0))
	s.film._with = "keeper"
	await wait(0.6)
	s.film.face(at("keeper"))
	s.music.play("quiet", 3.0)
	await talk([
		["anu", "Keeper! Keeper! Look what has come!", "call"],
		["keeper", "Slowly, child. The tree is old, and so am I. What has come?", "amused"]])
	var lamp := s.hands.global_position
	s.film.look(lamp + Vector3(0.35, 0.40, -0.75), lamp, 36.0, 0.0, Vector3.DOWN * 0.03)
	await s.film.hold(2.0)
	await talk([
		["keeper", "A red leaf. And the flower of the far shore.", "low", "near"],
		["keeper", "Anu. Go and call them. All of them.", "firm"]])
	await behind_the_dark(_they_come, "They came from the fields and from the houses, one after another.")
	s.film.look(s.area.to_global(Vector3(-5.6, 5.0, 7.4)), s.area.to_global(Vector3(0.4, 3.9, -2.0)), 48.0, 0.0, Vector3(0.18, 0.0, -0.05))
	await s.film.hold(2.6)
	await talk([
		["ravi", "It is an old one. Somebody lost it, long ago.", "plain", "near"],
		["keeper", "The flower is still blue, Ravi.", "low", "near"],
		["anu", "What is it? Why does nobody say anything?", "wonder", "near"],
		["meera", "It is a lamp for the lake, Anu. You were too small. You slept on my shoulder.", "tender", "near"],
		["meera", "We lit them, all of us, and asked: are you there? And a light on the other side said: yes.", "tender", "stay"],
		["anu", "And then?", "low", "near"],
		["granny", "And then came a year when it did not.", "sad", "near"],
		["keeper", "In three nights the moon is full.", "low", "near"],
		["anu", "Then we do it again! Lamp Night! All of us!", "call", "near"]])
	s.film.look(s.area.to_global(Vector3(6.2, 4.6, 6.4)), s.area.to_global(Vector3(-0.6, 3.8, 0.4)), 46.0, 0.0, Vector3(-0.15, 0.0, 0.0))
	await s.film.hold(2.4)
	await talk([
		["kumar", "My kiln is cold. It has been cold since that night.", "sad", "near"],
		["ravi", "The rice does not wait for anybody.", "plain", "near"],
		["crier", "I would have to call it out. No. Not that word. Not with this voice.", "low", "near"],
		["granny", "I have waited on that shore until the morning. Once is enough.", "sad", "near"]])
	s.film.look(s.area.to_global(Vector3(-4.6, 5.4, 9.6)), s.area.to_global(Vector3(0.4, 3.4, -1.0)), 50.0, 0.0, Vector3(0.0, 0.08, 0.10))
	for who: String in ["kumar", "ravi", "crier", "aunty", "granny", "uncle", "meera", "boy"]:
		var out: Vector3 = s.p(who).position - Vector3(0, 0, -4.0)
		s.bring(who, out.x * 3.4, out.z * 1.7 + 5.0, out)
		await wait(0.45)
	await s.film.hold(1.8)
	await talk([
		["anu", "But why do they all go?", "sad", "near"],
		["keeper", "Because it hurts less not to ask.", "low", "near"]])
	if await choose(["I will ask again.", "Can it still be lit?"]) == 0:
		await talk([["keeper", "Will you? You have walked eleven days with somebody else's lamp. Perhaps you will.", "wonder", "near"]])
	else:
		await talk([["keeper", "A lamp can always be lit. It is the hands that grow cold.", "tender", "near"]])
	await talk([
		["keeper", "Behind me, at the foot of the tree, stand nine small lamps. They have been dark for seven years.", "plain", "over"],
		["keeper", "One is for whoever comes from far away. The other eight belong to those who carried that night.", "plain", "near"],
		["keeper", "Set yours down there. Let us see what it does.", "low", "over"]])
	await over()
	s.let_go(["ravi", "meera", "kumar", "granny", "crier", "aunty", "uncle", "boy"])
	s.shell.show_the_village()
	s.title()
	await s.touch("Set the leaf lamp down at the foot of the great tree, beside the Keeper.", s.area.get_node("Welcome/Garland/TheTree"), "Set the lamp down", 0.9, 3.0)
	one().set_movement_locked(true)
	s.film.face(s.area.to_global(TREE))
	one().act(&"offer")
	await wait(1.7)
	s.hands.let_go()
	s._laid.visible = true
	s._laid.position = s.garland.flames[4].position + Vector3(0.36, -0.02, 0.10)
	await wait(0.6)
	s.music.play("", 1.0)
	await s.lamp(1, "The first of nine")
	s.put_one_at(Vector2(0.4, -0.9), Vector3(0.2, 0, -3.0))
	s.film._with = "keeper"
	await talk([
		["keeper", "One.", "wonder", "near"],
		["keeper", "The other eight you cannot light. Only they can. And do not tell them to.", "plain", "over"],
		["keeper", "Ask them what they miss.", "tender", "near"],
		["anu", "Ask Malli first! She cries when she thinks that nobody looks.", "low", "near"]])
	await over()
	keeper.stays = false
	s.release(s.p("anu"))

func _they_come() -> void:
	for who: String in ROUND:
		if who != "malli":
			var to: Vector2 = ROUND[who]
			story.put(who, to.x, to.y, Vector3(0.6 - to.x, 0, -4.5 - to.y))
	await wait(0.4)

# ------------------------------------------------------------------ 4
func _flowers() -> void:
	var s := story
	var g := s.garland
	s.title()
	s.music.play("warm", 4.0)
	if g.step != "carrying":
		await s.meet("malli", "Go to Malli at the flower shop. She sits there alone.")
		s.music.play("quiet", 2.0)
		await talk([
			["malli", "So. They all went home again.", "sad"],
			["malli", "I am no better. I sat here and tied flowers, and I said nothing.", "sad"]])
		if await choose(["What do you miss?", "Who is that garland for?"]) == 0:
			await talk([["malli", "What do I miss? That is not a small question, child.", "low"]])
		else:
			await talk([["malli", "For the great tree. That is what I tell them.", "low"]])
		await talk([
			["malli", "Every day I tie one garland too many. It is not for the tree.", "low"],
			["malli", "There was a girl on the other side. We both sold flowers, she over there and I here.", "tender"],
			["malli", "When the river was small, we threw them across to each other. She could throw! I never could.", "amused"],
			["malli", "Bring me five flowers. Any five. Today we tie it together, you and I.", "plain"]])
		await over()
		s.music.play("warm", 3.0)
		var base := g.flowers_in_the_bag()
		var had := func() -> int: return clampi(g.flowers_in_the_bag() - base, 0, 5)
		var flower := func() -> Vector3:
			var next: BlockoutGather = s.shell.tasks._nearest_flower()
			return next.global_position if next != null else Vector3.INF
		s.goal("Pick five flowers, of any kind.", flower, "Go close to this one. Touch the hand at the right.", 3.0)
		var last := 0
		while int(had.call()) < 5:
			await wait(0.2)
			if int(had.call()) != last:
				last = had.call()
				s.says_now("Pick five flowers, of any kind. You have %d of 5." % last)
				s.there = "You have %d of 5. Go close to this one." % last
		await s.meet("malli", "You have five flowers. Take them to Malli.", "Give flowers")
		await talk([["malli", "Good ones! Now watch my hands. No, do not watch. Do it.", "amused"]])
		await over()
		var tying := VillageTyingWork.new()
		add_child(tying)
		g.kind = await tying.ties(s)
		g._tie_from_the_bag()
		tying.queue_free()
		s.film.begin("malli")
		await talk([
			["malli", "Look at that. Your knots are terrible. It will hold for ever.", "amused"],
			["malli", "Take it to the tree. And when you lay it down, tell it… no. Tell it nothing. It knows.", "tender"]])
		await over()
		g._go_to("carrying")
		one().hold_garland(g.carried[BlockoutGarland.KINDS.find(g.kind)])
	var hung := [false]
	g.hung.connect(func() -> void: hung[0] = true, CONNECT_ONE_SHOT)
	s.goal("Carry the garland to the great tree, and lay it down at its foot.", g.tree, "Go to the foot of the tree. Touch the hand at the right.")
	await until(func() -> bool: return hung[0])
	s.quiet()
	await wait(1.4)
	s.film.begin("")
	var lap := s.film.face_of("malli")
	var front := (s.today.malli.talk.global_position - at("malli"))
	front.y = 0.0
	front = front.normalized()
	s.film.look(lap + front * 2.1 + front.cross(Vector3.UP) * 0.8 + Vector3.UP * 0.1, lap - Vector3.UP * 0.2, 32.0)
	await s.film.hold(1.2)
	await talk([["malli", "This one is for you, over there. Catch it.", "tender", "stay"]])
	s.dress(2)
	await s.lamp(2, "Malli's lamp burns again")
	await s.show(Vector3(12.4, 3.3, 21.0), Vector3(11.9, 3.4, 27.5), 3.2, Vector3(0.0, 0.0, 0.15))
	await over()
	await wait(1.0)

# ------------------------------------------------------------------ 5
func _roof() -> void:
	var s := story
	s.goal("Walk about a little. The evening comes.", null)
	s.day.glide_to(17.3, 5.0)
	await wait(5.0)
	await until(func() -> bool: return not s.festival.is_busy())
	await s.comes("anu")
	await s.before("anu")
	await talk([
		["anu", "There you are! Mother asks where you sleep tonight. I said: nowhere. She said that is no place.", "amused"],
		["anu", "There is a house in the rice. Nobody lives in it. Come, I show you!", "call"]])
	await over()
	s.title()
	s.music.play("warm", 3.0)
	s.day.glide_to(18.5, 60.0)
	await s.lead("anu", "Go with Anu to the empty house in the rice.", _to_the_house(), [
		[0.08, "Granny's sister lived there. She went over the water to marry. On a boat full of flowers!"],
		[0.34, "Granny never talks about it. So I talk about it."],
		[0.55, "I was so small on the last Lamp Night. I remember something warm. And lights. Many."],
		[0.80, "Mother says a house gets sad when nobody snores in it. Do you snore?"]],
		{"pace": 1.9, "waits": 7.0, "calls": ["Are you coming? The frogs are faster!"]})
	await s.before("anu")
	await talk([
		["anu", "Here! The bed stands outside. That is better. You can count the stars until you lose.", "amused"],
		["anu", "Tomorrow I show you who else says no!", "call"]])
	await over()
	s.bring("anu", -14.0, 12.0, Vector3.RIGHT, true)
	s.goal("The day goes. Stay a little.", null)
	s.day.glide_to(19.95, 9.0)
	await wait(9.4)
	s.release(s.p("anu"))
	s.music.play("", 3.0)
	s.film.begin("")
	var lamps := s.today.lamps
	var far := lamps.to_global(lamps.far_place())
	var shore := s.area.to_global(Vector3(22.6, 3.4, 23.2))
	s.film.look(shore, shore + (far - shore).normalized() * 10.0 + Vector3.UP * 0.2, 44.0, 0.0, (far - shore).normalized() * 0.25)
	await talk([["", "The village sleeps. The lake lies there, dark and wide.", "", "stay"]])
	lamps.shows_far = true
	await wait(1.8)
	s.cards.plays(preload("res://assets/village/sounds/lamp.ogg"))
	s.film.look(shore + (far - shore).normalized() * 6.0, far, 26.0, 0.0, (far - shore).normalized() * 0.3)
	await talk([["", "And far out, on the other side, where nobody lives, there is a light.", "", "stay"]])
	await s.film.hold(1.6)
	lamps.shows_far = false
	await s.film.hold(1.6)
	await over()
	await sleeps("Your cot stands in the yard, under the stars. Lie down.")

## From wherever one is: by the red road, and over the small way between the fields.
func _to_the_house() -> Array:
	var here := story.area.to_local(story.p("anu").global_position)
	var way := [Vector2(-10.5, 11.5), Vector2(-18.5, 15.6), Vector2(-28.6, 17.4), Vector2(-31.0, 17.6)]
	if here.z > 14.0 and here.x > 4.0:
		way.push_front(Vector2(5.0, 21.0))
	elif here.z < 4.0:
		way.push_front(Vector2(0.4, 9.4))
	return way

## To the cot, and to the end of this day: the page of it is turned, and it is morning.
func sleeps(words: String) -> void:
	await VillageChapterOne.night(story, words)

static func night(s: VillageStory, words: String) -> void:
	VillageStory.allows = ["sleep"]
	var cot := s.today.night.cot
	var woke := [false]
	s.today.night.woke.connect(func(_day: int) -> void: woke[0] = true, CONNECT_ONE_SHOT)
	s.goal(words, cot, "Go to your cot. Touch the hand at the right.")
	s.today.night.page.turned.connect(s.cards.at_once_dark, CONNECT_ONE_SHOT)
	await s.until(func() -> bool: return s.today.night.is_open())
	s.quiet()
	await s.until(func() -> bool: return woke[0])
	VillageStory.allows = []
