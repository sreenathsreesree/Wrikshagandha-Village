extends VillageSeat
class_name VillageDanceRing

## The place in the ring that was kept for one (VillageMomentDance): the ring sways round
## the pattern, and whoever stands in it is carried along.

## The middle of the ring, in the area.
@export var middle := Vector3.ZERO

var player: VillagePlayer
var is_ready: Callable
## Where one's own place is just now, in the area.
var spot: Callable
var _in := false
var _enters := 0.0
var _from := Vector3.ZERO
var _put := Vector3.ZERO

func _ready() -> void:
	super()
	carries = true
	on_the_ground = true

func _get_interaction_verbs() -> Array[Verb]:
	var none: Array[Verb] = []
	return super() if is_ready.is_valid() and bool(is_ready.call()) else none

func set_occupied(on: bool) -> void:
	super(on)
	if on and player != null:
		_in = true
		_enters = 0.0
		_from = player.global_position
		_put = _from
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
	elif not on and _in:
		_in = false
		player.set_physics_process(true)

func _physics_process(delta: float) -> void:
	if not _in or player.global_position.distance_to(_put) > 1.4:
		return
	_enters += delta / 1.1
	var here := get_parent_node_3d().to_global(spot.call() as Vector3)
	_put = _from.lerp(here, smoothstep(0.0, 1.0, _enters)) if _enters < 1.0 else here
	player.global_position = _put
	var way := get_parent_node_3d().to_global(middle) - _put
	player._facing_angle = atan2(-way.x, -way.z)
	player.visual.rotation.y = lerp_angle(player.visual.rotation.y, player._facing_angle, 1.0 - exp(-7.0 * delta))

func get_sitting_transform() -> Transform3D:
	return Transform3D(player.visual.global_basis, player.global_position) if _in else super()
