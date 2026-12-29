extends Control
class_name BlockoutWidgets

## The village's screen (founder's picture, 26 December 2026): round buttons
## of dark wood and brass. Left: journal, options. Right, by the thumb: the
## hand that uses whatever is near (it glows when there is something), run or
## walk, the bag. Top right: a round little map that shows which way one
## faces; touching it opens the large one. The village's own pages open from
## here (settings, journal, bag); the game's older sheets are set aside, not
## changed. A small sign says when the journal has a new page, and whatever is
## picked flies into the bag.

const EDGE := 26.0
const INTERACT := 138.0
const RUN := 98.0
const BAG := 118.0
const MENU := 98.0
const ROUND_MAP := 222.0
const GAP := 20.0
## How far the little map sees (m).
const SEES := 21.0
const PICTURE := preload("res://assets/village/ui/village_from_above.png")

var hud: GameHUD
var player: VillagePlayer
var map: BlockoutMap
var prompts: BlockoutPrompts
var interact: VillageRoundButton
var _run: VillageRoundButton
var _bag: VillageRoundButton
var _journal: VillageRoundButton
var _options: VillageRoundButton
var settings: VillageSettingsPage
var journal: VillageJournalPage
var bag: VillageBagPage
## Everything that opens over the whole screen; others may add theirs.
var pages: Array[VillagePage] = []
## Asked where the current task is, in the area (VillageTasks); INF: nowhere.
var task_at: Callable
var _task_pin: Node2D
var _share := 1.0
var _sign: Control
var _signs: Array[String] = []
var _sign_tween: Tween
## Written while the screen was quiet: said when the buttons are back.
var _later := ""
var _little: TextureRect
var _look: ShaderMaterial
var _arrow: Control
## Where something is going on: a small flower each, at the rim when it is farther off.
var _going_on: Array[Node2D] = []
var _rest: Tween

func setup(of_hud: GameHUD, of_player: VillagePlayer, of_map: BlockoutMap, of_prompts: BlockoutPrompts) -> void:
	hud = of_hud
	player = of_player
	map = of_map
	prompts = of_prompts
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_little_map()
	settings = VillageSettingsPage.new()
	journal = VillageJournalPage.new()
	bag = VillageBagPage.new()
	pages = [settings, journal, bag]
	for page in pages:
		add_child(page)
	journal.wants_the_map.connect(_on_place_wanted)
	_journal = _add("book", MENU, 0.60, "", journal.open)
	_options = _add("gear", MENU, 0.58, "", settings.open)
	interact = _add("hand", INTERACT, 0.64, "", prompts.use_target)
	_run = _add("run", RUN, 0.66, "", func() -> void: player.set_running(not player.running))
	_bag = _add("pouch", BAG, 0.72, "", bag.open)
	prompts.target_changed.connect(_on_target_changed)
	player.pace_changed.connect(_on_pace_changed)
	player.animation_state_changed.connect(_on_player_state_changed)
	_light(false)
	_dress_the_rest()
	_make_sign()
	get_viewport().size_changed.connect(_lay_out.call_deferred)
	_lay_out.call_deferred()

func _add(sign_: String, wide: float, share: float, word: String, does: Callable) -> VillageRoundButton:
	var b := VillageRoundButton.make(sign_, wide, share, word)
	b.pressed.connect(does)
	b.covered = _is_covered
	add_child(b)
	return b

func _on_target_changed(thing: Interactable) -> void:
	_light(thing != null)

func _on_pace_changed(running: bool) -> void:
	_run.lit = running

func _on_player_state_changed(state: int, _previous: int) -> void:
	_step_aside(state == Player.AnimState.SEATED)

## A sheet is open over the buttons, or they are still fading in.
func _is_covered() -> bool:
	return modulate.a < 0.5 or is_page_open()

## Is something open over the whole screen?
func is_page_open() -> bool:
	if map.is_open() or pages.any(func(page: VillagePage) -> bool: return page.is_open()):
		return true
	for sheet: Control in [hud.journal_screen, hud.options_screen, hud.inventory_screen, hud.basket_screen, hud.collection_screen, hud.daily_screen]:
		if sheet.visible:
			return true
	return false

