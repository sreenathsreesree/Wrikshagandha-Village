extends Node
class_name VillageLight

## The village's light through the day. Hears the area's TimeOfDay (0..1, the
## same clock and the same Options → World Settings slider as the Meadow) and
## paints it with hand-chosen keys: the sun's place, colour and strength, the
## painted sky, the haze, and the lamps after dusk. The Meadow's own
## EnvironmentController is not used here, and not changed.
##
## The keys are hours. Between two keys everything eases from one to the next.
## The sky is only redrawn when the light has really moved, so a fixed time
## costs nothing.

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var water: ShaderMaterial
@export var hills: StandardMaterial3D
## Lit from dusk to dawn: OmniLight3D nodes and glowing meshes.
@export var lamps: Array[Node3D] = []

## Hour -> sun direction (towards it), sun colour, sun energy, sky high,
## middle, low, bounce from the ground, ambient energy, haze colour, haze
## amount, glow round the sun, lamps, stars.
const KEYS := [
	[0.0, Vector3(0.35, 0.80, -0.30), Color(0.55, 0.66, 0.95), 0.34, Color(0.020, 0.035, 0.085), Color(0.040, 0.065, 0.130), Color(0.075, 0.100, 0.165), Color(0.050, 0.055, 0.070), 0.95, Color(0.060, 0.085, 0.145), 0.55, 0.05, 1.0, 1.0],
	[5.0, Vector3(0.35, 0.60, -0.30), Color(0.55, 0.66, 0.95), 0.28, Color(0.040, 0.060, 0.130), Color(0.110, 0.130, 0.210), Color(0.260, 0.220, 0.250), Color(0.070, 0.070, 0.080), 0.95, Color(0.150, 0.150, 0.210), 0.70, 0.10, 1.0, 0.6],
	[6.0, Vector3(-0.95, 0.10, 0.45), Color(1.0, 0.56, 0.30), 0.75, Color(0.240, 0.360, 0.560), Color(0.660, 0.580, 0.560), Color(1.000, 0.640, 0.420), Color(0.300, 0.220, 0.160), 0.85, Color(0.920, 0.670, 0.500), 1.15, 1.10, 0.6, 0.0],
	[7.5, Vector3(-0.86, 0.50, 0.62), Color(1.0, 0.82, 0.58), 2.05, Color(0.370, 0.590, 0.780), Color(0.760, 0.800, 0.760), Color(1.000, 0.840, 0.620), Color(0.620, 0.500, 0.330), 1.05, Color(0.970, 0.870, 0.700), 1.0, 1.00, 0.0, 0.0],
	[10.0, Vector3(-0.60, 0.85, 0.50), Color(1.0, 0.92, 0.77), 1.95, Color(0.320, 0.560, 0.810), Color(0.680, 0.800, 0.860), Color(0.930, 0.900, 0.790), Color(0.520, 0.450, 0.300), 0.82, Color(0.860, 0.870, 0.800), 0.72, 0.55, 0.0, 0.0],
	[13.0, Vector3(0.12, 1.00, 0.36), Color(1.0, 0.95, 0.85), 2.00, Color(0.290, 0.530, 0.820), Color(0.620, 0.780, 0.880), Color(0.880, 0.900, 0.840), Color(0.540, 0.470, 0.320), 0.85, Color(0.820, 0.870, 0.840), 0.60, 0.40, 0.0, 0.0],
	[16.0, Vector3(0.75, 0.62, 0.42), Color(1.0, 0.86, 0.64), 1.90, Color(0.330, 0.550, 0.780), Color(0.740, 0.790, 0.780), Color(0.990, 0.860, 0.660), Color(0.530, 0.430, 0.270), 0.80, Color(0.930, 0.850, 0.700), 0.80, 0.75, 0.0, 0.0],
	[17.75, Vector3(0.92, 0.22, 0.34), Color(1.0, 0.58, 0.28), 1.45, Color(0.310, 0.420, 0.620), Color(0.830, 0.660, 0.520), Color(1.000, 0.610, 0.320), Color(0.430, 0.290, 0.170), 0.78, Color(0.970, 0.680, 0.430), 1.05, 1.30, 0.55, 0.0],
	[18.75, Vector3(0.95, 0.09, 0.30), Color(0.95, 0.45, 0.35), 0.45, Color(0.110, 0.150, 0.310), Color(0.400, 0.310, 0.400), Color(0.780, 0.430, 0.350), Color(0.170, 0.130, 0.130), 0.85, Color(0.430, 0.310, 0.350), 0.95, 0.60, 1.0, 0.25],
	[20.0, Vector3(-0.35, 0.70, 0.35), Color(0.55, 0.66, 0.95), 0.32, Color(0.022, 0.038, 0.095), Color(0.050, 0.075, 0.150), Color(0.110, 0.120, 0.190), Color(0.055, 0.060, 0.075), 0.95, Color(0.075, 0.095, 0.160), 0.60, 0.05, 1.0, 1.0],
	[24.0, Vector3(-0.35, 0.80, 0.30), Color(0.55, 0.66, 0.95), 0.34, Color(0.020, 0.035, 0.085), Color(0.040, 0.065, 0.130), Color(0.075, 0.100, 0.165), Color(0.050, 0.055, 0.070), 0.95, Color(0.060, 0.085, 0.145), 0.55, 0.05, 1.0, 1.0],
]
## How much of the far hills the haze takes at amount 1 (it begins past the
## near yard, see the Environment's fog depth).
const HAZE := 0.80
## Redraw only when the hour has moved this far, or the rain this much.
const HOUR_STEP := 0.02
const RAIN_STEP := 0.04
const RAIN_GREY := Color(0.44, 0.47, 0.49)
## Outside this height the sun or moon casts no shadow (long smears at dusk).
const SHADOW_MIN_HEIGHT := 0.05

