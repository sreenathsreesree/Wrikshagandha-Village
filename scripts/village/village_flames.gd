extends Node3D
class_name VillageFlames

## Many small lamps that stand somewhere, each lit or not: round the great tree, on the
## doorsteps. Drawn together; only what burns costs anything.

const WARM := Color(1.0, 0.50, 0.13)

var _at := PackedVector3Array()
var _burns := PackedFloat32Array()
var _goal := PackedFloat32Array()
var _size := 0.15
var _clock := 0.0
var _bowls: MultiMeshInstance3D
var _flames: MultiMeshInstance3D
var _air: MultiMeshInstance3D
var _pools: MultiMeshInstance3D
var _still := true
var _reach := 60.0

## Where they stand (in this node's space), what holds the oil, and how tall a flame is.
func lay(places: PackedVector3Array, bowl: Mesh, size := 0.15) -> void:
	_at = places
	_size = size
	_burns.resize(places.size())
	_goal.resize(places.size())
	_burns.fill(0.0)
	_goal.fill(0.0)
	_bowls = _add(VillageGlow.many(places.size(), bowl, false))
	_flames = _add(VillageGlow.many(places.size(), VillageGlow.flame(), true))
	_air = _add(VillageGlow.many(places.size(), VillageGlow.air(size * 6.2), true))
	_pools = _add(VillageGlow.many(places.size(), VillageGlow.pool(size * 9.0), true))
	_bowls.multimesh.visible_instance_count = places.size()
	for i in places.size():
		var r := _of(i)
		_bowls.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r * TAU), places[i]))
		_flames.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * size * (0.9 + 0.2 * r)), places[i] + Vector3(0, size * 0.26, 0)))
		_air.multimesh.set_instance_transform(i, Transform3D(Basis(), places[i] + Vector3(0, size * 0.75, 0)))
		_pools.multimesh.set_instance_transform(i, Transform3D(Basis(), places[i] + Vector3(0, 0.012, 0)))
	_show(false)

func _add(node: MultiMeshInstance3D) -> MultiMeshInstance3D:
	add_child(node)
	return node

func _of(i: int) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)

func how_many() -> int:
	return _at.size()

func how_many_burn() -> int:
	var n := 0
	for g in _goal:
		n += 1 if g > 0.0 else 0
	return n

func place_of(i: int) -> Vector3:
	return _at[i]

func light(i: int, on := true) -> void:
	_goal[i] = 1.0 if on else 0.0
	_still = false
	_show(true)

func light_all(on := true) -> void:
	for i in _at.size():
		light(i, on)

func put_out_at_once() -> void:
	_goal.fill(0.0)
	_burns.fill(0.0)
	_show(false)

func _show(on: bool) -> void:
	for n: MultiMeshInstance3D in [_flames, _air, _pools]:
		n.multimesh.visible_instance_count = _at.size() if on else 0

func _process(delta: float) -> void:
	if _still and _flames.multimesh.visible_instance_count == 0:
		return
	_clock += delta
	var night := smoothstep(17.0, 19.6, VillageDay.hour()) if VillageDay.hour() > 12.0 else 1.0 - smoothstep(5.0, 7.0, VillageDay.hour())
	var some := false
	for i in _at.size():
		_burns[i] = move_toward(_burns[i], _goal[i], delta * 1.6)
		var much := _burns[i]
		some = some or much > 0.0
		var r := _of(i)
		var breath := 0.90 + 0.07 * sin(_clock * (3.1 + 2.0 * r) + r * 60.0) + 0.05 * sin(_clock * 7.3 + r * 9.0)
		_flames.multimesh.set_instance_color(i, Color(r, 0, 0, much))
		_air.multimesh.set_instance_color(i, Color(WARM.r, WARM.g, WARM.b, much * breath * (0.16 + 0.36 * night)))
		_pools.multimesh.set_instance_color(i, Color(WARM.r, WARM.g * 0.9, WARM.b * 0.8, much * breath * (0.05 + 0.34 * night)))
	if not some:
		_still = true
		_show(false)
