extends VillagePage
class_name VillageSettingsPage

## The settings: a carved board with six parts on the left and that part's
## choices on the right. Every line here does something the moment it is
## touched (BlockoutTuning) and is remembered (VillageChoices). There is no
## line for something the village does not have.

signal wants_to_go_back
signal wants_the_title

const PARTS := [["picture", "Picture"], ["sound", "Sound"], ["stick", "Controls"], ["eye", "Comfort"], ["person", "Game"], ["lotus", "About"]]
const LEFT := 452.0
const RIGHT := 1532.0
const TOP := 104.0
const ROW := 91.0
const CONTROL := 520.0

## Asked whether the game is still at its title (VillageTitle).
var at_the_title: Callable
var _part := "picture"
var _y := TOP
var _sure := false

func _painted() -> Texture2D:
	return preload("res://assets/village/ui/board.png")

func _fill() -> void:
	words("Settings", Rect2(140, 92, 300, 70), 52, VillageSkin.GOLD)
	for i in PARTS.size():
		var part: Array = PARTS[i]
		var here: bool = part[0] == _part
		spot(Rect2(104, 184 + i * 104, 306, 92), func(c: Control) -> void:
			if here:
				VillagePage.pill(c, Rect2(Vector2.ZERO, c.size), true)
			VillageSkin.sign(c, part[0], Vector2(50, 46), 62.0, Color.WHITE if here else Color(1, 1, 1, 0.75))
			c.draw_string(VillageSkin.font(), Vector2(96, 57), part[1], HORIZONTAL_ALIGNMENT_LEFT, -1, mini(int(35 * VillageSkin.reading), 41), VillageSkin.GOLD if here else VillageSkin.CREAM),
			_go_to.bind(part[0]))
	spot(Rect2(430, 110, 3, 724), func(c: Control) -> void: c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.85, 0.65, 0.35, 0.28)))
	_y = TOP
	match _part:
		"picture": _picture()
		"sound": _sound()
		"stick": _controls()
		"eye": _comfort()
		"person": _game()
		"lotus": _about()

func _go_to(part: String) -> void:
	_part = part
	_sure = false
	fill_again()

func _picture() -> void:
	_pick("Look", "Three ready-made pictures", [["light", "Light"], ["balanced", "Balanced"], ["beautiful", "Beautiful"]], VillageChoices.look(), _on_look_chosen)
	_slide("Sharpness", "Lower is cooler and faster", "sharpness", 5, "%d%%")
	_choice("Shadows", "", "shadows", [["none", "None"], ["near", "Near"], ["full", "Far"]])
	_choice("Grass and flowers", "", "green", [["less", "Less"], ["medium", "Medium"], ["full", "Full"]])
	_choice("Frames a second", "30 saves the battery", "frames", [[30, "30"], [45, "45"], [60, "60"]])
	_slide("Brightness", "", "brightness", 5, "%d%%")
	_switch("Keep it smooth", "Less sharp by itself if the phone slows down", "smooth")
	var rate := _row("Show the frame rate", "")
	_put_switch(rate, VillageSettings.show_frame_rate, func(on: bool) -> void: VillageSettings.set_show_frame_rate(on))

func _sound() -> void:
	_slide("Everything", "", "everything", 5, "%d")
	_slide("Nature", "Birds, crickets, wind and water", "nature", 5, "%d")
	_slide("Steps and small sounds", "Feet, pouring, pages, buttons", "things", 5, "%d")
	_slide("Voices", "Malli and the Banyan Keeper", "voices", 5, "%d")
	_slide("Music", "Soft strings, when a story is told", "music", 5, "%d")
	_switch("One earphone", "Both sides hear the same", "mono")

