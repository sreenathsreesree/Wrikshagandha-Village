extends Npc
class_name BlockoutHost

## Malli, the flower seller who keeps water for travellers: the first person
## anyone meets (founder's request, 26 December 2026). She sits on a low stool
## in her shop and ties jasmine; she looks up when someone comes near, raises a
## hand once, and offers water. She gives no tasks. What she says is small and
## changes with the time of day. The game's own Npc in everything others rely
## on; like the sage, she does not walk. Her body is made from the village's
## older woman until her own sheet comes (tools/art/village/malli).

## Said to the air, with no panel: the shell shows it as a line on the screen.
## Nothing: that line goes, because she is being talked with.
signal said(words: String)

@export var model: Node3D
@export var clips: AnimationLibrary
@export var welcome: DialogueDefinition
@export var talk_by_phase: Dictionary = {}
@export_multiline var greeting: String = ""
@export_multiline var after_water: String = ""

const GONE_BEYOND := 13.0
## She notices someone this near (m).
var sees_within := 8.5
const TURN_LIMIT := 1.10
const LOOK_SPEED := 2.6
const BLEND := 0.35
## The height of her eyes, sitting, and how the turn is shared.
var eyes := 0.92
const NECK_SHARE := 0.4
## One talk is no longer than this.
const MOST_LINES := 9
## Something new to say at another time of day (after at least so long), or after so long in any case (s).
const NEWS_SOON := 90
const NEWS_LATER := 1500
## How far her head is bent over the flowers.
var bent := 0.30

var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _neck := -1
var _head := -1
var _panel: SpeechPanel
var _met := false
var _greeted := false
var _offered := false
var _speaking := false
var _talks_for := 0.0
var voice: VillageVoice
## The line on the panel that was last said aloud.
var _said_line := ""
var _yaw := 0.0
var _pitch := 0.30
var _phase := ""
## The last garland, which has its own words (BlockoutGarland); what of it is on her lips.
var garland: BlockoutGarland
var _of_the_garland := ""

func _ready() -> void:
	definition = definition.duplicate() as NpcDefinition      # her lines change with the day; the data file does not
	super()
	_met = Relationships.get_friendship(definition.id) > 0
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_neck = _skeleton.find_bone("neck_01")
	_head = _skeleton.find_bone("Head")
	_animation = AnimationPlayer.new()
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	model.add_child(_animation)
	_animation.root_node = NodePath("..")
	_animation.add_animation_library("", clips)
	_animation.play(_named(&"work"))
	voice = VillageVoice.of(definition.id, eyes)
	add_child(voice)
	_choose_words()

func _physics_process(_delta: float) -> void:
	if _time_of_day == null:
		_time_of_day = get_tree().get_first_node_in_group(WorldSimulation.TIME_GROUP) as TimeOfDay
		return
	var phase := _time_of_day.get_phase_for_fraction(TimePreview.presented(_time_of_day.day_fraction))
	if phase != _phase:
		_phase = phase
		_choose_words()

func _process(delta: float) -> void:
	if _panel == null:
		_hear_the_panel()
	var player := _find_player()
	var away := _flat_distance(player.global_position) if player != null else INF
	var speaking := _panel != null and _panel.visible and _panel.get_speaker() == talk
	if speaking and not _speaking:
		said.emit("")
	if speaking and _panel.line_label.text != _said_line:
		_said_line = _panel.line_label.text
		_talks_for = voice.say(_said_line)
	elif _speaking and not speaking:
		_said_line = ""
		_talks_for = 0.0
		voice.hush()
	_speaking = speaking
	_talks_for = maxf(0.0, _talks_for - delta)
	if away <= sees_within and not _greeted and _is_free():
		_greeted = true
		_play(_named(&"greet"))
		if not _offered and not VillageStory.on:
			_offered = true
			said.emit(greeting)
			voice.say(greeting)
	elif away > GONE_BEYOND:
		_greeted = false
	if _talks_for > 0.0 or speaking and voice.stream == null:
		_play(_named(&"talk"))
	elif _animation.current_animation != _named(&"greet"):
		_play(_named(&"work"))
	_animation.advance(delta)
	_look(player if away <= GONE_BEYOND else null, delta)

## Someone has drunk from her pots.
func water_was_taken() -> void:
	if VillageStory.on:
		return
	said.emit(after_water)
	_talks_for = maxf(3.4, voice.say(after_water))

## What the body does for working, greeting and talking; and whether it may stop
## to greet. The Banyan Keeper, who also walks, answers these for himself.
func _named(what: StringName) -> StringName:
	return what

