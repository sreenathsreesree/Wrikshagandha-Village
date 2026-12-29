extends VillageCloseWork
class_name VillageKiteWork

## Holding the string: a finger drawn over the screen leads the kite about the sky, and
## the longer one holds it there the more string it takes. When it is high enough one
## can see what it sees: the whole village. At the end it goes back to the children, or
## one lets go, and it is gone over the lake.

signal finished(was_let_go: bool)

const UP := Vector2(0.42, 1.12)
const ASIDE := 0.72
const LONGEST := 40.0
const HIGH := 21.0
const SEES := 10.0

var field: VillageKiteField
var kites: VillageKites
var moment: VillageMoment
var _held := false
var _flown := 0.0
var _up_there := 0.0
var _there := false
var _pan := Vector2.ZERO
var _gone := false
var _offered := false
## Only up, and to look: it is the story that brings it down (VillageChapterThree).
var for_the_story := false
## Something far off that it looks at more closely (in the world); INF: nothing.
var looks_at := Vector3.INF
var _wind: AudioStreamPlayer
var _skeleton: Skeleton3D
var _hand := -1

func setup() -> void:
	name = "KiteWork"
	seat = field
	waits_first = 1.0
	at_the_side = false
	lens = Marker3D.new()
	add_child(lens)
	super()
	_wind = AudioStreamPlayer.new()
	_wind.stream = preload("res://assets/village/sounds/kite_wind.ogg")
	_wind.bus = BlockoutTuning.THINGS
	_wind.volume_db = -60.0
	add_child(_wind)
	set_process(false)

func _comes() -> void:
	_flown = 0.0
	_up_there = 0.0
	_there = false
	_gone = false
	_offered = false
	_held = false
	_pan = Vector2.ZERO
	_skeleton = player.get_node(^"Visual/Character").find_child("Skeleton3D", true, false) as Skeleton3D
	_hand = _skeleton.find_bone("middle_01_r")
	moment.begin()
	await get_tree().create_timer(0.5).timeout
	if _open:
		kites.fly(0, _in_hand, 14.0, 0.0, 0.62)

func _in_hand() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_hand).origin if is_instance_valid(_skeleton) else player.global_position + Vector3.UP * 1.3

func _begins() -> void:
	if _tween != null:
		_tween.kill()                                    # this eye goes with the kite
	say_above("Draw a finger over the sky, and the kite follows.")
	_plates()
	_wind.play()
	_wind.volume_db = -30.0
	set_process(true)

func _plates() -> void:
	clear_the_row()
	if _there:
		if not for_the_story:
			add_button("Come down again", _come_down, true)
		return
	if _offered and not _gone:
		add_button("See what it sees", _go_up, true)
	if for_the_story:
		return
	add_button("Let it go", _let_it_go)
	add_button("Give it back", player.stand)

func _leaves() -> void:
	set_process(false)
	_wind.stop()
	if not _gone:
		kites.take_down(0)
	finished.emit(_gone)

func _on_touched(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_held = press.pressed
		return
	var move := event as InputEventMouseMotion
	if move == null or not _held or _gone:
		return
	if _there:
		_pan.x = wrapf(_pan.x - move.relative.x * 0.0032, -PI, PI)
		_pan.y = clampf(_pan.y - move.relative.y * 0.0024, -0.55, 0.55)
		return
	var k := kites.all[0]
	k.aside = clampf(k.aside - move.relative.x * 0.0016, -ASIDE, ASIDE)
	k.up = clampf(k.up - move.relative.y * 0.0016, UP.x, UP.y)

func _process(delta: float) -> void:
	if not _open:
		return
	var k := kites.all[0]
	_flown += delta
	if _held and not _gone:
		k.goal = minf(k.goal + delta * 3.0, LONGEST)
	elif not _gone:
		k.up = move_toward(k.up, 0.62, delta * 0.012)
	if not _offered and not _gone and k.long > HIGH:
		_offered = true
		say_above("")
		_plates()
	_up_there = move_toward(_up_there, 1.0 if _there else 0.0, delta / 3.2)
	var want := _from_the_ground(k).interpolate_with(_from_the_kite(k), smoothstep(0.0, 1.0, _up_there))
	_eye.global_transform = _eye.global_transform.interpolate_with(want, 1.0 - exp(-(2.4 + 6.0 * _up_there) * delta))
	_eye.fov = lerpf(_eye.fov, lerpf(56.0, 66.0 if not looks_at.is_finite() else 24.0, _up_there), 1.0 - exp((-2.0 if not looks_at.is_finite() else -0.8) * delta))
	_wind.volume_db = lerpf(_wind.volume_db, -19.0 + clampf(k.goes.length() * 1.1, 0.0, 6.0) + 5.0 * _up_there, 1.0 - exp(-2.0 * delta))

## Behind one's own shoulder, low, so that the hands and the kite are both seen.
func _from_the_ground(k: VillageKite) -> Transform3D:
	var me := player.global_position
	var out := k.at - me
	out.y = 0.0
	out = out.normalized() if out.length() > 0.5 else VillageKites.WIND
	var from := me - out * 3.3 + out.cross(Vector3.UP) * 0.95 + Vector3.UP * 0.95
	var head := me + Vector3.UP * 1.5
	var to_head := (head - from).normalized()
	var to_kite := (k.at - from).normalized()
	var way := to_head.lerp(to_kite, 0.62 if not _gone else 0.85).normalized()
	return Transform3D(Basis(), from).looking_at(from + way, Vector3.UP)

func _from_the_kite(k: VillageKite) -> Transform3D:
	var from := k.at + Vector3.UP * (SEES * 0.35) - VillageKites.WIND * 1.5
	if looks_at.is_finite():
		return Transform3D(Basis(), from).looking_at(looks_at, Vector3.UP)
	var way := VillageKites.WIND.rotated(Vector3.UP, _pan.x) * cos(-0.42 + _pan.y) + Vector3.UP * sin(-0.42 + _pan.y)
	return Transform3D(Basis(), from).looking_at(from + way, Vector3.UP)

func _go_up() -> void:
	_there = true
	_pan = Vector2.ZERO
	kites.all[0].goal = maxf(kites.all[0].goal, 34.0)
	kites.all[0].up = maxf(kites.all[0].up, 0.85)
	say_above("")
	_plates()

func _come_down() -> void:
	_there = false
	_plates()

func _let_it_go() -> void:
	_gone = true
	kites.set_free(0)
	say_above("")
	clear_the_row()
	_wind.volume_db += 4.0
	await get_tree().create_timer(9.0).timeout
	if _open:
		player.stand()
