extends CanvasLayer
class_name VillageLakeView

## When one's own lamp is on the water the view goes out over the lake by itself, slowly
## and a little higher, over all the lamps; when the other light is seen it looks there.
## Then it comes back. A touch anywhere brings it back at once: nothing is ever forced.

const LAYER_ := 4
const GOES := 3.2
const RISES := 13.0
const TURNS := 5.0
const COMES_BACK := 1.6

var player: VillagePlayer
var camera: FollowCamera
var lake := Vector3.ZERO
## The buttons and signs that make room meanwhile.
var signs: Array[Node] = []
var _hidden: Array[Node] = []
var _eye: Camera3D
var _tween: Tween
var _open := false

func setup() -> void:
	name = "LakeView"
	layer = LAYER_
	visible = false
	var touch := Control.new()
	touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_STOP
	touch.gui_input.connect(_on_touched)
	add_child(touch)
	_eye = Camera3D.new()
	add_child(_eye)

func is_open() -> bool:
	return _open

func begin() -> void:
	if _open:
		return
	_open = true
	visible = true
	_hidden.clear()
	for n in signs:
		if bool(n.get("visible")):
			n.set("visible", false)
			_hidden.append(n)
	player.set_movement_locked(true)
	var had := camera._camera
	_eye.global_transform = had.global_transform
	_eye.fov = had.fov
	_eye.current = true
	var me := player.global_position
	var out := lake - me
	out.y = 0.0
	out = out.normalized()
	var side := out.cross(Vector3.UP)
	var over := _seen(me - out * 1.5 + side * 0.9 + Vector3.UP * 2.75, me + out * 9.0 - Vector3.UP * 0.2)
	var high := _seen(me + out * 1.2 + side * 0.5 + Vector3.UP * 4.9, me + out * 22.0 - Vector3.UP * 0.8)
	_fly(over, 46.0, GOES)
	_tween.chain().tween_property(_eye, "global_transform", high, RISES)
	_tween.tween_property(_eye, "fov", 52.0, RISES)

## Over there.
func look_at_light(there: Vector3) -> void:
	if not _open:
		return
	_fly(_seen(_eye.global_position + (there - _eye.global_position).normalized() * 1.5 + Vector3.UP * 0.6, there - Vector3.UP * 2.6), 37.0, TURNS)

func end() -> void:
	if not _open:
		return
	_open = false
	visible = false
	for n in _hidden:
		if is_instance_valid(n):
			n.set("visible", true)
	player.set_movement_locked(false)
	_fly(camera._camera.global_transform, camera._camera.fov, COMES_BACK)
	await _tween.finished
	if not _open:
		camera._camera.current = true

func _on_touched(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed:
		end()

static func _seen(from: Vector3, to: Vector3) -> Transform3D:
	return Transform3D(Basis(), from).looking_at(to)

func _fly(to: Transform3D, fov: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_eye, "global_transform", to, seconds)
	_tween.tween_property(_eye, "fov", fov, seconds)
