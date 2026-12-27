extends VillagePage
class_name VillageBagPage

## The bag, emptied out on a red cloth: a brass bowl for each kind of thing,
## and on a banana leaf the one that is being looked at. What was gathered
## here (VillageNotes) and what the game's own Inventory holds lie side by
## side; the Inventory is only looked at.

const BOWLS := 12
const ACROSS := 4
const BOWL := 184.0
const LEAF := Vector2(1290, 330)
## Where the words beside the leaf stand.
const TELLS := Rect2(1064, 506, 452, 330)

var _part := "all"
var _first := 0
var _chosen := ""
var _said := ""
var _sway: Tween

func _painted() -> Texture2D:
	return preload("res://assets/village/ui/cloth.png")

func look_at_first(id: String) -> void:
	_chosen = id
	_part = "all"

func open() -> void:
	_said = ""
	super()

func _have() -> Array:
	var all := []
	for id: String in VillageGoods.OURS:
		if VillageNotes.count(id) > 0:
			all.append([id, VillageNotes.count(id)])
	for category in ["seed", "produce", "collectible"]:
		for row: Dictionary in Inventory.get_view(category):
			var id: String = (row.item as ItemDefinition).id
			if VillageGoods.ALL.has(id):
				all.append([id, row.total])
	return all

func _fill() -> void:
	var all := _have()
	words("What I carry", Rect2(126, 100, 420, 66), 46, Color("ffe6b8"))
	for i in VillageGoods.PARTS.size():
		var part: Array = VillageGoods.PARTS[i]
		plate(part[2], Rect2(122 + i * 172, 174, 164, 58), _to_part.bind(part[0]), part[0] == _part, 25, part[1])
	var shown := all.filter(func(it: Array) -> bool: return _part == "all" or VillageGoods.ALL[it[0]][2] == _part)
	var last := maxi(0, (shown.size() - 1) / BOWLS)
	_first = clampi(_first, 0, last)
	if not shown.any(func(it: Array) -> bool: return it[0] == _chosen):
		_chosen = shown[0][0] if not shown.is_empty() else ""
	for i in BOWLS:
		var n := _first * BOWLS + i
		var it: Array = shown[n] if n < shown.size() else []
		var box := Rect2(130 + (i % ACROSS) * 212, 246 + (i / ACROSS) * 202, BOWL, BOWL)
		spot(box, _paint_bowl.bind(it), _look.bind(it[0]) if not it.is_empty() else Callable())
	if last > 0:
		for way: int in [-1, 1]:
			if (way < 0 and _first > 0) or (way > 0 and _first < last):
				spot(Rect2(800 if way < 0 else 900, 90, 90, 74), func(c: Control) -> void:
					c.draw_set_transform(c.size * 0.5, 0.0 if way < 0 else PI)
					VillageSkin.sign(c, "back", Vector2.ZERO, 54.0), func() -> void:
						_first += way
						fill_again())
	if _chosen == "":
		words("Nothing here yet." if _part != "all" else "The bag is empty, and light.", Rect2(TELLS.position, Vector2(TELLS.size.x, 60)), 36, Color("ffe6b8"), HORIZONTAL_ALIGNMENT_CENTER)
		words("Flowers may be picked wherever a bush leans toward you. One is enough.", Rect2(TELLS.position + Vector2(20, 66), Vector2(TELLS.size.x - 40, 140)), 29, Color(1, 0.94, 0.82, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
		return
	_tell_of(_chosen, shown.filter(func(it: Array) -> bool: return it[0] == _chosen)[0][1])

func _paint_bowl(c: Control, it: Array) -> void:
	var middle := c.size * 0.5
	var here: bool = not it.is_empty() and it[0] == _chosen
	if here:
		c.draw_circle(middle, BOWL * 0.485, Color(1.0, 0.82, 0.42, 0.55))
		c.draw_circle(middle, BOWL * 0.52, Color(1.0, 0.82, 0.42, 0.28))
	c.draw_texture_rect_region(VillageSkin.SIGNS, Rect2(Vector2.ZERO, c.size), VillageSkin.BOWL, Color.WHITE if not it.is_empty() else Color(0.80, 0.74, 0.70, 0.62))
	if it.is_empty():
		return
	VillageGoods.draw(c, it[0], middle - Vector2(0, 2), BOWL * 0.76)
	if int(it[1]) > 1:
		var points := int(28 * minf(VillageSkin.reading, 1.15))
		var word := "× %d" % it[1]
		var wide := maxf(64.0, VillageSkin.font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 30.0)
		VillagePage.pill(c, Rect2(c.size.x - wide + 4, c.size.y - 46, wide, 44))
		c.draw_string(VillageSkin.font(), Vector2(c.size.x - wide + 4, c.size.y - 14), word, HORIZONTAL_ALIGNMENT_CENTER, wide, points, VillageSkin.CREAM)

func _tell_of(id: String, many: int) -> void:
	var about: Array = VillageGoods.ALL[id]
	var big := spot(Rect2(LEAF - Vector2.ONE * 140, Vector2.ONE * 280), func(c: Control) -> void:
		c.draw_set_transform(c.size * 0.5 + Vector2(8, 118), 0.0, Vector2(1.0, 0.24))
		c.draw_circle(Vector2.ZERO, 92.0, Color(0.02, 0.10, 0.02, 0.36))
		c.draw_set_transform(Vector2.ZERO)
		VillageGoods.draw(c, id, c.size * 0.5, 280.0))
	big.pivot_offset = Vector2(140, 250)
	big.name = "Shown"
	var name_ := words(about[1], Rect2(TELLS.position, Vector2(TELLS.size.x, 62)), 46, Color("ffe6b8"), HORIZONTAL_ALIGNMENT_CENTER)
	name_.autowrap_mode = TextServer.AUTOWRAP_OFF
	var where := VillageNotes.found_at(id)
	var small := ("%d in the bag" % many if many > 1 else "One in the bag") + (". First from %s" % where if where != "" else "")
	words(small, Rect2(TELLS.position + Vector2(0, 60), Vector2(TELLS.size.x, 40)), 24, Color(1, 0.90, 0.72, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	words(_said if _said != "" else about[3], Rect2(TELLS.position + Vector2(0, 100), Vector2(TELLS.size.x, 130)), 29, Color("fff4dc") if _said == "" else Color("ffd98a"), HORIZONTAL_ALIGNMENT_CENTER)
	plate(about[4], Rect2(TELLS.get_center().x - 130, 750, 260, 70), _do_with.bind(id), false, 32, "scent" if about[4] == "Smell" else "eye" if about[4] == "Look closer" else "hand")

func _to_part(part: String) -> void:
	_part = part
	_first = 0
	_said = ""
	fill_again()

func _look(id: String) -> void:
	_chosen = id
	_said = ""
	fill_again()

## Smelling a flower, shaking a coconut: nothing is used up.
func _do_with(id: String) -> void:
	_said = VillageGoods.ALL[id][5]
	fill_again()
	if VillageChoices.of("calm"):
		return
	var big := _on_it.get_node("Shown") as Control
	if _sway != null:
		_sway.kill()
	_sway = create_tween()
	match str(VillageGoods.ALL[id][4]):
		"Shake":
			for i in 5:
				_sway.tween_property(big, "rotation", 0.14 * (1 if i % 2 == 0 else -1), 0.07)
			_sway.tween_property(big, "rotation", 0.0, 0.09)
		"Look closer":
			_sway.tween_property(big, "scale", Vector2.ONE * 1.28, 0.45).set_trans(Tween.TRANS_SINE)
			_sway.tween_interval(0.7)
			_sway.tween_property(big, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
		_:
			_sway.tween_property(big, "scale", Vector2(1.05, 1.10), 0.6).set_trans(Tween.TRANS_SINE)
			_sway.tween_property(big, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
			if VillageGoods.ALL[id][4] == "Smell":
				_scent()

## Three soft curls that rise off the leaf.
func _scent() -> void:
	for i in 3:
		var curl := spot(Rect2(LEAF.x - 90 + i * 60, LEAF.y - 130, 60, 60), func(c: Control) -> void: VillageSkin.sign(c, "scent", c.size * 0.5, 78.0, Color(1, 0.95, 0.80, 0.85)))
		curl.modulate.a = 0.0
		var t := curl.create_tween()
		t.tween_interval(i * 0.16)
		t.tween_property(curl, "modulate:a", 0.8, 0.35)
		t.parallel().tween_property(curl, "position:y", curl.position.y - 74.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(curl, "modulate:a", 0.0, 0.8).set_delay(0.7)
