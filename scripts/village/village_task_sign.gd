extends CanvasLayer
class_name VillageTaskSign

## The small “i” at the right, and what it says (founder, 28 December 2026). A touch: at the
## bottom of the screen stands the current task, what to do now and how far it is, and
## the wind goes ahead of one to the place (VillageWay). Arrived and in doubt, a touch again: it
## says what to do there. After a while it goes away by itself. It may also come by itself,
## for a short time, when something is done and the next begins, or when one has not got on
## for a good while; the settings can turn that off (VillageChoices "reminders").

const LAYER_ := 5
const BUTTON := 88.0
const WIDE := 1240.0
const PLATE := Vector2(226, 66)
const TEXT_FROM := 132.0
## How long it stays: asked for, come by itself, and for what is done (s).
const ASKED := 11.0
const BY_ITSELF := 7.5
const DONE_FOR := 2.7
const FADE := 0.25
## Not a step further for so long: it glows, and says it once more (s).
const STUCK := 85.0
const COMES_NEARER := 5.0
## So often for the same task in one day; after that it only glows.
const REMINDS := 2
const LOOKS_EVERY := 0.25
const STEP := 0.7
## Above the thing itself (m), and from how near its own tag is enough.
const MARK_UP := 2.5
const MARK_BEYOND := 3.2
## So near (m) no wind is needed any more.
const HERE := 4.0
## Steps that need no word of their own when they come.
const QUIET := ["sits", "ready", "listens", "waits", "looks", "stays", "still", "rides", "swings", "burns", "counts", "found", "not now", ""]

var shell: Node
var tasks: VillageTasks
var widgets: BlockoutWidgets
var player: VillagePlayer
var hud: GameHUD
var way: VillageWay
var page: VillageTasksPage
var journey: VillageJourneyPage
var _button: VillageRoundButton
var _panel: Control
var _head: Label
var _title: Label
var _words: Label
var _far: Label
var _needle: Node2D
var _other: VillageTouchPlate
var _all: VillageTouchPlate
var _mark: Node2D
var _thumbs: Array[Node2D] = []
var _thumb_tween: Tween
var _tween: Tween
var _left := 0.0
var _is_done := false
## Done, and not yet said.
var _to_tell: Array[String] = []
var _fresh := false
var _told := {}
var _stuck := 0.0
var _reminded := {}
var _least := INF
var _path := PackedVector3Array()
var _measure := 0.0
var _since_asked := INF
var _laid := []

func setup(of_shell: Node) -> void:
	name = "TaskSign"
	layer = LAYER_
	shell = of_shell
	tasks = shell.tasks
	widgets = shell.widgets
	player = tasks.player
	hud = shell.hud
	way = VillageWay.new()
	way.player = player
	tasks.area.add_child(way)
	page = VillageTasksPage.new()
	page.tasks = tasks
	page.chosen.connect(_on_chosen)
	widgets.pages.append(page)
	widgets.add_child(page)
	journey = VillageJourneyPage.new()
	journey.shell = shell
	widgets.pages.append(journey)
	widgets.add_child(journey)
	_make_the_mark()
	var pin := Timer.new()                               # in the story the place is marked all the time
	pin.wait_time = 0.03
	pin.autostart = true
	pin.timeout.connect(func() -> void:
		if VillageStory.on and not is_processing():
			_put_the_mark())
	add_child(pin)
	_make_the_panel()
	_button = VillageRoundButton.make("about", BUTTON, 0.60)
	_button.connect(&"pressed", _on_pressed)
	_button.covered = _is_covered
	add_child(_button)
	VillageTouchPlate.keep_from_what_is_below(_button)
	tasks.changed.connect(_on_changed)
	tasks.was_done.connect(_on_done)
	tasks.day.new_morning.connect(_on_new_morning)
	get_viewport().size_changed.connect(lay_out.call_deferred)
	lay_out.call_deferred()
	visible = false
	set_process(false)
	var clock := Timer.new()
	clock.wait_time = LOOKS_EVERY
	clock.autostart = true
	clock.timeout.connect(_look_round)
	add_child(clock)

func _make_the_panel() -> void:
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE   # a walking thumb goes through it
	_panel.modulate.a = 0.0
	_panel.visible = false
	_panel.draw.connect(_draw_the_ground)
	add_child(_panel)
	_head = _label(26, VillageSkin.GOLD)
	_title = _label(38, VillageSkin.CREAM)
	_words = _label(32, Color(VillageSkin.CREAM, 0.94))
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_far = _label(27, VillageSkin.GOLD)
	_far.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_needle = Node2D.new()
	_needle.draw.connect(func() -> void: VillageSkin.draw(_needle, "arrow", Vector2.ZERO, 40.0))
	_panel.add_child(_needle)
	_other = _plate("Another task", _on_other_wanted)
	_all = _plate("All tasks", _on_all_wanted)

