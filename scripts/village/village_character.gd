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
## The village's own walk and run (tools/art/village/gaits.gd), m/s for the
## full-size body: a planted foot travels back at exactly this speed.
const WALK_STRIDE_SPEED := 1.40
const RUN_STRIDE_SPEED := 3.80
const STRIDE_LIMITS := Vector2(0.55, 1.45)
## Carrying: which bones the bundle's hold belongs to, and where it rests.
const ARMS := ["clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]
const SKELETON := "KinemIQ_Mannequin/Scene/Armature/Skeleton3D"
const BUNDLE_AT := Vector3(0.0, 1.27, 0.33)
const GRASS := preload("res://assets/village/meshes/grass_bundle.res")
## The grass leaves the hands this long after the giving begins (s).
const LETS_GO_AT := 0.8
const PEOPLE := {
	"woman": {"model": "res://scenes/village/people/WomanModel.tscn", "clips": "res://assets/village/people/woman_animations.res", "scale": 0.907},
	"man": {"model": "res://scenes/village/people/ManModel.tscn", "clips": "res://assets/village/people/man_animations.res", "scale": 0.968},
}

## Where to be drawn while seated: the seat's own point (VillageShell hands it
## over when a sit is asked for); without one, the spot the player walked to.
var sitting_on: VillageSeat

var _who := ""
var _body_scale := 1.0
var _bundle: MeshInstance3D
var _hold := 0.0
var _giving := false

func _ready() -> void:
	wear(VillageSettings.newcomer)
	super()
	VillageSettings.on_change(_on_settings_changed)
	var player := _body as VillagePlayer
	if player != null:
		player.grass_changed.connect(_on_grass_changed)
		player.gave.connect(_on_gave)

## The game's own tree, with the arms free to hold something while the rest
## walks, and one clip more: giving.
func _build_tree() -> AnimationNodeStateMachine:
	var machine := super()
	var move := machine.get_node("move") as AnimationNodeBlendTree
	var pose := AnimationNodeAnimation.new()
	pose.animation = "carry"
	var hold := AnimationNodeBlend2.new()
	hold.filter_enabled = true
	for bone: String in ARMS:
		hold.set_filter_path(NodePath("%s:%s" % [SKELETON, bone]), true)
	move.add_node("carry", pose)
	move.add_node("hold", hold)
	move.disconnect_node("output", 0)
	move.connect_node("hold", 0, "moving")
	move.connect_node("hold", 1, "carry")
	move.connect_node("output", 0, "hold")
	var give := AnimationNodeAnimation.new()
	give.animation = "give"
	machine.add_node("give", give)
	machine.add_transition("move", "give", _transition(0.2, false))
	machine.add_transition("give", "move", _transition(0.3, true))
	return machine

func _on_grass_changed(holding: bool) -> void:
	if holding or not _giving:
		_bundle.visible = holding

func _on_gave() -> void:
	_giving = true
	_playback.travel("give")
	await get_tree().create_timer(LETS_GO_AT).timeout
	_bundle.visible = false
	_giving = false

## The armful of grass, held against the chest.
func _make_bundle(model: Node3D) -> void:
	var shown := _bundle != null and is_instance_valid(_bundle) and _bundle.visible
	var skeleton := model.get_node(SKELETON) as Skeleton3D
	var chest := BoneAttachment3D.new()
	chest.bone_name = "spine_03"
	skeleton.add_child(chest)
	_bundle = MeshInstance3D.new()
	_bundle.mesh = GRASS
	_bundle.visible = shown
	chest.add_child(_bundle)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("spine_03")).orthonormalized()
	_bundle.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.BACK, 0.10), BUNDLE_AT)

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
	_make_bundle(model)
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
	_tree.set("parameters/move/walk_rate/scale", clampf(speed / WALK_STRIDE_SPEED, STRIDE_LIMITS.x, STRIDE_LIMITS.y))
	_tree.set("parameters/move/jog_rate/scale", clampf(speed / RUN_STRIDE_SPEED, STRIDE_LIMITS.x, STRIDE_LIMITS.y))
	if _giving and speed > MOVING_FULL_AT:
		_playback.travel("move")
	var holding := _bundle.visible and not _giving
	_hold = move_toward(_hold, 1.0 if holding else 0.0, delta * 4.0)
	_tree.set("parameters/move/hold/blend_amount", _hold)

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
