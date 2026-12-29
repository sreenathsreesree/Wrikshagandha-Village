extends CanvasLayer
class_name VillageCards

## The large words of the story: a chapter out of the dark, a mission's name as it
## begins, a lamp that burns again, and the dark between two places. Each comes with its
## own few notes.

const LAYER_ := 13
const INK := Color("fbf0d6")
const WARM := Color("ffb84a")
const WHOSE := ["Yours", "Malli's", "Meera's", "Aunty's", "Kumar's", "Ravi's", "Granny's", "The children's", "The crier's"]

var _dark: ColorRect
var _middle: Control
var _lines: Array[Label] = []
var _mission: Control
var _mission_name: Label
var _mission_over: Label
var _lamps: Control
var _lamp_words: Label
var _lit := 0
var _burns := 1.0
var _sting: AudioStreamPlayer
var _tween: Tween
var _fade: Tween
var _clock := 0.0

func setup() -> void:
	name = "Cards"
	layer = LAYER_
	_dark = ColorRect.new()
	_dark.color = Color(0.02, 0.013, 0.012, 0.0)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_middle = _full()
	for l: Array in [[34, VillageSkin.GOLD, -120.0], [92, INK, -70.0], [36, Color(INK, 0.8), 62.0]]:
		var label := _label(l[0], l[1], _middle)
		label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		label.anchor_left = 0.0
		label.anchor_right = 1.0
		label.offset_left = 0.0
		label.offset_right = 0.0
		label.offset_top = l[2]
		label.offset_bottom = float(l[2]) + 120.0
		_lines.append(label)
	_mission = _full()
	_mission_over = _label(30, VillageSkin.GOLD, _mission)
	_mission_name = _label(70, INK, _mission)
	for m: Array in [[_mission_over, 0.215], [_mission_name, 0.245]]:
		var label: Label = m[0]
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		label.anchor_top = m[1]
		label.anchor_bottom = m[1]
		label.offset_top = 0.0
		label.offset_bottom = 100.0
	_mission.draw.connect(_draw_the_line)
	_lamps = _full()
	_lamps.draw.connect(_draw_the_lamps)
	_lamp_words = _label(44, INK, _lamps)
	_lamp_words.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_lamp_words.anchor_left = 0.0
	_lamp_words.anchor_right = 1.0
	_lamp_words.offset_left = 0.0
	_lamp_words.offset_right = 0.0
	_lamp_words.offset_top = 306.0
	_lamp_words.offset_bottom = 366.0
	_sting = AudioStreamPlayer.new()
	_sting.bus = BlockoutTuning.MUSIC
	_sting.volume_db = -5.0
	add_child(_sting)
	set_process(false)

func _full() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.modulate.a = 0.0
	add_child(c)
	return c

func _label(points: int, colour: Color, on: Control) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	VillageSkin.words(l, points, colour)
	l.add_theme_color_override("font_shadow_color", Color(0.10, 0.04, 0.02, 0.75))
	l.add_theme_constant_override("shadow_outline_size", 14)
	on.add_child(l)
	return l

func plays(sound: AudioStream) -> void:
	_sting.stream = sound
	_sting.play()

# ------------------------------------------------------------------ the dark
func is_dark() -> bool:
	return _dark.color.a > 0.5

func at_once_dark() -> void:
	if _fade != null:
		_fade.kill()
	_dark.color.a = 1.0
	_dark.mouse_filter = Control.MOUSE_FILTER_STOP

func dark(on: bool, seconds := 0.7) -> void:
	if _fade != null:
		_fade.kill()
	_dark.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_fade = create_tween()
	_fade.tween_property(_dark, "color:a", 1.0 if on else 0.0, seconds).set_trans(Tween.TRANS_SINE)
	await _fade.finished

# ------------------------------------------------------------------ out of the dark
## A chapter: it is dark, and its name comes. The dark stays.
func chapter(over: String, called: String, under: String) -> void:
	await dark(true, 0.8 if not is_dark() else 0.01)
	_lines[0].text = over
	_lines[1].text = called
	_lines[2].text = under
	plays(preload("res://assets/village/sounds/chapter.ogg"))
	var t := create_tween()
	t.tween_property(_middle, "modulate:a", 1.0, 1.1)
	t.tween_interval(2.6)
	t.tween_property(_middle, "modulate:a", 0.0, 0.9)
	await t.finished