func _label(points: int, colour: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	VillageSkin.words(l, points, colour)
	_panel.add_child(l)
	return l

func _plate(word: String, does: Callable) -> VillageTouchPlate:
	var p := VillageTouchPlate.with_word(word, PLATE)
	p.connect(&"pressed", does)
	p.covered = func() -> bool: return _is_covered() or _panel.modulate.a < 0.5
	_panel.add_child(p)
	return p

func _draw_the_ground() -> void:
	var ground := StyleBoxFlat.new()
	ground.bg_color = Color(0.17, 0.105, 0.065, 0.93)
	ground.border_color = Color("d9ae6a")
	ground.set_border_width_all(3)
	ground.set_corner_radius_all(30)
	ground.shadow_color = Color(0, 0, 0, 0.35)
	ground.shadow_size = 10
	_panel.draw_style_box(ground, Rect2(Vector2.ZERO, _panel.size))
	var middle := Vector2(TEXT_FROM * 0.5 + 3.0, _panel.size.y * 0.5)
	VillageSkin.draw(_panel, "lit" if _is_done else "round", middle, 88.0)
	if _is_done:
		_panel.draw_polyline(PackedVector2Array([middle + Vector2(-19, 1), middle + Vector2(-5, 16), middle + Vector2(21, -15)]), VillageSkin.CREAM, 8.0, true)
	else:
		VillageSkin.sign(_panel, "lotus", middle, 56.0, Color("ffb84a"))

## A pin over the place itself.
func _make_the_mark() -> void:
	_mark = Node2D.new()
	_mark.visible = false
	_mark.draw.connect(func() -> void:
		for o: Array in [[Vector2(3, 5), 88.0, Color(0.1, 0.05, 0.02, 0.5)], [Vector2.ZERO, 92.0, Color("5a1a10")], [Vector2.ZERO, 80.0, Color("ffb43c")]]:
			VillageSkin.sign(_mark, "pin", (o[0] as Vector2) - Vector2(0, 36), o[1], o[2]))
	add_child(_mark)

# ------------------------------------------------------------------ where it stands
func _is_covered() -> bool:
	return not visible or widgets.is_page_open()

## May it be there at all?
func _is_wanted() -> bool:
	var today: VillageToday = shell.today
	return shell._glide >= 1.0 and not (shell.story != null and shell.story.film.is_open() or shell.is_before_the_beginning()) and not today.night.is_open() and not today.over_the_lake.is_open() and not widgets.is_page_open() and not bool(tasks.festival.moment("seek").get("_counting"))

func _work() -> VillageCloseWork:
	var today: VillageToday = shell.today
	for w: VillageCloseWork in [today.pattern_work, today.rice_work] + tasks.festival.works():
		if w.is_open():
			return w
	return null

## Everything keeps clear of the phone's cut-outs, of the thumbs, and of whatever else has
## its words at the bottom just now.
func lay_out(again := false) -> void:
	var screen := widgets.size
	if screen.x < 10.0:
		return
	var right := screen.x + hud.screen_buttons.offset_right - 4.0
	var bottom := screen.y + hud.screen_buttons.offset_bottom - 8.0
	var top := float(hud.top_area.get_theme_constant("margin_top")) + 4.0
	var share := float(VillageChoices.of("button_size")) / 100.0
	if not is_equal_approx(_button.wide, BUTTON * share):
		_button.resize(BUTTON * share)
	_button.pivot_offset = _button.size * 0.5
	var work := _work()
	var busy_below: bool = shell.stories.is_telling() or shell.talks.is_telling() or tasks.speech.visible or tasks.festival.small._plates != null
	var how := [screen, share, VillageSkin.reading, work, busy_below, shell.pottery.is_open(), _words.text, _title.text, _is_done, _panel.visible, _other.visible, widgets.interact.position]
	if how == _laid and not again:
		return
	_laid = how
	var y := widgets.interact.position.y - BUTTON * share * 0.5 - 14.0
	if work != null and work.at_the_side:                # its plates stand there
		y = top + BUTTON * share * 0.5 + 6.0
	_button.put(Vector2(right - BUTTON * share * 0.5 - 8.0, y))
	var wide := minf(WIDE, screen.x - 640.0)
	var room := wide - TEXT_FROM - PLATE.x - 50.0
	var big := VillageSkin.reading
	_head.position = Vector2(TEXT_FROM, 14)
	_head.size = Vector2(room, 34.0 * big)
	_far.position = Vector2(TEXT_FROM + 170.0, 13)
	_far.size = Vector2(room - 170.0 - 44.0, 34.0 * big)
	_needle.position = Vector2(TEXT_FROM + room - 18.0, 13.0 + 18.0 * big)
	_title.position = Vector2(TEXT_FROM, 12.0 + 33.0 * big)
	_title.size = Vector2(room, 48.0 * big)
	_words.position = Vector2(TEXT_FROM, 12.0 + 81.0 * big)
	_words.size = Vector2(room, 10.0)
	var lines := _words.get_line_count() if _words.text != "" else 0
	var tall := maxf(PLATE.y * 2.0 + 42.0, 12.0 + 81.0 * big + lines * _words.get_line_height() + 20.0)
	if _is_done:
		tall = 12.0 + 84.0 * big + 20.0
	_words.size.y = tall - _words.position.y
	_panel.size = Vector2(wide, tall)
	var over := false
	var at := bottom - tall + 6.0
	if busy_below:
		at = top                                         # words are at the bottom already
		over = true
	elif work != null and not work.at_the_side or shell.pottery.is_open():
		at = screen.y - 150.0 - tall                     # above the row of plates
	_panel.position = Vector2((screen.x - wide) * 0.5, at)
	_other.position = Vector2(wide - PLATE.x - 24.0, tall * 0.5 - PLATE.y - 7.0)
	_all.position = Vector2(wide - PLATE.x - 24.0, tall * 0.5 + 7.0)
	if not _other.visible:
		_all.position.y = (tall - PLATE.y) * 0.5
	_panel.queue_redraw()
	shell.make_room_for_words(screen.y - at if _panel.visible and not over else 0.0)

# ------------------------------------------------------------------ what it says
func is_showing() -> bool:
	return _panel.visible and _left > 0.0

func _on_pressed() -> void:
	_since_asked = 0.0
	if is_showing() and not _is_done and _far_is_so():
		put_away()
		return
	show_now(ASKED, true)

## Pressed while it is there: away with it, unless something else is to be said by now.
func _far_is_so() -> bool:
	return _words.text == str(tasks.now().words)

func show_now(seconds: float, with_the_way: bool) -> void:
	_is_done = false
	_to_tell.clear()
	_fresh = false
	_stuck = 0.0
	_least = INF
	_told[_key()] = true
	_button.lit = true
	_button.set_process(false)
	_fill()
	_left = seconds
	_come()
	if with_the_way and not (_where().is_finite() and VillageFestival.flat(_where(), player.global_position) < HERE):
		way.show_the_way(_where)

func _key() -> String:
	return tasks.current + " " + tasks.step

func _where() -> Vector3:
	return tasks.now().at

func _fill() -> void:
	var now := tasks.now()
	_head.text = "Current mission" if VillageStory.on else "Current task" if now.id != "" else "No task just now"
	_title.text = now.name
	_words.text = now.words
	_other.visible = not VillageStory.on and tasks.has_another()
	_all.caption = "My journey" if VillageStory.on else "All tasks"
	_all.queue_redraw()
	_all.visible = true
	_measure = 0.0
	_measure_the_way(now)

func _tell_done(id: String) -> void:
	_is_done = true
	_head.text = "Done"
	_title.text = VillageTasks.NAMES[id]
	_words.text = ""
	_far.text = ""
	_needle.visible = false
	_other.visible = false
	_all.visible = false
	_left = DONE_FOR
	_come()

func _come() -> void:
	_panel.visible = true
	lay_out()
	lay_out.call_deferred(true)                          # a label knows its lines a moment later
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel, "modulate:a", 1.0, FADE)
	set_process(true)