func _light(on: bool) -> void:
	interact.lit = on
	interact.modulate.a = 1.0 if on else 0.55

## While resting the screen is quiet.
func _step_aside(resting: bool) -> void:
	if _rest != null:
		_rest.kill()
	_rest = create_tween()
	if not resting:
		visible = true
	_rest.tween_property(self, "modulate:a", 0.0 if resting else 1.0, 0.4)
	if resting:
		_rest.tween_callback(hide)
	else:
		_rest.tween_callback(func() -> void:
			if _later != "":
				var id := _later
				_later = ""
				note_written(id))

func _make_little_map() -> void:
	_little = TextureRect.new()
	_little.texture = PICTURE
	_little.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_little.size = Vector2.ONE * (ROUND_MAP - 18.0)
	_look = ShaderMaterial.new()
	_look.shader = preload("res://shaders/village/round_map.gdshader")
	_look.set_shader_parameter("reach", SEES / (map.half.x * 2.0))
	_little.material = _look
	_little.gui_input.connect(func(event: InputEvent) -> void:
		var touch := event as InputEventMouseButton
		if touch != null and touch.pressed and touch.button_index == MOUSE_BUTTON_LEFT:
			AmbientAudioManager.play_ui_feedback()
			map.open())
	add_child(_little)
	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(func() -> void: VillageSkin.draw(_arrow, "arrow", Vector2.ZERO, 46.0))
	_little.add_child(_arrow)
	_arrow.position = _little.size * 0.5
	var rim := Control.new()
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.position = _little.size * 0.5
	rim.draw.connect(func() -> void: VillageSkin.draw(rim, "frame", Vector2.ZERO, ROUND_MAP))
	_little.add_child(rim)
	for i in 3:
		var flower := Node2D.new()                       # it moves with every step, and is drawn once
		flower.visible = false
		flower.draw.connect(func() -> void:
			VillageSkin.draw(flower, "round", Vector2.ZERO, 44.0)
			VillageSkin.sign(flower, "lotus", Vector2.ZERO, 34.0, Color("ffb84a")))
		_little.add_child(flower)
		_going_on.append(flower)
	_task_pin = Node2D.new()
	_task_pin.visible = false
	_task_pin.draw.connect(func() -> void:
		for o: Array in [[Vector2(1.5, 2.5), 50.0, Color(0.1, 0.05, 0.02, 0.5)], [Vector2.ZERO, 53.0, Color("5a1a10")], [Vector2.ZERO, 45.0, Color("ffb43c")]]:
			VillageSkin.sign(_task_pin, "pin", (o[0] as Vector2) - Vector2(0, 18), o[1], o[2]))
	_little.add_child(_task_pin)

## The buttons that belong to resting and talking wear the same dress.
func _dress_the_rest() -> void:
	hud.top_bar.visible = false
	hud.screen_buttons.visible = false
	var up := hud.stand_up_button
	up.text = "Stand up"
	up.custom_minimum_size = Vector2(210, 82)
	up.offset_right = up.offset_left + 210.0
	up.offset_top = up.offset_bottom - 82.0
	var mute := hud.mute_button
	mute.custom_minimum_size = Vector2(82, 82)
	mute.offset_right = mute.offset_left + 82.0
	mute.offset_top = mute.offset_bottom - 82.0
	mute.add_theme_font_size_override("font_size", 36)
	VillageSkin.words(up, 35)
	for b: Button in [up, mute]:
		for state in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var plate := VillagePlate.new()
		plate.show_behind_parent = true
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(plate)
	hud._apply_safe_area()
	var speech := hud.speech_panel as SpeechPanel
	var wood := StyleBoxFlat.new()
	wood.bg_color = Color(0.17, 0.105, 0.065, 0.95)
	wood.border_color = Color("d9ae6a")
	wood.set_border_width_all(3)
	wood.set_corner_radius_all(30)
	wood.content_margin_left = 36.0
	wood.content_margin_right = 30.0
	wood.content_margin_top = 20.0
	wood.content_margin_bottom = 20.0
	wood.shadow_color = Color(0, 0, 0, 0.35)
	wood.shadow_size = 10
	speech.panel.add_theme_stylebox_override("panel", wood)
	VillageSkin.words(speech.name_label, 36, VillageSkin.GOLD)
	VillageSkin.words(speech.line_label, 34)
	VillageSkin.words(speech.progress_label, 22, Color(VillageSkin.CREAM, 0.55))
	for b: Button in [speech.next_button, speech.close_button]:
		VillageSkin.words(b, 32)
		for state in ["normal", "hover", "pressed"]:
			var plate := wood.duplicate() as StyleBoxFlat
			plate.shadow_size = 0
			plate.set_corner_radius_all(26)
			plate.bg_color = Color("6b3f22") if state == "pressed" else Color("4a2c1a") if b == speech.next_button else Color(0, 0, 0, 0)
			plate.content_margin_left = 24.0
			plate.content_margin_right = 24.0
			plate.content_margin_top = 10.0
			plate.content_margin_bottom = 10.0
			b.add_theme_stylebox_override(state, plate)

