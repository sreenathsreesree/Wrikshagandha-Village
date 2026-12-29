extends CPUParticles3D
class_name VillageSmoke

## A thin smoke that goes up and leans with the wind: over Kumar's kiln when it burns again,
## and, seen from high above, over roofs on the other side of the lake.


func rises(size: float, seconds: float) -> void:
	emitting = false
	amount = 26
	lifetime = 6.5
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emission_sphere_radius = 0.12 * size
	direction = Vector3.UP
	spread = 8.0
	gravity = VillageKites.WIND * 0.16 * size + Vector3.UP * 0.05 * size
	initial_velocity_min = 0.55 * size
	initial_velocity_max = 0.85 * size
	angle_max = 360.0
	scale_amount_min = 0.7 * size
	scale_amount_max = 1.1 * size
	var grows := Curve.new()
	grows.add_point(Vector2(0.0, 0.25))
	grows.add_point(Vector2(1.0, 1.0))
	scale_amount_curve = grows
	var fades := Gradient.new()
	fades.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fades.colors = PackedColorArray([Color(0.93, 0.90, 0.86, 0.0), Color(0.93, 0.90, 0.86, 0.36), Color(0.96, 0.95, 0.94, 0.0)])
	color_ramp = fades
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 1.7
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	var round_ := GradientTexture2D.new()
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	round_.gradient = Gradient.new()
	round_.gradient.set_color(0, Color.WHITE)
	round_.gradient.set_color(1, Color(1, 1, 1, 0))
	paint.albedo_texture = round_
	puff.material = paint
	mesh = puff
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitting = true
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
		emitting = false
		await get_tree().create_timer(lifetime).timeout
		queue_free()

## Far off, as a kite sees it: one standing picture instead of many puffs.
static func far_off(tall: float, own: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(tall * 0.62, tall)
	sheet.center_offset = Vector3(0, tall * 0.5, 0)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/village/village_far_smoke.gdshader")
	paint.set_shader_parameter("brush", preload("res://assets/village/textures/brush.png"))
	paint.set_shader_parameter("own", own)
	sheet.material = paint
	m.mesh = sheet
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