func _is_free() -> bool:
	return true

## Speaking just now, to anybody.
func is_talking() -> bool:
	return _speaking or _talks_for > 0.0

## Ready to tell a story to whoever has sat down.
func can_tell() -> bool:
	return true

func _play(clip: StringName) -> void:
	if _animation.current_animation != clip:
		_animation.play(clip, BLEND)

## Her face follows whoever is near, no farther than a neck comfortably goes;
## with nobody there it is bent over the flowers.
func _look(at: Node3D, delta: float) -> void:
	var yaw := 0.0
	var pitch := bent
	if at != null:
		var way := visual.global_transform.affine_inverse() * (at.global_position + Vector3.UP * 1.5) - Vector3.UP * eyes
		yaw = atan2(way.x, way.z)
		yaw = clampf(yaw, -TURN_LIMIT, TURN_LIMIT) if absf(yaw) < 2.3 else 0.0
		pitch = clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.35, 0.2)
	var ease := 1.0 - exp(-LOOK_SPEED * delta)
	_yaw = lerpf(_yaw, yaw, ease)
	_pitch = lerpf(_pitch, pitch, ease)
	for share: Array in [[_neck, NECK_SHARE], [_head, 1.0 - NECK_SHARE]]:
		var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(share[0])).basis.get_rotation_quaternion()
		var turn := Quaternion(Vector3.UP, _yaw * share[1]) * Quaternion(Vector3.RIGHT, _pitch * share[1])      # in her own space, whatever way the bone lies
		_skeleton.set_bone_pose_rotation(share[0], (above.inverse() * turn * above) * _skeleton.get_bone_pose_rotation(share[0]))

## The game's one speech panel; it may come into being after she does.
func _hear_the_panel() -> void:
	_panel = get_tree().get_first_node_in_group(SpeechPanel.GROUP) as SpeechPanel
	if _panel != null:
		_panel.conversation_ended.connect(_on_talked)

func choose_words() -> void:
	if not _speaking:
		_choose_words()

## She speaks for so long, to nobody through the panel.
func speaks_for(seconds: float) -> void:
	_talks_for = seconds

## Tells one line of a story aloud; how long the voice takes (s), 0 without one.
func tells(words: String) -> float:
	var takes := voice.say(words)
	speaks_for(takes if takes > 0.0 else minf(2.0 + words.length() * 0.03, 5.0))
	return takes

## The story is over, or left.
func falls_silent() -> void:
	_talks_for = 0.0
	voice.hush()

## The panel has just opened on her words: its last button says what it does.
func panel_opened(panel: SpeechPanel) -> void:
	if _of_the_garland != "" and garland != null:
		panel._end_text = garland.last_word(_of_the_garland)
		panel._show_line()

## Something that cannot wait: flowers to give, a garland to take.
func _is_wanted() -> bool:
	return _of_the_garland in ["give", "take", "after"]

## What there is to say now is said in one talk; then no word more until another
## time of day, or a good while later (founder, 27 December 2026).
func has_something_to_say() -> bool:
	return not _met or _is_wanted() or VillageNotes.has_news(definition.id, _phase, NEWS_SOON, NEWS_LATER)

func _choose_words() -> void:
	_of_the_garland = garland.what_she_says(_met) if garland != null else ""
	var all := PackedStringArray()
	if not _met and welcome != null:
		all.append_array(welcome.lines)
		if _of_the_garland == "ask":
			all.append_array((load(BlockoutGarland.LINES % "ask") as DialogueDefinition).lines)
		elif garland == null:
			_add_the_time_of_day(all)
	elif _of_the_garland != "":
		all.append_array((load(BlockoutGarland.LINES % _of_the_garland) as DialogueDefinition).lines)
		if not _is_wanted():
			_add_the_time_of_day(all)
	else:
		_add_the_time_of_day(all)
	var now := DialogueDefinition.new()
	now.id = definition.id + "_now"
	now.lines = all
	definition.dialogue = now

func _add_the_time_of_day(all: PackedStringArray) -> void:
	for d: DialogueDefinition in talk_by_phase.get(_phase, []):
		if all.size() + d.lines.size() <= MOST_LINES:
			all.append_array(d.lines)

func _on_talked(speaker: Node, completed: bool) -> void:
	if speaker != talk or not completed:
		return
	if garland != null:
		garland.was_said(_of_the_garland)
	_met = true
	VillageNotes.talked(definition.id, _phase)
	_choose_words.call_deferred()
