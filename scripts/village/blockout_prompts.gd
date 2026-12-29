extends VillagePrompts
class_name BlockoutPrompts

## The tag on whatever can be used right now: the hand and a word, held at the
## thing itself. It is only looked at: the thumb uses the round hand button at
## the right (BlockoutWidgets), which wears the same hand. A thing may say
## where on it the tag belongs (metadata "prompt_anchor", in its own space).

const ANCHOR := &"prompt_anchor"
## What lets others go first (metadata, m): the dog, when one is really with somebody.
## From how far off it is offered, for those who stand before one (m); else NEAR.
const REACHES := &"reaches"
const STANDS_BACK := &"stands_back"
const TALL := 58.0
const HAND := 78.0
## Far off the tag is a little smaller.
const SMALLEST := 0.78

## From how near (m) the hand offers itself: one is standing at the thing
## (founder, 27 December 2026: "when the player approaches a bit near").
const NEAR := 2.1
const STILL := 0.04
const WAIT := 1.2

signal target_changed(thing: Interactable)

var _tag: Control
var _plate: VillagePlate
var _word: Label
var _told: Interactable
var _wanted: Interactable
var _wait := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag = Control.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.modulate.a = 0.0
	add_child(_tag)
	_plate = VillagePlate.new()
	_tag.add_child(_plate)
	_word = Label.new()
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	VillageSkin.words(_word, 35)
	_tag.add_child(_word)
	var hand := Control.new()
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.draw.connect(func() -> void:
		VillageSkin.draw(hand, "round", Vector2(HAND, TALL) * 0.5, HAND)
		VillageSkin.draw(hand, "hand", Vector2(HAND, TALL) * 0.5, HAND * 0.64))
	_tag.add_child(hand)

## What the hand button would use, or null.
func get_target() -> Interactable:
	return _told if is_instance_valid(_told) else null

func get_words() -> String:
	return _word.text if _tag.visible else ""

## Uses it. Pressed in the middle of a walk, the hand means "stop, and do
## this": the walking thumb is let go, and once the feet are still it is done.
func use_target() -> void:
	if not is_instance_valid(_told) or not _told.is_interaction_available():
		return
	_wanted = _told
	_wait = WAIT
	if InputManager.move_vector.length() > STILL:
		InputManager._end_joystick()
	_do_what_is_wanted(0.0)

func _do_what_is_wanted(delta: float) -> void:
	if _wanted == null:
		return
	_wait -= delta
	if not is_instance_valid(_wanted) or _wait <= 0.0:
		_wanted = null
	elif InputManager.move_vector.length() <= STILL:
		InputManager.interact_target_requested.emit(_wanted)
		_wanted = null

func _process(delta: float) -> void:
	_do_what_is_wanted(delta)
	var next := _nearest()
	if next != null and next != _target and _tag.modulate.a < 0.05:
		_target = next
	var shown := next != null and next == _target
	_tag.modulate.a = move_toward(_tag.modulate.a, 1.0 if shown else 0.0, FADE * delta)
	_tag.visible = _tag.modulate.a > 0.01
	if next != _told:
		_told = next
		target_changed.emit(next)
	if not _tag.visible or not is_instance_valid(_target) or not _target.is_inside_tree():
		if not shown:
			_target = null
		return
	if _word.text != String(_target.get_meta(WORDS)):
		_word.text = String(_target.get_meta(WORDS))
		_lay_out()
	var camera := get_viewport().get_camera_3d()
	var at := _target.to_global(_target.get_meta(ANCHOR)) if _target.has_meta(ANCHOR) else _target.global_position + Vector3.UP * float(_target.get_meta(HEIGHT, 1.2))
	if camera == null or camera.is_position_behind(at):
		_tag.visible = false
		return
	_tag.scale = Vector2.ONE * clampf(7.5 / maxf(camera.global_position.distance_to(at), 0.1), SMALLEST, 1.0)
	var here := _tag.size * _tag.scale
	_tag.position = (camera.unproject_position(at) - Vector2(here.x * 0.5, here.y + 10.0)).clamp(Vector2(24, 24), size - here - Vector2(24, 24)).round()

## As VillagePrompts, but nearer.
func _nearest() -> Interactable:
	if player == null or not player.is_inside_tree() or player.get_animation_state() == Player.AnimState.SEATED or AreaRouter.is_travelling():
		return null
	var talk := get_tree().get_first_node_in_group(SpeechPanel.GROUP) as Control
	if talk != null and talk.visible:
		return null
	var best: Interactable = null
	var near := INF
	for node in get_tree().get_nodes_in_group(GROUP):
		var thing := node as Interactable
		if thing == null or not thing.is_inside_tree() or thing.get_available_interaction_verbs().is_empty():
			continue
		var gap := thing.global_position - player.global_position
		var d := Vector2(gap.x, gap.z).length() - (0.35 if thing == _target else 0.0)
		var turn := d + float(thing.get_meta(STANDS_BACK, 0.0))      # whose turn it is; within reach all the same
		if d < float(thing.get_meta(REACHES, NEAR)) and turn < near:
			near = turn
			best = thing
	return best

## The player has chosen another size for words.
func read_again() -> void:
	if _word != null and _word.text != "":
		_lay_out()

func _lay_out() -> void:
	var words := VillageSkin.font().get_string_size(_word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(35 * VillageSkin.reading)).x
	var from := HAND * 0.5
	_plate.position = Vector2(from, 0)
	_plate.size = Vector2(HAND * 0.5 + 14.0 + words + TALL * 0.5, TALL)
	_word.position = Vector2(HAND + 14.0, -2.0)
	_word.size = Vector2(words + 4.0, TALL)
	_tag.size = Vector2(from + _plate.size.x, TALL)
	_plate.queue_redraw()
