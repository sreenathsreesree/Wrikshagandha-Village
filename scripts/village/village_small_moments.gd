extends Node
class_name VillageSmallMoments

## The village lives between its larger hours, and it lives where one is: whoever passes
## has a word, a wind brings petals, parrots cross. And now and then somebody needs a
## hand, just here: a basket has tipped over, an old lady wants an arm, a pot has to go
## across the village. Whoever only wanders about has a full day too (founder, 28
## December 2026).

## So long nothing has happened (s) before something does.
const QUIET := 48.0
## The same wind, the same wings come again after so long (s).
const AGAIN := 330.0
const HELLO_EVERY := 14.0
const FLUTTER := 15
const HELLO_WITHIN := 5.2
const FAR_OFF := 34.0

## What people say in passing, a line for each day in turn: node -> [called, lines].
const WORDS := {
	"Kumar": ["Kumar", "The clay is good today. Soft as butter.", "Do you hear the wheel at night? No? Then it is only me."],
	"Ravi": ["Ravi", "The egrets were here before me again. One day I will be first.", "Look at that green. I never get used to it, and I hope I never do."],
	"Meera": ["Meera", "Have you eaten? You look like somebody who forgets.", "If you see Anu, tell her the water pot is still empty."],
	"Anu": ["Anu", "I can run to the lake and back before you count to a hundred!", "The dog likes you. He told me."],
	"Villager": ["Aunty", "Walk slowly between the beds. The little ones are just coming up.", "My beans climbed over the fence at night. They want to see the world."],
	"Villager2": ["Uncle", "This field was my father's. Now it is mine. Really it belongs to the frogs.", "The wind has turned. Tomorrow will be a soft day."],
	"Villager3": ["The crier", "I have the loudest voice in the village. The crows are a little offended.", "Today I do not shout. Today I water beans. They like it quiet."],
	"Villager4": ["The neighbour", "The water is so clear that the fish are embarrassed.", "Sit down by the lake some time. It does the talking."],
	"Villager5": ["Granny", "Come closer, my eyes are old. Ah. A good face.", "I planted that neem. Or it planted me. One of the two."],
	"Villager6": ["The boy", "I found a frog. He is my minister.", "If you stand very still, the egrets think you are a tree."],
	"Villager7": ["The little girl", "I am not allowed past the bridge. So I look at it very hard.", "Do you want to see my stone? It is a secret stone."],
}
const OH_NO := "Oh! My mangoes! Catch them, catch them! They think they are children!"
const ALL_BACK := "All five! Now take the yellowest. No, not that one. This one."
const YOUR_ARM := "Lend me your arm, child. Only a little way. It was shorter last year."
const ON_THE_WAY := ["My husband walked here with me every evening. He talked, and I listened to the frogs.", "They say that I am slow. I am not slow. I am looking.", "You walk well. Not in front, not behind. Most people have to learn that."]
const HERE_WE_ARE := "Here we are. Now you have walked with me. That makes you from here."
const MY_STONE := "Do you want to see my stone? It is a secret stone."
const TWO_KNOW := "Now two people know. That is the most I can allow."
const A_STONE := "Grey, round, and a little warm from her hand."
const RIDDLES := [
	["I have one for you! It has a bed and never sleeps. It runs and has no feet. What is it?", ["The dog", "The stream", "Anu"], 1],
	["I have one for you! One mother, a thousand children, and in the evening they all sit in her arms. Who is it?", ["The great tree", "The cow shed", "The well"], 0],
	["I have one for you! The more you take from it, the larger it gets. What is it?", ["A pot of rice", "My patience", "A hole"], 2],
	["I have one for you! It goes round the whole village every day and never leaves its corner. What is it?", ["The crier", "A shadow", "The cart"], 1],
]
const RIGHT := "Yes! Who told you? Nobody ever gets that one."
const WRONG := "No. But I like your answer better than mine."
const CARRY_THIS := "Will you carry this to Meera? Slowly. It has not decided yet to be a pot."
const FROM_KUMAR := "From Kumar? He could have brought it himself. But then you would not have come."

