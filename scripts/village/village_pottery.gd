extends CanvasLayer
class_name VillagePottery

## Making a pot. The view comes round to the wheel; from then on a finger anywhere
## on the screen is a hand on the clay: outwards and inwards makes it wider or
## narrower at that height, upwards and downwards taller or lower. Nothing can go
## wrong and nothing is judged. Then a pattern, the kiln, and it is one's own: it
## stands before one's own house (VillagePotShelf).

signal made
## Taken off the wheel as it is, wet (VillageStory).
signal taken_wet

enum Step { AWAY, COMES, SHAPES, PAINTS, FIRES, DONE }

const LAYER_ := 4
const COMES_ROUND := 1.4
const WAITS := 1.5
const FOLLOWS := 9.0
const FIRING := 4.2
const TEXT := {Step.SHAPES: "Draw the clay out or in with a finger, and up to make it taller.", Step.PAINTS: "What shall be drawn on it?", Step.FIRES: "Into the kiln.", Step.DONE: "It is yours. It will stand before your house among the fields."}

var wheel: VillageWheel
var shelf: VillagePotShelf
var player: VillagePlayer
var hud: GameHUD
var _step := Step.AWAY
var _pot := {}
var wet := {}
## No fire today: it leaves the wheel wet.
var kiln_is_cold := false
var _owed := 0.0
var _taller := 0.0
var _at := 0.5
var _finger := false
var _eye: Camera3D
var _was_eye: Camera3D
var _tween: Tween
var _touch: Control
var _hint: Label
var _row: HBoxContainer

func setup() -> void:
	name = "Pottery"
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
	_row = HBoxContainer.new()
	_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_row.offset_top = -132.0
	_row.offset_bottom = -44.0
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 26)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_eye = Camera3D.new()
	_eye.fov = 34.0
	add_child(_eye)
	set_process(false)
	player.animation_state_changed.connect(_on_player_state_changed)

func is_open() -> bool:
	return _step != Step.AWAY

func get_step() -> int:
	return _step

func get_pot() -> Dictionary:
	return _pot

func _on_player_state_changed(state: int, _previous: int) -> void:
	if state == Player.AnimState.SEATED and wheel.is_occupied():
		_begin.call_deferred()
	elif state != Player.AnimState.SEATED and is_open():
		_leave()

func _begin() -> void:
	_step = Step.COMES
	_fresh()
	await get_tree().create_timer(WAITS).timeout
	if _step != Step.COMES or player.get_animation_state() != Player.AnimState.SEATED:
		return
	_was_eye = get_viewport().get_camera_3d()
	_eye.global_transform = _was_eye.global_transform
	_eye.fov = _was_eye.fov
	_eye.current = true
	_fly(wheel.lens.global_transform, 34.0)
	visible = true
	hud.set_stand_up_visible(false)                      # its own row says it
	hud.set_mute_visible(false)
	set_process(true)
	_go_to(Step.SHAPES)

func _fly(to: Transform3D, fov: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_eye, "global_transform", to, COMES_ROUND)
	_tween.tween_property(_eye, "fov", fov, COMES_ROUND)

func _leave() -> void:
	var seen := visible
	_step = Step.AWAY
	visible = false
	set_process(false)
	wheel.glow.light_energy = 0.0
	if seen and is_instance_valid(_was_eye):
		_was_eye.current = true
	_fresh()

func _fresh() -> void:
	_pot = VillagePot.lump()
	_owed = 0.0
	_taller = 0.0
	_finger = false
	wheel.clay.material_override = VillagePot.paint(true)
	_show()

func _show() -> void:
	wheel.clay.mesh = VillagePot.shape(_pot, 0.0)