func put_away() -> void:
	_left = 0.0
	_button.lit = false
	way.fade_away()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel, "modulate:a", 0.0, FADE)
	_tween.tween_callback(func() -> void:
		_panel.visible = false
		_mark.visible = _mark.visible and VillageStory.on
		shell.make_room_for_words(0.0)
		set_process(false))

## How far it is to walk, and which way to turn first.
func _measure_the_way(now: Dictionary) -> void:
	var at: Vector3 = now.at
	_needle.visible = at.is_finite() and not now.near
	if not at.is_finite():
		_far.text = ""
		return
	if now.near:
		_far.text = "You are there" if tasks.current not in ["granny", "story"] else ""
		return
	_path = way.between(player.global_position, at)
	var steps := VillageWay.length_of(_path) / STEP
	_far.text = "%d steps, %s" % [int(roundf(steps / 5.0) * 5.0) if steps > 20.0 else maxi(2, int(steps)), _which_way()]

func _turn() -> float:
	var out := VillageWay.along(_path, 4.0) - player.global_position
	return wrapf(atan2(-out.x, -out.z) - shell.follow_camera.rotation.y, -PI, PI)

func _which_way() -> String:
	var a := _turn()
	if absf(a) < 0.65:
		return "straight on"
	return "behind you" if absf(a) > 2.4 else "to your left" if a > 0.0 else "to your right"

