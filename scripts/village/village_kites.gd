extends Node3D
class_name VillageKites

## Paper kites over the field in the afternoon wind, with their strings and tails. Each
## hangs from a hand; the wind blows over the village towards the lake. Where a kite
## stands in the sky is chosen by whoever holds it (`aside`, `up`, `long`).

const WIND := Vector3(0.57, 0.0, 0.82)
const TAIL := 11
const TAIL_STEP := 0.30
const STRING := 14
const SEEN_WITHIN := 150.0
const RIBBON := Color(0.98, 0.93, 0.80)
const THREAD := Color(0.96, 0.94, 0.88, 0.75)

var all: Array[VillageKite] = []
## Strings and tails, link by link: one flat piece each, all in one drawing.
var _links: MultiMeshInstance3D
var _n := 0
var _clock := 0.0

func lay(nodes: Array[Node3D]) -> void:
	var tints := [Color("f7c23a"), Color("2f9fb0"), Color("f08a24"), Color("6fae3c"), Color("d23c78")]
	for i in nodes.size():
		var k := VillageKite.new()
		k.node = nodes[i]
		k.seed_ = i * 1.7
		k.colour = tints[i % tints.size()]
		k.tail.resize(TAIL)
		all.append(k)
	var piece := PlaneMesh.new()                         # one wide (x) and one long (z)
	piece.size = Vector2.ONE
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	piece.material = paint
	_links = VillageGlow.many(all.size() * (TAIL + STRING), piece, true)
	_links.top_level = true
	_links.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 140, 400))
	add_child(_links)
	set_process(false)

## Up it goes from this hand.
func fly(i: int, hand: Callable, goal: float, aside: float, up: float) -> void:
	var k := all[i]
	k.hand = hand
	k.long = 1.6
	k.goal = goal
	k.aside = aside
	k.up = up
	k.at = (hand.call() as Vector3) + WIND * 1.2 + Vector3.UP * 0.6
	k.goes = Vector3.ZERO
	k.tail.fill(k.at)
	k.flies = true
	k.free_for = 0.0
	k.node.visible = true
	set_process(true)

func is_flying(i: int) -> bool:
	return all[i].flies

## The string is let go: over the village, over the lake, and away.
func set_free(i: int) -> void:
	all[i].hand = Callable()
	all[i].free_for = 0.01

func take_down(i: int) -> void:
	all[i].flies = false
	all[i].node.visible = false

func take_all_down() -> void:
	for i in all.size():
		take_down(i)
	_links.multimesh.visible_instance_count = 0
	set_process(false)

static func way(aside: float, up: float) -> Vector3:
	return (WIND.rotated(Vector3.UP, aside) * cos(up) + Vector3.UP * sin(up)).normalized()

func _process(delta: float) -> void:
	var lens := get_viewport().get_camera_3d()
	if lens == null:
		return
	_clock += delta
	delta = minf(delta, 0.05)
	_n = 0
	var some := false
	for k in all:
		if not k.flies:
			continue
		some = true
		_blow(k, delta)
		if k.at.distance_to(lens.global_position) < SEEN_WITHIN or k.free_for > 0.0:
			_draw(k, lens.global_position)
	_links.multimesh.visible_instance_count = _n
	if not some:
		set_process(false)

func _blow(k: VillageKite, delta: float) -> void:
	var t := _clock + k.seed_ * 13.0
	var gust := Vector3(sin(t * 0.83) + 0.5 * sin(t * 2.1), 0.7 * sin(t * 1.27 + 1.0), cos(t * 0.71) + 0.5 * sin(t * 1.9))
	if k.free_for > 0.0:
		k.free_for += delta
		k.goes = k.goes.lerp(WIND * 5.2 + Vector3.UP * (1.7 if k.free_for < 14.0 else 0.4) + gust * 1.1, 1.0 - exp(-0.9 * delta))
		k.at += k.goes * delta
		if k.free_for > 40.0:
			k.flies = false
			k.node.visible = false
	else:
		k.long = move_toward(k.long, k.goal, delta * 3.4)
		var from: Vector3 = k.hand.call()
		var want := from + way(k.aside + 0.05 * sin(t * 0.37), k.up + 0.035 * sin(t * 0.53)) * k.long
		k.goes += ((want - k.at) * 5.0 + gust * (1.1 + 0.03 * k.long) - k.goes * 2.6) * delta
		k.at += k.goes * delta
		var off := k.at - from
		if off.length() > k.long:                        # the string holds
			k.at = from + off.normalized() * k.long
	# its face to the one who holds it, leaning into where it goes
	var face := -(WIND * 0.80 + Vector3.DOWN * -0.15) if k.free_for > 0.0 else ((k.hand.call() as Vector3) - k.at).normalized() * 0.75 - WIND * 0.4
	face = face.normalized()
	var side := WIND.cross(Vector3.UP).normalized()
	var lean := clampf(k.goes.dot(side) * 0.24, -1.1, 1.1)
	var top := (Vector3.UP + side * lean).normalized()
	var x := top.cross(face).normalized()
	var b := Basis(x, face.cross(x).normalized(), face)
	k.node.global_transform = Transform3D(k.node.global_basis.orthonormalized().slerp(b, 1.0 - exp(-7.0 * delta)), k.at)
	# the tail follows, link by link
	k.tail[0] = k.node.global_transform * Vector3(0, -0.70, 0)
	for i in range(1, TAIL):
		var p := k.tail[i] + (WIND * 1.5 + Vector3.DOWN * 1.5 + gust * 0.35 + side * 0.9 * sin(t * 4.2 - i * 0.75)) * delta
		k.tail[i] = k.tail[i - 1] + (p - k.tail[i - 1]).normalized() * TAIL_STEP

func _draw(k: VillageKite, eye: Vector3) -> void:
	for i in TAIL - 1:
		var w := 0.055 if i % 2 == 0 else 0.026
		_link(k.tail[i], k.tail[i + 1], eye, w * 1.6, k.colour if i % 2 == 0 else RIBBON)
	if k.free_for <= 0.0:
		var from: Vector3 = k.hand.call()
		var to := k.node.global_transform * Vector3(0, 0.05, 0.05)
		var sag := k.long * 0.045
		var last := from
		for i in range(1, STRING + 1):
			var s := float(i) / STRING
			var p := from.lerp(to, s) - Vector3.UP * sin(PI * s) * sag
			var w := maxf(0.004, p.distance_to(eye) * 0.0009)
			_link(last, p, eye, w * 2.0, THREAD)
			last = p

func _link(a: Vector3, b: Vector3, eye: Vector3, wide: float, c: Color) -> void:
	var along := b - a
	var side := along.cross(eye - a).normalized()
	_links.multimesh.set_instance_transform(_n, Transform3D(Basis(side * wide, along.cross(side).normalized(), along), (a + b) * 0.5))
	_links.multimesh.set_instance_color(_n, c)
	_n += 1