func _controls() -> void:
	_pick("Walking", "Drag the left thumb, or touch where to go", [["stick", "Thumb"], ["touch", "Touch"]], "touch" if InputManager.is_tap_to_move() else "stick", func(to: Variant) -> void:
		InputManager.set_tap_to_move(to == "touch")
		fill_again())
	_switch("Always run", "Start out running", "always_run")
	_slide("Looking speed", "", "look_speed", 10, "%d%%")
	_switch("Reverse up and down", "Push up to look down", "look_flip")
	_choice("Size of the buttons", "", "button_size", [[85, "Small"], [100, "Usual"], [120, "Large"]])
	_switch("Vibration", "A soft touch when you pick something", "vibrate")

func _comfort() -> void:
	_choice("Size of the words", "", "text", [[100, "Usual"], [115, "Large"], [130, "Largest"]])
	_switch("Dark behind words", "Easier to read what people say", "line_ground")
	_choice("Words stay", "What is said on the way", "line_seconds", [[5, "Usual"], [8, "Longer"], [12, "Longest"]])
	_switch("Less movement", "Fewer things sway, swell and glide", "calm")
	_switch("Little map", "The round map at the corner", "little_map")
	_switch("Words on things", "“Drink water”, “Sit”, when near", "tags")
	_switch("Journal notes", "A small sign when a page is written", "notes")
	_switch("Task reminders", "What comes next is shown by itself", "reminders")

func _game() -> void:
	_pick("You are", "", [["woman", "A woman"], ["man", "A man"]], VillageSettings.newcomer, func(who: Variant) -> void:
		VillageSettings.set_newcomer(str(who))
		fill_again())
	var title := at_the_title.is_valid() and bool(at_the_title.call())
	if not title:
		var leave := _row("The title", "The journey goes on from there, where it is now")
		plate("Go there", Rect2(RIGHT - 300, leave.position.y + 9, 300, 70), func() -> void:
			close()
			wants_the_title.emit())
	if not title and not VillageStory.on:                # in the story the light is the story's
		_pick("Time of day", "Hold the light, or let the day go by", [[false, "Goes by"], [true, "Holds still"]], not VillageDay.goes_by, func(still: Variant) -> void:
			VillageDay.goes_by = not bool(still)
			fill_again())
	if TimePreview.fixed and not title and not VillageStory.on:
		var hour := _row("Hour", TimePreview.format_minutes(TimePreview.minutes))
		var note := hour.get_meta(&"note") as Label
		var s := _slider(hour, TimePreview.MIN_MINUTES, TimePreview.MAX_MINUTES, TimePreview.STEP_MINUTES, TimePreview.minutes)
		s.size.x = CONTROL
		s.moved.connect(func(to: int) -> void:
			TimePreview.set_minutes(to)
			note.text = TimePreview.format_minutes(to))
	if not title:
		var back := _row("Lost, or stuck?", "Back to the red road, where you came in")
		plate("Take me there", Rect2(RIGHT - 300, back.position.y + 9, 300, 70), func() -> void:
			close()
			wants_to_go_back.emit())
	var usual := _row("All settings as they were", "Your journal and your bag stay")
	plate("Yes, put them back" if _sure else "Put back", Rect2(RIGHT - 300, usual.position.y + 9, 300, 70), _on_put_back, _sure)
	words("The game saves by itself: what you have seen, what you carry and what you choose here.", Rect2(LEFT + 6, _y + 22, RIGHT - LEFT, 80), 27, Color(VillageSkin.CREAM, 0.6))

func _about() -> void:
	words("Wrikshagandha", Rect2(LEFT + 6, 112, 1000, 80), 58, VillageSkin.CREAM)
	words("A quiet village in the south of India, long ago. There is nothing to win and nothing to lose here. Walk, sit, listen, and come back when you like.", Rect2(LEFT + 6, 196, 1040, 130), 32, Color(VillageSkin.CREAM, 0.85))
	var facts := [["Plays without the internet", "Nothing you do here leaves your phone."], ["A test version", "The houses are still plain blocks; they are being built one by one."],
		["Made with Godot Engine", "godotengine.org/license. Copyright Juan Linietsky, Ariel Manzur and the Godot contributors."], ["Letters: Alegreya", "Juan Pablo del Peral, Huerta Tipográfica. SIL Open Font License 1.1."],
		["Voices, for now: Kokoro-82M", "hexgrad and contributors. Apache License 2.0."]]
	for i in facts.size():
		words(facts[i][0], Rect2(LEFT + 6, 356 + i * 116, 1040, 46), 31, VillageSkin.GOLD)
		words(facts[i][1], Rect2(LEFT + 6, 398 + i * 116, 1040, 60), 26, Color(VillageSkin.CREAM, 0.72))

