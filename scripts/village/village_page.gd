extends CanvasLayer
class_name VillagePage

## A page over the whole screen: one painted thing (an open book, a carved
## board, a cloth) with everything laid on it at fixed places, a round button
## that closes it, and the world dim behind. A touch beside it closes it too.
## The settings, the journal and the bag are all this, filled differently:
## a page is made anew each time it opens, so it always shows what is so now.

const WIDE := Vector2(1640, 944)
const OVER_THE_SCREEN := 20

var _root: ColorRect
var _sheet: TextureRect
## Whatever this opening put on the page; cleared at the next.
var _on_it: Control
var _close: VillageRoundButton
var _voice: AudioStreamPlayer
var _tween: Tween
var _turning := preload("res://assets/village/sounds/page.wav")

func _ready() -> void:
	layer = OVER_THE_SCREEN
	_root = ColorRect.new()
	_root.color = Color(0.06, 0.04, 0.03, 0.70)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	_root.gui_input.connect(_on_beside_touched)
	add_child(_root)
	_sheet = TextureRect.new()
	_sheet.texture = _painted()
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.size = WIDE
	_sheet.pivot_offset = WIDE * 0.5
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_sheet)
	_close = VillageRoundButton.make("close", 100.0, 0.5)
	_close.connect(&"pressed", close)
	_close.covered = func() -> bool: return false
	_sheet.add_child(_close)
	_close.put(_corner())
	_voice = AudioStreamPlayer.new()
	_voice.stream = _turning
	_voice.volume_db = -9.0
	if AudioServer.get_bus_index(BlockoutTuning.THINGS) >= 0:
		_voice.bus = BlockoutTuning.THINGS
	add_child(_voice)
	get_viewport().size_changed.connect(_stand_in_the_middle)

## The picture the page is painted on, and where its close button sits.
func _painted() -> Texture2D:
	return null

func _corner() -> Vector2:
	return Vector2(WIDE.x - 6.0, 22.0)

## What this page shows; called with an empty page.
func _fill() -> void:
	pass

func is_open() -> bool:
	return _root.visible

func open() -> void:
	if is_open():
		return
	_root.visible = true
	_stand_in_the_middle()
	fill_again()
	_voice.play()
	if _tween != null:
		_tween.kill()
	_root.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_root, "modulate:a", 1.0, 0.18)
	if not VillageChoices.of("calm"):
		_sheet.scale = Vector2.ONE * 0.95
		_tween.tween_property(_sheet, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func close() -> void:
	if _tween != null:
		_tween.kill()
	_sheet.scale = Vector2.ONE
	_root.visible = false

## Puts everything on the page once more.
func fill_again() -> void:
	if _on_it != null:
		_sheet.remove_child(_on_it)
		_on_it.queue_free()
	_on_it = Control.new()
	_on_it.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_on_it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_on_it)
	_sheet.move_child(_on_it, 0)
	_fill()

func turn_the_page() -> void:
	_voice.play()
	fill_again()

func _stand_in_the_middle() -> void:
	_sheet.position = ((_root.size - WIDE) * 0.5).round()

func _on_beside_touched(event: InputEvent) -> void:
	var touch := event as InputEventMouseButton
	if touch != null and not touch.pressed and touch.button_index == MOUSE_BUTTON_LEFT and not _sheet.get_rect().grow(60.0).has_point(touch.position):
		close()

# --- Things to lay on a page ------------------------------------------------------

func words(text: String, box: Rect2, points: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT, upright := VERTICAL_ALIGNMENT_TOP, over_lines := true) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.vertical_alignment = upright
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if over_lines else TextServer.AUTOWRAP_OFF
	l.position = box.position
	VillageSkin.words(l, points, colour)
	_on_it.add_child(l)
	l.size = box.size
	l.set_deferred(&"size", box.size)                   # once it knows its lines, it is no taller than its place
	return l

## Something drawn, that can be touched if `does` is given.
func spot(box: Rect2, paint: Callable, does := Callable(), parent: Control = null) -> Control:
	var c: Control
	if does.is_valid():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.connect(&"pressed", AmbientAudioManager.play_ui_feedback)
		b.connect(&"pressed", does)
		c = b
	else:
		c = Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = box.position
	c.size = box.size
	c.connect(&"draw", paint.bind(c))
	(parent if parent != null else _on_it).add_child(c)
	return c

## A plate with round ends and a word: a button of the page.
func plate(word: String, box: Rect2, does: Callable, lit := false, points := 30, sign_ := "") -> Control:
	return spot(box, func(c: Control) -> void:
		VillagePage.pill(c, Rect2(Vector2.ZERO, c.size), lit)
		var font := VillageSkin.font()
		var size_ := int(points * VillageSkin.reading)
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
		var room := c.size.x - 36.0 - (c.size.y * 0.7 if sign_ != "" else 0.0)
		if wide > room:
			size_ = int(size_ * room / wide)
			wide = room
		var from := (c.size.x - wide) * 0.5 + (c.size.y * 0.32 if sign_ != "" else 0.0)
		if sign_ != "":
			VillageSkin.sign(c, sign_, Vector2(from - c.size.y * 0.36, c.size.y * 0.5), c.size.y * 0.56)
		c.draw_string(font, Vector2(from, c.size.y * 0.5 + size_ * 0.32), word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, VillageSkin.GOLD if lit else VillageSkin.CREAM), does)

## The dark plate, any width, in three pieces (as VillagePlate).
static func pill(on: CanvasItem, box: Rect2, lit := false) -> void:
	var from: Rect2 = VillageSkin.PLACES["pill_lit" if lit else "pill"]
	var share := box.size.y / 100.0
	var pad := 12.0 * share
	var end := 62.0
	var tall := from.size.y * share
	var middle := maxf(0.0, box.size.x + pad * 2.0 - end * share * 2.0)
	var at := box.position - Vector2.ONE * pad
	on.draw_texture_rect_region(VillageSkin.SHEET, Rect2(at, Vector2(end * share, tall)), Rect2(from.position, Vector2(end, from.size.y)))
	on.draw_texture_rect_region(VillageSkin.SHEET, Rect2(at + Vector2(end * share, 0), Vector2(middle, tall)), Rect2(from.position + Vector2(end, 0), Vector2(from.size.x - end * 2.0, from.size.y)))
	on.draw_texture_rect_region(VillageSkin.SHEET, Rect2(at + Vector2(end * share + middle, 0), Vector2(end * share, tall)), Rect2(from.position + Vector2(from.size.x - end, 0), Vector2(end, from.size.y)))
