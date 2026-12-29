extends VillageMoment
class_name VillageMomentSeek

## Hide and seek. The three children come to wherever one is and ask; one covers one's
## eyes and counts to ten, and they are gone. They cannot keep quiet, though: whoever
## walks away from them hears "Cold!", whoever comes near "Warm!". Nobody loses. If one
## of them is not found, they come out themselves and are very proud.

const ASKS := "Will you play with us? You count to ten, and we hide!"
const READY := "Close your eyes! No looking! No looking with one eye!"
## [node, called]
const CHILDREN := [["Anu", "Anu"], ["Villager6", "The boy"], ["Villager7", "The little girl"]]
const NUMBERS := ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
const COLD := "Cold! You are very cold!"
const WARM := "Warm! You are very warm!"
const HERE_I_AM := ["You looked with one eye! I saw it!", "I was a stone. How did you see me?", "My foot was out. It is always my foot."]
const WE_WON := "We won! We won! You walked past me two times!"
const AGAIN := "Again tomorrow! I know a better place now. I will not tell you."
const NEAREST := 9.0
const FARTHEST := 36.0
## When there is nothing nearer to hide behind.
const FAR_OFF := 58.0
const APART := 6.5
const FOUND_WITHIN := 2.7
const WARM_WITHIN := 10.0
const CALLS_EVERY := 11.0
const GIVES_UP_AFTER := 210.0

var _ask: VillageSmallThing
var _found_it: Array[VillageSmallThing] = []
var _veil: CanvasLayer
var _dark: ColorRect
var _number: Label
var _hidden := {}
var _follows: Array[VillagePerson] = []
var _asked := false
var _since := 0.0
var _call_owed := 0.0
var _turn := 0
var _counting := false
var _was_warm := false
var _note: AudioStreamPlayer

func setup() -> void:
	id = "seek"
	hours = Vector2(13.95, 16.2)
	called = "Hide and seek"
	_ask = VillageSmallThing.make("Count to ten", 3.4, 1.6)
	festival.area.add_child(_ask)
	_ask.is_there = func() -> bool: return state == State.CALLS and _asked and not _counting
	_ask.touched.connect(begin)
	for c: Array in CHILDREN:
		var t := VillageSmallThing.make("Found you!", FOUND_WITHIN, 1.45)
		festival.area.add_child(t)
		t.is_there = func() -> bool: return state == State.GOES_ON and _hidden.has(c[0]) and not _counting
		t.touched.connect(_on_found.bind(str(c[0]), str(c[1])))
		_found_it.append(t)
	_note = AudioStreamPlayer.new()
	_note.stream = preload("res://assets/village/sounds/note.wav")
	_note.volume_db = -10.0
	_note.bus = BlockoutTuning.THINGS
	add_child(_note)
	_make_the_veil()

func _make_the_veil() -> void:
	_veil = CanvasLayer.new()
	_veil.layer = 8
	_veil.visible = false
	add_child(_veil)
	_dark = ColorRect.new()                              # the light through closed fingers
	_dark.color = Color(0.17, 0.055, 0.03, 0.0)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.add_child(_dark)
	_number = Label.new()
	_number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	VillageSkin.words(_number, 92, VillageSkin.CREAM)
	_veil.add_child(_number)

func _kids() -> Array:
	return CHILDREN.map(func(c: Array) -> VillagePerson: return festival.person(c[0]))

func _call() -> void:
	_asked = false
	_since = 0.0

func _while_calling(seconds: float) -> void:
	_since += seconds
	if _asked:
		var anu := festival.person("Anu")
		_ask.position = anu.position
		place = anu.position
		_stay_round_one()
		if _since > 75.0:                                # not now? then they play by themselves
			_asked = false
			state = State.OVER
			_all_go()
		return
	if has_messenger() or not _message.is_empty() or festival.is_busy() or _since < 3.0:
		return
	var kids := _kids()
	if kids.any(func(p: VillagePerson) -> bool: return p.taken or festival.is_with_one(p)) or _good_places(festival.player.global_position, FARTHEST if _since < 45.0 else FAR_OFF).size() < 3:
		return
	send(kids[0], "Anu", ASKS)
	for i: int in [1, 2]:
		bring(kids[i], _beside(i), Vector3.BACK, 17.0)

