extends VillageSeat
class_name VillageServeRow

## Going along the row with the bowl on the arm, from one leaf to the next, facing those
## who sit there (VillageServeWork). As with the rice, one stands, and the row goes by.

## Where one stands before each of them, in the area, the last first.
@export var places: PackedVector3Array

var player: VillagePlayer
## May one begin now (VillageMomentMeal)?
var is_ready: Callable
var _at := 0.0
var _goes_to := 0.0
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
		_at = 0.0
		_goes_to = 0.0
		_from = player.global_position
		_put = _from
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
	elif not on and _in:
		_in = false
		player.set_physics_process(true)

func go_to(which: int) -> void:
	_goes_to = float(which)

func has_come() -> bool:
	return _enters >= 1.0 and absf(_at - _goes_to) < 0.02

func _spot(k: float) -> Vector3:
	var n := places.size()
	var i := clampi(int(k), 0, n - 1)
	var j := mini(i + 1, n - 1)
	return get_parent_node_3d().to_global(places[n - 1 - i].lerp(places[n - 1 - j], k - i))

func _physics_process(delta: float) -> void:
	if not _in or player.global_position.distance_to(_put) > 1.2:
		return
	_enters += delta / 0.9
	_at = move_toward(_at, _goes_to, delta * 0.95)
	var here := _spot(_at)
	_put = _from.lerp(here, smoothstep(0.0, 1.0, _enters)) if _enters < 1.0 else here
	player.global_position = _put
	player._facing_angle = 0.0
	player.visual.rotation.y = lerp_angle(player.visual.rotation.y, 0.0, 1.0 - exp(-7.0 * delta))

func get_sitting_transform() -> Transform3D:
	return Transform3D(player.visual.global_basis, player.global_position) if _in else super()
