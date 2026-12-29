extends "res://scripts/village/village_shell.gd"

## The village's shell round the block level: everything the game does stays,
## the drawn map is added (BlockoutMap), and the game opens properly
## (founder's request, 26 December 2026): early morning, out of the dark, the
## view gliding down behind the visitor on the red road; no buttons and no
## words until it has settled. Malli's few lines appear on the screen itself.
## The game's name comes later, when the great tree is first seen across the
## rice. Walking is free from the first moment; nothing here waits for it.

const DARK_SECONDS := 3.2
const GLIDE_SECONDS := 7.5
## Where the view starts: farther (m), higher (degrees) and a little aside.
const GLIDE_FROM := Vector3(14.5, -27.0, 9.0)
## The great tree, and how near one is when it first stands clear.
const TREE := Vector2(0.0, -8.6)
const TREE_SEEN_WITHIN := 38.0
const TREE_AHEAD := 0.45
const NEARER := Vector2(6.0, -13.0)
## Set down elsewhere (the map): farther than this between two frames (m).
const JUMPED := 4.0
## The second press of the back button counts within this time.
const LEAVE_MSEC := 3500
## Where spoken words stand: how far above the lower edge, and how tall (px).
const LINE_AT := -170.0
const LINE_TALL := 160.0

@onready var _map: BlockoutMap = $Map

var widgets: BlockoutWidgets
var keeper: BlockoutKeeper
var tuning: BlockoutTuning
var stories: BlockoutStories
var talks: BlockoutStories
var stillness: VillageStillness
var waters: VillageStillness
var boat: VillageBoat
var pottery: VillagePottery
var day: VillageDay
var today: VillageToday
var tasks: VillageTasks
var task_sign: VillageTaskSign
var story: VillageStory
var title: VillageTitle
var _strings_once: AudioStreamPlayer

var _dark: ColorRect
var _line: Label
var _who: Label
var _line_tween: Tween
var _glide := 0.0
var _was := Vector3.ZERO
var _yaw := 0.0
var _titled := false
var _asked_to_leave := -LEAVE_MSEC

func _ready() -> void:
	VillageStory.forget()                                # what an earlier visit left standing
	day = VillageDay.new()
	day.begin()
	BlockoutTuning.make_buses()
	get_tree().quit_on_go_back = false                 # it closes a page first (_notification)
	village_hud._greeted = true                          # the name waits for the tree
	super()
	_map.player = player
	_map.area = area as BlockoutArea
	_map.camera = follow_camera
	var entry := _find_entry(area, "village_start")      # wherever the map has it, the game begins there
	player.place_at(entry.global_transform)
	_was = player.global_position
	_yaw = entry.global_rotation.y
	_dress_the_screen()
	_make_line()
	var host := area.get_node_or_null(^"Welcome/Malli") as BlockoutHost
	if host != null:
		host.said.connect(_malli_says)
	_keep_the_journal()
	_sit_and_listen()
	_live_the_day()
	_say_what_to_do()
	_tell_the_story()
	_tune()
	_show_buttons(0.0)
	if VillageChoices.of("calm"):
		_glide = 0.99
	_place_view(smoothstep(0.0, 1.0, _glide))
	follow_camera.snap_to_target()
	if not VillageStory.free_life:
		_open_the_title()
		return
	_dark = ColorRect.new()
	_dark.color = Color(0.03, 0.03, 0.05)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(_dark)
	var tween := create_tween()
	tween.tween_interval(0.6)
	tween.tween_property(_dark, "color:a", 0.0, DARK_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_dark.queue_free)

func _process(delta: float) -> void:
	if is_before_the_beginning():
		return
	if _glide < 1.0:
		_glide = minf(1.0, _glide + delta / GLIDE_SECONDS)
		if player.global_position.distance_to(_was) > JUMPED:
			_glide = 1.0                                 # gone by the map: the view is the player's
		else:
			_place_view(smoothstep(0.0, 1.0, _glide))
		_was = player.global_position
		if _glide >= 1.0:
			var tween := create_tween()
			tween.tween_method(_show_buttons, 0.0, 1.0, 1.2)
			keeper.awake = true
	elif not _titled and _sees_the_tree():
		_titled = true
		village_hud._greeted = false
		village_hud.enter_area(VILLAGE, true)
	elif _titled:
		set_process(false)

# ------------------------------------------------------------------ the title and the story
func _tell_the_story() -> void:
	story = VillageStory.new()
	add_child(story)
	story.setup(self)

## The game opens on the lake at dusk, with its name; from there one goes on or begins.
func _open_the_title() -> void:
	title = VillageTitle.new()
	title.shell = self
	add_child(title)
	title.setup()
	title.open()

func is_before_the_beginning() -> bool:
	return title != null and title.is_open()