var festival: VillageFestival
var _quiet := 20.0
var _hello_owed := 0.0
var _greeted := {}
var _next := 0
var _now := ""
var _who: VillagePerson
var _step := 0
var _age := 0.0
var _busy := false
var _thing: VillageSmallThing
var _mangoes: Array[VillageSmallThing] = []
var _basket: Node3D
var _goal := Vector3.ZERO
var _whole := 0.0
## How often each mango has run away again, in the story: they think they are children.
var _hops := {}
var _said := 0
var _flutter: MultiMeshInstance3D
var _birds: MultiMeshInstance3D
var _breeze: CPUParticles3D
var _flight := {}
var _bloom: AudioStreamPlayer
var _calls: AudioStreamPlayer3D
var _given := false
var _heard := {}
var _plates: CanvasLayer
var _halves := 0
var _clock := 0.0

## What may happen, in turn; the first of the day is another one each day.
const ALL := ["butterflies", "granny", "petals", "mangoes", "riddle", "parrots", "stone", "errand"]
const AMBIENT := ["butterflies", "petals", "parrots"]

func _ready() -> void:
	_thing = VillageSmallThing.make("", 3.2, 1.9)
	festival.area.add_child(_thing)
	_thing.is_there = _is_something_there
	_thing.touched.connect(_on_touched)
	for i in 5:
		var m := VillageSmallThing.make("Pick up the mango", 1.35, 0.55)
		var shape := MeshInstance3D.new()
		shape.name = "Shape"
		shape.mesh = preload("res://assets/village/blockout/mango.res")
		shape.scale = Vector3.ONE * 1.35
		m.add_child(shape)
		m.visible = false
		festival.area.add_child(m)
		m.is_there = func() -> bool: return _now == "mangoes" and _step == 1 and m.visible
		m.touched.connect(_on_mango.bind(m))
		_mangoes.append(m)
	_basket = MeshInstance3D.new()
	(_basket as MeshInstance3D).mesh = preload("res://assets/village/blockout/basket.res")
	_basket.visible = false
	festival.area.add_child(_basket)
	_flutter = VillageGlow.many(FLUTTER, preload("res://assets/village/blockout/butterfly.res"), true)
	_birds = VillageGlow.many(11, preload("res://assets/village/blockout/parrot.res"), true)
	for f: MultiMeshInstance3D in [_flutter, _birds]:
		festival.area.add_child(f)
	var wings := [Color("ffd24a"), Color("ff9a3c"), Color("fdf6e6"), Color("7fb8ff")]
	for i in FLUTTER:
		_flutter.multimesh.set_instance_color(i, wings[i % 4])
	for i in 11:
		_birds.multimesh.set_instance_color(i, Color.WHITE)
	_breeze = VillageMomentDance.make_petals()
	_breeze.amount = 90
	_breeze.scale_amount_min = 0.9
	_breeze.scale_amount_max = 1.7
	_breeze.lifetime = 7.0
	_breeze.explosiveness = 0.15
	_breeze.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_breeze.emission_box_extents = Vector3(1.2, 1.6, 4.5)
	_breeze.direction = VillageKites.WIND
	_breeze.spread = 9.0
	_breeze.initial_velocity_min = 1.3
	_breeze.initial_velocity_max = 2.3
	_breeze.gravity = Vector3(0.05, -0.16, 0.05)
	_breeze.damping_min = 0.0
	_breeze.damping_max = 0.05
	_breeze.tangential_accel_min = -0.35
	_breeze.tangential_accel_max = 0.35
	_breeze.local_coords = false
	var pinks := Gradient.new()
	pinks.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	pinks.colors = PackedColorArray([Color("f7b3c8"), Color("fde3ea"), Color("f58fb0")])
	_breeze.color_initial_ramp = pinks
	festival.area.add_child(_breeze)
	_bloom = AudioStreamPlayer.new()
	_bloom.stream = preload("res://assets/village/sounds/bloom.wav")
	_bloom.volume_db = -15.0
	_bloom.bus = BlockoutTuning.THINGS
	add_child(_bloom)
	_calls = AudioStreamPlayer3D.new()
	_calls.stream = preload("res://assets/village/sounds/parrots.wav")
	_calls.unit_size = 16.0
	_calls.max_distance = 120.0
	_calls.bus = BlockoutTuning.THINGS
	festival.area.add_child(_calls)
	festival.day.something_was_done.connect(_on_something_done)
	set_process(false)

func _on_something_done(_id: String) -> void:
	_quiet = 0.0

## A question is on the screen, or a hand is held out: nobody else should come just now.
func has_one() -> bool:
	return _plates != null or _busy

func is_on(what: String) -> bool:
	return _now == what

