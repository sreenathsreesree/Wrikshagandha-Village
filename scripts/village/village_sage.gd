extends Npc
class_name VillageSage

## The old man under the banyan, whom everyone calls Tatayya. He sits; he does
## not wander. The game's own Npc in everything the others rely on (his
## definition, his NpcTalk), but nothing here moves his body from its mat.
##
## He looks at whoever comes near, lifts a hand to them once each time they
## come, and speaks with his hands while he speaks. What he says is small and
## changes with the time of day. He gives no tasks, and wants nothing.
##
## Provisional: who he is belongs to the story still being decided. He is not
## one of the Five Rishis, and nothing in him claims to be.

@export var model: Node3D
@export var clips: AnimationLibrary
@export var welcome: DialogueDefinition
@export var talk_by_phase: Dictionary = {}

## He sees someone this near (m); they have gone once they are this far.
const SEES_WITHIN := 6.5
const GONE_BEYOND := 10.0
const TURN_LIMIT := 1.05
const LOOK_SPEED := 2.4
const BLEND := 0.6
## The height of his eyes above the mat, and how the turn is shared.
const EYES := 0.80
const NECK_SHARE := 0.4

var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _neck := -1
var _head := -1
var _panel: SpeechPanel
var _greeted := false
var _speaking := false
var _yaw := 0.0
var _pitch := 0.0
var _phase := ""
var _met := false
var _turn := {}

func _ready() -> void:
	definition = definition.duplicate() as NpcDefinition      # his lines change with the day; the data file does not
	super()
	_met = Relationships.get_friendship(definition.id) > 0
	_skeleton = model.get_node(^"Skeleton3D") as Skeleton3D
	_neck = _skeleton.find_bone("neck")
	_head = _skeleton.find_bone("head")
	_animation = AnimationPlayer.new()
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	model.add_child(_animation)
	_animation.root_node = NodePath("..")
	_animation.add_animation_library("", clips)
	_animation.play("idle")
	_choose_words()

func _physics_process(_delta: float) -> void:
	if _time_of_day == null:
		_time_of_day = get_tree().get_first_node_in_group(WorldSimulation.TIME_GROUP) as TimeOfDay
		return
	var phase := _time_of_day.get_phase_for_fraction(_time_of_day.day_fraction)
	if phase != _phase:
		_phase = phase
		_choose_words()

## The game's one speech panel; it may come into being after he does.
func _hear_the_panel() -> void:
	_panel = get_tree().get_first_node_in_group(SpeechPanel.GROUP) as SpeechPanel
	if _panel != null:
		_panel.conversation_ended.connect(_on_talked)

func _process(delta: float) -> void:
	if _panel == null:
		_hear_the_panel()
	var player := _find_player()
	var away := _flat_distance(player.global_position) if player != null else INF
	var speaking := _panel != null and _panel.visible and _panel.get_speaker() == talk
	if speaking and not _speaking:
		var lens: Node = get_viewport().get_camera_3d()
		while lens != null and not lens is VillageCamera:
			lens = lens.get_parent()
		if lens != null:
			(lens as VillageCamera).look_past_to(global_position)
	_speaking = speaking
	if speaking:
		_play("talk")
	elif away <= SEES_WITHIN and not _greeted:
		_play("greet")
	elif _animation.current_animation != "greet":
		_play("idle")
	_greeted = speaking or (away <= SEES_WITHIN) or (_greeted and away < GONE_BEYOND)
	_animation.advance(delta)
	_look(player if away <= GONE_BEYOND else null, delta)

func _play(clip: StringName) -> void:
	if _animation.current_animation != clip:
		_animation.play(clip, BLEND)

## Turns his face to someone near, no farther than a neck comfortably goes.
func _look(at: Node3D, delta: float) -> void:
	var yaw := 0.0
	var pitch := 0.0
	if at != null:
		var way := model.global_transform.affine_inverse() * (at.global_position + Vector3.UP * 1.5) - Vector3.UP * EYES
		yaw = atan2(way.x, way.z)
		yaw = clampf(yaw, -TURN_LIMIT, TURN_LIMIT) if absf(yaw) < 2.3 else 0.0      # behind him: he lets them pass
		pitch = clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.35, 0.2)
	var ease := 1.0 - exp(-LOOK_SPEED * delta)
	_yaw = lerpf(_yaw, yaw, ease)
	_pitch = lerpf(_pitch, pitch, ease)
	for share: Array in [[_neck, NECK_SHARE], [_head, 1.0 - NECK_SHARE]]:
		var turn := Quaternion(Vector3.UP, _yaw * share[1]) * Quaternion(Vector3.RIGHT, _pitch * share[1])
		_skeleton.set_bone_pose_rotation(share[0], turn * _skeleton.get_bone_pose_rotation(share[0]))

func _choose_words() -> void:
	if not _met and welcome != null:
		definition.dialogue = welcome
		return
	var lines: Array = talk_by_phase.get(_phase, [])
	if not lines.is_empty():
		definition.dialogue = lines[int(_turn.get(_phase, 0)) % lines.size()]

func _on_talked(speaker: Node, completed: bool) -> void:
	if speaker != talk or not completed:
		return
	if _met:
		_turn[_phase] = int(_turn.get(_phase, 0)) + 1
	_met = true
	_choose_words.call_deferred()
