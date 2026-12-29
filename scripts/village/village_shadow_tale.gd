extends CanvasLayer
class_name VillageShadowTale

## How it came that nobody sets lamps on the lake any more: told once, at the very beginning,
## as it is told in the south of India, with leather puppets behind a lit cloth
## (tools/art/village/tale). The Banyan Keeper speaks. It can be left at any moment.

const LAYER_ := 14
const WIDE := Vector2(1920, 1080)
const PLACE := "res://assets/village/tale/%s.png"
const LINES := [
	["There was a village, and there was another village. Between them ran one small river.", "plain"],
	["The children shouted across it. The women scolded across it. People married across it.", "amused"],
	["Then came a year when the rain forgot to stop. And the small river became a lake.", "low"],
	["Nobody could shout so far. So, at the full moon, they set lamps on the water.", "tender"],
	["We are here, said the lamps. Are you there? And from the other side, a light answered.", "wonder"],
	["So it was every year. Until one year, when no light came.", "low"],
	["They waited on the shore until the morning. The next year there were fewer lamps. Then five. Then none.", "sad"],
	["That was seven years ago.", "low"],
	["And then, one morning, far down the river, somebody found this.", "wonder"]]

signal _on_with_it

var _cloth: ColorRect
var _paint: ShaderMaterial
var _stage: Node2D
var _line: Label
var _skip: Button
var _voice: AudioStreamPlayer
var _puppets := {}
var _clock := 0.0
var _rain := 0.0
var _drops: Node2D
var _over := false
var _dark: ColorRect

func _ready() -> void:
	name = "ShadowTale"
	layer = LAYER_
	_cloth = ColorRect.new()
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://shaders/village/tale_cloth.gdshader")
	_cloth.material = _paint
	_cloth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cloth.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.pressed:
			_on_with_it.emit())
	add_child(_cloth)
	_stage = Node2D.new()
	_cloth.add_child(_stage)
	_drops = Node2D.new()
	_drops.draw.connect(_draw_the_rain)
	_line = Label.new()
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	VillageSkin.words(_line, 50, Color("fff1d0"))
	_line.add_theme_color_override("font_shadow_color", Color(0.10, 0.03, 0.01, 0.95))
	_line.add_theme_constant_override("shadow_outline_size", 18)
	_cloth.add_child(_line)
	_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_left = 170.0
	_line.offset_right = -170.0
	_line.offset_top = -150.0
	_line.offset_bottom = -14.0
	_line.z_index = 40
	_paint.set_shader_parameter("bright", 1.0)
	_dark = ColorRect.new()
	_dark.color = Color(0.02, 0.012, 0.01, 1.0)
	_dark.z_index = 50
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cloth.add_child(_dark)
	_skip = VillageFilm._plate("Skip", _on_skip)
	_skip.name = "Skip"
	_skip.modulate.a = 0.75
	_skip.z_index = 60
	_cloth.add_child(_skip)
	_voice = AudioStreamPlayer.new()
	_voice.bus = VillageVoice.BUS
	add_child(_voice)
	get_viewport().size_changed.connect(_lay_out)
	_lay_out.call_deferred()

func _lay_out() -> void:
	var size := _cloth.size
	if size.y < 10.0:
		return
	var share := size.y / WIDE.y
	_stage.scale = Vector2.ONE * share
	_stage.position = Vector2(size.x * 0.5 - WIDE.x * 0.5 * share, 0.0)
	_paint.set_shader_parameter("shape", size.x / size.y)
	_skip.position = Vector2(size.x - _skip.size.x - 70.0, 26.0)

func _on_skip() -> void:
	_over = true
	_on_with_it.emit()

# ------------------------------------------------------------------ the puppets
## Onto the cloth: its foot stands at `at`; so large; where it lies among the others.
func _bring(called: String, picture: String, at: Vector2, size := 1.0, order := 0, foot := Vector2(0.5, 1.0)) -> Sprite2D:
	var p := Sprite2D.new()
	p.texture = load(PLACE % picture)
	p.centered = false
	p.offset = -p.texture.get_size() * foot
	p.position = at
	p.scale = Vector2.ONE * size
	p.z_index = order
	p.modulate.a = 0.0
	_stage.add_child(p)
	_puppets[called] = p
	create_tween().tween_property(p, "modulate:a", 1.0, 0.7)
	return p

