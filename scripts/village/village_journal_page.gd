extends VillagePage
class_name VillageJournalPage

## The journal: an open book. On the left the pages of one part, as small
## photographs pasted in; on the right the one that is open. Only what has
## been seen is there: no question marks, no numbers to reach. What was found
## in the Meadow before is kept in its own part.

signal wants_the_map(called: String, x: float, z: float)

const ON_A_PAGE := 6
const TABS := {"moment": "d06a2a", "place": "a83c2c", "person": "7a4a8c", "story": "b8862e", "plant": "4f7d3a", "animal": "8a5a34", "keepsake": "9c5470", "meadow": "3f7484"}
const LEFT_PAGE := Rect2(96, 84, 676, 780)
const RIGHT_PAGE := Rect2(876, 84, 668, 780)

var _part := "moment"
var _first := 0
var _chosen := ""
## Pages written since the book was last open: they carry a small star.
var _new := {}
var _photos := {}

func _painted() -> Texture2D:
	return preload("res://assets/village/ui/book.png")

func _corner() -> Vector2:
	return Vector2(WIDE.x + 8.0, 40.0)

func is_new(id: String) -> void:
	_new[id] = true
	_part = VillagePages.part_of(id)
	_chosen = id
	_first = 0

## The book at one of its parts.
func open_at(part: String) -> void:
	_part = part
	_first = 0
	_chosen = ""
	open()

func close() -> void:
	super()
	_new.clear()
	_photos.clear()                                      # the photographs are only held while the book is open

func _fill() -> void:
	_tabs()
	var ids := _ids(_part)
	var title: String = VillagePages.PARTS.filter(func(p: Array) -> bool: return p[0] == _part)[0][2]
	words(title, Rect2(LEFT_PAGE.position.x + 24, 88, 500, 70), 54, VillageSkin.INK)
	spot(Rect2(LEFT_PAGE.position.x + 24, 160, 620, 6), func(c: Control) -> void: c.draw_line(Vector2.ZERO, Vector2(c.size.x, 0), Color(0.54, 0.32, 0.18, 0.45), 2.0))
	if ids.is_empty():
		var sign_: String = VillagePages.PARTS.filter(func(p: Array) -> bool: return p[0] == _part)[0][1]
		spot(Rect2(334, 330, 200, 200), func(c: Control) -> void: VillageSkin.sign(c, sign_, c.size * 0.5, 170.0, Color(0.62, 0.40, 0.22, 0.42)))
		words(str(VillagePages.EMPTY.get(_part, "")), Rect2(174, 540, 520, 160), 32, VillageSkin.FAINT_INK, HORIZONTAL_ALIGNMENT_CENTER)
		return
	if not ids.has(_chosen):
		_chosen = ids[0]
	_first = clampi(ids.find(_chosen) / ON_A_PAGE if _first < 0 else _first, 0, (ids.size() - 1) / ON_A_PAGE)
	for i in ON_A_PAGE:
		var n := _first * ON_A_PAGE + i
		if n < ids.size():
			_small(ids[n], Vector2(LEFT_PAGE.position.x + 18 + (i % 2) * 326, 184 + (i / 2) * 218), 1.6 * sin(n * 2.4 + 0.7))
	if ids.size() > ON_A_PAGE:
		var last := (ids.size() - 1) / ON_A_PAGE
		for way: int in [-1, 1]:
			if (way < 0 and _first > 0) or (way > 0 and _first < last):
				spot(Rect2(520 if way < 0 else 660, 78, 90, 80), func(c: Control) -> void:
					c.draw_set_transform(c.size * 0.5, 0.0 if way < 0 else PI)
					VillageSkin.sign(c, "back", Vector2.ZERO, 58.0, Color(0.55, 0.30, 0.15)), _leaf_through.bind(way))
		words("%d / %d" % [_first + 1, last + 1], Rect2(594, 96, 82, 50), 28, VillageSkin.FAINT_INK, HORIZONTAL_ALIGNMENT_CENTER)
	_large(_chosen)

