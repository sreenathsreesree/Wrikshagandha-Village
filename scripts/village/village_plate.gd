extends Control
class_name VillagePlate

## A dark plate with round ends and a brass rim, any width, `tall` high: drawn
## in three pieces, so the ends keep their shape at every size.

var lit := false:
	set(on):
		if on != lit:
			lit = on
			queue_redraw()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var from: Rect2 = VillageSkin.PLACES["pill_lit" if lit else "pill"]
	var share := size.y / 100.0
	var pad := 12.0 * share
	var end := 62.0
	var tall := from.size.y * share
	var middle := maxf(0.0, size.x + pad * 2.0 - end * share * 2.0)
	draw_texture_rect_region(VillageSkin.SHEET, Rect2(-pad, -pad, end * share, tall), Rect2(from.position, Vector2(end, from.size.y)))
	draw_texture_rect_region(VillageSkin.SHEET, Rect2(-pad + end * share, -pad, middle, tall), Rect2(from.position + Vector2(end, 0), Vector2(from.size.x - end * 2.0, from.size.y)))
	draw_texture_rect_region(VillageSkin.SHEET, Rect2(-pad + end * share + middle, -pad, end * share, tall), Rect2(from.position + Vector2(from.size.x - end, 0), Vector2(end, from.size.y)))
