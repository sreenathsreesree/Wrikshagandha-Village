extends VillagePage
class_name VillageTasksPage

## The whole day on two pages: what is done, what can be done now, and what comes later.
## A touch on a task makes it the current one, and the wind shows the way to it. What one
## has not done is not counted, and what is over comes again another day.

signal chosen(id: String)

const LEFT_PAGE := Rect2(96, 84, 676, 780)
const RIGHT_PAGE := Rect2(876, 84, 668, 780)
const MORNING := ["walk", "water", "malli", "garland", "tree", "pattern", "cows", "rice"]
const NOON := ["meal", "kept", "pot"]
const AFTERNOON := ["seek", "kite"]
const EVENING := ["flame", "dance", "gathering", "lamp", "home_light", "sleep"]
const ROW := 47.0
const HEADING := 42.0
const GREEN := Color("5d7a2c")
const NOW := Color("b0521a")

var tasks: VillageTasks
var _small := 1.0

func _painted() -> Texture2D:
	return preload("res://assets/village/ui/book.png")

func _corner() -> Vector2:
	return Vector2(WIDE.x + 8.0, 40.0)

func _fill() -> void:
	_small = minf(VillageSkin.reading, 1.10) / VillageSkin.reading
	var x := LEFT_PAGE.position.x + 26.0
	var wide := LEFT_PAGE.size.x - 60.0
	words("Today's tasks", Rect2(x, 84, wide, 66), int(50 * _small), VillageSkin.INK)
	words(_what_day(), Rect2(x + 2, 146, wide, 36), int(26 * _small), VillageSkin.FAINT_INK)
	var y := _part("Morning", MORNING, x, 192.0, wide)
	y = _part("Noon", NOON, x, y, wide)
	_in_two_rows("On the way", VillageTasks.ON_THE_WAY.filter(func(id: String) -> bool: return tasks.day.has_done(id) or tasks.current == id), x, y, wide)
	x = RIGHT_PAGE.position.x + 22.0
	wide = RIGHT_PAGE.size.x - 56.0
	y = _part("Afternoon", AFTERNOON, x, 88.0, wide)
	y = _part("Evening and night", EVENING, x, y, wide)
	_in_two_rows("Any time", VillageTasks.ANY_TIME.filter(func(id: String) -> bool: return tasks.applies(id) and not MORNING.has(id)), x, y, wide)
	words("Touch a task to make it the current one. The wind shows the way.", Rect2(x, 822, wide, 40), int(24 * _small), VillageSkin.FAINT_INK)

func _what_day() -> String:
	var n := tasks.day.number
	var which: String = VillageDayPage.IN_WORDS[n - 1] if n <= VillageDayPage.IN_WORDS.size() else str(n) + "th"
	var until := VillageCalendar.days_until_lamp_night(n)
	return "The %s day. %s" % [which, "Tonight is Lamp Night." if until == 0 else "Lamp Night is tomorrow." if until == 1 else "Lamp Night comes in %d days." % until]

func _heading(called: String, x: float, y: float, wide: float) -> void:
	words(called, Rect2(x, y, wide, 34), int(27 * _small), Color("9a5a34"))
	spot(Rect2(x, y + 36, wide, 3), func(c: Control) -> void: c.draw_line(Vector2.ZERO, Vector2(c.size.x, 0), Color(0.54, 0.32, 0.18, 0.35), 2.0))

func _part(called: String, all: Array, x: float, y: float, wide: float) -> float:
	var here := all.filter(func(id: String) -> bool: return tasks.applies(id) and (id != "tree" or tasks.order()[0] == "tree"))
	if here.is_empty():
		return y
	_heading(called, x, y, wide)
	y += HEADING
	for id: String in here:
		_row(id, x, y, wide, true)
		y += ROW
	return y + 12.0

## Smaller things, two beside each other.
func _in_two_rows(called: String, all: Array, x: float, y: float, wide: float) -> void:
	if all.is_empty():
		return
	_heading(called, x, y, wide)
	y += HEADING
	for i in all.size():
		_row(all[i], x + (i % 2) * wide * 0.5, y + (i / 2) * (ROW - 4.0), wide * 0.5 - 8.0, false)

## One task: its sign says how it stands, its note when it is.
func _row(id: String, x: float, y: float, wide: float, with_note: bool) -> void:
	var state := tasks.state_of(id) if not VillageTasks.ON_THE_WAY.has(id) else VillageTasks.How.DONE if tasks.day.has_done(id) else VillageTasks.How.OPEN
	var is_now := id == tasks.current
	var ink := NOW if is_now else VillageSkin.INK if state in [VillageTasks.How.OPEN, VillageTasks.How.DONE] else Color(VillageSkin.FAINT_INK, 0.85 if state == VillageTasks.How.LATER else 0.55)
	var note := ""
	if with_note:
		note = "now" if is_now else {VillageTasks.How.LATER: str(VillageTasks.WHEN.get(id, "later")), VillageTasks.How.GONE: "another day"}.get(state, "")
	var font := VillageSkin.font()
	var points := int(29 * _small * VillageSkin.reading)
	var note_points := int(23 * _small * VillageSkin.reading)
	var room := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, note_points).x + 14.0 if note != "" else 0.0
	var called: String = VillageTasks.NAMES[id]
	var long := font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if long > wide - 48.0 - room:
		points = int(points * (wide - 48.0 - room) / long)
	var c := spot(Rect2(x, y, wide, ROW), func(on: Control) -> void:
		if is_now:
			var ground := StyleBoxFlat.new()
			ground.bg_color = Color(1.0, 0.74, 0.30, 0.34)
			ground.set_corner_radius_all(20)
			on.draw_style_box(ground, Rect2(-8, 1, on.size.x + 12, on.size.y - 3))
		var at := Vector2(18, ROW * 0.5)
		match state:
			VillageTasks.How.DONE:
				on.draw_polyline(PackedVector2Array([at + Vector2(-11, 0), at + Vector2(-3, 9), at + Vector2(12, -10)]), GREEN, 5.0, true)
			VillageTasks.How.OPEN:
				VillageSkin.sign(on, "lotus", at, 34.0, NOW if is_now else Color("c98a35"))
			_:
				on.draw_arc(at, 6.0, 0.0, TAU, 20, Color(VillageSkin.FAINT_INK, 0.6 if state == VillageTasks.How.LATER else 0.3), 2.0, true)
		on.draw_string(font, Vector2(44, ROW * 0.5 + points * 0.33), called, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)
		if note != "":
			on.draw_string(font, Vector2(0, ROW * 0.5 + note_points * 0.33), note, HORIZONTAL_ALIGNMENT_RIGHT, on.size.x - 4.0, note_points, NOW if is_now else VillageSkin.FAINT_INK),
		_on_row_touched.bind(id) if state == VillageTasks.How.OPEN else Callable())
	c.name = id

func _on_row_touched(id: String) -> void:
	chosen.emit(id)
