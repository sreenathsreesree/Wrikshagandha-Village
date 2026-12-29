extends Node3D
class_name VillageWay

## The way to where one is wanted, shown by the air itself (founder, 28 December 2026: not
## leaves, "some air or something like that"). A gust goes out from behind one: thin
## ribbons of it run along the path and curl on themselves, grass and leaves lean over as
## it passes, and round the place itself it goes up in a slow turn. It comes when it is asked for
## and lies down again after a while. The ribbons are laid once and move by themselves on
## the graphics side (village_air.gdshader); nothing is drawn anew.

const RIBBONS := 11
## How far ahead of one it reaches (m), and for how long it blows (s).
const REACH := 32.0
const LASTS := 17.0
const FADES := 1.4
const FINE := 0.35
## The turn round the place at the end: how wide, how high (m).
const ROUND := Vector2(0.95, 2.6)
const MOVED := 1.8
const STRAYED := 6.5
const LOOKS_EVERY := 1.0
const DOWN := 3.5
## The crest of the gust: how fast it runs ahead (m/s), how far before the next one, how strong.
const CREST_PACE := 9.0
const CREST_APART := 30.0
const LEANS := 1.5
const GUST := &"wg_gust"
const DAY := Color(1.0, 0.99, 0.95, 0.80)
const NIGHT := Color(0.62, 0.78, 1.0, 0.55)

var player: Player
var _air: MeshInstance3D
var _paint: ShaderMaterial
var _path := PackedVector3Array()
var _to := Vector3.INF
var _goal: Callable
var _left := 0.0
var _strength := 0.0
var _crest := 0.0
var _clock := 0.0
var _owed := 0.0
var _at := 0.0
var _ends := false
var _sound: AudioStreamPlayer

func _ready() -> void:
	name = "Way"
	top_level = true
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://shaders/village/village_air.gdshader")
	_paint.render_priority = 3
	_air = MeshInstance3D.new()
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air.custom_aabb = AABB(Vector3(-200, -40, -200), Vector3(400, 80, 400))
	_air.visible = false
	add_child(_air)
	_sound = AudioStreamPlayer.new()
	_sound.stream = preload("res://assets/village/sounds/gust.ogg")
	_sound.volume_db = -9.0
	_sound.bus = BlockoutTuning.THINGS
	add_child(_sound)
	set_process(false)

## To wherever `goal` says (in the world; INF: nowhere, and it lies down).
func show_the_way(goal: Callable, seconds := LASTS) -> void:
	_goal = goal
	_left = seconds
	_owed = 0.0
	_crest = -3.0
	_look_for_it()
	if _path.size() > 1:
		_sound.pitch_scale = randf_range(0.94, 1.06)
		_sound.play()
		_air.visible = true
		set_process(true)

func is_showing() -> bool:
	return is_processing()

func fade_away() -> void:
	_left = minf(_left, FADES)

## The walkable way between two places of the world.
func between(from: Vector3, to: Vector3) -> PackedVector3Array:
	var map := get_world_3d().navigation_map
	var way := NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, from), NavigationServer3D.map_get_closest_point(map, to), true)
	return way if way.size() > 1 else PackedVector3Array([from, to])

static func length_of(way: PackedVector3Array) -> float:
	var long := 0.0
	for i in way.size() - 1:
		long += way[i].distance_to(way[i + 1])
	return long

## Where one is after so many metres of it.
static func along(way: PackedVector3Array, far: float) -> Vector3:
	for i in way.size() - 1:
		var part := way[i].distance_to(way[i + 1])
		if far <= part:
			return way[i].lerp(way[i + 1], far / maxf(part, 0.001))
		far -= part
	return way[-1]

# ------------------------------------------------------------------ laying it
func _look_for_it() -> void:
	var to: Vector3 = _goal.call() if _goal.is_valid() else Vector3.INF
	if not to.is_finite():
		_left = minf(_left, FADES)
		return
	_to = to
	var way := between(player.global_position, to)
	if way[-1].distance_to(to) > 0.6 and way[-1].distance_to(to) < 6.0:
		way.append(to)                                   # the last steps, off the mesh: a shelf, a bush, the water's edge
	var long := length_of(way)
	_ends = long < REACH
	var space := get_world_3d().direct_space_state
	var raw := PackedVector3Array()
	for k in maxi(2, int(minf(long, REACH) / FINE) + 1):   # as the ground lies: steps, bridges, banks
		var at := along(way, k * FINE)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * DOWN, PhysicsLayers.WORLD))
		raw.append(Vector3(at.x, (hit["position"] as Vector3).y if not hit.is_empty() else at.y, at.z))
	_path = _rounded(raw)
	_at = 0.0
	_lay()

## Air does not turn corners as feet do.
static func _rounded(way: PackedVector3Array) -> PackedVector3Array:
	var soft := way.duplicate()
	for turn in 3:
		var before := soft.duplicate()
		for i in range(1, soft.size() - 1):
			var a := maxi(0, i - 3)
			var b := mini(soft.size() - 1, i + 3)
			soft[i] = (before[a] + before[i] * 2.0 + before[b]) * 0.25
	for turn in 2:                                       # and it does not climb a step, it rises over it
		var high := PackedFloat32Array()
		for at in soft:
			high.append(at.y)
		for i in soft.size():
			var sum := 0.0
			var n := 0
			for k in range(maxi(0, i - 9), mini(soft.size(), i + 10)):
				sum += high[k]
				n += 1
			soft[i].y = maxf(sum / n, high[i] - 0.15)
	return soft

