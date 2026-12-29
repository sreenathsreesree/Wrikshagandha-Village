extends VillageCloseWork
class_name VillageRiceWork

## Planting it: a touch anywhere bends down, puts a seedling in and plays the next
## note; Ravi answers from his own row. Slow or fast, the song is always right. A
## finger drawn over the screen turns the view, as when sitting anywhere else.

signal finished

## A field song of twelve notes: Sa Ga Pa, Dha Pa Ga, Re Ga Pa, Ga Re Sa'.
const SONG := [1.0, 1.25, 1.5, 1.6667, 1.5, 1.25, 1.125, 1.25, 1.5, 1.6667, 1.875, 2.0]
const TAKES := 1.18
const GOES_IN := 0.46
const ANSWERS := 0.62

var row: VillageRiceRow
var ravi: VillageFriend
var camera: FollowCamera
var _busy := false
var _wants := false
var _drag := 0.0
var _pressed := false
var _note: AudioStreamPlayer
var _hum: AudioStreamPlayer3D
var _splash: AudioStreamPlayer
var _done := false

func setup() -> void:
	name = "RiceWork"
	seat = row
	waits_first = 1.7
	super()
	_note = AudioStreamPlayer.new()
	_note.stream = preload("res://assets/village/sounds/note.wav")
	_note.volume_db = -7.0
	_note.max_polyphony = 6
	_note.bus = BlockoutTuning.THINGS
	add_child(_note)
	_splash = AudioStreamPlayer.new()
	_splash.stream = row.splash
	_splash.volume_db = -15.0
	_splash.max_polyphony = 3
	_splash.bus = BlockoutTuning.THINGS
	add_child(_splash)
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = preload("res://assets/village/sounds/hum.wav")
	_hum.volume_db = -3.0
	_hum.unit_size = 5.0
	_hum.max_polyphony = 3
	_hum.bus = VillageVoice.BUS
	add_child(_hum)

func _comes() -> void:
	_done = false
	_busy = false
	_wants = false
	ravi.begin()
	ravi.person.be_at(_ravis_spot(0), -row.along)

func _ravis_spot(k: int) -> Vector3:
	return row.place_of(k + 1.0, row.strip(), true) - Vector3(0, VillageRiceRow.DEEP, 0)

func _begins() -> void:
	say_above("Touch the water to plant. There is no hurry.")
	clear_the_row()
	add_button("Get up", player.stand)

func _leaves() -> void:
	if not _done:
		ravi.leave()

func _on_touched(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			_drag = 0.0
			_pressed = true
		elif _pressed and _drag < 28.0:
			_wants = true
			_plant()
		if not press.pressed:
			_pressed = false
		return
	var move := event as InputEventMouseMotion
	if move != null and _pressed:
		_drag += move.relative.length()
		if _drag >= 28.0:
			camera.orbit_by(move.relative)

func _plant() -> void:
	if _busy or _done or not _open:
		return
	_wants = false
	_busy = true
	var k := row._now
	player.act(&"plant")
	await get_tree().create_timer(GOES_IN).timeout
	if not _open:
		return
	row.plant(k)
	_note.pitch_scale = SONG[k]
	_note.play()
	_splash.pitch_scale = randf_range(1.25, 1.55)
	_splash.play()
	if VillageChoices.of("vibrate"):
		Input.vibrate_handheld(10)
	_answer(k)
	await get_tree().create_timer(TAKES - GOES_IN).timeout
	if not _open:
		return
	if row.is_full():
		_finish()
		return
	row.step_back()
	if k == 3:
		say_above("")
	_busy = false
	if _wants:
		_plant()

## One row over, a little later, an octave lower.
func _answer(k: int) -> void:
	ravi.person.be_at(_ravis_spot(k), -row.along)
	ravi.person.act(&"plant", 1.45)
	await get_tree().create_timer(ANSWERS).timeout
	if not _open:
		return
	_hum.global_position = ravi.person.global_position + Vector3.UP * 1.3
	_hum.pitch_scale = SONG[k]
	_hum.play()

func _finish() -> void:
	_done = true
	say_above("")
	clear_the_row()
	row.keep()
	ravi.person.be_at(_ravis_spot(VillageRiceRow.MANY - 1), -row.along)
	await get_tree().create_timer(0.9).timeout
	finished.emit()
	await get_tree().create_timer(2.2).timeout
	if _open:
		add_button("Get up", player.stand, true)
