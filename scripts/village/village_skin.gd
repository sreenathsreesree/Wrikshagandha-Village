extends RefCounted
class_name VillageSkin

## What the village's buttons are made of: dark wood, a brass rim, cream signs
## and one serif letter (after the founder's screen picture, 26 December 2026).
## Every piece is a place in one picture, drawn by
## tools/art/village/widgets/draw_widgets.py; the numbers here are its PLACES.

const SHEET := preload("res://assets/village/ui/widgets.png")
const LETTERS := preload("res://assets/village/ui/Alegreya.ttf")
const CREAM := Color("fbf0d6")
const GOLD := Color("f0c778")
const PLACES := {"round": Rect2(0, 0, 224, 224), "lit": Rect2(232, 0, 264, 264), "pill": Rect2(504, 0, 224, 124), "pill_lit": Rect2(736, 0, 224, 124), "frame": Rect2(0, 272, 384, 384),
	"hand": Rect2(400, 272, 152, 152), "run": Rect2(556, 272, 152, 152), "walk": Rect2(712, 272, 152, 152), "book": Rect2(868, 272, 152, 152), "gear": Rect2(400, 428, 152, 152),
	"map": Rect2(556, 428, 152, 152), "person": Rect2(712, 428, 152, 152), "close": Rect2(868, 428, 152, 152), "pouch": Rect2(0, 668, 200, 200), "arrow": Rect2(210, 668, 96, 96)}
## Smaller signs, a brass bowl and a ribbon (draw_pages.py): eight to a row.
const SIGNS := preload("res://assets/village/ui/signs.png")
const SIGN_ORDER := ["star", "picture", "sound", "stick", "eye", "lotus", "pin", "leaf", "paw", "sprout", "seed", "basket", "grid", "scent", "back", "about"]
const BOWL := Rect2(0, 256, 232, 232)
const RIBBON := Rect2(244, 256, 112, 132)
const INK := Color("4a2a15")
const FAINT_INK := Color("8a6a4a")
## The plate inside its place: how wide it is, and the shadow or glow round it.
const PLATE := 200.0
const FRAME := 340.0

static var _font: FontVariation
## How large the player wants to read (VillageChoices "text"): 1 is as drawn.
static var reading := 1.0

static func piece(called: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = SHEET
	t.region = PLACES[called]
	return t

static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = LETTERS
		_font.variation_opentype = {"wght": 560}
	return _font

## Draws a sign or a plate with its middle at `at`; `wide` is the plate's own width.
static func draw(on: CanvasItem, called: String, at: Vector2, wide: float, tint := Color.WHITE) -> void:
	var from: Rect2 = PLACES[called]
	var share := wide / (PLATE if called in ["round", "lit"] else FRAME if called == "frame" else from.size.x)
	on.draw_texture_rect_region(SHEET, Rect2(at - from.size * share * 0.5, from.size * share), from, tint)

## As draw(), for any sign of either sheet; `wide` is the picture's own width.
static func sign(on: CanvasItem, called: String, at: Vector2, wide: float, tint := Color.WHITE) -> void:
	var i := SIGN_ORDER.find("back" if called == "on" else called)
	if i < 0:
		draw(on, called, at, wide, tint)
		return
	on.draw_texture_rect_region(SIGNS, Rect2(at - Vector2.ONE * wide * 0.5, Vector2(-wide if called == "on" else wide, wide)), Rect2((i % 8) * 124.0, (i / 8) * 124.0, 120.0, 120.0), tint)

## A plate with round ends for words, `tall` high; its shadow lies outside it.
static func plate(tall: float, lit := false, left := 0.5, right := 0.5) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = SHEET
	box.region_rect = PLACES["pill_lit" if lit else "pill"]
	box.set_texture_margin_all(61.0)
	box.set_expand_margin_all(12.0)
	box.content_margin_left = tall * left
	box.content_margin_right = tall * right
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box

static func words(on: Control, points: int, colour := CREAM) -> void:
	on.add_theme_font_override("font", font())
	on.set_meta(&"points", points)
	on.add_theme_font_size_override("font_size", int(points * reading))
	for state in (["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"] if on is Button else ["font_color"]):
		on.add_theme_color_override(state, colour)

## Words already on the screen, after the player has chosen another size.
static func read_again(under: Node) -> void:
	for node in under.find_children("*", "Control", true, false):
		if node.has_meta(&"points"):
			(node as Control).add_theme_font_size_override("font_size", int(int(node.get_meta(&"points")) * reading))
