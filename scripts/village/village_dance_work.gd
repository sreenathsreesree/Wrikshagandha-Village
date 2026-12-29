extends VillageCloseWork
class_name VillageDanceWork

## In the ring: a touch is a clap. The view stands a little above, so that the whole
## ring, the pattern with its lamps and the great tree are seen, and turns with a finger.

const ON_THE_BEAT := 0.17
const TUNE := [1.0, 1.125, 1.25, 1.5, 1.6667, 2.0]

var ring: VillageDanceRing
var moment: VillageMomentDance
var _clap: AudioStreamPlayer
var _note: AudioStreamPlayer
var _good := 0
var _drag := 0.0
var _pressed := false
var _yaw := 0.0
var _was_in_it := false

func setup() -> void:
	name = "DanceWork"
	seat = ring
	waits_first = 0.9
	lens = Marker3D.new()
	add_child(lens)
	lens_fov = 52.0
	super()
	_clap = AudioStreamPlayer.new()
	_clap.stream = preload("res://assets/village/sounds/clap.wav")
	_clap.volume_db = -4.0
	_clap.max_polyphony = 4
	_clap.bus = BlockoutTuning.THINGS
	add_child(_clap)
	_note = AudioStreamPlayer.new()
	_note.stream = preload("res://assets/village/sounds/note.wav")
	_note.volume_db = -10.0
	_note.max_polyphony = 6
	_note.bus = BlockoutTuning.THINGS
	add_child(_note)
	set_process(false)

func _comes() -> void:
	moment.begin()
	if moment.state != VillageMoment.State.GOES_ON:      # it was over before one came
		player.stand.call_deferred()
		return
	_good = 0
	_was_in_it = false
	_yaw = 0.0
	lens.global_transform = _sees()

func _begins() -> void:
	if _tween != null:
		_tween.kill()
	_was_in_it = true
	say_above("Touch the screen to clap along. There is no wrong step.")
	clear_the_row()
	add_button("Step out", player.stand)
	set_process(true)

func _leaves() -> void:
	set_process(false)
	if moment.state != VillageMoment.State.NOT_YET and _was_in_it:
		moment.festival.day.did(moment.id)

## Over one's own shoulder and across the ring.
func _sees() -> Transform3D:
	var middle := moment.festival.area.to_global(moment.place)
	var out := (player.global_position - middle)
	out.y = 0.0
	out = (out.normalized() if out.length() > 0.5 else Vector3.BACK).rotated(Vector3.UP, 0.42 + _yaw)
	var from := middle + out * 7.6 + Vector3.UP * 3.0
	return Transform3D(Basis(), from).looking_at(middle + Vector3.UP * 0.75, Vector3.UP)

func _process(delta: float) -> void:
	if _open:
		_eye.global_transform = _eye.global_transform.interpolate_with(_sees(), 1.0 - exp(-2.2 * delta))
		_eye.fov = lerpf(_eye.fov, lens_fov, 1.0 - exp(-2.0 * delta))

func _on_touched(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			_drag = 0.0
			_claps()
		_pressed = press.pressed
		return
	var move := event as InputEventMouseMotion
	if move != null and _pressed:
		_drag += move.relative.length()
		if _drag > 28.0:
			_yaw = wrapf(_yaw - move.relative.x * 0.004, -PI, PI)

func _claps() -> void:
	_clap.pitch_scale = randf_range(0.94, 1.08)
	_clap.play()
	if VillageChoices.of("vibrate"):
		Input.vibrate_handheld(10)
	if moment.off_the_beat() > ON_THE_BEAT:
		return
	_note.pitch_scale = TUNE[_good % TUNE.size()]
	_note.play()
	_good += 1
	if _good == 3:
		say_above("")
	if _good % 2 == 1:
		moment.throw_petals(player.global_position + Vector3.UP * 1.5)
