extends VillagePage
class_name VillageDayPage

## "My day in the village": what one did today, in one's own photographs and one's own
## words, and nothing about what one did not. Turning it, a new morning comes.

signal turned

const LEFT_PAGE := Rect2(96, 84, 676, 780)
const RIGHT_PAGE := Rect2(876, 84, 668, 780)
const IN_WORDS := ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
## Which photographs come first when there are more than fit.
const DEAR := ["lamp", "flame", "kite", "dance", "meal", "pattern", "seek", "cows", "rice", "pot", "granny", "garland", "home_light", "mangoes", "errand", "stone", "riddle", "kept", "gathering", "boat", "dog", "seed", "tree", "still", "story", "cow", "swing", "water"]
const PHOTOS := 6
const LINES := 9
const LAST_LINE := 520.0

var day: VillageDay
var _was_open := false

func _painted() -> Texture2D:
	return preload("res://assets/village/ui/book.png")

func _corner() -> Vector2:
	return Vector2(WIDE.x + 8.0, 40.0)

func close() -> void:
	var here := is_open()
	super()
	if here:
		turned.emit()

## Nobody turns the page by a careless touch beside it.
func _on_beside_touched(_event: InputEvent) -> void:
	pass

static func closing(many: int) -> String:
	if many == 0:
		return "Today I did nothing at all, and nothing was missing."
	if many < 4:
		return "A few small things, and a whole day."
	return "I did not hurry, and look how much of it there was."

func _fill() -> void:
	var done := day.done()
	words("My day in the village", Rect2(LEFT_PAGE.position.x + 24, 86, 640, 70), 50, VillageSkin.INK)
	var which: String = IN_WORDS[day.number - 1] if day.number <= IN_WORDS.size() else str(day.number) + "th"
	words("The %s day" % which, Rect2(LEFT_PAGE.position.x + 26, 148, 500, 40), 27, VillageSkin.FAINT_INK)
	var shown := DEAR.filter(func(id: String) -> bool: return done.has(id) and VillageDay.has_picture(id + ".jpg")).slice(0, PHOTOS)
	if shown.is_empty():
		spot(Rect2(284, 330, 300, 300), func(c: Control) -> void: VillageSkin.sign(c, "lotus", c.size * 0.5, 230.0, Color(0.62, 0.40, 0.22, 0.42)))
	var across := 1 if shown.size() == 1 else 2
	var wide := 620.0 if across == 1 else 312.0
	var tall := wide * 0.625
	for i in shown.size():
		var picture := VillageDay.kept_picture(shown[i] + ".jpg")
		if picture == null:
			continue
		var photo := ImageTexture.create_from_image(picture)
		var tilt := 1.7 * sin(i * 2.4 + 0.7)
		spot(Rect2(LEFT_PAGE.position.x + 18 + (i % across) * 330, 204 + (i / across) * 220, wide, tall), func(c: Control) -> void:
			c.draw_set_transform(c.size * 0.5, deg_to_rad(tilt))
			var box := Rect2(-c.size * 0.5, c.size).grow(-4.0)
			c.draw_rect(Rect2(box.position + Vector2(3, 6), box.size), Color(0.25, 0.14, 0.05, 0.22))
			c.draw_rect(box, Color("fffaf0"))
			c.draw_texture_rect(photo, box.grow(-8.0), false))
	var x := RIGHT_PAGE.position.x + 22
	var wide_ := RIGHT_PAGE.size.x - 60
	var y := 92.0
	var small := minf(VillageSkin.reading, 1.12) / VillageSkin.reading
	var dearest := DEAR.filter(func(id: String) -> bool: return done.has(id)).slice(0, LINES)
	for id: String in done.filter(func(id: String) -> bool: return dearest.has(id)):
		if y > LAST_LINE:                                # a very full day: the closing words want their place
			break
		var l := words(VillageDay.THINGS[id], Rect2(x + 34, y, wide_ - 34, 60), int(27 * small), VillageSkin.INK)
		spot(Rect2(x, y + 4, 28, 28), func(c: Control) -> void: VillageSkin.sign(c, "leaf", c.size * 0.5, 30.0, Color(0.42, 0.52, 0.22)))
		y += maxf(38.0, l.get_line_count() * 33.0) + 14.0
	y = maxf(y + 8.0, 520.0)
	words(closing(done.size()), Rect2(x, minf(y, 610.0), wide_, 90), int(34 * small), Color("6b3410"))
	if done.has("lamp") or VillageCalendar.is_lamp_night(day.number) and day.number > 1:
		words("Across the lake one light is still burning. It is not ours.", Rect2(x, 712, wide_, 70), int(27 * small), VillageSkin.FAINT_INK)
	plate("A new morning", Rect2(x + wide_ - 330, 794, 330, 72), close, true, 34, "star")