func _goes(called: String, to: Vector2, seconds: float, after := 0.0) -> void:
	var t := create_tween()
	t.tween_property(_puppets[called], "position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(after)

func _away(called: String, seconds := 0.7) -> void:
	if _puppets.has(called):
		var p: Sprite2D = _puppets[called]
		_puppets.erase(called)
		var t := create_tween()
		t.tween_property(p, "modulate:a", 0.0, seconds)
		t.tween_callback(p.queue_free)

## A flame, with the light round it.
func _flame(on: Node2D, at: Vector2, size := 1.0) -> Node2D:
	var f := Node2D.new()
	f.position = at
	f.z_index = 1
	f.draw.connect(func() -> void:
		for r in 7:
			f.draw_circle(Vector2(0, -12) * size, (16.0 + 13.0 * r) * size, Color(1.0, 0.93, 0.66, 0.085))
		f.draw_colored_polygon(PackedVector2Array([Vector2(0, 4) * size, Vector2(-8, -8) * size, Vector2(-7, -20) * size, Vector2(0, -44) * size, Vector2(7, -20) * size, Vector2(8, -8) * size]), Color("fffbe2")))
	on.add_child(f)
	return f

## They tremble a little on their sticks, for a hand holds them.
func _process(delta: float) -> void:
	_clock += delta
	var i := 0
	for called: String in _puppets:
		var p: Sprite2D = _puppets[called]
		i += 1
		if called.begins_with("w"):
			p.offset.x = -p.texture.get_size().x * 0.5 + 18.0 * sin(_clock * 0.9 + i)
		elif called.begins_with("lamp"):
			p.rotation = 0.07 * sin(_clock * 1.7 + i * 2.0)
			p.offset.y = -p.texture.get_size().y * 0.6 + 7.0 * sin(_clock * 1.3 + i * 1.7)
		elif not called.ends_with("shore") and called != "moon":
			p.rotation = 0.030 * sin(_clock * 2.3 + i * 1.9) + 0.012 * sin(_clock * 5.1 + i)
	if _rain > 0.0:
		_drops.queue_redraw()

func _draw_the_rain() -> void:
	for i in 130:
		var r := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var x := fposmod(i * 173.0 + 40.0 * r - _clock * 90.0, 2600.0) - 340.0
		var y := fposmod(r * 1300.0 + _clock * (900.0 + 300.0 * r), 1240.0) - 120.0
		_drops.draw_line(Vector2(x, y), Vector2(x - 9.0, y + 62.0), Color(0.10, 0.06, 0.07, 0.55 * _rain), 3.0, true)

# ------------------------------------------------------------------ how it is told
func _tells(which: int) -> float:
	var words: String = LINES[which][0]
	_line.text = words
	_line.modulate.a = 0.0
	create_tween().tween_property(_line, "modulate:a", 1.0, 0.4)
	var file := VillageVoice.PLACE % ["keeper", words.md5_text().left(12)]
	if ResourceLoader.exists(file):
		_voice.stream = load(file)
		_voice.play()
		return _voice.stream.get_length() + 1.1
	return 2.2 + words.length() * 0.06

func _line_is_said(which: int, at_least := 0.0) -> void:
	var clock := get_tree().create_timer(maxf(_tells(which), at_least))
	var touched := [false]
	var goes := func() -> void: touched[0] = true
	_on_with_it.connect(goes, CONNECT_ONE_SHOT)
	while clock.time_left > 0.0 and not touched[0] and not _over:
		await get_tree().process_frame
	if _on_with_it.is_connected(goes):
		_on_with_it.disconnect(goes)
	create_tween().tween_property(_line, "modulate:a", 0.0, 0.25)
	if not _over:
		await get_tree().create_timer(0.3).timeout

func plays(story: VillageStory) -> void:
	story.music.play("tale", 1.0)
	story.cards.dark(false, 0.1)
	var up := create_tween()
	up.tween_property(_dark, "color:a", 0.0, 1.6)
	for k in LINES.size():
		if _over:
			break
		call("_scene_%d" % (k + 1))
		await _line_is_said(k, [6.5, 7.5, 7.5, 6.5, 8.0, 6.0, 9.0, 3.6, 7.0][k])
	story.music.play("", 2.0)
	_voice.stop()
	var down := create_tween()
	down.tween_property(_dark, "color:a", 1.0, 0.9 if not _over else 0.35)
	await down.finished
	story.cards.at_once_dark()
	var kept := VillageNotes.kept(VillageStory.KEPT)
	kept["tale"] = true
	VillageNotes.keep(VillageStory.KEPT, kept)

func _scene_1() -> void:
	_bring("near_shore", "near_shore", Vector2(-420, 1010), 1.0, 2, Vector2(0, 1))
	_goes("near_shore", Vector2(-130, 1010), 3.0)
	_bring("far_shore", "far_shore", Vector2(2340, 1010), 1.0, 2, Vector2(1, 1))
	_goes("far_shore", Vector2(2050, 1010), 3.0, 1.2)
	_bring("water", "water", Vector2(960, 1520), 1.35, 4)

func _scene_2() -> void:
	_bring("girl", "girl", Vector2(640, 905), 0.62, 3)
	_bring("boy", "boy", Vector2(1285, 905), 0.62, 3)
	await get_tree().create_timer(2.3).timeout
	if _over or not _puppets.has("girl"):
		return
	_bring("mother", "mother", Vector2(450, 890), 0.66, 3)
	_bring("scolds", "scolds", Vector2(1470, 890), 0.66, 3)
	await get_tree().create_timer(2.2).timeout
	if _over or not _puppets.has("girl"):
		return
	_bring("boat", "boat", Vector2(720, 985), 0.60, 5)
	_goes("boat", Vector2(1210, 985), 4.4)

func _scene_3() -> void:
	for who: String in ["girl", "boy", "mother", "scolds", "boat"]:
		_away(who)
	_drops.z_index = 6
	if _drops.get_parent() == null:
		_stage.add_child(_drops)
	create_tween().tween_property(self, "_rain", 1.0, 1.4)
	for c: Array in [["cloud1", Vector2(420, 330), 0.9], ["cloud2", Vector2(1010, 260), 1.15], ["cloud3", Vector2(1560, 340), 0.95]]:
		_bring(c[0], "cloud", (c[1] as Vector2) - Vector2(0, 260), c[2], 5)
		_goes(c[0], c[1], 2.2)
	create_tween().tween_property(_paint, "shader_parameter/bright", 0.72, 2.0)
	_goes("water", Vector2(960, 1392), 6.0, 0.6)
	_goes("near_shore", Vector2(-560, 1000), 6.0, 0.6)
	_goes("far_shore", Vector2(2480, 1000), 6.0, 0.6)

func _scene_4() -> void:
	create_tween().tween_property(self, "_rain", 0.0, 1.0)
	for c: String in ["cloud1", "cloud2", "cloud3"]:
		_away(c, 1.2)
	create_tween().tween_property(_paint, "shader_parameter/bright", 0.80, 1.5)
	_bring("moon", "moon", Vector2(1230, 700), 0.72, 0, Vector2(0.5, 0.5))
	_goes("moon", Vector2(1090, 270), 5.0)
	_bring("mother", "mother", Vector2(330, 865), 0.72, 3)
	_bring("father", "father", Vector2(150, 860), 0.76, 3)
	for i in 5:
		_lamp(i, 1.0 + 0.8 * i)

func _lamp(i: int, after: float) -> void:
	await get_tree().create_timer(after).timeout
	if _over or not _puppets.has("mother"):
		return
	var p := _bring("lamp%d" % i, "green_lamp", Vector2(470, 860), 0.72, 5, Vector2(0.5, 0.6))
	_flame(p, Vector2(-14, -8), 1.25)
	_goes("lamp%d" % i, Vector2(600 + 175 * ((i * 2) % 5) + 30 * (i % 2), 852 + 26 * (i % 3)), 7.0)

func _scene_5() -> void:
	var light := Node2D.new()
	light.name = "Answer"
	light.position = Vector2(1660, 838)
	light.z_index = 6
	light.scale = Vector2.ONE * 0.1
	_stage.add_child(light)
	_flame(light, Vector2.ZERO, 1.5)
	var t := create_tween()
	t.tween_interval(3.6)
	t.tween_property(light, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _scene_6() -> void:
	var light := _stage.get_node_or_null(^"Answer") as Node2D
	_goes("moon", Vector2(1500, 760), 2.4)
	var again := create_tween()
	again.tween_interval(2.5)
	again.tween_property(_puppets["moon"], "position", Vector2(700, 700), 0.0)
	again.tween_property(_puppets["moon"], "position", Vector2(960, 290), 3.0).set_trans(Tween.TRANS_SINE)
	if light != null:
		var t := create_tween()
		t.tween_property(light, "modulate:a", 0.0, 2.2)
		t.tween_callback(light.queue_free)
	create_tween().tween_property(_paint, "shader_parameter/bright", 0.62, 4.0)

func _scene_7() -> void:
	_bring("waits", "waits", Vector2(500, 868), 0.72, 3)
	_bring("old", "old", Vector2(10, 862), 0.78, 3)
	for i in 5:
		var p: Sprite2D = _puppets.get("lamp%d" % ((i * 3) % 5))
		if p != null:
			create_tween().tween_property(p, "modulate:a", 0.0, 0.9).set_delay(3.2 + 1.15 * i)
	create_tween().tween_property(_paint, "shader_parameter/bright", 0.42, 8.0)

func _scene_8() -> void:
	for who: String in ["waits", "old", "mother", "father"]:
		_away(who, 1.4)
	_away("moon", 2.0)

func _scene_9() -> void:
	for who: String in _puppets.keys():
		_away(who, 0.8)
	create_tween().tween_property(_paint, "shader_parameter/bright", 1.0, 1.8)
	_bring("water", "water", Vector2(960, 1470), 1.35, 4)
	_bring("finds", "finds", Vector2(1120, 1000), 1.15, 3)
	(_puppets["finds"] as Sprite2D).flip_h = true
	var p := _bring("lamp", "leaf_lamp", Vector2(240, 925), 1.15, 5, Vector2(0.5, 0.6))
	_flame(p, Vector2(-14, -10), 1.2)
	_goes("lamp", Vector2(840, 915), 4.2)
	var t := create_tween()
	t.tween_interval(4.0)
	t.tween_property(_stage, "scale", _stage.scale * 1.5, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(_stage, "position", _stage.position - Vector2(960 * 0.5, 720 * 0.5) * _stage.scale.x, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
