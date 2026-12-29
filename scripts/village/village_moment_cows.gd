extends VillageMoment
class_name VillageMomentCows

## Dressing a cow: one of the boys stands before her with everything ready, but he is a
## little afraid of the horns. Flowers for the brow, ribbons for the horns, bells for
## the feet; each of them she tries out with a shake. Whoever does not come finds her
## dressed at noon all the same.

const STEPS := [["Put the flowers on her", "Now the horns. She only moves them when I do it."], ["Tie the ribbons on her horns", "And the bells. Then everybody hears her before they see her."], ["Tie the bells", "Look at her. She knows. They always know."]]
const ASKS := "Come to the cows! Gauri has no flowers yet, and she will not hold still for me."
const INVITES := "Will you help me? I hold the flowers, and you hold the cow."

var cow: VillageCow
var boy: VillagePerson
var _thing: VillageSmallThing
var _step := 0
var _worn: Array[Node3D] = []
var _invited := false
var _busy := false
var _waits_so_long := 0.0

func setup() -> void:
	id = "cows"
	hours = Vector2(7.2, 11.6)
	called = "Dressing the cow"
	boy = festival.person("Villager6")
	cow = festival.area.get_node("Goshala").find_child("Gauri", true, false) as VillageCow
	place = festival.area.to_local(cow.global_transform * Vector3(0.0, 0.0, 2.35))
	_thing = VillageSmallThing.make(STEPS[0][0], 1.6, 1.75)
	festival.area.add_child(_thing)
	_thing.is_there = func() -> bool: return is_on() and not _busy and _step < STEPS.size()
	_thing.touched.connect(_on_touched)
	_make_what_she_wears()

func _make_what_she_wears() -> void:
	var skeleton := cow.find_child("Skeleton3D", true, false) as Skeleton3D
	var hang := func(bone: String, mesh: Mesh, at: Vector3, turn: Basis, size: float) -> Node3D:
		var on := BoneAttachment3D.new()
		on.bone_name = bone
		skeleton.add_child(on)
		var m := MeshInstance3D.new()
		m.mesh = mesh
		on.add_child(m)
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone)).orthonormalized()
		m.transform = rest.affine_inverse() * Transform3D(turn.scaled(Vector3.ONE * size), at)
		m.visible = false
		return m
	_worn = [hang.call("head", preload("res://assets/village/blockout/cow_flowers.res"), Vector3(0, 1.485, 1.055), Basis(Vector3.RIGHT, 0.55), 0.95)]
	for s: float in [1.0, -1.0]:
		_worn.append(hang.call("horn_l" if s > 0.0 else "horn_r", preload("res://assets/village/blockout/horn_rings.res"), Vector3(s * 0.146, 1.655, 1.006), Basis(Vector3.BACK, -s * 0.22), 1.0))
	for q: Array in [["fore_3_l", Vector3(0.14, 0.17, 0.51)], ["fore_3_r", Vector3(-0.14, 0.17, 0.51)], ["hind_4_l", Vector3(0.15, 0.17, -0.61)], ["hind_4_r", Vector3(-0.15, 0.17, -0.61)]]:
		_worn.append(hang.call(q[0], preload("res://assets/village/blockout/anklet.res"), q[1], Basis(), 1.0))

func _wear(step: int) -> void:
	for i: int in [[0], [1, 2], [3, 4, 5, 6]][step]:
		var m := _worn[i]
		var full := m.scale
		m.scale = full * 0.05
		m.visible = true
		create_tween().tween_property(m, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _call() -> void:
	place = festival.area.to_local(NavigationServer3D.map_get_closest_point(festival.area.get_world_3d().navigation_map, cow.global_transform * Vector3(0.0, 0.0, 2.35)))
	_step = 0
	_invited = false
	_thing.global_position = cow.global_transform * Vector3(0.0, 0.35, 1.55)
	VillagePrompts.offer(_thing, STEPS[0][0], 1.75)
	_waits_so_long = 0.0
	_waits_there()

func _waits_there() -> void:
	boy.taken = true
	boy.be_at(place + (cow.global_basis.x.normalized() * 1.1), cow.global_position - boy.global_position)

func look(now: float, seconds: float) -> void:
	super(now, seconds)
	cow.is_waiting_for_finery = is_on() and _step < STEPS.size()

func _while_calling(_seconds: float) -> void:
	_waits_so_long += _seconds
	if not _invited and not has_messenger() and _waits_so_long > 70.0 and not one_is_near(20.0) and not festival.is_busy():
		_invited = true                                  # he comes and asks, wherever one is
		send(boy, "The boy", ASKS)
	if not _invited and boy.has_come() and one_is_near(6.5) and not festival.is_busy():
		_invited = true
		boy.act(&"greet", 2.4)
		await wait(0.9)
		festival.says(boy, "The boy", INVITES)

func _was_told() -> void:
	_messenger = null
	_waits_there()

func _on_touched() -> void:
	if state == State.CALLS:
		_waits_so_long = 0.0
		begin()
	_busy = true
	var player := festival.player
	player.set_movement_locked(true)
	var to := cow.global_position - player.global_position
	player._facing_angle = atan2(-to.x, -to.z)
	player.act(&"offer" if _step == 2 else &"greet")
	await wait(1.6 if _step == 2 else 1.0)
	_wear(_step)
	cow.enjoy()
	await wait(1.7 if _step == 2 else 1.1)
	player.set_movement_locked(false)
	var words: String = STEPS[_step][1]
	_step += 1
	if _step < STEPS.size():
		VillagePrompts.offer(_thing, STEPS[_step][0], 1.75)
		_busy = false
		festival.says(boy, "The boy", words)
		return
	_busy = false
	await wait(festival.says(boy, "The boy", words) + 0.5)
	end()
	_let_him_go()

func _let_him_go() -> void:
	boy.taken = false
	boy.be_at(Vector3.INF)

func has_one() -> bool:
	return state == State.GOES_ON and one_is_near(8.0)

## One went off in the middle of it: he does the rest himself.
func _go_on(seconds: float) -> void:
	_waits_so_long = 0.0 if one_is_near(16.0) else _waits_so_long + seconds
	if _waits_so_long > 45.0 and not _busy:
		end(_step > 0)
		_without_one()

func holds_time(_now: float) -> bool:
	return false

func _without_one() -> void:
	for m in _worn:
		m.visible = true
	_let_him_go()

func _tidy() -> void:
	_step = 0
	for m in _worn:
		m.visible = false
	boy.taken = false