func _beside(i: int) -> Vector3:
	var one := festival.area.to_local(festival.player.global_position)
	var out := festival.person("Anu").position - one
	out.y = 0.0
	out = out.normalized() if out.length() > 0.1 else Vector3.BACK
	return one + out.rotated(Vector3.UP, 0.75 if i == 1 else -0.75) * 3.0

func _messenger_goes(seconds: float) -> void:
	super(seconds)
	if has_messenger():
		_stay_round_one()

func _stay_round_one() -> void:
	var kids := _kids()
	var one := festival.area.to_local(festival.player.global_position)
	for i in 3:
		if (i > 0 or _asked) and VillageFestival.flat(kids[i].position, one) > (4.2 if i > 0 else 3.4):
			kids[i].be_at(_beside(i) if i > 0 else one + (kids[0].position - one).normalized() * 2.4, one - kids[i].position)

func _let_the_messenger_go() -> void:
	var had := has_messenger()
	super()
	if had and state == State.CALLS and not _asked:      # did not find one: another try, later
		_since = -60.0
		_all_go()

func _was_told() -> void:
	_messenger = null
	_asked = true
	_since = 0.0

# ------------------------------------------------------------------ one counts, they run
## Places round here where a child is not seen from where one stands.
func _good_places(from: Vector3, farthest := FARTHEST) -> Array:
	var space := festival.area.get_world_3d().direct_space_state
	var map := festival.area.get_world_3d().navigation_map
	var all := []
	for h in festival.finery.hides:
		var at := festival.area.to_global(h)
		var far := VillageFestival.flat(at, from)
		if far < NEAREST or far > farthest:
			continue
		var on := NavigationServer3D.map_get_closest_point(map, at)
		if VillageFestival.flat(on, at) > 1.0 or absf(on.y - at.y) > 1.2:
			continue
		var see := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.5, on + Vector3.UP * 0.55, PhysicsLayers.WORLD)
		if space.intersect_ray(see).is_empty():
			continue
		var way := NavigationServer3D.map_get_path(map, from, on, true)
		if way.is_empty() or way[-1].distance_to(on) > 1.2:
			continue
		var long := 0.0
		for i in way.size() - 1:
			long += way[i].distance_to(way[i + 1])
		if long < farthest * 1.6:
			all.append(festival.area.to_local(on))
	return all

func _choose_three() -> Array:
	var all := _good_places(festival.player.global_position)
	if all.size() < 3:
		all = _good_places(festival.player.global_position, FAR_OFF)
	all.shuffle()
	var three := []
	for near: float in [APART, 2.5, 0.0]:
		for at: Vector3 in all:
			if three.size() < 3 and not three.has(at) and three.all(func(o: Vector3) -> bool: return VillageFestival.flat(o, at) > near):
				three.append(at)
	return three

func _begin() -> void:
	_counting = true
	var player := festival.player
	var kids := _kids()
	festival.says(kids[0], "Anu", READY)
	player.set_movement_locked(true)
	player.pose(&"count")
	await wait(1.6)
	for p: VillagePerson in kids:                        # off they run
		p.in_a_hurry = true
		p.be_at(p.position + (p.position - festival.area.to_local(player.global_position)).normalized() * 8.0, Vector3.BACK)
	_veil.visible = true
	_number.text = ""
	create_tween().tween_property(_dark, "color:a", 0.985, 0.8)
	await wait(0.9)
	var three := _choose_three()
	for i in NUMBERS.size():
		_number.text = NUMBERS[i]
		_number.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(_number, "modulate:a", 1.0, 0.12)
		t.tween_property(_number, "modulate:a", 0.0, 0.62).set_delay(0.12)
		_note.pitch_scale = 0.75 + 0.05 * i
		_note.play()
		if i == 4:
			_put_them_there(three)
		await wait(0.9 if i < 9 else 0.8)
	player.pose(&"")
	_number.text = ""
	var up := create_tween()
	up.tween_property(_dark, "color:a", 0.0, 0.9)
	up.tween_callback(_veil.hide)
	player.set_movement_locked(false)
	_counting = false
	_since = 0.0
	_call_owed = CALLS_EVERY - 5.0
	_was_warm = false
	festival.hears("Now find all three of them. They cannot keep quiet for long.")

