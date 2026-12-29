extends CanvasLayer
class_name VillageTyingWork

## Tying a garland with Malli, seen as she sees it: a cloth on the lap, the thread, and the
## flowers in three bowls. She ties the first three; then it is one's own turn. A touch on
## a bowl, and the flower goes to the thread; every knot is the next note of an old song.
## Any pattern is right. At the end one pulls it tight.

signal _tight

const LAYER_ := 10
const PLACES := 9
const HERS := ["jasmine", "jasmine", "marigold"]
const FLIES := 0.42
const SWEEPS := 0.9

var _root: ColorRect
var _cloth: Control
var _on: Control
var _says: Label
var _bowls: Array[Button] = []
var _tied: Array[String] = []
## The flower on its way: what it is, how far (0 to 1).
var _flying := ""
var _how_far := 0.0
var _from := Vector2.ZERO
var _wobble := 0.0
var _clock := 0.0
var _pull := 0.0
var _may := false
var _pulls := false
var _finger := false
var _note: AudioStreamPlayer
var _story: VillageStory

func ties(story: VillageStory) -> String:
	_story = story
	name = "TyingWork"
	layer = LAYER_
	_root = ColorRect.new()
	_root.color = Color(0.06, 0.04, 0.03, 0.78)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.gui_input.connect(_on_touched)
	add_child(_root)
	_cloth = Control.new()
	_cloth.size = VillagePage.WIDE
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cloth)
	# The cloth of the bag has a leaf on its right half: here the left half lies there turned over.
	var whole: Texture2D = preload("res://assets/village/ui/cloth.png")
	for side in 2:
		var half := AtlasTexture.new()
		half.atlas = whole
		half.region = Rect2(0, 0, whole.get_width() * 0.5, whole.get_height())
		var part := TextureRect.new()
		part.texture = half
		part.flip_h = side == 1
		part.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		part.size = VillagePage.WIDE * Vector2(0.5, 1.0)
		part.position.x = part.size.x * side
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cloth.add_child(part)
	_on = Control.new()
	_on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_on.size = VillagePage.WIDE
	_on.draw.connect(_draw_it)
	_cloth.add_child(_on)
	_says = Label.new()
	_says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	VillageSkin.words(_says, 42, VillageSkin.CREAM)
	_says.add_theme_color_override("font_shadow_color", Color(0.12, 0.05, 0.02, 0.9))
	_says.add_theme_constant_override("shadow_outline_size", 14)
	_cloth.add_child(_says)
	_says.position = Vector2(120, 122)
	_says.size = Vector2(1400, 60)
	var kinds := ["jasmine", "marigold", "rose"]
	for i in 3:
		var b := Button.new()
		b.name = kinds[i].capitalize()
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(300, 250)
		b.position = Vector2(330 + i * 340, 662)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.draw.connect(_draw_bowl.bind(b, kinds[i]))
		b.connect(&"pressed", _on_bowl.bind(kinds[i], b))
		_cloth.add_child(b)
		_bowls.append(b)
	_note = AudioStreamPlayer.new()
	_note.stream = preload("res://assets/village/sounds/note.wav")
	_note.volume_db = -6.0
	_note.max_polyphony = 5
	_note.bus = BlockoutTuning.THINGS
	add_child(_note)
	_story.shell.village_hud.visible = false
	_story.player.set_movement_locked(true)
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.4)
	await get_tree().create_timer(0.9).timeout
	_says.text = "Malli ties the first three."
	for what: String in HERS:
		await _tie(what, Vector2(1500, 330))
		await get_tree().create_timer(0.25).timeout
	_says.text = "Now you. Touch a flower."
	_may = true
	while _tied.size() < PLACES:
		await get_tree().process_frame
	_may = false
	_says.text = "Now draw a finger along the thread, and pull it tight."
	_pulls = true
	await _tight
	_pulls = false
	_says.text = ""
	AmbientAudioManager.play_harvest_sound()
	_wobble = 1.4
	await get_tree().create_timer(1.5).timeout
	var down := create_tween()
	down.tween_property(_root, "modulate:a", 0.0, 0.4)
	await down.finished
	_story.shell.village_hud.visible = true
	_story.player.set_movement_locked(false)
	return _what_it_is()