## The journey goes on where it was, or the village's own days do.
func go_in() -> void:
	day.begin()
	_glide = 1.0
	_place_view(1.0)
	follow_camera.set_zoom_distance(NEARER.x)            # nearer than in the free village: one is somebody here
	follow_camera._set_pitch(deg_to_rad(NEARER.y))
	_titled = true
	keeper.awake = true
	if VillageStory.has_begun() and not VillageStory.is_over():
		story.begin()
		return
	day.put_clock(VillageDay.minute())
	player.place_at(_find_entry(area, "village_start").global_transform)
	today.festival.begin_the_day()
	follow_camera._set_yaw(_yaw)
	follow_camera.snap_to_target()
	player.set_movement_locked(false)
	show_the_village()
	story.cards.dark(false, 2.0)

## The buttons are there again.
func show_the_village() -> void:
	_glide = 1.0
	if widgets.modulate.a < 0.5 or not widgets.visible:
		create_tween().tween_method(_show_buttons, 0.0, 1.0, 1.2)

## The phone's own back button: closes what is open; with nothing open it asks once, then leaves.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or widgets == null:
		return
	if story != null and story.film.is_open() or is_before_the_beginning() and not widgets.is_page_open():
		if is_before_the_beginning():
			get_tree().quit()
		return
	if today != null and today.night.is_open():
		return
	if today != null and today.over_the_lake.is_open():
		today.over_the_lake.end()
		return
	if pottery.is_open() or today != null and today.is_open():
		player.stand()
		return
	var now := Time.get_ticks_msec()
	if not widgets.close_what_is_open():
		if now - _asked_to_leave < LEAVE_MSEC:
			get_tree().quit()
			return
		_asked_to_leave = now
		_say("Press back once more to leave the village.")

## Near enough, and looking its way.
func _sees_the_tree() -> bool:
	var way := TREE - Vector2(player.global_position.x, player.global_position.z)
	return way.length() < TREE_SEEN_WITHIN and absf(wrapf(follow_camera.rotation.y - atan2(-way.x, -way.y), -PI, PI)) < TREE_AHEAD

func _place_view(share: float) -> void:
	follow_camera.set_zoom_distance(lerpf(GLIDE_FROM.x, VIEW[VILLAGE][0], share))
	follow_camera._set_pitch(deg_to_rad(lerpf(GLIDE_FROM.y, VIEW[VILLAGE][1], share)))
	follow_camera._set_yaw(_yaw + deg_to_rad(GLIDE_FROM.z) * (1.0 - share))

func _show_buttons(share: float) -> void:
	widgets.modulate.a = share
	widgets.visible = share > 0.01

## The village's own buttons and tags in place of the plain ones.
func _dress_the_screen() -> void:
	village_hud.prompts.queue_free()
	var tags := BlockoutPrompts.new()
	tags.name = "Tags"
	tags.player = player
	village_hud.add_child(tags)
	village_hud.prompts = tags
	village_hud._gait.modulate.a = 0.0                  # its place is taken; it comes and goes by itself
	village_hud._gait.disabled = true
	village_hud._gait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	widgets = BlockoutWidgets.new()
	widgets.name = "Widgets"
	village_hud.add_child(widgets)
	widgets.setup(hud, player as VillagePlayer, _map, tags)
	village_hud._greeting.add_theme_font_override("font", VillageSkin.font())

## Whoever comes here for the first time gets their pages written.
func _keep_the_journal() -> void:
	keeper = BlockoutKeeper.new()
	keeper.name = "Keeper"
	keeper.player = player as VillagePlayer
	keeper.area = area as BlockoutArea
	keeper.seat_name = seat_name
	add_child(keeper)
	keeper.begin()
	keeper.written.connect(widgets.note_written)
	for thing: Node in get_tree().get_nodes_in_group(&"village_gather"):
		(thing as BlockoutGather).gathered.connect(_on_gathered)