## Coloured tabs at the book's right edge, the open one pulled out.
func _tabs() -> void:
	var y := 122.0
	var step := 109.0 if _ids("meadow").is_empty() else 95.0      # eight of them stand a little closer
	for part: Array in VillagePages.PARTS:
		if part[0] == "meadow" and _ids("meadow").is_empty():
			continue
		var here: bool = part[0] == _part
		var out := 112.0 if here else 86.0
		var fresh: bool = _new.keys().any(func(id: String) -> bool: return VillagePages.part_of(id) == part[0])
		var tab := spot(Rect2(WIDE.x - 22.0, y, out, 100), func(c: Control) -> void:
			c.draw_set_transform(Vector2(0, c.size.y), -PI * 0.5)
			c.draw_texture_rect_region(VillageSkin.SIGNS, Rect2(0, 0, c.size.y, c.size.x), VillageSkin.RIBBON, Color(TABS[part[0]]) if here else Color(TABS[part[0]]).darkened(0.18))
			c.draw_set_transform(Vector2.ZERO)
			VillageSkin.sign(c, part[1], Vector2(c.size.x * 0.44, 50), 54.0)
			if fresh and not here:
				c.draw_circle(Vector2(c.size.x * 0.44 + 28, 24), 9.0, VillageSkin.GOLD), _to_part.bind(part[0]))
		_on_it.move_child(tab, 0)
		y += step

func _to_part(part: String) -> void:
	if part == _part:
		return
	_part = part
	_first = 0
	_chosen = ""
	turn_the_page()

func _leaf_through(way: int) -> void:
	_first += way
	_chosen = _ids(_part)[_first * ON_A_PAGE]
	turn_the_page()

func _choose(id: String) -> void:
	_chosen = id
	_new.erase(id)
	fill_again()

## The pages of a part that are written, in the journal's own order; the newest moments first.
func _ids(part: String) -> Array:
	if part == "meadow":
		var all: Array = JournalManager.get_entries().map(func(e: Dictionary) -> String: return "meadow:" + str(e.id))
		for m: MemoryDefinition in JournalManager.get_memories():
			all.append("memory:" + m.id)
		return all
	var seen := VillageNotes.seen_ids()
	if part == "story":
		var told := []
		for path: String in VillagePages.BOOKS:
			told.append_array((load(path) as VillageStoryBook).stories.map(func(s: Dictionary) -> String: return s.id))
		return told.filter(func(id: String) -> bool: return seen.has(id))
	return VillagePages.ALL.keys().filter(func(id: String) -> bool: return VillagePages.ALL[id][0] == part and seen.has(id))

func _photo(id: String) -> Texture2D:
	var file: String = VillagePages.ALL[id][3]
	if not _photos.has(file):
		_photos[file] = load(VillagePages.PHOTO % file)
	return _photos[file]

func _name_of(id: String) -> String:
	if id.begins_with("meadow:"):
		return str(JournalManager.get_entry(id.get_slice(":", 1)).get("name", ""))
	if id.begins_with("memory:"):
		return "A memory"
	return VillagePages.name_of(id)

## The photograph with its white edge, or, for the Meadow's finds, the thing itself on the paper.
func _paste(c: Control, id: String, box: Rect2, edge: float) -> void:
	c.draw_rect(Rect2(box.position + Vector2(3, 6), box.size), Color(0.25, 0.14, 0.05, 0.22))
	c.draw_rect(box, Color("fffaf0"))
	var inside := box.grow(-edge)
	if ":" in id or not VillagePages.ALL.has(id):
		c.draw_rect(inside, Color("ead9b4"))
		var thing := id.get_slice(":", 1) if ":" in id else str(VillagePages.book_of(id).find(id).thing)
		if VillageGoods.ALL.has(thing):
			VillageGoods.draw(c, thing, inside.get_center(), inside.size.y * 0.86)
		else:
			VillageSkin.sign(c, "sprout", inside.get_center(), inside.size.y * 0.6, Color("9a7448"))
		return
	var photo := _photo(id)
	var from := photo.get_size()
	var shape := inside.size.x / inside.size.y
	var cut := Vector2(from.x, from.x / shape) if from.x / from.y < shape else Vector2(from.y * shape, from.y)
	c.draw_texture_rect_region(photo, inside, Rect2((from - cut) * 0.5, cut))

