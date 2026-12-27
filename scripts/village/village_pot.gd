extends RefCounted
class_name VillagePot

## A pot made on Kumar's wheel: how wide it is at each height, how tall, and what is
## drawn on it. Here it becomes a shape (turned, with a wall, a lip and an inside),
## and here the ones that were kept are remembered (VillageNotes "pots").

const RINGS := 14
const SIDES := 30
const FINE := 25
const INSIDE := 9
const WALL := 0.011
const NARROW := 0.045
const WIDE := 0.20
const LOW := 0.09
const TALL := 0.36
const KEPT := 6
const PATTERNS := ["plain", "lines", "dots", "leaves"]
const PATTERN_NAMES := ["Plain", "Lines", "Dots", "Leaves"]
const CLAY := Color("6f4a35")
const FIRED := Color("b4623c")
const CREAM := Color("f3e6cb")
const DARK := Color("6e2f1d")

## The lump one begins with.
static func lump() -> Dictionary:
	var wide := PackedFloat32Array()
	for i in RINGS:
		var u := float(i) / (RINGS - 1)
		wide.append(lerpf(0.118, 0.098, u) - 0.012 * pow(u, 6.0))
	return {"wide": wide, "tall": 0.15, "pattern": "plain"}

static func width_at(pot: Dictionary, u: float) -> float:
	var wide: PackedFloat32Array = pot.wide
	var at := clampf(u, 0.0, 1.0) * (RINGS - 1)
	var i := mini(int(at), RINGS - 2)
	return cubic_interpolate(wide[i], wide[i + 1], wide[maxi(i - 1, 0)], wide[mini(i + 2, RINGS - 1)], at - i)

## One pull of the hands: at the height u by `more`, softly fading above and below;
## the clay stays one piece: no ring stands out farther than its neighbours let it.
static func pull(pot: Dictionary, u: float, more: float) -> void:
	var wide: PackedFloat32Array = pot.wide
	for i in RINGS:
		var off := (float(i) / (RINGS - 1) - u) / 0.17
		wide[i] = clampf(wide[i] + more * exp(-off * off), NARROW, WIDE)
	for i in range(1, RINGS):
		wide[i] = clampf(wide[i], wide[i - 1] - 0.032, wide[i - 1] + 0.032)
	pot.wide = wide

## The whole shape as one mesh; `fired` 0 is wet clay, 1 has been in the kiln.
static func shape(pot: Dictionary, fired := 1.0) -> ArrayMesh:
	var places := PackedVector3Array()
	var ways := PackedVector3Array()
	var paint := PackedColorArray()
	var order := PackedInt32Array()
	var tall := float(pot.tall)
	var line: Array[Vector3] = []                        # radius, height, how far up the outside (or -1 inside)
	line.append(Vector3(0.0, 0.0, 0.0))
	for i in FINE:
		var u := float(i) / (FINE - 1)
		line.append(Vector3(width_at(pot, u), u * tall, u))
	var lip := width_at(pot, 1.0)
	line.append(Vector3(lip - WALL * 0.5, tall + 0.006, 1.0))
	for i in INSIDE:
		var u := 1.0 - float(i) / (INSIDE - 1) * 0.94
		line.append(Vector3(maxf(width_at(pot, u) - WALL, 0.01), u * tall, -1.0))
	line.append(Vector3(0.0, 0.06 * tall, -1.0))
	for k in line.size():
		var before := line[maxi(k - 1, 0)]
		var after := line[mini(k + 1, line.size() - 1)]
		var along := Vector2(after.x - before.x, after.y - before.y).normalized()
		for s in SIDES + 1:
			var a := TAU * s / SIDES
			places.append(Vector3(cos(a) * line[k].x, line[k].y, sin(a) * line[k].x))
			ways.append(Vector3(cos(a) * along.y, -along.x, sin(a) * along.y))
			paint.append(_colour(str(pot.pattern), line[k].z, s, k - 1, fired))
	for k in line.size() - 1:
		for s in SIDES:
			var a := k * (SIDES + 1) + s
			var b := a + SIDES + 1
			order.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = places
	parts[Mesh.ARRAY_NORMAL] = ways
	parts[Mesh.ARRAY_COLOR] = paint
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return mesh

static func _colour(pattern: String, u: float, s: int, ring: int, fired: float) -> Color:
	var clay := CLAY.lerp(FIRED, fired)
	if u < 0.0:
		return clay.darkened(0.35)
	clay = clay.lightened(0.05 * sin(ring * 2.1))        # the marks of the fingers going round
	var chalk := CREAM.lerp(CLAY, 0.35 * (1.0 - fired))
	var dark := DARK.lerp(CLAY, 0.3 * (1.0 - fired))
	match pattern:
		"lines":
			if ring in [13, 15, 20]:
				return chalk
			if ring == 14:
				return dark
		"dots":
			if ring in [12, 18]:
				return dark
			if ring == 15 and s % 3 == 0:
				return chalk
			if ring in [14, 16] and s % 6 == 3:
				return chalk
		"leaves":
			if ring in [11, 19]:
				return dark
			if ring >= 12 and ring <= 18 and (s % 10 == ring - 12 or s % 10 == 10 - (ring - 12)):
				return chalk
	return clay

## What makes the fired colour look like wet clay again, laid over it.
static func still_wet() -> Color:
	var a := CLAY.srgb_to_linear()
	var b := FIRED.srgb_to_linear()
	return Color(a.r / b.r, a.g / b.g, a.b / b.b).linear_to_srgb()

static func paint(wet: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.38 if wet else 0.82
	m.metallic_specular = 0.5 if wet else 0.25
	return m

# ------------------------------------------------------------------ those that were kept
static func kept() -> Array:
	var all: Array = []
	for q: Variant in VillageNotes.kept("pots").get("all", []):
		if q is Dictionary and q.get("wide") is PackedFloat32Array and (q.wide as PackedFloat32Array).size() == RINGS and q.get("tall") is float and str(q.get("pattern", "")) in PATTERNS:
			all.append(q)
	return all

## The newest stand at home; the oldest goes to somebody who needs a pot.
static func keep(pot: Dictionary) -> void:
	var all := kept()
	all.append(pot.duplicate(true))
	VillageNotes.keep("pots", {"all": all.slice(maxi(0, all.size() - KEPT))})
