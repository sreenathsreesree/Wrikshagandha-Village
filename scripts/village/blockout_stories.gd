extends Control
class_name BlockoutStories

## Sitting with Malli, or in the circle round the great tree while the Keeper is
## on his stone, one is told a story: a few lines, one after another,
## with soft strings under them, and at the end the one thing worth keeping,
## which is written into the journal with the whole story. The round button
## goes on to the next line; standing up ends it, and next time it begins
## again. Those not yet heard come first.

signal told(id: String)

const SETTLES := 2.8
const FADE := 0.55
## Reading time: this long, and so much for every letter (s).
const LINE := Vector2(1.9, 0.056)
const KEEP_SECONDS := 9.0
const STRINGS_DB := -13.0
const NEAR := 5.4
## A breath after the voice has said a line, before the next (s).
const AFTER_VOICE := 0.9
## Quiet between two stories (s).
const BETWEEN := 14.0

## Whose stories, and where one sits to hear them: asked whenever the player sits.
var pages := "res://data/stories/malli_stories.tres"
var is_seat: Callable
var shell: Node
var player: VillagePlayer
var host: BlockoutHost
var garland: BlockoutGarland
var camera: FollowCamera
## Many are listening: the view stays where all of them are seen (VillageToday).
var stays_wide := false
## The one that belongs to this evening, before any other; or none.
var tonight := ""
var _book: VillageStoryBook
var _title: Label
var _line: Label
var _ground: Panel
var _next: VillageRoundButton
var _strings: AudioStreamPlayer
var _tween: Tween
var _music: Tween
var _waits: Timer
var _story := {}
var _at := -1
var _sitting := false

func setup() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false
	_book = load(pages) as VillageStoryBook
	_ground = Panel.new()
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := StyleBoxTexture.new()
	var from := GradientTexture2D.new()
	from.fill_from = Vector2(0, 0)
	from.fill_to = Vector2(0, 1)
	from.width = 8
	from.height = 128
	from.gradient = Gradient.new()
	from.gradient.set_color(0, Color(0.07, 0.04, 0.02, 0.0))
	from.gradient.set_color(1, Color(0.07, 0.04, 0.02, 0.92))
	from.gradient.add_point(0.42, Color(0.07, 0.04, 0.02, 0.66))
	shade.texture = from
	_ground.add_theme_stylebox_override("panel", shade)
	add_child(_ground)
	_ground.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ground.offset_top = -460.0
	_title = _words(35, VillageSkin.GOLD)
	_title.offset_top = -326.0
	_title.offset_bottom = -268.0
	_line = _words(46, VillageSkin.CREAM)
	_line.offset_top = -258.0
	_line.offset_bottom = -70.0
	_next = VillageRoundButton.make("on", 112.0, 0.5)
	_next.connect(&"pressed", _go_on)
	_next.covered = func() -> bool: return not visible or modulate.a < 0.5
	add_child(_next)
	_strings = AudioStreamPlayer.new()
	_strings.stream = preload("res://assets/village/sounds/strings.wav")
	_strings.bus = BlockoutTuning.MUSIC
	_strings.volume_db = -60.0
	add_child(_strings)
	_waits = Timer.new()
	_waits.one_shot = true
	_waits.timeout.connect(_on_waited)
	add_child(_waits)
	player.animation_state_changed.connect(_on_player_state_changed)
	get_viewport().size_changed.connect(_lay_out.call_deferred)
	_lay_out.call_deferred()