## Malli's stories, the Keeper's talks, and the garland, told to those who keep the journal.
func _sit_and_listen() -> void:
	var garland := area.get_node("Welcome/Garland") as BlockoutGarland
	stories = BlockoutStories.new()
	stories.name = "Stories"
	stories.is_seat = func() -> bool: return seat_name() == "WithMalli"
	stories.shell = self
	stories.player = player as VillagePlayer
	stories.host = area.get_node("Welcome/Malli") as BlockoutHost
	stories.garland = garland
	stories.camera = follow_camera
	village_hud.add_child(stories)
	stories.setup()
	stories.told.connect(keeper.happened)
	var old := area.get_node(^"Life/TheBanyanKeeper") as VillageElder
	old.said.connect(_keeper_says)
	talks = BlockoutStories.new()
	talks.name = "Talks"
	talks.pages = "res://data/stories/keeper_talks.tres"
	talks.is_seat = func() -> bool: return _rest_spot != null and old.hears(_rest_spot)
	talks.shell = self
	talks.player = player as VillagePlayer
	talks.host = old
	talks.camera = follow_camera
	village_hud.add_child(talks)
	talks.setup()
	talks.told.connect(keeper.happened)
	stillness = VillageStillness.new()
	stillness.player = player
	stillness.is_seat = func() -> bool: return seat_name().begins_with("Still")
	stillness.say = _say
	add_child(stillness)
	stillness.setup()
	stillness.was_still.connect(_on_was_still)
	_on_the_water()
	_at_the_wheel()
	_the_little_tree()
	_strings_once = AudioStreamPlayer.new()
	_strings_once.stream = preload("res://assets/village/sounds/hung.wav")
	_strings_once.bus = BlockoutTuning.MUSIC
	_strings_once.volume_db = -8.0
	add_child(_strings_once)
	garland.hung.connect(_on_garland_hung)

## The boat, and its own quiet music.
func _on_the_water() -> void:
	boat = area.get_node("Seats/Boat") as VillageBoat
	boat.attend(player as VillagePlayer, follow_camera as VillageCamera, transition_fade)
	waters = VillageStillness.new()
	waters.player = player
	waters.is_seat = func() -> bool: return seat_name() == "Boat"
	waters.say = _say
	waters.music = preload("res://assets/village/sounds/waters.ogg")
	waters.note = "waters"
	waters.words = ["The village grows small behind you.", "Someone built this boat by hand, plank by plank.", "Nobody is waiting on the other side. There is no hurry at all."]
	add_child(waters)
	waters.setup()
	waters.was_still.connect(_on_was_on_the_water)

func _on_was_on_the_water() -> void:
	keeper.happened("boat_ride")

func _at_the_wheel() -> void:
	pottery = VillagePottery.new()
	pottery.wheel = area.get_node("Seats/Wheel") as VillageWheel
	pottery.shelf = area.get_node("Pottery/MyPots") as VillagePotShelf
	pottery.player = player as VillagePlayer
	pottery.hud = hud
	add_child(pottery)
	pottery.setup()
	pottery.made.connect(_on_pot_made)

func _on_pot_made() -> void:
	keeper.happened("first_pot")

func _the_little_tree() -> void:
	var bed := area.get_node("LittleTree/Bed") as VillageSeedBed
	bed.said.connect(_say)
	bed.sprouted.connect(_on_sprouted)
	bed.grown.connect(_on_tree_grown)

func _on_sprouted() -> void:
	keeper.happened("sprout")

func _on_tree_grown() -> void:
	keeper.happened("young_tree")

## The day goes by; what is done in it is remembered.
func _live_the_day() -> void:
	day.player = player
	day.view = get_viewport()
	day.before_the_world = [village_hud, hud, _map, pottery]
	day.waits = _time_waits
	add_child(day)
	today = VillageToday.new()
	today.shell = self
	today.area = area as BlockoutArea
	today.player = player as VillagePlayer
	today.day = day
	today.talks = talks
	today.stories = stories
	today.say = _say
	add_child(today)
	today.setup()
	_map.happenings = today.festival.what_is_on
	today.page_is_due.connect(keeper.happened)
	day.before_the_world.append_array([today.pattern_work, today.rice_work])
	day.before_the_world.append_array(today.festival.works())
	(area.get_node("Welcome/Water") as BlockoutWater).drunk.connect(day.did.bind("water"))
	(area.get_node("Welcome/Garland") as BlockoutGarland).hung.connect(_on_garland_lies)
	(area.get_node("Life/Dog/Care") as VillageDogCare).stroked.connect(_on_dog_stroked)
	for cow: Node in area.get_node("Goshala").find_children("*", "Node3D", true, false):
		if cow is VillageCow:
			(cow as VillageCow).finished_eating.connect(day.did.bind("cow"))
	var bed := area.get_node("LittleTree/Bed") as VillageSeedBed
	bed.planted.connect(day.did.bind("seed"))
	bed.watered.connect(day.did.bind("tree"))
	day.new_morning.connect(bed.new_day)
	stories.told.connect(_on_story_told)
	boat.came_round.connect(_on_came_round)
	pottery.made.connect(today.pot_was_made)

## The current task: the small “i”, the maps, the page of the whole day.
func _say_what_to_do() -> void:
	tasks = VillageTasks.new()
	add_child(tasks)
	tasks.setup(self)
	widgets.task_at = _where_the_task_is
	_map.task = _the_task_on_the_map
	task_sign = VillageTaskSign.new()
	add_child(task_sign)
	task_sign.setup(self)
	day.before_the_world.append_array([task_sign, task_sign.way])