## What most of it is.
func _what_it_is() -> String:
	for what: String in ["jasmine", "marigold"]:
		if _tied.count(what) >= 6:
			return what
	return "mixed"

func _lay_out() -> void:
	_cloth.position = ((_root.size if _root.size.x > 10.0 else Vector2(get_viewport().get_visible_rect().size)) - VillagePage.WIDE) * 0.5

func _place(k: float) -> Vector2:
	var u := (k + 0.5) / PLACES
	var sag := lerpf(150.0, 96.0, _pull) + 16.0 * _wobble * sin(_clock * 11.0)
	return Vector2(lerpf(230.0, 1410.0, u), 300.0 + sag * 4.0 * u * (1.0 - u) + 6.0 * _wobble * sin(_clock * 17.0 + k))

func _on_bowl(what: String, bowl: Button) -> void:
	if _may and _flying == "" and _tied.size() < PLACES:
		_tie(what, bowl.position + Vector2(150, 70))

func _tie(what: String, from: Vector2) -> void:
	_flying = what
	_from = from
	_how_far = 0.0
	while _how_far < 1.0:
		_how_far = minf(1.0, _how_far + get_process_delta_time() / FLIES)
		await get_tree().process_frame
	_flying = ""
	_tied.append(what)
	_wobble = 1.0
	_note.pitch_scale = VillageRiceWork.SONG[_tied.size() - 1]
	_note.play()
	if VillageChoices.of("vibrate"):
		Input.vibrate_handheld(12)

func _on_touched(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_finger = press.pressed
	var move := event as InputEventMouseMotion
	if move != null and _finger and _pulls:
		_pull = minf(1.0, _pull + absf(move.relative.x) / 1100.0)
		if _pull >= 1.0:
			_tight.emit()

func _process(delta: float) -> void:
	_clock += delta
	_wobble = move_toward(_wobble, 0.0, delta * 1.7)
	if _on != null:
		_on.queue_redraw()

func _draw_it() -> void:
	var line := PackedVector2Array([Vector2(120, 250)])
	for k in PLACES * 3 + 1:
		line.append(_place(k / 3.0 - 0.5))
	line.append(Vector2(1520, 250))
	_on.draw_polyline(line, Color(0.20, 0.10, 0.05, 0.35), 9.0, true)
	_on.draw_polyline(line, Color("f3e6c4"), 5.0, true)
	for k in PLACES:
		var at := _place(k)
		if k < _tied.size():
			_on.draw_circle(at + Vector2(5, 9), 54.0, Color(0.15, 0.06, 0.02, 0.16))
			VillageGoods.draw(_on, _tied[k], at, lerpf(150.0, 164.0, _pull))
		else:
			_on.draw_arc(at, 9.0, 0.0, TAU, 20, Color(0.95, 0.88, 0.70, 0.8), 2.5, true)
	if _flying != "":
		var s := 1.0 - pow(1.0 - _how_far, 2.0)
		var to := _place(_tied.size())
		var at := _from.lerp(to, s) - Vector2(0, 130.0 * sin(PI * s))
		VillageGoods.draw(_on, _flying, at, lerpf(120.0, 150.0, s))
	if _pulls:
		var x := lerpf(300.0, 1340.0, fposmod(_clock * SWEEPS * 0.6, 1.0))
		VillageSkin.draw(_on, "round", Vector2(x, 560), 92.0, Color(1, 1, 1, 0.85))
		VillageSkin.draw(_on, "hand", Vector2(x, 560), 60.0, Color(1, 1, 1, 0.95))

func _draw_bowl(b: Button, what: String) -> void:
	var c := Vector2(150, 150)
	b.draw_texture_rect_region(VillageSkin.SIGNS, Rect2(c - Vector2(140, 116), Vector2(280, 280)), VillageSkin.BOWL)
	for i in 8:
		var a := TAU * i / 8.0 - 1.4
		VillageGoods.draw(b, what, c + Vector2(cos(a) * 62.0, 22.0 + sin(a) * 50.0), 98.0)
	for at: Vector2 in [Vector2(-26, 6), Vector2(27, 12), Vector2(0, 36)]:
		VillageGoods.draw(b, what, c + at, 108.0)
