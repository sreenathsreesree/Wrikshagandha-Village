extends Npc
class_name VillageNeighbour

## The player's neighbour, an older woman everyone calls Peddamma. The game's
## own Npc (walks the area's mesh, follows the time of day, stops and turns to
## whoever comes near) with a real body: she walks and breathes with the game's
## clips, faces the way she goes, and has a morning's work to do. Every so often
## she sets off for another of her places (the tulasi, the threshold, the well,
## her own yard) and turns to what is there.
##
## She is never a quest giver. The first time she says welcome; after that she
## says something small, different by the time of day.

@export var model: Node3D
@export var clips: AnimationLibrary
@export var body_scale: float = 0.83
## Her places through the day, by time-of-day phase: NpcRoutineSpot ids.
@export var errands: Dictionary = {}
@export var welcome: DialogueDefinition
@export var talk_by_phase: Dictionary = {}

const WALK_CLIP_SPEED := 1.40
const STAY_SECONDS := Vector2(22.0, 48.0)
const BLEND := 0.35

var _animation: AnimationPlayer
var _panel: SpeechPanel
var _stay := 12.0
var _errand := -1
var _face_at_spot := 0.0
var _phase := ""
var _met := false
var _turn := {}

func _ready() -> void:
	definition = definition.duplicate() as NpcDefinition      # her lines change with the day; the data file does not
	super()
	_met = Relationships.get_friendship(definition.id) > 0
	_animation = AnimationPlayer.new()
	model.add_child(_animation)
	_animation.root_node = NodePath("..")
	_animation.add_animation_library("", clips)
	_animation.play("idle")
	_choose_words()

## The game's one speech panel; it may come into being after she does.
func _hear_the_panel() -> void:
	_panel = get_tree().get_first_node_in_group(SpeechPanel.GROUP) as SpeechPanel
	if _panel != null:
		_panel.conversation_ended.connect(_on_talked)

func _physics_process(delta: float) -> void:
	super(delta)
	if _panel == null:
		_hear_the_panel()
	_run_errands(delta)
	var speed := Vector2(velocity.x, velocity.z).length()
	var walking := speed > 0.12
	var clip := "walk" if walking else "idle"
	if _animation.current_animation != clip:
		_animation.play(clip, BLEND)
	_animation.speed_scale = clampf(speed / (WALK_CLIP_SPEED * body_scale), 0.5, 1.5) if walking else 0.85
	if not walking and not is_noticing_player() and not _is_travelling():
		visual.rotation.y = lerp_angle(visual.rotation.y, _face_at_spot, 1.0 - exp(-2.5 * delta))
		_facing_angle = visual.rotation.y

func _run_errands(delta: float) -> void:
	if _time_of_day == null:
		return
	var phase := _time_of_day.get_phase_for_fraction(_time_of_day.day_fraction)
	if phase != _phase:
		_phase = phase
		_errand = -1
		_stay = 0.0 if _phase != "" else _stay
		_choose_words()
	if is_noticing_player() or _is_travelling():
		return
	_stay -= delta
	var places: Array = errands.get(_phase, [])
	if _stay > 0.0 or places.is_empty():
		return
	_stay = _rng.randf_range(STAY_SECONDS.x, STAY_SECONDS.y)
	_errand = (_errand + 1) % places.size()
	var spot := _find_spot(places[_errand])
	if spot == null:
		return
	_home = spot.global_position
	_face_at_spot = spot.global_rotation.y
	_wandering = false
	_idle_left = 0.0

## Turned the way a body with a face must turn (the base class was written for
## a round placeholder and mirrors sideways headings).
func _turn_toward(direction: Vector3, delta: float) -> void:
	direction.y = 0.0
	if direction.length() < 0.05:
		return
	_facing_angle = lerp_angle(_facing_angle, atan2(-direction.x, -direction.z), 1.0 - exp(-TURN_SPEED * delta))
	visual.rotation.y = _facing_angle

func _choose_words() -> void:
	if not _met and welcome != null:
		definition.dialogue = welcome
		return
	var lines: Array = talk_by_phase.get(_phase, [])
	if not lines.is_empty():
		var i := int(_turn.get(_phase, 0)) % lines.size()
		definition.dialogue = lines[i]

func _on_talked(speaker: Node, completed: bool) -> void:
	if speaker != talk or not completed:
		return
	if _met:
		_turn[_phase] = int(_turn.get(_phase, 0)) + 1
	_met = true
	_choose_words.call_deferred()