func look(now: float, seconds: float) -> void:
	_quiet = 0.0 if festival.is_busy() else _quiet + seconds
	_clock += seconds
	if _halves == 0 and now > 12.6 or _halves == 1 and now > 15.6:
		_halves += 1                                     # they have something else to say by now
		_greeted.clear()
	_hello_owed += seconds
	if _now != "":
		_age += seconds
		_goes_on(seconds)
		return
	if now < 7.0 or now > 18.5 or VillageStory.on and festival.today.shell.story.film.is_open():
		return
	if _quiet > 4.0 and _hello_owed > HELLO_EVERY and now < 17.4:
		_somebody_says_hello()
	if _quiet > QUIET:
		for k in ALL.size():
			var id: String = ALL[(_next + k) % ALL.size()]
			var fresh := _clock - float(_heard.get(id, -AGAIN)) >= AGAIN if AMBIENT.has(id) else not festival.day.was_told("small_" + id)
			if fresh and _may(id, now):
				festival.day.once("small_" + id)
				_heard[id] = _clock
				_next = (_next + k + 1) % ALL.size()
				_begin(id)
				return

func _is_free(called: String) -> bool:
	var p := festival.person(called)
	return not p.taken and not festival.is_with_one(p) and p.visible and not festival.today.friends.any(func(f: VillageFriend) -> bool: return f.person == p and f.is_waiting())

func _nobody_calls() -> bool:
	return not festival.moments.any(func(m: VillageMoment) -> bool: return m.is_on() and (m.has_one() or m.has_messenger() or not (m is VillageMomentKite or m is VillageMomentCows))) and not festival.crier.is_out()

func _may(id: String, now: float) -> bool:
	if VillageStory.on:                                  # butterflies and parrots come as they like, people when it is their turn
		return id == "butterflies" or id == "parrots"
	if now > 17.2 and not AMBIENT.has(id):               # by then people go to the tree; the wind does not
		return false
	match id:
		"granny":
			return _is_free("Villager5") and _nobody_calls() and now < 16.6 and _where_to().is_finite()
		"mangoes":
			return _is_free("Villager") and _nobody_calls() and _room_for_mangoes().size() >= 5
		"stone":
			return _is_free("Villager7") and _nobody_calls()
		"riddle":
			return _is_free("Villager2") and _nobody_calls()
		"errand":
			return _is_free("Kumar") and _nobody_calls() and not festival.player.hands_are_full() and now < 16.6 and festival.player.garland == null
		"petals", "butterflies":
			return true
		"parrots":
			return now < 11.0 or now > 14.5
	return false

# ------------------------------------------------------------------ a word in passing
func _somebody_says_hello() -> void:
	var one := festival.player.global_position
	for called: String in WORDS:
		var p := festival.person(called)
		if p == null or _greeted.has(called) or p.taken or p.is_sitting() or not p.visible or VillageFestival.flat(p.global_position, one) > HELLO_WITHIN or festival.is_with_one(p) or not _is_free(called):
			continue
		_greeted[called] = true
		_hello_owed = 0.0
		var words: Array = WORDS[called]
		festival.says(p, words[0], words[1 + (festival.day.number + _halves) % (words.size() - 1)])
		return

# ------------------------------------------------------------------ what happens
## It is their turn now (VillageStory).
func for_the_story(id: String) -> void:
	if _now != "":
		_end()
	_begin(id)

func _begin(id: String) -> void:
	_now = id
	_hops.clear()
	_step = 0
	_age = 0.0
	_said = 0
	_busy = false
	_given = false
	match id:
		"butterflies", "parrots":
			_flight = {"from": festival.player.global_position, "way": VillageKites.WIND}
			var lens := get_viewport().get_camera_3d()
			if id == "parrots" and lens != null:         # across what one is looking at, not far up
				var out := -lens.global_basis.z
				out.y = 0.0
				out = out.normalized()
				_flight = {"from": festival.player.global_position + out * 10.5, "way": out.cross(Vector3.UP).rotated(Vector3.UP, randf_range(-0.3, 0.3)) * (1.0 if randf() < 0.5 else -1.0)}
			(_flutter if id == "butterflies" else _birds).multimesh.visible_instance_count = FLUTTER if id == "butterflies" else 11
			if id == "parrots":
				_calls.play()
			else:
				_bloom.play()
			set_process(true)
		"petals":
			_breeze.global_position = festival.player.global_position - VillageKites.WIND * 4.5 + Vector3.UP * 2.2
			_breeze.restart()
			_breeze.emitting = true
			_bloom.play()
		"granny":
			_comes("Villager5")
			_goal = _where_to()
		"mangoes":
			_comes("Villager")
			_basket.visible = true
			_basket.reparent(_who, false)
			_basket.transform = Transform3D(Basis(), Vector3(0.0, 1.62, 0.0))
		"errand":
			_comes("Kumar")
		"stone":
			_comes("Villager7")
		"riddle":
			_comes("Villager2")