## Everything keeps clear of the phone's own cut-outs, as the game's HUD does.
func _lay_out() -> void:
	var left := float(hud.top_area.get_theme_constant("margin_left")) + 4.0
	var top := float(hud.top_area.get_theme_constant("margin_top")) + 4.0
	var right := size.x + hud.screen_buttons.offset_right - 4.0
	var bottom := size.y + hud.screen_buttons.offset_bottom - 8.0
	for b: Array in [[_journal, MENU], [_options, MENU], [interact, INTERACT], [_run, RUN], [_bag, BAG]]:
		if not is_equal_approx((b[0] as VillageRoundButton).wide, float(b[1]) * _share):
			(b[0] as VillageRoundButton).resize(float(b[1]) * _share)
	var menu := MENU * _share
	_journal.put(Vector2(left + menu * 0.5, top + menu * 0.5))
	_options.put(Vector2(left + menu * 1.5 + GAP, top + menu * 0.5))
	_little.position = Vector2(right - ROUND_MAP * 0.5, top + ROUND_MAP * 0.5 + 4.0) - _little.size * 0.5
	_sign.position = Vector2((size.x - _sign.size.x) * 0.5, top + 6.0)
	var thumb := right - INTERACT * _share * 0.5
	var y := bottom - BAG * _share * 0.5
	_bag.put(Vector2(thumb, y))
	y -= (BAG + RUN) * _share * 0.5 + GAP
	_run.put(Vector2(thumb, y))
	y -= (RUN + INTERACT) * _share * 0.5 + GAP
	interact.put(Vector2(thumb, y))

## The settings have changed the buttons' size, or whether the little map shows.
func arrange() -> void:
	_share = float(VillageChoices.of("button_size")) / 100.0
	_little.visible = VillageChoices.of("little_map")
	_lay_out()

## The phone's back button: true if something was open and is closed now.
func close_what_is_open() -> bool:
	if map.is_open():
		map.close()
		return true
	for page in pages:
		if page.is_open():
			page.close()
			return true
	return false

func _on_place_wanted(called: String, x: float, z: float) -> void:
	journal.close()
	map.open_at(called, x, z)

# --- Small signs ------------------------------------------------------------------

## A plate at the top with a book and a name; touching it opens that page.
func _make_sign() -> void:
	_sign = Control.new()
	_sign.size = Vector2(620, 92)
	_sign.modulate.a = 0.0
	_sign.visible = false
	_sign.draw.connect(_draw_sign)
	_sign.gui_input.connect(func(event: InputEvent) -> void:
		var touch := event as InputEventMouseButton
		if touch != null and touch.pressed and touch.button_index == MOUSE_BUTTON_LEFT and not _signs.is_empty():
			AmbientAudioManager.play_ui_feedback()
			_sign.visible = false
			journal.open())
	add_child(_sign)

