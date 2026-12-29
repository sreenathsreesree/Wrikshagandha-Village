extends PlayerCharacter
class_name VillageCharacter

## The newcomer in the village: the same animated view of the Player as
## PlayerCharacter (same clips, same rules, nothing written back), with an
## original villager's body in place of the mannequin. Her steps are fitted to
## her own height, so the feet still hold the ground, and she sits at the
## height of the seat she was given (a bench, a cot, the edge of the arugu).
##
## Two newcomers exist, a woman and a man (VillageSettings.newcomer); changing
## one for the other is only a change of model. The man is the hero of the
## founder's character sheet (tools/art/village/hero); his shoulder cloth has
## bones of its own, moved by the clips.

## The bench the sitting clip was measured on (m, for the full-size mannequin).
const CLIP_SEAT_HEIGHT := 0.46
## The village's own walk and run (tools/art/village/gaits.gd), m/s for the
## full-size body: a planted foot travels back at exactly this speed.
const WALK_STRIDE_SPEED := 1.30
const RUN_STRIDE_SPEED := 3.45
const STRIDE_LIMITS := Vector2(0.55, 1.45)
## The body changes to its lighter shapes a little sooner than other things do: it is
## always near, and it is drawn three times (seen, and in two shadows).
const LIGHTER := 0.55
## Carrying: which bones the bundle's hold belongs to, and where it rests.
const ARMS := ["clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]
const SKELETON := "KinemIQ_Mannequin/Scene/Armature/Skeleton3D"
const BUNDLE_AT := Vector3(0.0, 1.27, 0.33)
const GARLAND_AT := Vector3(0.0, 1.30, 0.40)
const GRASS := preload("res://assets/village/meshes/grass_bundle.res")
## The grass leaves the hands this long after the giving begins (s).
const LETS_GO_AT := 0.8
const PEOPLE := {
	"woman": {"model": "res://scenes/village/people/WomanModel.tscn", "clips": "res://assets/village/people/woman_animations.res", "scale": 0.907},
	"man": {"model": "res://scenes/village/people/HeroModel.tscn", "clips": "res://assets/village/people/hero_animations.res", "scale": 0.984},
}

## Where to be drawn while seated: the seat's own point (VillageShell hands it
## over when a sit is asked for); without one, the spot the player walked to.
var sitting_on: VillageSeat:
	set(seat):
		sitting_on = seat
		_choose_how_to_sit(seat != null and seat.on_the_ground, seat.clip if seat != null else "")

var _who := ""
var _body_scale := 1.0
var _bundle: MeshInstance3D
var _hold := 0.0
var _giving := false
var _lamp := false
var _shade := 0.0
var _carried := 0.0
## What is in the arms: the grass, or a garland held open in both hands.
var _armful: Mesh = GRASS

func _ready() -> void:
	wear(VillageSettings.newcomer)
	super()
	VillageSettings.on_change(_on_settings_changed)
	var player := _body as VillagePlayer
	if player != null:
		player.grass_changed.connect(_on_grass_changed)
		player.gave.connect(_on_gave)
		player.strokes.connect(func() -> void: _playback.travel("pet"))
		player.acted.connect(func(act: StringName) -> void: _playback.travel(act))
		player.garland_changed.connect(_on_garland_changed)
		player.lamp_changed.connect(_on_lamp_changed)
		player.posed.connect(_on_posed)
		player.animation_state_changed.connect(_on_sat_or_stood)
		_on_garland_changed(player.garland)

## The three seated states play the clips for a seat, or those for the ground, or
## those that belong to a way of being of its own (kneeling, standing in a field).
const WAYS := {"draw": ["kneel_down", "draw", "kneel_up"], "wade": ["wade_in", "wade", "wade_in"], "serve_wait": ["serve_in", "serve_wait", "serve_in"], "fly": ["fly_in", "fly", "fly_in"], "dance": ["dance_in", "dance", "dance_in"], "hide": ["hide_in", "hide", "hide_in"]}

func _choose_how_to_sit(ground: bool, clip: String) -> void:
	var machine := _tree.tree_root as AnimationNodeStateMachine if _tree != null else null
	if machine == null:
		return
	var three: Array = WAYS.get(clip, ["ground_down" if ground else "sit_down", clip if clip != "" else "ground" if ground else "sitting", "ground_up" if ground else "stand_up"])
	var states := ["sit_down", "sitting", "stand_up"]
	for i in 3:
		(machine.get_node(states[i]) as AnimationNodeAnimation).animation = three[i]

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
	var pet := AnimationNodeAnimation.new()
	pet.animation = "pet"
	machine.add_node("pet", pet)
	machine.add_transition("move", "pet", _transition(0.2, false))
	machine.add_transition("pet", "move", _transition(0.3, true))
	# things done once, standing or in the middle of something
	for act: String in ["offer", "greet", "cheer"]:
		_add_act(machine, act, "move")
	_add_act(machine, "plant", "sitting")
	# bending down with something to give, as long as one gives, and up
	for clip: String in ["serve_down", "serve", "serve_up"]:
		var bends := AnimationNodeAnimation.new()
		bends.animation = clip
		machine.add_node(clip, bends)
		machine.add_transition(clip, "stand_up", _transition(0.2, false))
	machine.add_transition("sitting", "serve_down", _transition(0.12, false))
	machine.add_transition("serve_down", "serve", _transition(0.10, true))
	machine.add_transition("serve", "serve_up", _transition(0.10, false))
	machine.add_transition("serve_down", "serve_up", _transition(0.15, false))
	machine.add_transition("serve_up", "sitting", _transition(0.12, true))
	# a way of standing one stays in
	var stays := AnimationNodeAnimation.new()
	stays.animation = "count"
	machine.add_node("stays", stays)
	machine.add_transition("move", "stays", _transition(0.3, false))
	machine.add_transition("stays", "move", _transition(0.3, false))
	return machine

func _add_act(machine: AnimationNodeStateMachine, act: String, from: String) -> void:
	var node := AnimationNodeAnimation.new()
	node.animation = act
	machine.add_node(act, node)
	machine.add_transition(from, act, _transition(0.15, false))
	machine.add_transition(act, from, _transition(0.22, true))
	if from == "sitting":                                # stood up in the middle of it
		machine.add_transition(act, "stand_up", _transition(0.2, false))

func _on_posed(clip: StringName) -> void:
	if clip == &"":
		_playback.travel("move")
		return
	((_tree.tree_root as AnimationNodeStateMachine).get_node("stays") as AnimationNodeAnimation).animation = clip
	_playback.travel("stays")

## Both palms under a small lamp while the legs do as they like.
func _on_lamp_changed(holding: bool) -> void:
	_lamp = holding
	var move := (_tree.tree_root as AnimationNodeStateMachine).get_node("move") as AnimationNodeBlendTree
	(move.get_node("carry") as AnimationNodeAnimation).animation = "lamp" if holding else "carry"

func _on_garland_changed(shape: Mesh) -> void:
	if shape == null and _armful == GRASS:
		return
	_armful = shape if shape != null else GRASS
	_bundle.mesh = _armful
	_bundle.transform = _bundle_place()
	_bundle.visible = shape != null

## Sitting down, the garland is laid aside; it is in the hands again on standing up.
func _on_sat_or_stood(state: int, previous: int) -> void:
	if _armful != GRASS and Player.AnimState.SEATED in [state, previous]:
		_bundle.visible = state != Player.AnimState.SEATED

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
	_bundle.mesh = _armful
	_bundle.visible = shown
	chest.add_child(_bundle)
	_bundle.transform = _bundle_place()

func _bundle_place() -> Transform3D:
	var skeleton := _bundle.get_parent().get_parent() as Skeleton3D
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("spine_03")).orthonormalized()
	return rest.affine_inverse() * (Transform3D(Basis(Vector3.BACK, 0.10), BUNDLE_AT) if _armful == GRASS else Transform3D(Basis(), GARLAND_AT))