func _comes(called: String) -> void:
	_who = festival.person(called)
	_who.taken = true
	_who.in_a_hurry = true
	if VillageFestival.flat(_who.global_position, festival.player.global_position) > FAR_OFF and not VillageStory.on:
		var at := festival.out_of_sight(16.0)
		if at.is_finite():
			_who.put_at(at, Vector3.BACK)

func _here() -> Vector3:
	return festival.area.to_local(festival.player.global_position)

func _to_one(near: float) -> bool:
	var from := _who.position - _here()
	from.y = 0.0
	if from.length() < near + 0.4:
		_who.be_at(_who.position, -from)
		return true
	_who.be_at(_here() + from.normalized() * near, -from)
	return false

func _goes_on(seconds: float) -> void:
	match _now:
		"petals":
			if _age > 8.0:
				_end()
		"butterflies":
			if _age > 26.0:
				_end()
		"parrots":
			if _age > 13.0:
				_end()
		"mangoes":
			_the_mangoes()
		"granny":
			_with_granny(seconds)
		"errand":
			_the_errand()
		"stone":
			_the_stone()
		"riddle":
			_the_riddle()
	if _now != "" and _step == 0 and _who != null and _age > 70.0:
		_end()                                           # did not find one

func _end() -> void:
	_flutter.multimesh.visible_instance_count = 0
	_birds.multimesh.visible_instance_count = 0
	set_process(false)
	for m in _mangoes:
		m.visible = false
	_basket.visible = false
	_take_plates_away()
	if _who != null:
		_who.in_a_hurry = false
		_who.taken = false
		_who.be_at(Vector3.INF)
	_who = null
	_now = ""
	_quiet = 0.0

func new_day() -> void:
	if _thing == null:
		return
	if _now == "errand" and _given:
		festival.player.hold_garland(null)
	_end()
	_greeted.clear()
	_heard.clear()
	_halves = 0
	_quiet = 20.0
	_next = festival.day.number * 2 % ALL.size()

func _is_something_there() -> bool:
	if _busy:
		return false
	return _now in ["granny", "stone"] and _step == 1 or _now == "errand" and _step in [1, 3]

func _on_touched() -> void:
	match _now:
		"granny":
			_step = 2
			_who.in_a_hurry = false
			_whole = maxf(1.0, _way_left())
		"stone":
			_look_at_the_stone()
		"errand":
			if _step == 1:
				_take_the_pot()
			else:
				_give_the_pot()

# ------------------------------------------------------------------ five mangoes
func _room_for_mangoes() -> Array[Vector3]:
	var map := festival.area.get_world_3d().navigation_map
	var one := festival.player.global_position
	var all: Array[Vector3] = []
	for k in 14:
		var at := one + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (2.2 + 0.32 * k)
		var on := NavigationServer3D.map_get_closest_point(map, at)
		if VillageFestival.flat(on, at) < 0.6 and absf(on.y - one.y) < 0.9 and all.all(func(o: Vector3) -> bool: return o.distance_to(on) > 1.5):
			all.append(on)
	return all.slice(0, 5)

func _the_mangoes() -> void:
	if _step == 0 and _to_one(3.6) and not festival.is_busy():
		var spots := _room_for_mangoes()
		if spots.size() < 5:
			return
		_step = 1
		festival.says(_who, "Aunty", OH_NO)
		var from := _who.global_position + Vector3.UP * 1.75
		_basket.reparent(festival.area)
		create_tween().tween_property(_basket, "position", _who.position + _who.basis.z * 0.55 + Vector3(0.25, 0.10, 0), 0.5)
		for i in 5:
			var m := _mangoes[i]
			m.visible = true
			m.global_position = from
			var t := create_tween()
			t.tween_method(func(s: float) -> void:
				m.global_position = from.lerp(spots[i] + Vector3.UP * 0.03, s) + Vector3.UP * (1.1 * sin(PI * s) * (1.0 - s) + 0.16 * absf(sin(TAU * 1.5 * s)) * s * (1.0 - s))
				m.get_node(^"Shape").rotation = Vector3(9.0 * s, 0, 5.0 * s), 0.0, 1.0, 1.5 + 0.14 * i)
	elif _step == 1 and VillageStory.on:
		_they_run()
	elif _step == 1 and (_age > 200.0 or VillageFestival.flat(_who.global_position, festival.player.global_position) > 26.0):
		_end()                                           # she has found them herself

