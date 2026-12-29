extends CanvasLayer
class_name VillageNight

## Lying down: the view goes up to the stars, it grows dark, and the day comes back as
## one page (VillageDayPage). Turning it, it is dawn; one gets up from the cot and the
## village has gone on by itself in the night.

signal woke(day: int)

const LAYER_ := 9
const LOOKS_UP_AFTER := 2.6
const STARS := 6.5
const DARKENS := 2.4
const LIGHTENS := 4.5

var cot: VillageCot
var day: VillageDay
var player: VillagePlayer
var camera: FollowCamera
var hud: GameHUD
var page: VillageDayPage
var say: Callable
var _dark: ColorRect
var _eye: Camera3D
var _was_eye: Camera3D
var _asleep := false

func setup() -> void:
	name = "Night"
	layer = LAYER_
	_dark = ColorRect.new()
	_dark.color = Color(0.015, 0.018, 0.035, 0.0)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	add_child(_dark)
	_eye = Camera3D.new()
	add_child(_eye)
	page.turned.connect(_on_page_turned)
	player.animation_state_changed.connect(_on_player_state_changed)

func is_open() -> bool:
	return _asleep

func _on_player_state_changed(state: int, _previous: int) -> void:
	if state == Player.AnimState.SEATED and cot.is_occupied() and cot.is_night() and not _asleep:
		_sleep()

func _sleep() -> void:
	_asleep = true
	hud.set_stand_up_visible(false)
	hud.set_mute_visible(false)
	await get_tree().create_timer(LOOKS_UP_AFTER).timeout
	_was_eye = get_viewport().get_camera_3d()
	_eye.global_transform = _was_eye.global_transform
	_eye.fov = _was_eye.fov
	_eye.current = true
	var head := cot.get_sitting_transform()
	var up := Transform3D(Basis(), head.origin + Vector3(0, 1.0, 0)).looking_at(head.origin + Vector3(0, 9.0, 0) + (cot.global_basis * Vector3(-1.6, 0.0, 2.2)), cot.global_basis * Vector3(0, 0, 1))
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_eye, "global_transform", up, 4.2)
	t.tween_property(_eye, "fov", 74.0, 4.2)
	await get_tree().create_timer(STARS).timeout
	_dark.visible = true
	_dark.mouse_filter = Control.MOUSE_FILTER_STOP
	var d := create_tween()
	d.tween_property(_dark, "color:a", 1.0, DARKENS).set_trans(Tween.TRANS_SINE)
	await d.finished
	_eye.current = false
	_was_eye.current = true
	page.open()

func _on_page_turned() -> void:
	if not _asleep:
		return
	day.next_morning()
	player.stand()
	camera.release(0.0)
	await get_tree().create_timer(0.6).timeout
	var spot := cot.get_seat_transform()                 # up again beside it, the face to the yard and the first light
	spot = spot.looking_at(spot.origin + cot.global_basis * Vector3(-0.35, 0.0, 1.0))
	player.place_at(spot)
	camera._set_yaw(spot.basis.get_euler().y)
	camera.snap_to_target()
	_asleep = false
	var d := create_tween()
	d.tween_property(_dark, "color:a", 0.0, LIGHTENS).set_trans(Tween.TRANS_SINE)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.tween_callback(_dark.hide)
	woke.emit(day.number)