func _process(delta: float) -> void:
	_measure += delta
	if not _is_done and _measure > 0.4:
		_measure = 0.0
		var now := tasks.now()
		if _words.text != str(now.words) or _title.text != str(now.name):
			_fill()
			lay_out()
		_measure_the_way(now)
	if _needle.visible and not _path.is_empty():
		_needle.rotation = -_turn()
	_put_the_mark()

func _put_the_mark() -> void:
	var at := _where() if not _is_done else Vector3.INF
	var lens := get_viewport().get_camera_3d()
	var seen := at.is_finite() and lens != null and VillageFestival.flat(at, player.global_position) > MARK_BEYOND and (_left > 0.0 or VillageStory.on)
	if seen:
		var up := at + Vector3.UP * MARK_UP
		seen = not lens.is_position_behind(up)
		if seen:
			var spot := lens.unproject_position(up)
			seen = Rect2(Vector2.ZERO, widgets.size).has_point(spot)
			_mark.position = spot
			_mark.scale = Vector2.ONE * clampf(12.0 / maxf(lens.global_position.distance_to(up), 0.1), 0.72, 1.0)
	_mark.visible = seen

# ------------------------------------------------------------------ when it comes by itself
func _on_new_morning(_day: int) -> void:
	_told.clear()
	_to_tell.clear()
	_reminded.clear()

func _on_changed(_is_another: bool) -> void:
	_stuck = 0.0
	_least = INF
	_fresh = not _told.has(_key()) and not QUIET.has(tasks.step) or _is_another and tasks.current != "" and not _told.has(_key()) and tasks._busy_with == ""
	if VillageStory.on:                                  # every new thing to do is said; between two of them nothing is
		_fresh = tasks.current != ""
		if not _fresh and is_showing():
			put_away()
	if way.is_showing() and not is_showing():
		way.fade_away()

func _on_done(id: String) -> void:
	_stuck = 0.0
	if not _to_tell.has(id):
		_to_tell.append(id)

## Nothing else has one's eyes or hands. (Sitting, one is left in peace, unless everybody is
## waiting for one somewhere else.)
func _is_quiet() -> bool:
	var today: VillageToday = shell.today
	if player.get_animation_state() == Player.AnimState.SEATED:
		if tasks.step != "sits" or not VillageTasks.WAITED_FOR.has(tasks.current):
			return false
	elif not widgets.visible or widgets.modulate.a <= 0.9 or player._movement_locked:
		return false
	return _is_wanted() and not tasks.speech.visible and not today.is_open() and not today.is_talking() and not shell.pottery.is_open() and tasks.festival.small._plates == null

func _look_round() -> void:
	var wanted := _is_wanted()
	if visible != wanted:
		visible = wanted
		if wanted:
			lay_out()
		elif _panel.visible:
			_left = 0.0
			_panel.visible = false
			_panel.modulate.a = 0.0
			_mark.visible = false
			_button.lit = false
			shell.make_room_for_words(0.0)
			set_process(false)
	if not wanted:
		return
	_since_asked += LOOKS_EVERY
	_teach_the_thumbs()
	if is_showing():
		lay_out()
		_left -= LOOKS_EVERY
		if not _is_done and not _to_tell.is_empty() and VillageChoices.of("reminders") and _is_quiet():
			_tell_done(_to_tell.pop_front())
			return
		if _left <= 0.0:
			if _is_done and _is_quiet() and _to_tell.is_empty():
				_say_it_again()
			elif _is_done and not _to_tell.is_empty():
				_tell_done(_to_tell.pop_front())
			else:
				put_away()
		return
	lay_out()
	if not VillageChoices.of("reminders"):
		_to_tell.clear()
		if _fresh:
			_fresh = false
			_glow()
		return
	if not _is_quiet():
		return
	if not _to_tell.is_empty():
		_tell_done(_to_tell.pop_front())
	elif _fresh:
		_say_it_again()
	else:
		_is_one_stuck()

