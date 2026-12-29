extends CanvasLayer
class_name VillageTitle

## The beginning of the game: the lotus pond at dusk with the great tree behind it, a few
## lamps on the water, and the name. From here the journey goes on where it was,
## or a new one begins. Nothing moves faster than a boat.

const LAYER_ := 11
const DUSK := 18.42
const FROM := Vector3(4.0, 1.5, 50.0)
const TO := Vector3(-3.4, 9.6, -8.0)

var shell: Node
var _open := false
var _root: Control
var _shade: TextureRect
var _name: Label
var _under: Label
var _row: VBoxContainer
var _asks: Label
var _eye: Camera3D
var _clock := 0.0
var _owed := 0.0

func setup() -> void:
	name = "Title"
	layer = LAYER_
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_shade = TextureRect.new()
	var ground := GradientTexture2D.new()
	ground.fill_from = Vector2(0, 0)
	ground.fill_to = Vector2(1, 0)
	ground.width = 128
	ground.height = 8
	ground.gradient = Gradient.new()
	ground.gradient.set_color(0, Color(0.05, 0.02, 0.04, 0.72))
	ground.gradient.set_color(1, Color(0.05, 0.02, 0.04, 0.0))
	_shade.texture = ground
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_shade.anchor_right = 0.62
	_shade.offset_right = 0.0
	_name = _words("Wrikshagandha", 128, VillageSkin.CREAM, 210.0, 170.0)
	_under = _words("The Night of Lamps", 46, VillageSkin.GOLD, 372.0, 70.0)
	_asks = _words("", 34, VillageSkin.CREAM, 470.0, 120.0)
	_asks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_asks.size.x = 760.0
	_row = VBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 20)
	_root.add_child(_row)
	_row.position = Vector2(150, 520)
	_eye = Camera3D.new()
	_eye.fov = 33.0
	add_child(_eye)
	visible = false
	set_process(false)

func _words(text: String, points: int, colour: Color, y: float, tall: float) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	VillageSkin.words(l, points, colour)
	l.add_theme_color_override("font_shadow_color", Color(0.10, 0.03, 0.05, 0.7))
	l.add_theme_constant_override("shadow_outline_size", 16)
	_root.add_child(l)
	l.position = Vector2(150, y)
	l.size = Vector2(1200, tall)
	return l

func is_open() -> bool:
	return _open

func open() -> void:
	_open = true
	visible = true
	shell.village_hud.visible = false
	shell.hud.visible = false
	shell.player.set_movement_locked(true)
	shell.day.keeps = false
	shell.day.put_clock(DUSK * 60.0)
	_eye.global_position = shell.area.to_global(FROM)
	_eye.look_at(shell.area.to_global(TO))
	_eye.current = true
	_offer()
	set_process(true)
	shell.story.cards.at_once_dark()
	shell.story.music.play("theme", 2.0)
	_root.modulate.a = 0.0
	await get_tree().create_timer(0.7).timeout
	_some_lamps()
	shell.story.cards.dark(false, 2.6)
	create_tween().tween_property(_root, "modulate:a", 1.0, 1.4).set_delay(1.0)

func _some_lamps() -> void:
	var lamps: VillageLamps = shell.today.lamps
	for i in 9:
		lamps.set_afloat(Vector3(1.6 + 2.8 * sin(i * 2.4), 0.0, 45.5 - 1.7 * i), Vector3(0.05, 0, 0.02))

func _offer() -> void:
	for b in _row.get_children():
		_row.remove_child(b)
		b.queue_free()
	_asks.text = ""
	var goes_on := VillageStory.has_begun()
	if goes_on:
		_button("Go on: " + ("the village" if VillageStory.is_over() else str(_where_it_was().name)), _go.bind(false), true)
	_button("A new journey", _ask if goes_on else _go.bind(true), not goes_on)
	_button("Settings", func() -> void: shell.widgets.settings.open())

func _where_it_was() -> Dictionary:
	return VillageStory.MISSIONS[clampi(int(VillageNotes.kept(VillageStory.KEPT).get("mission", 0)), 0, VillageStory.MISSIONS.size() - 1)]

func _button(words: String, does: Callable, lit := false) -> void:
	var b := VillageFilm._plate(words, does, 40)
	b.name = words.get_slice(":", 0).to_pascal_case()
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(430, 88)
	if lit:
		b.add_theme_stylebox_override("normal", VillageSkin.plate(88.0, true))
	_row.add_child(b)

## Beginning again leaves what one gathered and wrote; it is only the story that starts anew.
func _ask() -> void:
	for b in _row.get_children():
		_row.remove_child(b)
		b.queue_free()
	_asks.text = "Begin the story again from the first morning? Your journal, your bag and your keepsakes stay with you."
	_row.position.y = 620.0
	_button("Yes, begin again", _go.bind(true), true)
	_button("No, go back", func() -> void:
		_row.position.y = 520.0
		_offer())

func _go(anew: bool) -> void:
	if not _open:
		return
	for b in _row.get_children():
		(b as Button).disabled = true
	var story: VillageStory = shell.story
	story.music.play("", 1.8)
	create_tween().tween_property(_root, "modulate:a", 0.0, 0.8)
	await story.cards.dark(true, 1.6)
	if anew:
		story.begin_anew()
	shell.today.lamps._on_new_morning(1)
	set_process(false)
	visible = false
	shell.follow_camera._camera.current = true
	shell.village_hud.visible = true
	shell.hud.visible = true
	shell.day.keeps = true
	shell.player.set_movement_locked(false)
	_open = false
	shell.go_in()

## As if one sat in a boat.
func _process(delta: float) -> void:
	_clock += delta
	var at: Vector3 = shell.area.to_global(FROM + Vector3(1.3 * sin(_clock * 0.045), 0.04 * sin(_clock * 0.8), -1.4 * sin(_clock * 0.037)))
	_eye.global_position = at
	_eye.look_at(shell.area.to_global(TO + Vector3(0, 0.10 * sin(_clock * 0.5), 0)))
	_eye.rotate_object_local(Vector3.BACK, 0.004 * sin(_clock * 0.7))