# --- Lines of the board -------------------------------------------------------------

## A line with its name (and a few words under it); returns the line.
func _row(called: String, note: String) -> Control:
	var line := spot(Rect2(LEFT, _y, RIGHT - LEFT, ROW), func(c: Control) -> void: c.draw_line(Vector2(6, ROW - 1), Vector2(c.size.x - 6, ROW - 1), Color(0.85, 0.65, 0.35, 0.16), 2.0))
	var room := RIGHT - LEFT - CONTROL - 24.0
	words(called, Rect2(LEFT + 6, _y + (5.0 if note != "" else 20.0), room, 46), 34, VillageSkin.CREAM, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, false)
	if note != "":
		var small := words(note, Rect2(LEFT + 6, _y + 49.0, room, 40), 24, Color(VillageSkin.CREAM, 0.62), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, false)
		if VillageSkin.reading > 1.1:                    # the small words may not run under the buttons
			small.add_theme_font_size_override("font_size", 26)
			small.set_meta(&"points", int(26 / VillageSkin.reading))
		line.set_meta(&"note", small)
	_y += ROW
	return line

func _switch(called: String, note: String, what: String) -> void:
	_put_switch(_row(called, note), VillageChoices.of(what), func(on: bool) -> void: VillageChoices.choose(what, on))

func _put_switch(line: Control, on: bool, does: Callable) -> void:
	var s := VillageSwitch.new()
	s.on = on
	s.position = Vector2(RIGHT - 150, line.position.y + 14)
	s.size = Vector2(150, 62)
	s.turned.connect(does)
	_on_it.add_child(s)

func _slider(line: Control, from: int, to: int, step: int, value: int) -> VillageSlider:
	var s := VillageSlider.new()
	s.from = from
	s.to = to
	s.step = step
	s.value = value
	s.position = Vector2(RIGHT - CONTROL, line.position.y + 8)
	s.size = Vector2(CONTROL - 104.0, ROW - 16)
	_on_it.add_child(s)
	return s

func _slide(called: String, note: String, what: String, step: int, reads: String) -> void:
	var line := _row(called, note)
	var s := _slider(line, VillageChoices.WITHIN[what][0], VillageChoices.WITHIN[what][1], step, VillageChoices.of(what))
	var said := words(reads % s.value, Rect2(RIGHT - 108, line.position.y, 104, ROW), 28, VillageSkin.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_CENTER, false)
	s.moved.connect(func(to: int) -> void:
		VillageChoices.choose(what, to)
		said.text = reads % to)

func _choice(called: String, note: String, what: String, among: Array) -> void:
	_pick(called, note, among, VillageChoices.of(what), func(to: Variant) -> void:
		VillageChoices.choose(what, to)
		fill_again())

func _pick(called: String, note: String, among: Array, now: Variant, does: Callable) -> void:
	var line := _row(called, note)
	var wide := CONTROL / among.size()
	for i in among.size():
		var it: Array = among[i]
		plate(it[1], Rect2(RIGHT - CONTROL + wide * i + 4.0, line.position.y + 11, wide - 8.0, 66), does.bind(it[0]), typeof(now) == typeof(it[0]) and now == it[0], 28)

func _on_look_chosen(called: Variant) -> void:
	VillageChoices.choose_look(called)
	fill_again()

func _on_put_back() -> void:
	if not _sure:
		_sure = true
	else:
		_sure = false
		VillageChoices.put_back()
	fill_again()