func _go_to(next: int) -> void:
	_step = next as Step
	_finger = false
	_hint.text = TEXT.get(next, "")
	for b in _row.get_children():
		_row.remove_child(b)
		b.queue_free()
	match next:
		Step.SHAPES:
			_button("Begin again", _begin_again)
			_button("It is ready", _go_to.bind(Step.PAINTS), true)
			_button("Get up", player.stand)
		Step.PAINTS:
			for i in VillagePot.PATTERNS.size():
				_button(VillagePot.PATTERN_NAMES[i], _paint_it.bind(VillagePot.PATTERNS[i]), VillagePot.PATTERNS[i] == _pot.pattern)
			_button("Take it off the wheel" if kiln_is_cold else "Into the kiln", _take_it if kiln_is_cold else _fire)
		Step.DONE:
			_button("Make another", _another, true)
			_button("Get up", player.stand)

func _button(words: String, does: Callable, lit := false) -> void:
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

func _begin_again() -> void:
	_fresh()

func _another() -> void:
	wheel.turn(true)
	_fresh()
	_go_to(Step.SHAPES)

func _paint_it(pattern: String) -> void:
	_pot.pattern = pattern
	_show()
	_go_to(Step.PAINTS)

func _take_it() -> void:
	wet = _pot.duplicate(true)
	taken_wet.emit()
	player.stand()

## The wheel comes to rest; the clay takes the kiln's red light, then its own colour.
func _fire() -> void:
	_go_to(Step.FIRES)
	wheel.turn(false)
	var pot := _pot
	var paint := VillagePot.paint(false)                 # the shape as it will be, still in the colour of wet clay
	paint.albedo_color = VillagePot.still_wet()
	wheel.clay.material_override = paint
	wheel.clay.mesh = VillagePot.shape(pot, 1.0)
	var t := create_tween()
	t.tween_property(wheel.glow, "light_energy", 2.6, FIRING * 0.4).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(paint, "albedo_color", Color.WHITE, FIRING * 0.75)
	t.tween_property(wheel.glow, "light_energy", 0.0, FIRING * 0.35).set_trans(Tween.TRANS_SINE)
	await t.finished
	if pot != _pot or _step != Step.FIRES:               # they got up meanwhile
		return
	VillagePot.keep(_pot)
	shelf.show_them()
	made.emit()
	_go_to(Step.DONE)

# ------------------------------------------------------------------ hands on the clay
func _on_touched(event: InputEvent) -> void:
	if _step != Step.SHAPES:
		return
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_finger = press.pressed
		if _finger:
			_at = _height_of(press.position)
		return
	var move := event as InputEventMouseMotion
	if move == null or not _finger:
		return
	var metre := _pixels_in_a_metre()
	var axis := _eye.unproject_position(wheel.clay.global_position).x
	var side := signf(move.position.x - axis) if absf(move.position.x - axis) > 12.0 else 0.0
	_owed += side * move.relative.x / metre
	_taller -= move.relative.y / metre * smoothstep(0.1, 0.75, _at)
	_at = _height_of(move.position)

func _height_of(on_screen: Vector2) -> float:
	var foot := _eye.unproject_position(wheel.clay.global_position).y
	var top := _eye.unproject_position(wheel.clay.global_position + Vector3.UP * float(_pot.tall)).y
	return clampf((foot - on_screen.y) / maxf(foot - top, 1.0), 0.0, 1.0)

func _pixels_in_a_metre() -> float:
	var here := wheel.clay.global_position
	return maxf(_eye.unproject_position(here).distance_to(_eye.unproject_position(here + _eye.global_basis.x)), 1.0)

## The clay gives way a little later than the finger moves, as clay does.
func _process(delta: float) -> void:
	if _step != Step.SHAPES or (absf(_owed) < 0.0004 and absf(_taller) < 0.0004):
		return
	var share := 1.0 - exp(-FOLLOWS * delta)
	var more := _owed * share
	var up := _taller * share
	_owed -= more
	_taller -= up
	VillagePot.pull(_pot, _at, more)
	_pot.tall = clampf(float(_pot.tall) + up, VillagePot.LOW, VillagePot.TALL)
	_show()