func _where_the_task_is() -> Vector3:
	var at: Vector3 = tasks.now().at
	return area.to_local(at) if at.is_finite() else at

func _the_task_on_the_map() -> Array:
	var at := _where_the_task_is()
	return [tasks.now().name, at] if at.is_finite() else []

## What people say stands above whatever else lies at the bottom, so high (px).
func make_room_for_words(high: float) -> void:
	var low := minf(LINE_AT, -high - 14.0)
	if not is_equal_approx(_line.offset_bottom, low):
		_line.offset_bottom = low
		_line.offset_top = low - LINE_TALL

func _on_garland_lies() -> void:
	day.did("garland")
	today.give("thread")

func _on_dog_stroked() -> void:
	day.did("dog")
	today.give("red_thread")

func _on_story_told(_id: String) -> void:
	day.did("story")

func _on_came_round() -> void:
	day.did("boat")
	today.give("stone")

## Nobody loses an hour to a book, to the settings, or to the opening.
func _time_waits() -> bool:
	return _glide < 1.0 or is_before_the_beginning() or widgets.is_page_open() or today.night.is_open() or today.time_waits()

func _on_garland_hung() -> void:
	keeper.happened("last_garland")
	_strings_once.play()
	_say("The leaves move a little, though there is no wind.")

func _on_was_still() -> void:
	day.did("still")
	keeper.happened("stillness")

## The seat the player is walking to or sitting on, by name.
func seat_name() -> String:
	return String(_rest_spot.name) if _rest_spot != null else ""

func _on_gathered(what: String, from: Vector3) -> void:
	widgets.take_in(what, from)
	if VillageGoods.ALL[what][2] == "flower":
		keeper.happened("first_flower")
	if VillagePages.ALL.has(what):
		keeper.happened(what)

func _tune() -> void:
	tuning = BlockoutTuning.new()
	tuning.name = "Tuning"
	tuning.shell = self
	tuning.area = area as BlockoutArea
	tuning.hud = village_hud
	tuning.camera = follow_camera
	tuning.player = player as VillagePlayer
	tuning.widgets = widgets
	add_child(tuning)
	tuning.begin()
	widgets.settings.wants_to_go_back.connect(_back_to_the_road)
	widgets.settings.wants_the_title.connect(_back_to_the_title)
	widgets.settings.at_the_title = is_before_the_beginning

func _back_to_the_title() -> void:
	day.save()
	day.keeps = false
	await story.cards.dark(true, 0.8)
	get_tree().reload_current_scene()

func _back_to_the_road() -> void:
	player.stand()
	player.place_at(_find_entry(area, "village_start").global_transform)
	follow_camera._set_yaw(_yaw)
	follow_camera.snap_to_target()

func set_line_ground(on: bool) -> void:
	var ground := StyleBoxFlat.new()
	ground.bg_color = Color(0.10, 0.06, 0.04, 0.78)
	ground.set_corner_radius_all(26)
	ground.set_content_margin_all(18.0)
	_line.add_theme_stylebox_override("normal", ground if on else StyleBoxEmpty.new())

func _make_line() -> void:
	_line = village_hud._label(50, Color(1.0, 0.97, 0.90))
	_line.add_theme_font_override("font", VillageSkin.font())
	_line.set_meta(&"points", 50)
	_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_left = 520.0
	_line.offset_right = -520.0
	_line.offset_top = LINE_AT - LINE_TALL
	_line.offset_bottom = LINE_AT
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.modulate.a = 0.0
	_who = Label.new()
	_who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	VillageSkin.words(_who, 32, VillageSkin.GOLD)
	_who.add_theme_color_override("font_shadow_color", Color(0.12, 0.06, 0.02, 0.8))
	_who.add_theme_constant_override("shadow_outline_size", 8)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.add_child(_who)
	_who.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_who.offset_top = -44.0
	_who.offset_bottom = -4.0

func _malli_says(words: String) -> void:
	_say(words, "Malli")

func _keeper_says(words: String) -> void:
	_say(words, "The Banyan Keeper")

## A few words on the screen, and above them, small, who says them.
func _say(words: String, who := "") -> void:
	if _line_tween != null:
		_line_tween.kill()
	_line_tween = create_tween()
	if words == "":                                      # she is being talked with: the panel has her words now
		_line_tween.tween_property(_line, "modulate:a", 0.0, 0.2)
		return
	_line.text = words
	_who.text = who
	_line_tween.tween_property(_line, "modulate:a", 1.0, 0.7)
	_line_tween.tween_interval(float(VillageChoices.of("line_seconds")))
	_line_tween.tween_property(_line, "modulate:a", 0.0, 1.2)
