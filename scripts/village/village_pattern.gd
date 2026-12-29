extends VillageSeat
class_name VillagePattern

## The pattern before Meera's door (founder's plan, 27 December 2026). Every morning
## the earth is swept and dots are set; whoever likes lets white powder run between
## them. What one draws, eight lines draw at once, so it always comes out right. By
## evening feet have worn it, and in the morning there is only swept earth again.
## Here is what lies on the ground; the drawing itself is VillagePatternWork's.

const SPAN := 2.5
const FINE := 512
const APART := 0.285
const FILE := "at_the_door.png"
## The dots of one eighth: the others are the same turned and mirrored.
const DOTS := [Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0), Vector2(1, 1), Vector2(2, 1)]
const LINE := 4.0
## The colours in their small bowls, as the shader knows them: turmeric, rose, vermilion.
const TONES := [90, 255, 170, 255, 170, 90]
const WORN_FROM := 12.0
const WORN_BY := 19.0

@export var sheet: MeshInstance3D
@export var lens: Marker3D
## Marigold heads that are set down when it is done: the middle one, then rings.
@export var petals: Array[Node3D] = []

## Asked for the day it is (VillageDay).
var day: VillageDay
var is_ready_made := false
var _lies := PackedByteArray()
var _image: Image
var _shown: ImageTexture
var _changed := false

func _ready() -> void:
	super()
	_image = Image.create_empty(FINE, FINE, false, Image.FORMAT_RG8)
	_shown = ImageTexture.create_from_image(_image)
	(sheet.material_override as ShaderMaterial).set_shader_parameter("powder", _shown)
	sweep()

func live(of_day: VillageDay) -> void:
	day = of_day
	is_ready_made = day.has_done("pattern")
	if is_ready_made:
		var kept := VillageDay.kept_picture(FILE)
		if kept != null and kept.get_size() == Vector2i(FINE, FINE):
			kept.convert(Image.FORMAT_RG8)
			_lies = kept.get_data()
			_changed = true
			_show_petals(true)
	day.new_morning.connect(_on_new_morning)

func _on_new_morning(_day: int) -> void:
	is_ready_made = false
	sweep()

func _get_interaction_verbs() -> Array[Verb]:
	var none: Array[Verb] = []
	return super() if not is_ready_made and VillageDay.hour() < WORN_BY and not VillageStory.forbids("pattern") else none

## Swept earth and Meera's dots.
func sweep() -> void:
	_lies.resize(FINE * FINE * 2)
	_lies.fill(0)
	_show_petals(false)
	for dot: Vector2 in DOTS:
		for at in eight(dot * APART):
			_drop(at, 4.6, 255, 0)
	_changed = true

## A place and the seven that answer it.
static func eight(at: Vector2) -> Array[Vector2]:
	return [at, Vector2(-at.x, at.y), Vector2(at.x, -at.y), -at, Vector2(at.y, at.x), Vector2(-at.y, at.x), Vector2(at.y, -at.x), Vector2(-at.y, -at.x)]

## Powder from one place to the next, in all eight.
func let_run(from: Vector2, to: Vector2) -> void:
	var steps := maxi(1, int(from.distance_to(to) / SPAN * FINE / 1.6))
	for k in steps + 1:
		for at in eight(from.lerp(to, float(k) / steps)):
			_drop(at, LINE, 235, 0)
	_changed = true

## A dot takes colour, with its seven others.
func colour(dot: Vector2) -> void:
	for at in eight(dot * APART):
		_drop(at, 9.0, 255, TONES[DOTS.find(dot)])
	_changed = true

## And at the end it opens: four petals round it.
func open(dot: Vector2) -> void:
	for at in eight(dot * APART):
		for way: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			_drop(at + way * 0.062, 7.5, 255, TONES[DOTS.find(dot)])
	_changed = true

func _drop(at: Vector2, wide: float, much: int, tone: int) -> void:
	var c := (at / SPAN + Vector2(0.5, 0.5)) * FINE
	var x0 := maxi(0, int(c.x - wide - 1.0))
	var x1 := mini(FINE - 1, int(c.x + wide + 1.0))
	for y in range(maxi(0, int(c.y - wide - 1.0)), mini(FINE - 1, int(c.y + wide + 1.0)) + 1):
		for x in range(x0, x1 + 1):
			var off := Vector2(x - c.x, y - c.y).length()
			if off > wide:
				continue
			var i := (y * FINE + x) * 2
			var lies := int(much * minf(1.0, (wide - off) * 0.75 + 0.15))
			if lies > _lies[i]:
				_lies[i] = lies
			if tone > 0:
				_lies[i + 1] = tone

func _process(_delta: float) -> void:
	if _changed:
		_changed = false
		_image.set_data(FINE, FINE, false, Image.FORMAT_RG8, _lies)
		_shown.update(_image)
	var worn := 0.85 * clampf(inverse_lerp(WORN_FROM, WORN_BY, VillageDay.hour()), 0.0, 1.0)
	(sheet.material_override as ShaderMaterial).set_shader_parameter("worn", worn)

func keep() -> void:
	is_ready_made = true
	var whole := Image.create_from_data(FINE, FINE, false, Image.FORMAT_RG8, _lies)
	whole.convert(Image.FORMAT_RGB8)
	VillageDay.keep_picture(FILE, whole)

func _show_petals(on: bool) -> void:
	for p in petals:
		p.visible = on
		p.scale = Vector3.ONE
