extends VillageMoment
class_name VillageMomentFlame

## When the sun goes down everybody stands round the pattern at the great tree, and it is
## the one who came last to the village who lights the first lamp. From that one the
## next takes its light, both ways round the tree, and then every door in the village.
## The pattern is one's own, if one has drawn at Meera's door today: Anu has made it
## again, as large as she could.

const SLOTS := 12
const DARK := 18.36
const RADIUS := 3.6
## Round the pattern, one place left free in front: one's own.
const ROUND := ["Meera", "Villager7", "Kumar", "Villager5", "Ravi", "Villager", "Villager3", "Villager4", "Villager2", "Villager6", "Anu"]
const I_DREW_YOURS := "Look! It is yours, from this morning! I made it bigger. Much bigger."
const IT_IS_YOURS := "Look! It is yours, the one from our door! I made it bigger. Much bigger."
const COME := "It is getting dark! Come to the tree, they are all waiting for the first lamp!"
const YOU_LIGHT_IT := "Whoever came last lights the first one. It has always been so. Go on."
const ONE_WAS_ENOUGH := "You lit one. Now look. It never needs more than one to begin."
const NOTES := [1.0, 1.125, 1.25, 1.5, 1.6667, 2.0, 2.25, 2.5, 3.0]

var first: VillageSmallThing
var _greeted := false
var _drew := false
var _since := 0.0
var _busy := false
var _note: AudioStreamPlayer

func setup() -> void:
	id = "flame"
	hours = Vector2(17.62, 18.30)
	patience = 170.0
	called = "The first lamp"
	first = festival.area.get_node("Festival/FirstLamp") as VillageSmallThing
	first.set_meta(BlockoutPrompts.STANDS_BACK, -4.0)
	first.is_there = func() -> bool: return state == State.CALLS and not _busy and _since > 4.0
	first.touched.connect(_on_first_touched)
	place = first.position
	_note = AudioStreamPlayer.new()
	_note.stream = preload("res://assets/village/sounds/note.wav")
	_note.volume_db = -9.0
	_note.max_polyphony = 8
	_note.bus = BlockoutTuning.THINGS
	add_child(_note)

static func slot(middle: Vector3, k: float, radius := RADIUS) -> Vector3:
	var a := PI * 0.5 + TAU * k / SLOTS
	return middle + Vector3(cos(a), 0.0, sin(a)) * radius

func middle() -> Vector3:
	var at := festival.finery.big_pattern.position
	return Vector3(at.x, at.y - 0.03, at.z)

## Anu draws it in the afternoon, when nobody looks.
func look(now: float, seconds: float) -> void:
	super(now, seconds)
	var big := festival.finery.big_pattern
	if not big.visible and now > 16.2 and now < 21.9 and not festival.finery.is_seen(big.global_position):
		_draw_it()

func _draw_it() -> void:
	var big := festival.finery.big_pattern
	big.visible = true
	festival.finery.middle.visible = true
	var mine := VillageDay.kept_picture(VillagePattern.FILE) if festival.day.has_done("pattern") or VillageStory.on else null
	_drew = mine != null
	var paint := big.material_override as ShaderMaterial
	if mine != null:
		mine.convert(Image.FORMAT_RG8)
		paint.set_shader_parameter("powder", ImageTexture.create_from_image(mine))
	else:
		paint.set_shader_parameter("powder", preload("res://assets/village/textures/ready_pattern.png"))
	paint.set_shader_parameter("worn", 0.0)

func _call() -> void:
	_greeted = false
	_since = 0.0
	_busy = false
	if not festival.finery.big_pattern.visible:
		_draw_it()
	_gather()

func _gather() -> void:
	var m := middle()
	for i in ROUND.size():
		var p := festival.person(ROUND[i])
		if not p.taken and not festival.is_with_one(p):
			var at := slot(m, i + 1.0)
			bring(p, at, m - at)

func _while_calling(seconds: float) -> void:
	_since += seconds
	_gather()
	var anu := festival.person("Anu")
	if not _greeted and one_is_near(9.0) and not festival.is_busy():
		_greeted = true
		if _drew and anu.has_come():
			await wait(festival.says(anu, "Anu", I_DREW_YOURS if not VillageStory.on else IT_IS_YOURS) + 0.5)
		if state == State.CALLS:
			festival.says(festival.person("Meera"), "Meera", YOU_LIGHT_IT)
	elif not _greeted and not has_messenger() and _message.is_empty() and _since > 50.0 and not one_is_near(20.0) and not festival.is_busy() and festival.day.once("come_to_the_tree"):
		send(anu, "Anu", COME)

func _was_told() -> void:                                # and back to her place in the round
	var anu := _messenger
	_messenger = null
	var at := slot(middle(), ROUND.size())
	anu.be_at(at, middle() - at)

func _on_first_touched() -> void:
	_busy = true
	begin()
	var player := festival.player
	player.set_movement_locked(true)
	festival.day.glide_to(DARK, 11.0)                    # and with the lamps the evening comes
	var spot := festival.area.to_global(first.position + Vector3(0.0, 0.0, 0.62))
	spot.y = player.global_position.y
	if player.global_position.distance_to(spot) < 1.6:
		create_tween().tween_property(player, "global_position", spot, 0.45).set_trans(Tween.TRANS_SINE)
	var way := festival.area.to_global(middle()) - spot
	player._facing_angle = atan2(-way.x, -way.z)
	player.act(&"offer")
	await wait(1.75)
	festival.finery.rim.light(0)
	_play(0)
	await wait(1.65)
	player.set_movement_locked(false)
	await _it_goes_round()
	festival.day.did(id)
	await wait(0.8)
	if state == State.GOES_ON:
		festival.today.elder.says_to_all(ONE_WAS_ENOUGH)
		await wait(4.5)
	end()

func _play(k: int) -> void:
	_note.pitch_scale = NOTES[k % NOTES.size()]
	_note.play()

## From lamp to lamp both ways round the tree; then the pattern; then every door.
func _it_goes_round() -> void:
	var f := festival.finery
	for k in range(1, f.rim.how_many(), 2):
		f.rim.light(k)
		if k + 1 < f.rim.how_many():
			f.rim.light(k + 1)
		if k % 4 == 1:
			_play(int(k / 4.0))
		await wait(0.16)
	for i in f.middle.how_many():
		f.middle.light(f.middle.how_many() - 1 - i)
		await wait(0.09)
	_play(5)
	for p: VillagePerson in festival.people():
		if p.taken and p.has_come():
			_cheers(p)
	festival.player.act(&"cheer")
	for i in range(0, f.doors.how_many(), 2):
		if i != f.door_of("player_house"):               # one's own waits for the light from the lake
			f.doors.light(i)
			f.doors.light(i + 1)
		await wait(0.2)

func _cheers(p: VillagePerson) -> void:
	await wait(randf_range(0.0, 0.7))
	p.act(&"cheer", 1.7)

func _without_one() -> void:
	_let_the_messenger_go()
	festival.day.glide_to(DARK, 11.0)
	festival.finery.rim.light(0)
	await _it_goes_round()
	if not VillageCalendar.holds(festival.day.number, "dance"):
		for n: String in ROUND:
			let_go(festival.person(n))

func _tidy() -> void:
	_drew = false
	_busy = false
	_greeted = false