func _small(id: String, at: Vector2, tilt: float) -> void:
	var here := id == _chosen
	var card := spot(Rect2(at, Vector2(308, 212)), func(c: Control) -> void:
		c.draw_set_transform(Vector2(154, 82), deg_to_rad(tilt))
		if here:
			c.draw_rect(Rect2(-142, -84, 284, 168), Color("c8842c"))
		_paste(c, id, Rect2(-136, -78, 272, 156), 7.0)
		if _new.has(id):
			VillageSkin.sign(c, "star", Vector2(120, -62), 46.0, Color("e0932a"))
		c.draw_set_transform(Vector2.ZERO)
		var points := int(26 * minf(VillageSkin.reading, 1.15))
		var called := _name_of(id)
		while VillageSkin.font().get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > 300.0 and points > 16:
			points -= 1
		c.draw_string(VillageSkin.font(), Vector2(0, 198), called, HORIZONTAL_ALIGNMENT_CENTER, 308, points, VillageSkin.INK if here else Color("6b4526")), _choose.bind(id))
	card.pivot_offset = card.size * 0.5

## A story: its title, the whole of it, and what to keep.
func _story(id: String) -> void:
	var book := VillagePages.book_of(id)
	var s := book.find(id)
	var x := RIGHT_PAGE.position.x + 22
	var wide := RIGHT_PAGE.size.x - 60
	var small := minf(VillageSkin.reading, 1.12) / VillageSkin.reading      # a long page: it may not run off the paper
	words(s.title, Rect2(x, 90, wide, 60), int(44 * small), VillageSkin.INK, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, false)
	words("%s, %s" % [book.teller, VillageNotes.when(id)], Rect2(x, 146, wide, 36), int(23 * small), VillageSkin.FAINT_INK)
	var all := words("\n".join(PackedStringArray(s.lines)), Rect2(x, 186, wide, 486), int(27 * small), VillageSkin.INK)
	all.add_theme_constant_override("paragraph_spacing", 9)
	spot(Rect2(x - 8, 690, wide + 16, 146), func(c: Control) -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.80, 0.58, 0.24, 0.24)
		box.border_color = Color(0.62, 0.38, 0.14, 0.6)
		box.set_border_width_all(2)
		box.set_corner_radius_all(16)
		c.draw_style_box(box, Rect2(Vector2.ZERO, c.size))
		VillageGoods.draw(c, s.thing, Vector2(66, c.size.y * 0.5), 104.0))
	words(s.keep, Rect2(x + 122, 696, wide - 130, 134), int(28 * small), Color("6b3410"), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER)

func _large(id: String) -> void:
	if not ":" in id and not VillagePages.ALL.has(id):
		_story(id)
		return
	var x := RIGHT_PAGE.position.x + 22
	var wide := RIGHT_PAGE.size.x - 60
	spot(Rect2(x, 92, wide, 392), func(c: Control) -> void:
		_paste(c, id, Rect2(Vector2.ZERO, c.size), 12.0)
		for corner: Array in [[Vector2(8, 8), -0.7], [Vector2(c.size.x - 8, 8), 0.7]]:      # two strips of tape
			c.draw_set_transform(corner[0], corner[1])
			c.draw_rect(Rect2(-46, -14, 92, 28), Color(0.93, 0.80, 0.55, 0.72))
		c.draw_set_transform(Vector2.ZERO))
	var called := words(_name_of(id), Rect2(x, 500, wide, 62), 46, VillageSkin.INK)
	called.autowrap_mode = TextServer.AUTOWRAP_OFF
	var said := ""
	var small := ""
	if id.begins_with("meadow:"):
		said = str(JournalManager.get_entry(id.get_slice(":", 1)).get("description", ""))
		small = "Found in the Meadow"
	elif id.begins_with("memory:"):
		for m: MemoryDefinition in JournalManager.get_memories():
			if m.id == id.get_slice(":", 1):
				said = m.text
		small = "Remembered from the Meadow"
	else:
		said = VillagePages.ALL[id][2]
		small = VillageNotes.when(id)
	words(small, Rect2(x, 562, wide, 40), 25, VillageSkin.FAINT_INK)
	words(said, Rect2(x, 608, wide, 170), 31, VillageSkin.INK)
	if not ":" in id and not is_nan(VillagePages.ALL[id][4]):
		plate("Show on the map", Rect2(x + wide - 316, 794, 316, 68), func() -> void:
			var page: Array = VillagePages.ALL[id]
			wants_the_map.emit(page[1], page[4], page[5]), false, 28, "pin")
