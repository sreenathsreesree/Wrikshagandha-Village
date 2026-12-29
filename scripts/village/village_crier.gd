extends Node
class_name VillageCrier

## On a festival day one of the men goes round with a flat drum and calls out what is
## going to be: wherever one is just then, sooner or later he comes along that way
## (founder, 28 December 2026: whoever roams about shall not miss what goes on). He
## stops at a few steps, drums, says it, and goes on.

const STOPS_AT := 4.6
## Farther off than this he starts out nearer, from where one is not looking.
const TOO_FAR := 30.0
const STARTS_AT := 17.0
const GIVES_UP := 80.0
const ROUNDS := [
	[7.75, "Hear, hear! Tonight is Lamp Night! When it is dark, everybody to the lake!"],
	[11.72, "The food is ready! Under the great tree, everybody! Bring only your hunger!"],
	[17.45, "The sun is going down! To the tree, to the tree! Somebody must light the first lamp!"],
	[18.95, "The Keeper is on his stone! Come and sit! Tonight he tells of the two shores!"],
]

var festival: VillageFestival
var person: VillagePerson
var _round := -1
var _done := 0
var _since := 0.0
var _drum: MeshInstance3D
var _beats: AudioStreamPlayer3D
var _spoke := false

func setup() -> void:
	var skeleton := person.find_child("Skeleton3D", true, false) as Skeleton3D
	var chest := BoneAttachment3D.new()
	chest.bone_name = "spine_02"
	skeleton.add_child(chest)
	_drum = MeshInstance3D.new()
	_drum.mesh = preload("res://assets/village/blockout/drum.res")
	_drum.visible = false
	chest.add_child(_drum)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("spine_02")).orthonormalized()
	_drum.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -0.25), Vector3(0.05, 1.02, 0.170))
	_beats = AudioStreamPlayer3D.new()
	_beats.stream = preload("res://assets/village/sounds/crier_drum.wav")
	_beats.unit_size = 9.0
	_beats.max_distance = 70.0
	_beats.volume_db = 2.0
	_beats.bus = BlockoutTuning.THINGS
	person.add_child(_beats)
	_beats.position.y = 1.0

func is_out() -> bool:
	return _round >= 0

func new_day() -> void:
	_done = 0
	_go_back()

func look(now: float, seconds: float) -> void:
	if _round < 0:
		while _done < ROUNDS.size() and now > float(ROUNDS[_done][0]) + 0.75:
			_done += 1                                   # too late for that one
		if _done == ROUNDS.size() - 1 and now >= float(ROUNDS[_done][0]) and VillageFestival.flat(festival.player.global_position, festival.today.elder.global_position) < 18.0:
			_done += 1                                   # one is there already
		if _done < ROUNDS.size() and now >= float(ROUNDS[_done][0]) and not festival.is_busy():
			_set_out(_done)
		return
	_since += seconds
	if _spoke:
		return
	var one := festival.player.global_position
	var away := VillageFestival.flat(person.global_position, one)
	if away < STOPS_AT + 0.6:
		_speak()
	elif _since > GIVES_UP:
		_go_back()
	else:
		var here := festival.area.to_local(one)
		var from := (person.position - here)
		from.y = 0.0
		person.be_at(here + from.normalized() * STOPS_AT, -from)

func _set_out(which: int) -> void:
	_round = which
	_done = which + 1
	_since = 0.0
	_spoke = false
	person.taken = true
	person.walks_as = &"drum_walk"
	person.stands_as = &"drum"
	person.in_a_hurry = true
	_drum.visible = true
	if person.global_position.distance_to(festival.player.global_position) > TOO_FAR:
		var at := festival.out_of_sight(STARTS_AT)
		if at.is_finite():
			person.put_at(at, Vector3.BACK)
	_beats.play()

func _speak() -> void:
	_spoke = true
	person.be_at(person.position, festival.area.to_local(festival.player.global_position) - person.position)
	await get_tree().create_timer(1.6).timeout
	_beats.stop()
	person.stands_as = &""
	var takes := festival.says(person, "The crier", ROUNDS[_round][1])
	await get_tree().create_timer(takes + 0.6).timeout
	if _round < 0:
		return
	person.stands_as = &"drum"
	_beats.play()
	person.be_at(festival.square + Vector3(4.0 if _round % 2 == 0 else -4.0, 0.6, 9.0), Vector3.FORWARD)      # back to the tree, still drumming
	await get_tree().create_timer(16.0).timeout
	if _spoke:
		_go_back()

func _go_back() -> void:
	if _round < 0:
		return
	_round = -1
	_beats.stop()
	_drum.visible = false
	person.walks_as = &""
	person.stands_as = &""
	person.in_a_hurry = false
	person.taken = false
	person.be_at(Vector3.INF)