func _on_settings_changed() -> void:
	wear(VillageSettings.newcomer)

## Indoors (1) or out (0): how much of the sky's light reaches the body.
func set_shade(amount: float) -> void:
	_shade = amount
	var body := get_node_or_null("Model/" + SKELETON + "/Body") as MeshInstance3D
	if body == null:
		return
	body.layers = 3                    # the room's lamps light layer 2
	body.lod_bias = LIGHTER
	for i in body.mesh.get_surface_count():
		(body.mesh.surface_get_material(i) as ShaderMaterial).set_shader_parameter("shade", amount)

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
	set_shade(_shade)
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
	var holding := _bundle.visible and not _giving or _lamp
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
		target.y = seat.origin.y - _body.global_position.y - (0.0 if is_instance_valid(sitting_on) and sitting_on.on_the_ground else CLIP_SEAT_HEIGHT * _body_scale)
	var tilt := 0.0
	if seated and is_instance_valid(sitting_on) and sitting_on.carries:
		_carried = move_toward(_carried, 1.0, delta * 1.4)      # once down, exactly with it
		tilt = sitting_on.get_tilt() * _carried
		var hips := Vector3(0.0, CLIP_SEAT_HEIGHT * _body_scale, 0.0)      # it is the hips that stay on it, not the feet
		target += hips - hips.rotated(Vector3.RIGHT, tilt)
	else:
		_carried = 0.0
	position = position.lerp(target, 1.0 - exp(-SEAT_ALIGN_FOLLOW * delta)).lerp(target, smoothstep(0.0, 1.0, _carried))
	rotation.x = lerp_angle(rotation.x, tilt, 1.0 - exp(-40.0 * delta))
