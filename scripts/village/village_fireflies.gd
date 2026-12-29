extends Node3D
class_name VillageFireflies

## From dusk on, small green lights over the grass near one, each going on and off in
## its own time; never many, never close to a lamp's own light.

const MANY := 34
const ROUND := 15.0
const FROM := 18.7
const GREEN := Color(0.72, 1.0, 0.36)

var player: Node3D
var area: BlockoutArea
var _all: MultiMeshInstance3D
var _at: Array[Vector3] = []
var _clock := 0.0
var _next := 0

func live(of_area: BlockoutArea, of_player: Node3D) -> void:
	area = of_area
	player = of_player
	_all = VillageGlow.many(MANY, VillageGlow.air(0.42), true)
	add_child(_all)
	for i in MANY:
		_at.append(Vector3.INF)

func _process(delta: float) -> void:
	var much := smoothstep(FROM, FROM + 0.8, VillageDay.hour())
	_all.visible = much > 0.0
	if much <= 0.0:
		return
	_clock += delta
	var here := area.to_local(player.global_position)
	# one of them is looked after each time: those left behind come round again ahead
	_next = (_next + 1) % MANY
	if not _at[_next].is_finite() or Vector2(_at[_next].x - here.x, _at[_next].z - here.z).length() > ROUND + 2.0:
		var way := Vector2.from_angle(randf() * TAU) * randf_range(3.0, ROUND)
		var p := Vector3(here.x + way.x, 0.0, here.z + way.y)
		p.y = maxf(area.ground_at(p.x, p.z), 0.75) + randf_range(0.35, 1.9)
		_at[_next] = p if absf(p.y - here.y) < 6.0 else Vector3.INF
	var mm := _all.multimesh
	mm.visible_instance_count = MANY
	for i in MANY:
		var r := fposmod(sin(i * 91.7) * 437.5, 1.0)
		var on := pow(maxf(0.0, sin(_clock * (0.7 + 0.8 * r) + r * 50.0)), 3.0) * much if _at[i].is_finite() else 0.0
		var p := _at[i] + Vector3(sin(_clock * 0.5 + r * 30.0), 0.5 * sin(_clock * 0.7 + r * 11.0), cos(_clock * 0.43 + r * 17.0)) * 0.8 if _at[i].is_finite() else Vector3(0, -50, 0)
		mm.set_instance_transform(i, Transform3D(Basis(), p))
		mm.set_instance_color(i, Color(GREEN.r * on, GREEN.g * on, GREEN.b * on, 0.8))
