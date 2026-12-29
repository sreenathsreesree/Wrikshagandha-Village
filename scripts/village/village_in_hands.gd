extends Node3D
class_name VillageInHands

## Something small in both palms, wherever one goes: the leaf lamp one has carried up the
## river. While it is there no other lamp is (VillageLampOffer).

var player: VillagePlayer
var _shown: MeshInstance3D
var _skeleton: Skeleton3D
var _hands := [-1, -1]

func _ready() -> void:
	name = "InHands"
	top_level = true
	_shown = MeshInstance3D.new()
	add_child(_shown)
	visible = false
	set_process(false)

func hold(thing: Mesh, size := 1.0) -> void:
	_shown.mesh = thing
	_shown.scale = Vector3.ONE * size
	player.holds_for_the_story = true
	player.hold_lamp(true)
	visible = true
	set_process(true)

func let_go() -> void:
	if not visible:
		return
	player.holds_for_the_story = false
	player.hold_lamp(false)
	visible = false
	set_process(false)

func _process(_delta: float) -> void:
	if _skeleton == null or not is_instance_valid(_skeleton):
		_skeleton = player.get_node(^"Visual/Character").find_child("Skeleton3D", true, false) as Skeleton3D
		_hands = [_skeleton.find_bone("middle_01_l"), _skeleton.find_bone("middle_01_r")]
	var between := (_skeleton.get_bone_global_pose(_hands[0]).origin + _skeleton.get_bone_global_pose(_hands[1]).origin) * 0.5
	global_position = _skeleton.global_transform * between + Vector3.UP * 0.03
	global_basis = Basis(Vector3.UP, player.visual.global_rotation.y)