## Whoever comes too near sees them go: the second one once, the last ones twice.
func _they_run() -> void:
	if _age < 2.4:
		return
	for i in 5:
		var m := _mangoes[i]
		if not m.visible or int(_hops.get(i, 0)) >= [0, 1, 1, 2, 2][i] or VillageFestival.flat(m.global_position, festival.player.global_position) > 2.3:
			continue
		_hops[i] = int(_hops.get(i, 0)) + 1
		var out := m.global_position - festival.player.global_position
		out.y = 0.0
		out = (out.normalized() if out.length() > 0.1 else Vector3.BACK).rotated(Vector3.UP, randf_range(-0.7, 0.7))
		var map := festival.area.get_world_3d().navigation_map
		var from := m.global_position
		var to := NavigationServer3D.map_get_closest_point(map, from + out * randf_range(3.6, 5.0)) + Vector3.UP * 0.03
		var t := create_tween()
		t.tween_method(func(s: float) -> void:
			m.global_position = from.lerp(to, 1.0 - pow(1.0 - s, 2.0)) + Vector3.UP * 0.34 * absf(sin(PI * 3.0 * s)) * (1.0 - s)
			m.get_node(^"Shape").rotation = Vector3(14.0 * s, 0, 6.0 * s), 0.0, 1.0, 0.95)

func _on_mango(m: VillageSmallThing) -> void:
	AmbientAudioManager.play_harvest_sound()
	var t := create_tween()
	t.tween_property(m, "global_position", festival.player.global_position + Vector3.UP * 1.1, 0.28)
	t.tween_callback(m.hide)
	await get_tree().create_timer(0.35).timeout
	if _now == "mangoes" and _mangoes.all(func(o: VillageSmallThing) -> bool: return not o.visible):
		_step = 2
		festival.day.did("mangoes")
		_who.act(&"greet", 1.6)
		await get_tree().create_timer(festival.says(_who, "Aunty", ALL_BACK) + 1.0).timeout
		if _now == "mangoes":
			_end()

# ------------------------------------------------------------------ an arm for granny
## Somewhere she might be going: not next door, and not across the whole village.
func _where_to() -> Vector3:
	var map := festival.area.get_world_3d().navigation_map
	var best := Vector3.INF
	var least := INF
	for at: Vector3 in [Vector3(1.5, 2.2, 7.6), Vector3(13.6, 2.2, 25.2), Vector3(17.4, 2.2, -19.6), Vector3(-28.4, 2.2, -20.0), Vector3(19.0, 2.2, 6.0), Vector3(-10.8, 2.2, -33.0)]:
		var long := _long(NavigationServer3D.map_get_path(map, festival.player.global_position, NavigationServer3D.map_get_closest_point(map, festival.area.to_global(at)), true))
		if long > 15.0 and long < 46.0 and absf(long - 24.0) < least:
			least = absf(long - 24.0)
			best = festival.area.to_local(NavigationServer3D.map_get_closest_point(map, festival.area.to_global(at)))
	return best

static func _long(way: PackedVector3Array) -> float:
	var long := 0.0
	for i in way.size() - 1:
		long += way[i].distance_to(way[i + 1])
	return long

func _way_left() -> float:
	var map := festival.area.get_world_3d().navigation_map
	return _long(NavigationServer3D.map_get_path(map, _who.global_position, festival.area.to_global(_goal), true))

