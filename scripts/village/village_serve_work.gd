extends VillageCloseWork
class_name VillageServeWork

## Serving: hold a finger on the screen and the rice comes; let go when they say so. One
## old stomach wants little, a crier who has shouted since dawn wants more. Nobody is
## served wrongly: too little, and they ask; too much, and they laugh.

signal finished

const FLOWS := 0.42
const SMALL := 0.30

var row: VillageServeRow
## Those who sit there, in the order they are served: [person, called, how much is right,
## what they say first, what they say when it is enough, the mound on their leaf].
var guests: Array = []
var moment: VillageMoment
## The other row is served meanwhile by somebody else.
var next_door: Callable
var _which := 0
var _amount := 0.0
var _pours := false
var _done := false
var _busy := false
var _said := false
var _asked := false
var _bowl: MeshInstance3D
var _ladle: MeshInstance3D
var _skeleton: Skeleton3D
var _note: AudioStreamPlayer
var _tone := 0.0
var _bends := false

func setup() -> void:
	name = "ServeWork"
	seat = row
	waits_first = 1.2
	lens = Marker3D.new()
	add_child(lens)
	lens_fov = 44.0
	super()
	_note = AudioStreamPlayer.new()
	_note.stream = preload("res://assets/village/sounds/note.wav")
	_note.volume_db = -9.0
	_note.max_polyphony = 6
	_note.bus = BlockoutTuning.THINGS
	add_child(_note)
	_bowl = MeshInstance3D.new()
	_bowl.mesh = preload("res://assets/village/blockout/serving_bowl.res")
	_ladle = MeshInstance3D.new()
	_ladle.mesh = preload("res://assets/village/blockout/ladle.res")
	for m: MeshInstance3D in [_bowl, _ladle]:
		m.top_level = true
		m.visible = false
		row.add_child(m)
	set_process(false)

func _comes() -> void:
	moment.begin()
	if moment.state != VillageMoment.State.GOES_ON or guests.is_empty():
		_done = true                                     # it was over before one came
		player.stand.call_deferred()
		return
	_which = 0
	_done = false
	_busy = false
	_bends = false
	lens.global_transform = _sees()
	_skeleton = player.get_node(^"Visual/Character").find_child("Skeleton3D", true, false) as Skeleton3D
	_bowl.visible = true
	_ladle.visible = true
	set_process(true)

## Between the two rows, along the leaves: the one who gives, the leaf and the face behind it.
func _sees() -> Transform3D:
	var here := row.get_parent_node_3d().to_global(row._spot(row._at))
	return Transform3D(Basis(), here + Vector3(2.35, 1.62, 0.70)).looking_at(here + Vector3(-0.45, 0.62, -0.72), Vector3.UP)

func _begins() -> void:
	if _tween != null:
		_tween.kill()                                    # the eye goes along the row with one
	say_above("Hold a finger on the screen to give, and let go when they say so.")
	clear_the_row()
	add_button("Step away", player.stand)
	_meet()

func _leaves() -> void:
	_pours = false
	_bowl.visible = false
	_ladle.visible = false
	set_process(false)

func _guest() -> Array:
	return guests[_which]

func _meet() -> void:
	_amount = 0.0
	_said = false
	_asked = false
	var g := _guest()
	if str(g[3]) != "":
		moment.festival.says(g[0], g[1], g[3])

func _on_touched(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT or _done:
		return
	if press.pressed and not _busy and row.has_come():
		_pours = true
		_bends = true
		_character().travel("serve_down")
	elif not press.pressed and _pours:
		_let_go()

func _character() -> AnimationNodeStateMachinePlayback:
	return (player.get_node(^"Visual/Character") as VillageCharacter)._playback

func _let_go() -> void:
	_pours = false
	_bends = false
	_character().travel("serve_up")
	var g := _guest()
	if _amount < float(g[2]) - 0.02:
		if _amount > 0.08 and not _asked:                # a little more?
			_asked = true
			moment.festival.hears("A little more.", g[1])
			(g[0] as VillagePerson).act(&"talk" if (g[0] as VillagePerson).stands_as == &"" else &"eat", 1.0)
		return
	_busy = true
	await get_tree().create_timer(0.75).timeout
	if not _open:
		return
	_note.pitch_scale = [1.0, 1.125, 1.25, 1.5, 1.6667, 2.0][_which % 6]
	_note.play()
	if next_door.is_valid():
		next_door.call(_which)
	_which += 1
	if _which >= guests.size():
		_finish()
		return
	row.go_to(_which)
	await get_tree().create_timer(1.3).timeout
	if _open:
		_busy = false
		_meet()

## The bowl on the left arm, what one gives with in the right hand; `face` looks along -Z.
static func in_hands(skeleton: Skeleton3D, face: Basis, bowl: Node3D, ladle: Node3D) -> void:
	var at := func(bone: String) -> Vector3: return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	var hand: Vector3 = at.call("middle_01_l")
	bowl.global_transform = Transform3D(face, hand.lerp(at.call("lowerarm_l"), 0.30) + Vector3(0, 0.015, 0) - face.z * 0.06)
	ladle.global_transform = Transform3D(face * Basis(Vector3.RIGHT, 0.25) * Basis(Vector3.UP, PI), (at.call("middle_01_r") as Vector3) + Vector3(0, -0.01, 0))

func _process(delta: float) -> void:
	if _open and _eye.current:
		_eye.global_transform = _eye.global_transform.interpolate_with(_sees(), 1.0 - exp(-2.6 * delta))
		_eye.fov = lerpf(_eye.fov, lens_fov, 1.0 - exp(-2.6 * delta))
	if _skeleton != null and is_instance_valid(_skeleton):
		in_hands(_skeleton, player.visual.global_basis.orthonormalized(), _bowl, _ladle)
	if not _pours or _done:
		return
	var g := _guest()
	_amount += FLOWS * delta
	var mound := g[5] as Node3D
	mound.visible = true
	mound.scale = Vector3(0.55 + 0.75 * _amount, 0.35 + 1.05 * _amount, 0.55 + 0.75 * _amount)
	if _amount >= float(g[2]) and not _said:             # enough; they say so
		_said = true
		say_above("")
		moment.festival.says(g[0], g[1], g[4])
	if _amount > float(g[2]) + SMALL:
		_let_go()

func _finish() -> void:
	_done = true
	clear_the_row()
	await get_tree().create_timer(0.8).timeout
	finished.emit()
	if _open:
		player.stand()
