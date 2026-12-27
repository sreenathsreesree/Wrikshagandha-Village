extends Node3D
class_name PlayerCharacter

## The player's animated character (2026-12-03): the KinemIQ mannequin (CC0)
## and its clips, in place of the placeholder capsule. A view only, like the
## old Visual meshes: it sits under the Player's Visual node (which the
## controller turns to face the way it moves) and reads the Player's existing
## animation hook — get_animation_state() and its real speed — and never
## writes back into movement, interaction or sitting. It has no collider.
##
## Locomotion follows the body's real horizontal speed. The controller's top
## speed (4.3 m/s) is a jogging pace, so a part-pushed stick or the slow end
## of an arrival walks and full speed jogs: each clip plays at the rate that
## matches the speed (its natural speed, measured by the generator, over the
## real one) so the feet stay planted, and the two cross-fade between
## WALK_TO_JOG_FROM and WALK_TO_JOG_TO. Nothing here changes a speed. The
## sprint clip is in the library, unused (no sprint mechanic exists).
##
## Sitting: SEATED begins at the seat (the controller's own arrival) — the
## sit-down clip plays, then the sitting idle loops; leaving SEATED plays the
## stand-up clip (cut short into walking if the player sets off at once).
## While seated the character is drawn at the seat's exact point (the
## controller stops within a step of it), eased in and back out, so the
## clip's hips land on the seat.

## The clips' natural speeds (m/s, from tools/art/generate_character_animations.gd).
const WALK_CLIP_SPEED := 1.043
const JOG_CLIP_SPEED := 6.02
## Below this the body counts as still (idle); the controller's own WALK
## threshold is higher, so idle never flickers while drifting to a stop.
const IDLE_BELOW := 0.08
const MOVING_FULL_AT := 0.5
## The walk becomes a jog over this speed range (m/s).
const WALK_TO_JOG_FROM := 2.4
const WALK_TO_JOG_TO := 3.2
## Playback-rate limits, so a near-stop never freezes a clip and a fast walk
## never turns into a blur.
const WALK_PLAYBACK_LIMITS := Vector2(0.6, 2.5)
const JOG_PLAYBACK_LIMITS := Vector2(0.38, 1.1)
## How fast the blend weights follow the speed.
const BLEND_FOLLOW := 10.0
## Cross-fades (s).
const XFADE_MOVE := 0.25
const XFADE_SIT := 0.2
## While seated, the drawn character eases to the seat's exact point at this rate.
const SEAT_ALIGN_FOLLOW := 6.0

@export var library: AnimationLibrary

@onready var _animation_player: AnimationPlayer = $AnimationPlayer
@onready var _tree: AnimationTree = $AnimationTree

var _body: Player
var _playback: AnimationNodeStateMachinePlayback
var _was_seated: bool = false
var _moving: float = 0.0
var _gait: float = 0.0

func _ready() -> void:
	_body = owner as Player
	if library != null and not _animation_player.has_animation_library(""):
		_animation_player.add_animation_library("", library)
	_tree.tree_root = _build_tree()
	_tree.anim_player = _tree.get_path_to(_animation_player)
	_tree.active = true
	_playback = _tree.get("parameters/playback")

## idle / walk / jog in one blend tree ("move"), then the three seated states.
func _build_tree() -> AnimationNodeStateMachine:
	var move := AnimationNodeBlendTree.new()
	for clip in ["idle", "walk", "jog"]:
		var node := AnimationNodeAnimation.new()
		node.animation = clip
		move.add_node(clip, node)
	move.add_node("walk_rate", AnimationNodeTimeScale.new())
	move.add_node("jog_rate", AnimationNodeTimeScale.new())
	move.add_node("gait", AnimationNodeBlend2.new())
	move.add_node("moving", AnimationNodeBlend2.new())
	move.connect_node("walk_rate", 0, "walk")
	move.connect_node("jog_rate", 0, "jog")
	move.connect_node("gait", 0, "walk_rate")
	move.connect_node("gait", 1, "jog_rate")
	move.connect_node("moving", 0, "idle")
	move.connect_node("moving", 1, "gait")
	move.connect_node("output", 0, "moving")
	var machine := AnimationNodeStateMachine.new()
	machine.add_node("move", move)
	for clip in ["sit_down", "sitting", "stand_up"]:
		var node := AnimationNodeAnimation.new()
		node.animation = clip
		machine.add_node(clip, node)
	var begin := _transition(0.0, false)
	begin.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	machine.add_transition("Start", "move", begin)
	machine.add_transition("move", "sit_down", _transition(XFADE_SIT, false))
	machine.add_transition("sit_down", "sitting", _transition(XFADE_SIT, true))
	machine.add_transition("sitting", "stand_up", _transition(XFADE_SIT, false))
	machine.add_transition("sit_down", "stand_up", _transition(XFADE_SIT, false))
	machine.add_transition("stand_up", "move", _transition(XFADE_MOVE, true))
	machine.add_transition("stand_up", "sit_down", _transition(XFADE_SIT, false))
	return machine

## at_end: taken by itself when the clip ends; otherwise only on travel().
func _transition(xfade: float, at_end: bool) -> AnimationNodeStateMachineTransition:
	var t := AnimationNodeStateMachineTransition.new()
	t.xfade_time = xfade
	if at_end:
		t.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
		t.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	return t

func _physics_process(delta: float) -> void:
	if _body == null or _playback == null:
		return
	var real := _body.get_real_velocity()
	var speed := Vector2(real.x, real.z).length()
	var seated := _body.get_animation_state() == Player.AnimState.SEATED
	if seated != _was_seated:
		_was_seated = seated
		_playback.travel("sit_down" if seated else "stand_up")
	elif not seated and _playback.get_current_node() == "stand_up" and speed > MOVING_FULL_AT:
		_playback.travel("move")            # set off before the stand-up finished: walk straight away
	var follow := 1.0 - exp(-BLEND_FOLLOW * delta)
	_moving = lerpf(_moving, clampf((speed - IDLE_BELOW) / (MOVING_FULL_AT - IDLE_BELOW), 0.0, 1.0), follow)
	_gait = lerpf(_gait, smoothstep(WALK_TO_JOG_FROM, WALK_TO_JOG_TO, speed), follow)
	_tree.set("parameters/move/moving/blend_amount", _moving)
	_tree.set("parameters/move/gait/blend_amount", _gait)
	_tree.set("parameters/move/walk_rate/scale", clampf(speed / WALK_CLIP_SPEED, WALK_PLAYBACK_LIMITS.x, WALK_PLAYBACK_LIMITS.y))
	_tree.set("parameters/move/jog_rate/scale", clampf(speed / JOG_CLIP_SPEED, JOG_PLAYBACK_LIMITS.x, JOG_PLAYBACK_LIMITS.y))
	_align_to_seat(seated, delta)

## Seated: the drawn character eases onto the seat's exact point (the body
## stops within a step of it); otherwise back onto the body.
func _align_to_seat(seated: bool, delta: float) -> void:
	var target := Vector3.ZERO
	if seated:
		var seat := _body.get_seat_transform()
		var parent := get_parent() as Node3D
		target = parent.global_transform.affine_inverse() * Vector3(seat.origin.x, _body.global_position.y, seat.origin.z)
		target.y = 0.0
	position = position.lerp(target, 1.0 - exp(-SEAT_ALIGN_FOLLOW * delta))