func _with_granny(_seconds: float) -> void:
	if _step < 2:
		_thing.position = _who.position
		VillagePrompts.offer(_thing, "Walk with her", 1.9)
	if _step == 0 and _to_one(2.3) and not festival.is_busy():
		_step = 1
		_age = 0.0
		festival.says(_who, "Granny", YOUR_ARM)
	elif _step == 1:
		if _age > 60.0:
			_end()
		elif VillageFestival.flat(_who.global_position, festival.player.global_position) > 7.0:
			_to_one(2.3)
	elif _step == 2:
		var beside := VillageFestival.flat(_who.global_position, festival.player.global_position) < 4.6
		if beside:
			_age = 0.0
			_who.be_at(_goal, Vector3.BACK)
		elif _age > 3.0:                                 # she waits, and looks round for one
			_who.be_at(_who.position, _here() - _who.position)
			if _age > 60.0:
				_end()
			return
		var left := _way_left()
		if _said < ON_THE_WAY.size() and 1.0 - left / _whole > 0.10 + 0.29 * _said:
			festival.says(_who, "Granny", ON_THE_WAY[_said])
			_said += 1
		if VillageFestival.flat(_who.position, _goal) < 0.8 or _who.has_come():
			_step = 3
			_age = 0.0
			festival.day.did("granny")
			_who.act(&"greet", 2.2)
			festival.says(_who, "Granny", HERE_WE_ARE)
	elif _step == 3 and _age > 7.0:
		_end()

# ------------------------------------------------------------------ a secret stone
func _the_stone() -> void:
	_thing.position = _who.position
	if _step == 0 and _to_one(1.9) and not festival.is_busy():
		_step = 1
		_age = 0.0
		VillagePrompts.offer(_thing, "Look at the stone", 1.35)
		festival.says(_who, "The little girl", MY_STONE)
	elif _step == 1 and _age > 45.0:
		_end()

func _look_at_the_stone() -> void:
	_busy = true
	_step = 2
	festival.player.act(&"greet")
	_who.act(&"greet", 1.6)
	festival.hears(A_STONE)
	await get_tree().create_timer(3.4).timeout
	festival.day.did("stone")
	if _now == "stone":
		await get_tree().create_timer(festival.says(_who, "The little girl", TWO_KNOW) + 1.2).timeout
	_busy = false
	if _now == "stone":
		_end()

# ------------------------------------------------------------------ a riddle
func _the_riddle() -> void:
	if _step == 0 and _to_one(2.3) and not festival.is_busy():
		_step = 1
		_age = 0.0
		var r: Array = RIDDLES[festival.day.number % RIDDLES.size()]
		var takes := festival.says(_who, "Uncle", r[0])
		await get_tree().create_timer(takes * 0.8).timeout
		if _now == "riddle" and _step == 1:
			_offer_answers(r)
	elif _step == 1 and (_age > 60.0 or VillageFestival.flat(_who.global_position, festival.player.global_position) > 9.0):
		_end()

func _offer_answers(r: Array) -> void:
	_take_plates_away()
	_plates = CanvasLayer.new()
	_plates.layer = 4
	add_child(_plates)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -150.0
	row.offset_bottom = -62.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 26)
	_plates.add_child(row)
	var asks := Label.new()                              # it stays until it is answered
	asks.text = str(r[0]).trim_prefix("I have one for you! ")
	asks.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	asks.offset_top = -312.0
	asks.offset_bottom = -166.0
	asks.offset_left = 300.0
	asks.offset_right = -300.0
	asks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	asks.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	asks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	asks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	VillageSkin.words(asks, 44)
	asks.add_theme_color_override("font_shadow_color", Color(0.12, 0.06, 0.02, 0.85))
	asks.add_theme_constant_override("shadow_outline_size", 14)
	_plates.add_child(asks)
	festival.today.say.call("", "")
	for i in (r[1] as Array).size():
		var b := Button.new()
		b.name = str(r[1][i]).to_pascal_case()
		b.text = r[1][i]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 84.0
		VillageSkin.words(b, 36)
		for state in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, VillageSkin.plate(84.0, state == "pressed"))
		b.pressed.connect(AmbientAudioManager.play_ui_feedback)
		b.pressed.connect(_on_answered.bind(i == int(r[2])))
		row.add_child(b)

func _take_plates_away() -> void:
	if _plates != null:
		_plates.queue_free()
		_plates = null

func _on_answered(right: bool) -> void:
	if _now != "riddle" or _step != 1:
		return
	_step = 2
	_take_plates_away()
	_who.act(&"cheer" if right else &"greet", 1.6)
	festival.day.did("riddle")
	await get_tree().create_timer(0.7).timeout
	await get_tree().create_timer(festival.says(_who, "Uncle", RIGHT if right else WRONG) + 1.4).timeout
	if _now == "riddle":
		_end()