func _words(points: int, colour: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	VillageSkin.words(l, points, colour)
	l.add_theme_color_override("font_shadow_color", Color(0.10, 0.05, 0.02, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 5)
	add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_left = 460.0
	l.offset_right = -460.0
	return l

func _lay_out() -> void:
	_next.put(Vector2(size.x - 190.0, size.y - 150.0))

func is_telling() -> bool:
	return _at >= 0

func story_now() -> Dictionary:
	return _story

func _on_player_state_changed(state: int, _previous: int) -> void:
	var with_her := state == Player.AnimState.SEATED and bool(is_seat.call())
	if with_her and not _sitting:
		_sitting = true
		_waits.start(SETTLES)
	elif not with_her and _sitting:
		_sitting = false
		_stop()

func _on_waited() -> void:
	if not _sitting:
		return
	if not host.can_tell():                              # the Keeper is still on his way to his stone
		_waits.start(0.5)
	elif _at < 0:
		_begin()
	else:
		_go_on()

## The first she has not told, else the one told longest ago.
func _choose() -> Dictionary:
	if tonight != "" and not _book.find(tonight).is_empty():
		return _book.find(tonight)
	for s in _book.stories:
		if not VillageNotes.has_seen(s.id) and not s.get("feast", false):
			return s
	var turn := VillageNotes.turn(_whose())
	return _book.stories[turn % _book.stories.size()]

## The count of what was told is each teller's own.
func _whose() -> String:
	return "stories" if host.definition.id == "malli" else host.definition.id + "_talks"

func _begin() -> void:
	_story = _choose()
	_at = 0
	visible = true
	_title.text = _heading()
	_line.text = ""
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE)
	_strings.play()
	_sound_to(STRINGS_DB, 3.0)
	_come_nearer()
	_show()

func _heading() -> String:
	return "%s tells: %s" % [_book.teller, _story.title]

func _go_on() -> void:
	if _at < 0:
		return
	_waits.stop()
	_at += 1
	if _at > (_story.lines as Array).size():
		_end()
	else:
		_show()

func _show() -> void:
	var last := _at == (_story.lines as Array).size()
	var words: String = _story.keep if last else _story.lines[_at]
	if last:
		VillageNotes.take_turn(_whose())
		told.emit(_story.id)
		if garland != null:
			garland.finish_tying()
	var takes := host.tells(words)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.2)
	_tween.parallel().tween_property(_line, "modulate:a", 0.0, 0.22 if _line.text != "" else 0.0)
	_tween.tween_callback(func() -> void:
		_line.text = words
		_title.text = "Keep this with you" if last else _heading()
		_line.add_theme_color_override("font_color", Color("ffe2a4") if last else VillageSkin.CREAM))
	_tween.tween_property(_line, "modulate:a", 1.0, FADE)
	var share := float(VillageChoices.of("line_seconds")) / float(VillageChoices.USUAL["line_seconds"])
	var reads := (KEEP_SECONDS if last else LINE.x + LINE.y * words.length()) * share + 0.8
	if takes > 0.0 and int(VillageChoices.of("voices")) > 0:      # the voice sets the pace; the last words stay a while
		reads = maxf(takes + (4.0 if last else AFTER_VOICE), reads if last else 0.0)
	_waits.start(reads)

func _end() -> void:
	_at = -1
	host.falls_silent()
	_waits.stop()
	_sound_to(-60.0, 4.0)
	_fade_away()
	if _sitting:
		_waits.start(BETWEEN)                            # still here? then another, after a while

## Nothing more tonight, unless one sits down anew.
func that_was_all() -> void:
	_waits.stop()

func _stop() -> void:
	if _at >= 0:
		_end()
	_waits.stop()

func _fade_away() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.7)
	_tween.tween_callback(hide)

func _sound_to(db: float, seconds: float) -> void:
	if _music != null:
		_music.kill()
	_music = create_tween()
	_music.tween_property(_strings, "volume_db", db, seconds)
	if db <= -60.0:
		_music.tween_callback(_strings.stop)

## The view comes slowly closer to the two of them.
func _come_nearer() -> void:
	if VillageChoices.of("calm") or stays_wide:
		return
	var far := camera.get_zoom_distance()
	if far <= NEAR:
		return
	var step := create_tween()
	step.tween_method(func(to: float) -> void:
		if _sitting:
			camera.set_zoom_distance(to), far, NEAR, 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