## By itself, shortly; in the first hour of all with the wind too.
func _say_it_again() -> void:
	show_now(BY_ITSELF, _is_new_here())
	_beat()

func _is_new_here() -> bool:
	if VillageStory.on:
		return true
	return tasks.day.number == 1 and tasks.current in ["water", "malli", "garland", "pattern"]

func _is_one_stuck() -> void:
	var now := tasks.now()
	if now.id == "" or tasks._busy_with != "":
		_stuck = 0.0
		return
	var at: Vector3 = now.at
	var far := VillageFestival.flat(at, player.global_position) if at.is_finite() else 0.0
	if far < _least - COMES_NEARER:
		_least = far
		_stuck = 0.0
	_stuck += LOOKS_EVERY
	if _stuck < STUCK:
		return
	var times := int(_reminded.get(now.id, 0))
	_reminded[now.id] = times + 1
	if times < REMINDS:
		show_now(BY_ITSELF, false)
		_beat()
	else:
		_glow()                                          # one knows, and is doing something else
	_stuck = -STUCK                                      # and not again for twice as long

func _glow() -> void:
	_button.lit = true
	_button.set_process(false)
	_beat()

## Three soft beats, so that one sees where it came from.
func _beat() -> void:
	if VillageChoices.of("calm"):
		return
	var t := create_tween()
	for i in 3:
		t.tween_property(_button, "scale", Vector2.ONE * 1.14, 0.22).set_trans(Tween.TRANS_SINE)
		t.tween_property(_button, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_SINE)

## Asked for not long ago: the dog may help.
func was_asked_lately() -> bool:
	return _since_asked < 40.0

# ------------------------------------------------------------------ the two plates
func _on_other_wanted() -> void:
	tasks.something_else()
	_since_asked = 0.0
	show_now(ASKED, true)

func _on_all_wanted() -> void:
	if VillageStory.on:
		journey.open()
	else:
		page.open()

func _on_chosen(id: String) -> void:
	tasks.choose(id)
	_since_asked = 0.0
	page.close()
	visible = true
	show_now(ASKED, true)

# ------------------------------------------------------------------ the very first steps
## Two hands on the screen that show what the thumbs do, until one has walked a little.
func _teach_the_thumbs() -> void:
	var now := tasks.current == "walk" or tasks.current == "story" and not tasks._knows_walking
	if now and _thumbs.is_empty():
		for i in 2:
			var hand := Node2D.new()
			hand.draw.connect(func() -> void:
				VillageSkin.draw(hand, "round", Vector2.ZERO, 124.0, Color(1, 1, 1, 0.8))
				VillageSkin.sign(hand, "walk" if i == 0 else "eye", Vector2.ZERO, 78.0)
				for o: Array in [[Vector2(2, 3), Color(0.1, 0.05, 0.02, 0.7)], [Vector2.ZERO, VillageSkin.CREAM]]:
					hand.draw_string(VillageSkin.font(), Vector2(-100, 104) + o[0], ["walk", "look round"][i], HORIZONTAL_ALIGNMENT_CENTER, 200.0, 36, o[1]))
			add_child(hand)
			_thumbs.append(hand)
		var from := [Vector2(widgets.size.x * 0.17, widgets.size.y * 0.62), Vector2(widgets.size.x * 0.76, widgets.size.y * 0.56)]
		_thumb_tween = create_tween().set_loops()
		for k in 2:
			var goes: Vector2 = [Vector2(0, -95), Vector2(120, 0)][k]
			_thumbs[k].position = from[k]
			_thumbs[1 - k].position = from[1 - k]
			_thumb_tween.tween_property(_thumbs[k], "position", (from[k] as Vector2) + goes, 0.8).set_trans(Tween.TRANS_SINE)
			_thumb_tween.tween_interval(0.35)
			_thumb_tween.tween_property(_thumbs[k], "position", from[k], 0.6).set_trans(Tween.TRANS_SINE)
			_thumb_tween.tween_interval(0.25)
	elif not now and not _thumbs.is_empty():
		_thumb_tween.kill()
		for hand in _thumbs:
			var t := create_tween()
			t.tween_property(hand, "modulate:a", 0.0, 0.4)
			t.tween_callback(hand.queue_free)
		_thumbs.clear()
