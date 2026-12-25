extends PlayerCharacter
class_name VillageCharacter

## The newcomer in the village: the same animated view of the Player as
## PlayerCharacter (same clips, same rules, nothing written back), with an
## original villager's body in place of the mannequin. Her steps are fitted to
## her own height, so the feet still hold the ground, and she sits at the
## height of the seat she was given (a bench, a cot, the edge of the arugu).
##
## Two newcomers exist, a woman and a man (VillageSettings.newcomer); changing
## one for the other is only a change of model.

## The bench the sitting clip was measured on (m, for the full-size mannequin).
const CLIP_SEAT_HEIGHT := 0.46
const PEOPLE := {
	"woman": {"model": "res://scenes/village/people/WomanModel.tscn", "clips": "res://assets/village/people/woman_animations.res", "scale": 0.907},
	"man": {"model": "res://scenes/village/people/ManModel.tscn", "clips": "res://assets/village/people/man_animations.res", "scale": 0.968},
}

## Where to be drawn while seated: the seat's own point (VillageShell hands it
## over when a sit is asked for); without one, the spot the player walked to.
var sitting_on: VillageSeat

var _who := ""
var _body_scale := 1.0

func _ready() -> void:
	wear(VillageSettings.newcomer)
	super()
	VillageSettings.on_change(_on_settings_changed)

func _on_settings_changed() -> void:
	wear(VillageSettings.newcomer)

## Puts on the woman's or the man's body.
func wear(who: String) -> void:
	if who == _who or not PEOPLE.has(who):
		return
	_who = who
	_body_scale = PEOPLE[who].scale
	var old := get_node_or_null(^"Model") as Node3D
	var model := (load(PEOPLE[who].model) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	model.rotation.y = PI     # the clips face +Z, the game's forward is -Z
	if old != null:
		old.name = "OldModel"
		remove_child(old)
		old.queue_free()
	add_child(model)
	move_child(model, 0)
	library = load(PEOPLE[who].clips)
	var player := $AnimationPlayer as AnimationPlayer
	if player.has_animation_library(""):
		player.remove_animation_library("")
		player.add_animation_library("", library)
		player.clear_caches()
		_tree.clear_caches()

func _physics_process(delta: float) -> void:
	super(delta)
	if _body == null or _playback == null:
		return
	var real := _body.get_real_velocity()
	var speed := Vector2(real.x, real.z).length() / _body_scale
	_tree.set("parameters/move/walk_rate/scale", clampf(speed / WALK_CLIP_SPEED, WALK_PLAYBACK_LIMITS.x, WALK_PLAYBACK_LIMITS.y))
	_tree.set("parameters/move/jog_rate/scale", clampf(speed / JOG_CLIP_SPEED, JOG_PLAYBACK_LIMITS.x, JOG_PLAYBACK_LIMITS.y))

## As PlayerCharacter, and up or down to the seat's own height: the seat
## point's height above the ground is the top of what is sat on.
func _align_to_seat(seated: bool, delta: float) -> void:
	var target := Vector3.ZERO
	if seated:
		var seat := sitting_on.get_sitting_transform() if is_instance_valid(sitting_on) and sitting_on.is_inside_tree() else _body.get_seat_transform()
		var parent := get_parent() as Node3D
		target = parent.global_transform.affine_inverse() * Vector3(seat.origin.x, _body.global_position.y, seat.origin.z)
		target.y = seat.origin.y - _body.global_position.y - CLIP_SEAT_HEIGHT * _body_scale
	position = position.lerp(target, 1.0 - exp(-SEAT_ALIGN_FOLLOW * delta))
