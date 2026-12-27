extends Control
class_name VillagePrompts

## A few quiet words beside whatever the player can use right now: "Sit",
## "Talk", "Draw water". Anything that wants one joins the group and carries
## the words as metadata; the nearest one within reach is shown, above it in
## the world, and goes when the player walks on. Tapping the words does what
## tapping the thing itself does. Nothing is counted and nothing is listed.

const GROUP := &"village_prompt"
const WORDS := &"prompt"
## Height (m) above the thing where the words sit; metadata "prompt_height".
const HEIGHT := &"prompt_height"
const REACH := 2.7
const FADE := 7.0

var player: Player
var _target: Interactable
var _pill: Button

static func offer(thing: Interactable, words: String, height: float) -> void:
	thing.set_meta(WORDS, words)
	thing.set_meta(HEIGHT, height)
	thing.add_to_group(GROUP)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill = Button.new()
	_pill.focus_mode = Control.FOCUS_NONE
	_pill.add_theme_font_size_override("font_size", 38)
	for state in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.97, 0.93, 0.83, 0.92) if state != "pressed" else Color(0.90, 0.82, 0.64, 0.95)
		box.set_corner_radius_all(36)
		box.content_margin_left = 34.0
		box.content_margin_right = 34.0
		box.content_margin_top = 14.0
		box.content_margin_bottom = 14.0
		box.shadow_color = Color(0.2, 0.12, 0.05, 0.28)
		box.shadow_size = 8
		_pill.add_theme_stylebox_override(state, box)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		_pill.add_theme_color_override(state, Color(0.33, 0.20, 0.12))
	_pill.modulate.a = 0.0
	_pill.visible = false
	_pill.pressed.connect(_on_pressed)
	add_child(_pill)

func _process(delta: float) -> void:
	var next := _nearest()
	if next != null and next != _target and _pill.modulate.a < 0.05:
		_target = next
		_pill.text = String(_target.get_meta(WORDS))
		_pill.reset_size()
	var shown := next != null and next == _target
	_pill.modulate.a = move_toward(_pill.modulate.a, 1.0 if shown else 0.0, FADE * delta)
	if shown and _pill.text != String(_target.get_meta(WORDS)):
		_pill.text = String(_target.get_meta(WORDS))      # its words may change while it is near
		_pill.reset_size()
	_pill.visible = _pill.modulate.a > 0.01
	_pill.disabled = not shown
	if _pill.visible and is_instance_valid(_target) and _target.is_inside_tree():
		var camera := get_viewport().get_camera_3d()
		var at := _target.global_position + Vector3.UP * float(_target.get_meta(HEIGHT, 1.2))
		if camera == null or camera.is_position_behind(at):
			_pill.visible = false
			return
		var spot := camera.unproject_position(at) - Vector2(_pill.size.x * 0.5, _pill.size.y)
		_pill.position = spot.clamp(Vector2(24, 24), size - _pill.size - Vector2(24, 24))
	elif not shown:
		_target = null

func _nearest() -> Interactable:
	if player == null or not player.is_inside_tree() or player.get_animation_state() == Player.AnimState.SEATED or AreaRouter.is_travelling():
		return null
	if get_tree().get_first_node_in_group(SpeechPanel.GROUP) != null and (get_tree().get_first_node_in_group(SpeechPanel.GROUP) as Control).visible:
		return null
	var best: Interactable = null
	var near := REACH
	for node in get_tree().get_nodes_in_group(GROUP):
		var thing := node as Interactable
		if thing == null or not thing.is_inside_tree() or thing.get_available_interaction_verbs().is_empty():
			continue
		var gap := thing.global_position - player.global_position
		var d := Vector2(gap.x, gap.z).length() - (0.35 if thing == _target else 0.0)
		if d < near:
			near = d
			best = thing
	return best

func _on_pressed() -> void:
	if is_instance_valid(_target) and _target.is_interaction_available():
		AmbientAudioManager.play_ui_feedback()
		InputManager.interact_target_requested.emit(_target)
