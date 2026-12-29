extends RefCounted
class_name VillageGlow

## What small lights have about them (drawn anew, 28 December 2026: the founder found
## them too bright): a flame that is a flame, a faint warm air round it, and its broken
## path on the water. Fireflies and far lamps use the same.

static var _flame: ShaderMaterial
static var _halo: ShaderMaterial
static var _path: ShaderMaterial
static var _pool: ShaderMaterial

static func flame() -> QuadMesh:
	if _flame == null:
		_flame = ShaderMaterial.new()
		_flame.shader = preload("res://shaders/village/village_flame.gdshader")
		_flame.render_priority = 2
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 1.0)
	q.material = _flame
	return q

## The air round it, of the size given (m).
static func air(size: float) -> QuadMesh:
	if _halo == null:
		_halo = ShaderMaterial.new()
		_halo.shader = preload("res://shaders/village/village_halo.gdshader")
		_halo.render_priority = 1
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = _halo
	return q

## Its path on the water: one metre wide and long, lying, scaled by whoever lays it.
static func path() -> PlaneMesh:
	if _path == null:
		_path = ShaderMaterial.new()
		_path.shader = preload("res://shaders/village/village_reflection.gdshader")
		_path.set_shader_parameter("brush", preload("res://assets/village/textures/brush.png"))
		_path.render_priority = 1
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	q.material = _path
	return q

static func many(count: int, mesh: Mesh, coloured: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = coloured
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-120, -10, -120), Vector3(240, 40, 240))
	return node

## The light it lays on what it stands on, so wide (m).
static func pool(size: float) -> PlaneMesh:
	if _pool == null:
		_pool = ShaderMaterial.new()
		_pool.shader = preload("res://shaders/village/village_pool.gdshader")
		_pool.set_shader_parameter("brush", preload("res://assets/village/textures/brush.png"))
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * size
	q.material = _pool
	return q
