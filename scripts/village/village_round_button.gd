extends Button
class_name VillageRoundButton

## A round button of the village's screen: a plate, a sign on it, perhaps a
## word below the sign. Lit, its rim glows and it breathes a little.
##
## It hears every finger for itself. The engine's own buttons hear only the
## first one, so with the left thumb walking the right thumb would find them
## dead. (A mouse counts as a finger in this project.)

## The plate's width; the thumb may land a little outside it.
var wide := 100.0
var picture := "hand"
var share := 0.62
var caption := ""
var lit := false:
	set(on):
		if on != lit:
			lit = on
			set_process(on)
			queue_redraw()

const THUMB := 12.0
const NOBODY := -1

## Asked before a touch counts: is something lying over this button?
var covered := Callable()
var _finger := NOBODY

var _breath := 0.0

static func make(sign_: String, plate: float, sign_share := 0.62, word := "") -> VillageRoundButton:
	var b := VillageRoundButton.new()
	b.picture = sign_
	b.wide = plate
	b.share = sign_share
	b.caption = word
	return b

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * (wide + THUMB * 2.0)
	size = custom_minimum_size
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(AmbientAudioManager.play_ui_feedback)
	set_process(lit)

## The plate's middle on the screen's own canvas.
func put(middle: Vector2) -> void:
	position = middle - Vector2.ONE * (wide * 0.5 + THUMB)

## The plate made larger or smaller, where it stands.
func resize(plate: float) -> void:
	wide = plate
	custom_minimum_size = Vector2.ONE * (wide + THUMB * 2.0)
	size = custom_minimum_size
	queue_redraw()

func show_sign(called: String) -> void:
	picture = called
	queue_redraw()

func _process(delta: float) -> void:
	_breath += delta if not VillageChoices.of("calm") else 0.0
	queue_redraw()

func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.index == _finger and not touch.pressed:
		_finger = NOBODY
		queue_redraw()
		get_viewport().set_input_as_handled()
		if _under(touch.position) and not touch.canceled:
			pressed.emit()
	elif touch.pressed and _finger == NOBODY and _under(touch.position) and is_visible_in_tree() and not (covered.is_valid() and covered.call()):
		_finger = touch.index
		queue_redraw()
		get_viewport().set_input_as_handled()

func _under(point: Vector2) -> bool:
	return _has_point(get_global_transform_with_canvas().affine_inverse() * point)

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= wide * 0.5 + THUMB

func _draw() -> void:
	var held := _finger != NOBODY
	var w := wide * (0.94 if held else 1.0 + (0.018 * sin(_breath * 3.2) if lit else 0.0))
	var middle := size * 0.5
	VillageSkin.draw(self, "lit" if lit or held else "round", middle, w)
	var up := wide * 0.12 if caption != "" else 0.0
	VillageSkin.sign(self, picture, middle - Vector2(0, up), w * share)
	if caption != "":
		var points := int(wide * 0.225)
		draw_string(VillageSkin.font(), Vector2(0, middle.y + wide * 0.335), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, points, VillageSkin.CREAM)