func _put_them_there(three: Array) -> void:
	_hidden.clear()
	_follows.clear()
	for i in 3:
		var p := festival.person(CHILDREN[i][0])
		if i >= three.size():
			_follows.append(p)
			continue
		var from := festival.area.to_local(festival.player.global_position) - (three[i] as Vector3)
		p.stands_as = &"hide"
		p.put_at(three[i], from)
		p.in_a_hurry = false
		_hidden[CHILDREN[i][0]] = true
		_found_it[i].position = three[i]

func _nearest() -> Array:
	var best := []
	for c: Array in CHILDREN:
		if _hidden.has(c[0]):
			var far := VillageFestival.flat(festival.person(c[0]).global_position, festival.player.global_position)
			if best.is_empty() or far < float(best[1]):
				best = [c, far]
	return best

func _go_on(seconds: float) -> void:
	if _counting:
		return
	_since += seconds
	_call_owed += seconds
	var one := festival.area.to_local(festival.player.global_position)
	for k in _follows.size():                            # those already found run along
		var p := _follows[k]
		if p._act_left <= 0.0 and VillageFestival.flat(p.position, one) > 3.8:
			var from := (p.position - one).normalized()
			p.in_a_hurry = true
			p.be_at(one + from * (2.1 + 0.6 * k), -from)
	var near := _nearest()
	if near.is_empty():
		return
	var warm := float(near[1]) < WARM_WITHIN
	place = festival.person(near[0][0]).position + Vector3(4.0 * sin(_turn), 0, 4.0 * cos(_turn))
	if _call_owed > CALLS_EVERY or warm != _was_warm and _call_owed > 3.0:
		_call_owed = 0.0
		_was_warm = warm
		_turn += 1
		var who: Array = near[0] if warm else CHILDREN.filter(func(c: Array) -> bool: return _hidden.has(c[0]))[_turn % _hidden.size()]
		festival.says(festival.person(who[0]), who[1], WARM if warm else COLD)
	if _since > GIVES_UP_AFTER:
		for c: Array in CHILDREN:
			if _hidden.has(c[0]):
				_comes_out(c[0])
		festival.says(festival.person(near[0][0]), near[0][1], WE_WON)
		_that_was_it(false)

func _comes_out(who: String) -> void:
	_hidden.erase(who)
	var p := festival.person(who)
	p.stands_as = &""
	p.act(&"cheer", 1.7)
	_follows.append(p)

func _on_found(who: String, called_: String) -> void:
	if not _hidden.has(who):
		return
	_comes_out(who)
	festival.player.act(&"cheer")
	_note.pitch_scale = [1.0, 1.25, 1.5][clampi(2 - _hidden.size(), 0, 2)]
	_note.play()
	_call_owed = 2.0
	await wait(0.5)
	var takes := festival.says(festival.person(who), called_, HERE_I_AM[CHILDREN.find_custom(func(c: Array) -> bool: return c[0] == who)])
	if _hidden.is_empty():
		await wait(takes + 0.6)
		_that_was_it(true)

func _that_was_it(all_found: bool) -> void:
	if state != State.GOES_ON:
		return
	for p: VillagePerson in _kids():
		p.act(&"cheer", 1.7)
	if all_found:
		festival.player.act(&"cheer")
	end()
	await wait(1.9 if all_found else 4.0)
	festival.says(festival.person("Anu"), "Anu", AGAIN)
	await wait(3.4)
	_all_go()

func _all_go() -> void:
	_hidden.clear()
	_follows.clear()
	for p: VillagePerson in _kids():
		let_go(p)

func _without_one() -> void:
	_let_the_messenger_go()
	_asked = false
	_all_go()

func _tidy() -> void:
	_counting = false
	_asked = false
	if not _hidden.is_empty() or not _follows.is_empty():
		festival.player.pose(&"")
		_all_go()
	if _veil != null:
		_veil.visible = false