# ------------------------------------------------------------------ a pot for Meera
func _the_errand() -> void:
	var meera := festival.person("Meera")
	if _step == 0 and _to_one(2.2) and not festival.is_busy():
		_step = 1
		_age = 0.0
		_thing.position = _who.position
		VillagePrompts.offer(_thing, "Take the pot", 1.9)
		festival.says(_who, "Kumar", CARRY_THIS)
	elif _step == 1:
		_thing.position = _who.position
		if _age > 60.0:
			_end()
	elif _step == 2 or _step == 3:
		_thing.position = meera.position
		_step = 3 if VillageFestival.flat(meera.global_position, festival.player.global_position) < 6.0 else 2
		if festival.player.garland == null:              # laid down on the way, whatever for
			_end()
		elif VillageDay.hour() > 19.0:
			festival.player.hold_garland(null)
			_end()
		elif not meera.taken and not festival.is_with_one(meera) and VillageDay.hour() < 11.9:
			meera.be_at(festival.today.friend("pattern").place, festival.today.friend("pattern").looks)

func _take_the_pot() -> void:
	_busy = true
	_who.act(&"greet", 1.0)
	await get_tree().create_timer(0.5).timeout
	festival.player.hold_garland(preload("res://assets/village/blockout/errand_pot.res"))
	_given = true
	_step = 2
	VillagePrompts.offer(_thing, "Give her the pot", 1.9)
	_who.in_a_hurry = false
	_who.taken = false
	_who.be_at(Vector3.INF)
	_who = null
	_busy = false

func _give_the_pot() -> void:
	_busy = true
	var meera := festival.person("Meera")
	festival.player.give()
	await get_tree().create_timer(0.8).timeout
	festival.player.hold_garland(null)
	_given = false
	AmbientAudioManager.play_harvest_sound()
	festival.day.did("errand")
	meera.act(&"greet", 1.2)
	await get_tree().create_timer(0.6).timeout
	await get_tree().create_timer(festival.says(meera, "Meera", FROM_KUMAR) + 0.6).timeout
	_busy = false
	if _now == "errand":
		_end()

## Where one is wanted, for the maps and the dog: [called, where], or nothing.
func what_is_on() -> Array:
	if _now == "errand" and _step >= 2:
		return ["A pot for Meera", festival.person("Meera").position]
	if _now == "granny" and _step == 2:
		return ["With Granny", _goal]
	return []

# ------------------------------------------------------------------ wings
func _process(delta: float) -> void:
	_flight["t"] = float(_flight.get("t", 0.0)) + delta
	var t: float = _flight["t"]
	if _now == "butterflies":
		var here := festival.player.global_position
		var middle: Vector3 = (_flight["from"] as Vector3).lerp(here, 1.0 - exp(-1.6 * delta))
		_flight["from"] = middle
		var away := smoothstep(20.0, 26.0, t) * 9.0 + smoothstep(3.0, 0.0, t) * 7.0
		for i in FLUTTER:
			var a := t * (0.75 + 0.05 * i) * (1.0 if i % 2 == 0 else -1.0) + i * 0.7
			var r := 0.95 + 0.45 * sin(t * 0.7 + i * 1.9) + away
			var at := middle + Vector3(cos(a) * r, 1.35 + 0.55 * sin(t * 1.3 + i * 2.3) + away * 0.4, sin(a) * r)
			var way := Vector3(-sin(a), 0.15 * cos(t * 1.3 + i), cos(a)) * (1.0 if i % 2 == 0 else -1.0)
			_flutter.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(-way, Vector3.UP).scaled(Vector3.ONE * 1.15), festival.area.to_local(at)))
	elif _now == "parrots":
		var way: Vector3 = _flight["way"]
		var side := way.cross(Vector3.UP)
		var lead: Vector3 = (_flight["from"] as Vector3) - way * 42.0 + way * t * 9.0 + Vector3.UP * (5.6 + 0.9 * sin(t * 0.8)) + side * 4.0 * sin(t * 0.5)
		for i in 11:
			var row := (i + 1) / 2
			var at := lead - way * row * 1.9 + side * row * 1.5 * (1.0 if i % 2 == 0 else -1.0) + Vector3(0, 0.5 * sin(t * 1.7 + i * 2.1), 0) + way * 0.5 * sin(t * 1.1 + i * 1.3)
			_birds.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(-way, Vector3.UP).scaled(Vector3.ONE * 1.9), festival.area.to_local(at)))
		_calls.global_position = lead