## What is left of the sky's light where the player is (1 in the open); set by
## the area as they go indoors.
var sky_share := 1.0:
	set(value):
		sky_share = value
		_apply_ambient()

## Whether anything casts a shadow (the settings).
var shadows := true:
	set(on):
		shadows = on
		if sun != null:
			sun.shadow_enabled = on and _high_enough
var _high_enough := true

## The full moon of a festival night (0 or 1), and where it stands.
var moon := 0.0:
	set(value):
		moon = value
		_hour = -1.0
const MOON_WAY := Vector3(0.80, 0.42, 0.50)

var _ambient := 1.0
var _hour := -1.0
var _rain := -1.0

## `fraction` of the day, and how hard it rains (0..1).
func apply_time(fraction: float, rain: float = 0.0) -> void:
	var hour := fposmod(fraction, 1.0) * 24.0
	if absf(hour - _hour) < HOUR_STEP and absf(rain - _rain) < RAIN_STEP:
		return
	_hour = hour
	_rain = rain
	var k := 0
	while k < KEYS.size() - 2 and hour >= float(KEYS[k + 1][0]):
		k += 1
	var a: Array = KEYS[k]
	var b: Array = KEYS[k + 1]
	var t := smoothstep(0.0, 1.0, inverse_lerp(float(a[0]), float(b[0]), hour))
	_paint(a, b, clampf(t, 0.0, 1.0), clampf(rain, 0.0, 1.0))

func _paint(a: Array, b: Array, t: float, rain: float) -> void:
	var direction: Vector3 = (a[1] as Vector3).normalized().slerp((b[1] as Vector3).normalized(), t).normalized()
	var energy := lerpf(a[3], b[3], t) * lerpf(1.0, 0.35, rain)
	var high_up := moon * (smoothstep(19.0, 20.0, _hour) if _hour > 12.0 else 1.0 - smoothstep(4.5, 5.6, _hour))
	if high_up > 0.0:
		direction = direction.slerp(MOON_WAY.normalized(), high_up).normalized()
		energy *= 1.0 + 0.75 * high_up
	var grey := func(c: Color) -> Color: return c.lerp(RAIN_GREY * c.get_luminance() * 1.6, rain * 0.75)
	if sun != null:
		sun.look_at_from_position(Vector3.ZERO, -direction, Vector3.UP if absf(direction.y) < 0.98 else Vector3.FORWARD)
		sun.light_color = (a[2] as Color).lerp(b[2], t)
		sun.light_energy = energy
		sun.light_specular = 1.0 - 0.5 * high_up         # moonlight lies on the water, it does not flash
		_high_enough = direction.y > SHADOW_MIN_HEIGHT
		sun.shadow_enabled = shadows and _high_enough
	var high: Color = grey.call((a[4] as Color).lerp(b[4], t))
	var low: Color = grey.call((a[6] as Color).lerp(b[6], t))
	var env: Environment = world_environment.environment if world_environment != null else null
	if env != null:
		var sky := env.sky.sky_material as ShaderMaterial
		sky.set_shader_parameter("high", high)
		sky.set_shader_parameter("middle", grey.call((a[5] as Color).lerp(b[5], t)))
		sky.set_shader_parameter("low", low)
		sky.set_shader_parameter("bounce", grey.call((a[7] as Color).lerp(b[7], t)))
		sky.set_shader_parameter("sun_glow", (a[2] as Color).lerp(b[2], t))
		sky.set_shader_parameter("glow_strength", lerpf(a[11], b[11], t) * (1.0 - rain))
		sky.set_shader_parameter("stars", lerpf(a[13], b[13], t) * (1.0 - rain))
		sky.set_shader_parameter("moon", high_up * (1.0 - rain))
		sky.set_shader_parameter("moon_way", MOON_WAY)
		sky.set_shader_parameter("cloud_light", low.lerp(Color(1, 1, 1), 0.35) * clampf(high.get_luminance() * 2.4, 0.12, 1.0))
		_ambient = lerpf(a[8], b[8], t) * lerpf(1.0, 0.85, rain) * (1.0 + 0.35 * high_up)
		_apply_ambient()
		env.fog_light_color = grey.call((a[9] as Color).lerp(b[9], t))
		env.fog_density = clampf(HAZE * lerpf(a[10], b[10], t) * lerpf(1.0, 1.3, rain), 0.0, 0.94)
	if water != null:
		water.set_shader_parameter("sky_low", low)
		water.set_shader_parameter("sky_high", high)
	if hills != null:
		hills.albedo_color = Color(1, 1, 1)
	var lit := lerpf(a[12], b[12], t)
	for lamp in lamps:
		if lamp == null:
			continue
		lamp.visible = lit > 0.02
		var light := lamp as Light3D
		if light != null:
			light.light_energy = float(light.get_meta(&"full", 1.0)) * lit

func _apply_ambient() -> void:
	if world_environment != null and world_environment.environment != null:
		world_environment.environment.ambient_light_energy = _ambient * sky_share
