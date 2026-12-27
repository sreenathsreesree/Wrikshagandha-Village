extends CanvasLayer
class_name VillageHud

## The calm screen (founder's direction, 25 December 2026). In the village the
## game's HUD keeps only what helps: the Journal, Options, the bag when there
## is something in it, the sticks, and what appears when it is needed (Stand
## Up, someone speaking). The score, the discovery count, the daily target and
## the Collection button step aside. They are only hidden: every number is
## still kept and saved, and they return in the Meadow, which is unchanged.
##
## It adds: words beside what can be used (VillagePrompts), a short greeting on
## arrival, two choices in Options (the newcomer, the frame rate), and a quiet
## watch on the frame rate that lowers the picture's sharpness a step if the
## phone struggles.

const GREETING_SECONDS := 4.5
const QUIET_IN_VILLAGE := ["TopArea/TopColumn/TopBar/PointsPill", "TopArea/TopColumn/TopBar/DiscoveriesLabel",
	"TopArea/TopColumn/TopBar/MenuButtons/CollectionButton", "TopArea/TopColumn/TopBar/MenuButtons/DailyButton", "TopArea/TopColumn/TopBar/MenuButtons/MovementButton"]
## Sharpness steps (share of the screen's own resolution) and when to change.
const SHARPNESS := [1.0, 0.85, 0.72, 0.6]
## Slow is under two thirds of what was asked for.
const SLOW := 0.667
const WATCH_SECONDS := 4.0

var prompts: VillagePrompts
var _gait: VillageGaitButton
var _hud: GameHUD
var _view: Viewport
var _rate: Label
var _greeting: Label
## The settings' own sharpness (1 is the screen's), and whether the watch may lower it.
var sharpest := 1.0
var watching := true
var _greeted := false
var _sharpness := 0
var _slow_for := 0.0
var _rate_wait := 0.0

func setup(hud: GameHUD, player: Player, view: Viewport) -> void:
	_hud = hud
	_view = view
	prompts = VillagePrompts.new()
	prompts.name = "Prompts"
	prompts.player = player
	add_child(prompts)
	_gait = VillageGaitButton.new()
	_gait.name = "Gait"
	_gait.player = player as VillagePlayer
	add_child(_gait)
	_hud.get_node("ScreenButtons").resized.connect(_place_gait)
	_hud.get_node("ScreenButtons").item_rect_changed.connect(_place_gait)
	_place_gait.call_deferred()
	_greeting = _label(76, Color(1.0, 0.97, 0.90))
	_greeting.anchor_right = 1.0
	_greeting.offset_top = 96.0
	_greeting.offset_bottom = 210.0
	_greeting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_greeting.modulate.a = 0.0
	_rate = _label(30, Color(1, 1, 1, 0.85))
	_rate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_rate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_rate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_rate.offset_right = -260.0
	_rate.offset_bottom = -28.0
	_rate.visible = VillageSettings.show_frame_rate
	VillageSettings.on_change(_on_settings_changed)
	_add_options()

## Above the bag and the basket, by the right thumb.
func _place_gait() -> void:
	var buttons := (_hud.get_node("ScreenButtons") as Control).get_global_rect()
	_gait.position = Vector2(buttons.end.x - VillageGaitButton.SIZE, buttons.position.y - VillageGaitButton.SIZE - 26.0)

func _on_settings_changed() -> void:
	_rate.visible = VillageSettings.show_frame_rate

func enter_area(area_id: String, calm: bool) -> void:
	for path: String in QUIET_IN_VILLAGE:
		(_hud.get_node(path) as Control).visible = not calm
	prompts.visible = calm
	prompts.set_process(calm)
	_greeting.visible = area_id == "village"
	if area_id == "village" and not _greeted:
		_greeted = true
		_greeting.text = "Wrikshagandha"
		var tween := create_tween()
		tween.tween_interval(0.8)
		tween.tween_property(_greeting, "modulate:a", 1.0, 1.4)
		tween.tween_interval(GREETING_SECONDS)
		tween.tween_property(_greeting, "modulate:a", 0.0, 1.8)

func _label(font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_shadow_color", Color(0.18, 0.10, 0.04, 0.55))
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.add_theme_constant_override("shadow_outline_size", 10)
	add_child(label)
	return label

func _process(delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	_rate_wait -= delta
	if _rate.visible and _rate_wait <= 0.0:
		_rate_wait = 0.5
		_rate.text = "%d fps · %d draws · %d%%" % [fps, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), int(_view.scaling_3d_scale * 100.0)]
	_slow_for = _slow_for + delta if watching and fps > 0.0 and fps < SLOW * (Engine.max_fps if Engine.max_fps > 0 else 60) and Engine.get_process_frames() > 240 else 0.0
	if _slow_for > WATCH_SECONDS and _sharpness < SHARPNESS.size() - 1 and OS.has_feature("mobile"):
		_slow_for = 0.0
		_sharpness += 1
		sharpen()

## Shows the picture as sharp as it may be now.
func sharpen() -> void:
	if not watching:
		_sharpness = 0
	_view.scaling_3d_scale = clampf(sharpest * SHARPNESS[_sharpness], 0.5, 1.0)

## Two rows in the game's own Options sheet, in its own style, made here so its
## scene stays as it is.
func _add_options() -> void:
	var column := _hud.options_screen.get_node("Panel/VBoxContainer") as VBoxContainer
	var note := column.get_node("NoteLabel") as Label
	note.text = "For trying the world's light. Not saved: the village opens at 7:30 in the morning."
	var row := HBoxContainer.new()
	row.name = "VillageRow"
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	column.move_child(row, column.get_node("FixedCard").get_index() + 1)
	_choice(row, "Newcomer", func() -> String: return "Woman" if VillageSettings.newcomer == "woman" else "Man",
		func() -> void: VillageSettings.set_newcomer("man" if VillageSettings.newcomer == "woman" else "woman"))
	_choice(row, "Frame rate", func() -> String: return "Shown" if VillageSettings.show_frame_rate else "Hidden",
		func() -> void: VillageSettings.set_show_frame_rate(not VillageSettings.show_frame_rate))

func _choice(parent: Control, title: String, value: Callable, change: Callable) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"RowCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	card.add_child(line)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 36)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(label)
	var button := Button.new()
	button.custom_minimum_size = Vector2(180, 74)
	button.theme_type_variation = &"SecondaryButton"
	button.text = value.call()
	button.pressed.connect(func() -> void:
		change.call()
		button.text = value.call())
	line.add_child(button)
