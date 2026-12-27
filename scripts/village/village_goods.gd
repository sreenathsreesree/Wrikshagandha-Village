extends RefCounted
class_name VillageGoods

## Everything the bag can show: its picture (its place in things.png, drawn by
## tools/art/village/widgets/draw_things.py), its name, which part of the bag
## it lies in, a line about it, and one quiet thing to do with it. The first
## eleven are gathered in the village (VillageNotes); the others are the
## game's own items (Inventory), only looked at from here.

const SHEET := preload("res://assets/village/ui/things.png")
const CELL := 200.0
const ACROSS := 6
const PARTS := [["all", "grid", "All"], ["flower", "lotus", "Flowers"], ["seed", "seed", "Seeds"], ["found", "leaf", "Found"], ["harvest", "basket", "Harvest"]]

## id -> [place in the picture, name, part, line, what to do with it, what comes of it]; the words are data (goods.tres).
static var ALL: Dictionary = (load("res://assets/village/ui/goods.tres") as VillageGoodsTable).all
## Those gathered here, in the order they lie in the bag.
const OURS := ["jasmine", "marigold", "rose", "lotus", "hibiscus", "mango_leaf", "banyan_leaf", "feather", "stream_stone", "rice_ear", "coconut", "keeper_seed"]

static func flowers() -> Array:
	return OURS.filter(func(id: String) -> bool: return ALL[id][2] == "flower")

static func region(id: String) -> Rect2:
	var i: int = ALL[id][0]
	return Rect2((i % ACROSS) * CELL, (i / ACROSS) * CELL, CELL, CELL)

static func called(id: String) -> String:
	return ALL[id][1]

## Draws it with its middle at `at`, `wide` across.
static func draw(on: CanvasItem, id: String, at: Vector2, wide: float, tint := Color.WHITE) -> void:
	on.draw_texture_rect_region(SHEET, Rect2(at - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), region(id), tint)