# ------------------------------------------------------------------ over the picture
## A mission's name, for a few seconds; nothing waits for it.
func mission(over: String, called: String) -> void:
	_mission_over.text = over
	_mission_name.text = called
	_mission.queue_redraw()
	plays(preload("res://assets/village/sounds/mission.ogg"))
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_mission, "modulate:a", 1.0, 0.6)
	_tween.tween_interval(3.0)
	_tween.tween_property(_mission, "modulate:a", 0.0, 0.9)

func _draw_the_line() -> void:
	var wide := VillageSkin.font().get_string_size(_mission_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(70 * VillageSkin.reading)).x * 0.5 + 40.0
	var at := Vector2(_mission.size.x * 0.5, _mission.size.y * 0.245 + 104.0 * VillageSkin.reading)
	_mission.draw_line(at - Vector2(wide, 0), at - Vector2(26, 0), Color(VillageSkin.GOLD, 0.7), 2.0, true)
	_mission.draw_line(at + Vector2(26, 0), at + Vector2(wide, 0), Color(VillageSkin.GOLD, 0.7), 2.0, true)
	VillageSkin.sign(_mission, "lotus", at, 36.0, WARM)

## So many of the nine burn, and this one has just begun to.
func lamp(which: int, words: String) -> void:
	_lit = which
	_lamp_words.text = words
	_burns = 0.0
	_clock = 0.0
	set_process(true)
	var t := create_tween()
	t.tween_property(_lamps, "modulate:a", 1.0, 0.5)
	t.tween_callback(plays.bind(preload("res://assets/village/sounds/lamp.ogg")))
	t.tween_property(self, "_burns", 1.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.2)
	t.tween_property(_lamps, "modulate:a", 0.0, 0.7)
	await t.finished
	set_process(false)

func _process(delta: float) -> void:
	_clock += delta
	_lamps.queue_redraw()

func _draw_the_lamps() -> void:
	draw_nine(_lamps, _lamps.size * Vector2(0.5, 0.5) + Vector2(0, 262), 92.0, _lit, _burns, _clock)

## Nine small lamps in a shallow bow; `lit` of them burn, the last of these as much as `burns`.
static func draw_nine(on: CanvasItem, middle: Vector2, apart: float, lit: int, burns := 1.0, clock := 0.0) -> void:
	var big := apart / 92.0
	for i in 9:
		var k := i - 4.0
		var at := middle + Vector2(k * apart, k * k * 2.2 * big)
		var much := 1.0 if i < lit - 1 else burns if i == lit - 1 else 0.0
		if much > 0.0:
			for r in 6:
				on.draw_circle(at - Vector2(0, 16) * big, (14.0 + 9.0 * r) * big * much, Color(1.0, 0.56, 0.16, 0.075 * much))
		var bowl := PackedVector2Array()
		for s in 13:
			var a := PI * s / 12.0
			bowl.append(at + Vector2(cos(a) * 27.0, sin(a) * 17.0) * big)
		on.draw_colored_polygon(bowl, Color("a4532c") if much > 0.0 else Color("6e4632"))
		on.draw_polyline(PackedVector2Array([at + Vector2(-29, 0) * big, at + Vector2(29, 0) * big]), Color("d98a55") if much > 0.0 else Color("8a6048"), 5.0 * big, true)
		if much > 0.05:
			var sway := 1.6 * sin(clock * 5.0 + i * 1.7) * big
			for f: Array in [[1.0, Color("ff9a2e")], [0.58, Color("fff0b8")]]:
				var tall := 38.0 * big * much * float(f[0])
				var wide := 9.0 * big * much * float(f[0])
				on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -1), at + Vector2(-wide * 0.8, -tall * 0.18), at + Vector2(-wide, -tall * 0.36), at + Vector2(-wide * 0.55 + sway * 0.5, -tall * 0.68), at + Vector2(sway, -tall), at + Vector2(wide * 0.55 + sway * 0.5, -tall * 0.68), at + Vector2(wide, -tall * 0.36), at + Vector2(wide * 0.8, -tall * 0.18)]), f[1])