func _draw_sign() -> void:
	if _signs.is_empty():
		return
	VillagePage.pill(_sign, Rect2(Vector2.ZERO, _sign.size))
	VillageSkin.draw(_sign, "round", Vector2(48, 46), 104.0)
	VillageSkin.draw(_sign, "book", Vector2(48, 46), 66.0)
	var font := VillageSkin.font()
	_sign.draw_string(font, Vector2(116, 37), "Written in the journal", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, VillageSkin.GOLD)
	_sign.draw_string(font, Vector2(116, 73), VillagePages.name_of(_signs[0]), HORIZONTAL_ALIGNMENT_LEFT, _sign.size.x - 150.0, 34, VillageSkin.CREAM)

func note_written(id: String) -> void:
	journal.is_new(id)
	if not visible or modulate.a < 0.5 or not (get_parent() as CanvasLayer).visible:
		_later = id
		return
	if not VillageChoices.of("notes"):
		return
	_signs = [id]
	var called := VillagePages.name_of(id)
	_sign.size.x = maxf(430.0, 176.0 + VillageSkin.font().get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x)
	_sign.position.x = (size.x - _sign.size.x) * 0.5
	_sign.visible = true
	_sign.queue_redraw()
	if _sign_tween != null:
		_sign_tween.kill()
	_sign_tween = create_tween()
	_sign_tween.tween_property(_sign, "modulate:a", 1.0, 0.5)
	_sign_tween.tween_interval(3.6)
	_sign_tween.tween_property(_sign, "modulate:a", 0.0, 0.8)
	_sign_tween.tween_callback(_sign.hide)

## Something was picked: its picture rises from the place and goes into the bag.
func take_in(what: String, from: Vector3) -> void:
	bag.look_at_first(what)
	var camera := get_viewport().get_camera_3d()
	if camera == null or not visible:
		return
	var start := size * 0.5 if camera.is_position_behind(from) else camera.unproject_position(from)
	var into := _bag.position + _bag.size * 0.5
	var thing := Control.new()
	thing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thing.draw.connect(func() -> void:
		VillageSkin.draw(thing, "lit", Vector2.ZERO, 128.0)
		VillageGoods.draw(thing, what, Vector2.ZERO, 104.0)
		var word := VillageGoods.called(what)
		var wide := VillageSkin.font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 48.0
		VillagePage.pill(thing, Rect2(-wide * 0.5, 74, wide, 54))
		thing.draw_string(VillageSkin.font(), Vector2(-wide * 0.5, 111), word, HORIZONTAL_ALIGNMENT_CENTER, wide, 32, VillageSkin.CREAM))
	add_child(thing)
	thing.position = start
	thing.scale = Vector2.ONE * 0.3
	var up := start + Vector2(0, -90)
	var tween := create_tween()
	tween.tween_property(thing, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(thing, "position", up, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.75)
	tween.tween_property(thing, "position", into, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(thing, "scale", Vector2.ONE * 0.35, 0.55)
	tween.tween_callback(thing.queue_free)
	tween.tween_property(_bag, "lit", true, 0.0)
	tween.tween_interval(0.9)
	tween.tween_property(_bag, "lit", false, 0.0)

func _process(_delta: float) -> void:
	if player == null or map.area == null:
		return
	var at := map.area.to_local(player.global_position)
	_look.set_shader_parameter("centre", Vector2(at.x / map.half.x, at.z / map.half.y) * 0.5 + Vector2(0.5, 0.5))
	_arrow.rotation = -player.visual.global_rotation.y
	var task: Vector3 = task_at.call() if task_at.is_valid() else Vector3.INF
	_task_pin.visible = task.is_finite()
	if task.is_finite():
		_task_pin.position = _on_the_little_map(task, at)
	var on := map.what_is_on()
	for i in _going_on.size():
		_going_on[i].visible = i < on.size() and (not task.is_finite() or VillageFestival.flat(on[i][1], task) > BlockoutMap.SAME_PLACE)
		if _going_on[i].visible:
			_going_on[i].position = _on_the_little_map(on[i][1], at)

func _on_the_little_map(there: Vector3, at: Vector3) -> Vector2:
	return _little.size * 0.5 + (Vector2(there.x - at.x, there.z - at.z) / SEES).limit_length(0.86) * _little.size.x * 0.5