func _lay() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var whole := (_path.size() - 1) * FINE
	for r in RIBBONS:
		_a_ribbon(tool, r, whole)
	if _ends:
		for r in 3:
			_a_turn(tool, r, whole)
	_air.mesh = tool.commit()
	_air.mesh.surface_set_material(0, _paint)
	_paint.set_shader_parameter("whole", whole + (9.0 if _ends else 0.0))

static func _of(r: float) -> float:
	return fposmod(sin(r * 12.9898 + 4.1) * 43758.5453, 1.0)

## One of them: beside the path and above it, rising and falling, with a curl now and then.
func _a_ribbon(tool: SurfaceTool, r: int, whole: float) -> void:
	var mine := _of(r)
	var points := PackedVector3Array()
	var fars := PackedFloat32Array()
	var side_at := lerpf(-2.1, 2.1, (r + 0.5) / RIBBONS)
	var high := 0.35 + 1.75 * _of(r + 20.0)
	var curl_at := lerpf(5.0, maxf(6.0, whole - 4.0), _of(r + 40.0)) if r % 4 == 0 else INF
	var curl := 0.50 + 0.30 * _of(r + 60.0)
	var sway := _of(r + 11.0)
	for k in _path.size():
		var far := k * FINE
		var way := (_path[mini(k + 1, _path.size() - 1)] - _path[maxi(k - 1, 0)])
		way.y = 0.0
		way = way.normalized() if way.length() > 0.001 else Vector3.FORWARD
		var side := way.cross(Vector3.UP)
		var close := smoothstep(whole, whole - 6.0, far) if _ends else 1.0      # it draws together at the end
		var at := _path[k] + side * (side_at * lerpf(0.3, 1.0, close) + 0.55 * sin(far * 0.24 + sway * TAU)) + Vector3.UP * (high + 0.28 * sin(far * 0.33 + sway * 9.0))
		points.append(at)
		fars.append(far)
		if far <= curl_at and far + FINE > curl_at:
			for c in range(1, 15):                       # once over itself
				var a := TAU * c / 15.0
				points.append(at + way * (curl * sin(a) + 0.02 * c) + Vector3.UP * curl * (1.0 - cos(a)))
				fars.append(far + FINE * c / 15.0)
	_strip(tool, points, fars, fposmod(r * 0.618, 1.0), 0.15 + 0.85 * mine, _of(r + 7.0))

## Round the place, and up.
func _a_turn(tool: SurfaceTool, r: int, whole: float) -> void:
	var points := PackedVector3Array()
	var fars := PackedFloat32Array()
	var from := TAU * r / 3.0
	for k in 40:
		var e := k / 39.0
		var a := from + e * TAU * 1.45
		points.append(_to + Vector3(cos(a), 0, sin(a)) * ROUND.x * (1.0 - 0.45 * e) + Vector3.UP * (0.15 + ROUND.y * e))
		fars.append(whole - 1.0 + e * 10.0)
	_strip(tool, points, fars, r / 3.0, 0.45, 0.2)

func _strip(tool: SurfaceTool, points: PackedVector3Array, fars: PackedFloat32Array, mine: float, wide: float, long: float) -> void:
	for i in points.size() - 1:
		var quad := [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 0.0], [i + 1, 1.0], [i, 1.0]]
		for q: Array in quad:
			var k: int = q[0]
			var runs := points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]
			tool.set_normal(runs.normalized() if runs.length() > 0.0001 else Vector3.FORWARD)
			tool.set_uv(Vector2(fars[k], q[1]))
			tool.set_color(Color(mine, wide, long))
			tool.add_vertex(points[k])

# ------------------------------------------------------------------ while it blows
func _process(delta: float) -> void:
	_left -= delta
	_strength = move_toward(_strength, 1.0 if _left > FADES else 0.0, delta / FADES)
	if _left <= 0.0:
		_strength = 0.0
		_air.visible = false
		RenderingServer.global_shader_parameter_set(GUST, Vector4.ZERO)
		_path.clear()
		set_process(false)
		return
	var dark := smoothstep(18.0, 19.2, VillageDay.hour())
	_paint.set_shader_parameter("tint", DAY.lerp(NIGHT, dark))
	_paint.set_shader_parameter("strength", _strength)
	_clock += delta * (0.45 if VillageChoices.of("calm") else 1.0)
	_paint.set_shader_parameter("clock", _clock)
	_follow_one(delta)
	if _path.size() < 2:
		return
	_crest += CREST_PACE * delta
	if _crest > CREST_APART:
		_crest = -6.0
	var out := _path[mini(int((_at + 7.0) / FINE), _path.size() - 1)] - player.global_position
	var way := Vector2(out.x, out.z).normalized() * _strength * LEANS * (0.5 if VillageChoices.of("calm") else 1.0)
	RenderingServer.global_shader_parameter_set(GUST, Vector4(way.x, way.y, _crest, 0.0))

## A place that walks about is followed, and whoever leaves the way gets another.
func _follow_one(delta: float) -> void:
	_owed += delta
	if _path.size() < 2:
		return
	var here := player.global_position
	var best := INF
	var near := _at
	for k in range(int(_at / FINE), mini(int(_at / FINE) + 20, _path.size())):
		var away := Vector2(_path[k].x - here.x, _path[k].z - here.z).length()
		if away < best:
			best = away
			near = k * FINE
	_at = move_toward(_at, near, delta * 9.0)
	if _owed < LOOKS_EVERY or _left <= FADES:
		return
	_owed = 0.0
	var to: Vector3 = _goal.call() if _goal.is_valid() else Vector3.INF
	if not to.is_finite() or to.distance_to(_to) > MOVED or best > STRAYED or not _ends and (_path.size() - 1) * FINE - _at < REACH * 0.45:
		_look_for_it()
