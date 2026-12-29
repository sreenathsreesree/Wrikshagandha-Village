extends VillagePage
class_name VillageJourneyPage

## My journey: the chapters and their missions as far as one has come, what each was about,
## the nine lamps, and the one thing to do now. What is still to come is only a small mark:
## one is not told the end of a story one is in.

const LEFT_PAGE := Rect2(96, 84, 676, 780)
const RIGHT_PAGE := Rect2(876, 84, 668, 780)
const NOW := Color("b0521a")
const GREEN := Color("5d7a2c")

var shell: Node

func _painted() -> Texture2D:
	return preload("res://assets/village/ui/book.png")

func _corner() -> Vector2:
	return Vector2(WIDE.x + 8.0, 40.0)

func _fill() -> void:
	var story: VillageStory = shell.story
	var small := minf(VillageSkin.reading, 1.10) / VillageSkin.reading
	var x := LEFT_PAGE.position.x + 26.0
	var wide := LEFT_PAGE.size.x - 60.0
	var here: Dictionary = story.now_is()
	var chapter: Array = VillageStory.CHAPTERS[here.chapter]
	words(chapter[0], Rect2(x, 84, wide, 40), int(28 * small), VillageSkin.FAINT_INK)
	words(chapter[1], Rect2(x, 116, wide, 66), int(50 * small), VillageSkin.INK)
	var y := 204.0
	for i in VillageStory.MISSIONS.size():
		var m: Dictionary = VillageStory.MISSIONS[i]
		if m.chapter != here.chapter:
			continue
		var state := 0 if i < story.mission else 1 if i == story.mission else 2
		spot(Rect2(x, y, 44, 44), func(c: Control) -> void:
			var at := c.size * 0.5
			if state == 0:
				c.draw_polyline(PackedVector2Array([at + Vector2(-13, 0), at + Vector2(-4, 10), at + Vector2(14, -12)]), GREEN, 6.0, true)
			elif state == 1:
				VillageSkin.sign(c, "lotus", at, 42.0, NOW)
			else:
				c.draw_arc(at, 7.0, 0.0, TAU, 20, Color(VillageSkin.FAINT_INK, 0.45), 2.0, true))
		words(m.name if state < 2 else "· · ·", Rect2(x + 58, y - 1, wide - 58, 44), int(34 * small), [VillageSkin.INK, NOW, Color(VillageSkin.FAINT_INK, 0.5)][state])
		if state < 2:
			var l := words(m.about, Rect2(x + 58, y + 40, wide - 58, 60), int(25 * small), VillageSkin.FAINT_INK)
			y += 46.0 + l.get_line_count() * 31.0 + 16.0
		else:
			y += 52.0
	x = RIGHT_PAGE.position.x + 22.0
	wide = RIGHT_PAGE.size.x - 56.0
	words("Now", Rect2(x, 92, wide, 40), int(28 * small), VillageSkin.FAINT_INK)
	words(str(story.now().words), Rect2(x, 126, wide, 170), int(36 * small), VillageSkin.INK)
	words("The nine lamps", Rect2(x, 372, wide, 40), int(28 * small), VillageSkin.FAINT_INK)
	var lit := int(here.lamps)
	spot(Rect2(x, 400, wide, 150), func(c: Control) -> void: VillageCards.draw_nine(c, Vector2(c.size.x * 0.5, 88), 64.0, lit))
	words(_whose(lit), Rect2(x, 556, wide, 100), int(28 * small), VillageSkin.INK, HORIZONTAL_ALIGNMENT_CENTER)
	var nights: int = VillageStory.CHAPTERS.size() - 1 - int(here.chapter)
	words("The moon is full tonight." if nights == 0 else "The moon is full tomorrow night." if nights == 1 else "The moon is full in %d nights." % nights, Rect2(x, 690, wide, 60), int(28 * small), NOW, HORIZONTAL_ALIGNMENT_CENTER)
	words("Lost? Touch the “i”, and the wind shows the way.", Rect2(x, 800, wide, 60), int(25 * small), VillageSkin.FAINT_INK, HORIZONTAL_ALIGNMENT_CENTER)

static func _whose(lit: int) -> String:
	if lit == 0:
		return "They have been dark for seven years."
	if lit >= 9:
		return "All nine burn."
	return "Burning: %s." % ", ".join(VillageCards.WHOSE.slice(0, lit)).replace("Yours", "yours")
