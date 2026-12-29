extends CanvasLayer
class_name VillageCloseWork

## Something done with the hands, close to the eyes: one sits or kneels down to it,
## the view flies to where it is best seen, the screen's own buttons make room for a
## line of words and a row of plates, and getting up everything is as before. What
## the work is, those who are one of these say (VillagePatternWork, VillageRiceWork).

const LAYER_ := 4
const COMES_ROUND := 1.4

var seat: VillageSeat
var lens: Node3D
var lens_fov := 36.0
var waits_first := 1.4
var player: VillagePlayer
var hud: GameHUD
var _open := false
var _eye: Camera3D
var _was_eye: Camera3D
var _tween: Tween
var _touch: Control
var _hint: Label
var _row: BoxContainer
## Its plates stand at the right edge, one under the other, and leave the middle free.
var at_the_side := false

func setup() -> void:
	layer = LAYER_
	visible = false
	_touch = Control.new()
	_touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch.mouse_filter = Control.MOUSE_FILTER_STOP
	_touch.gui_input.connect(_on_touched)
	add_child(_touch)
	_hint = Label.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 40.0
	_hint.offset_bottom = 130.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	VillageSkin.words(_hint, 42)
	_hint.add_theme_color_override("font_shadow_color", Color(0.12, 0.06, 0.02, 0.8))
	_hint.add_theme_constant_override("shadow_outline_size", 12)
	add_child(_hint)
	_row = BoxContainer.new()
	_row.vertical = at_the_side
	if at_the_side:
		_row.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		_row.offset_left = -390.0
		_row.offset_right = -60.0
	else:
		_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_row.offset_top = -132.0
		_row.offset_bottom = -44.0
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 26)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_eye = Camera3D.new()
	add_child(_eye)
	player.animation_state_changed.connect(_on_player_state_changed)

func is_open() -> bool:
	return _open

func _on_player_state_changed(state: int, _previous: int) -> void:
	if state == Player.AnimState.SEATED and seat.is_occupied():
		_begin.call_deferred()
	elif state != Player.AnimState.SEATED and _open:
		_leave()

func _begin() -> void:
	_open = true
	_comes()
	await get_tree().create_timer(waits_first).timeout
	if not _open or player.get_animation_state() != Player.AnimState.SEATED:
		return
	if lens != null:
		_was_eye = get_viewport().get_camera_3d()
		_eye.global_transform = _was_eye.global_transform
		_eye.fov = _was_eye.fov
		_eye.current = true
		_fly(lens.global_transform, lens_fov)
	visible = true
	hud.set_stand_up_visible(false)                      # its own row says it
	hud.set_mute_visible(false)
	_begins()

func _fly(to: Transform3D, fov: float, seconds := COMES_ROUND) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_eye, "global_transform", to, seconds)
	_tween.tween_property(_eye, "fov", fov, seconds)

func _leave() -> void:
	_open = false
	var seen := visible
	visible = false
	if seen and lens != null and is_instance_valid(_was_eye):
		_was_eye.current = true
	_leaves()

func say_above(words: String) -> void:
	_hint.text = words

func clear_the_row() -> void:
	for b in _row.get_children():
		_row.remove_child(b)
		b.queue_free()

func add_button(words: String, does: Callable, lit := false) -> void:
	var b := Button.new()
	b.name = words.to_pascal_case()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 84.0
	VillageSkin.words(b, 36)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, VillageSkin.plate(84.0, lit or state == "pressed"))
	b.pressed.connect(AmbientAudioManager.play_ui_feedback)
	b.pressed.connect(does)
	_row.add_child(b)

## Sat down: before the view comes round, and when it is there; got up again; a finger.
func _comes() -> void:
	pass

func _begins() -> void:
	pass

func _leaves() -> void:
	pass

func _on_touched(_event: InputEvent) -> void:
	pass
