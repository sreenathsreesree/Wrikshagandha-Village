extends CanvasLayer
class_name VillageFilm

## People talk as in a film (founder, 28 December 2026: "make it like a professional
## game"). Two dark bars, the buttons make room, and a lens of its own goes from face to
## face: over one's shoulder to whoever speaks, nearer when they go on, both from the side,
## and always from the same side of the two. Under it are the words, with the name of whoever
## says them. A touch goes on; “Skip” goes to the end. When there is something to answer,
## one chooses it here.

signal _touched
signal _chosen(which: int)

const LAYER_ := 12
const BAR := 0.105
const COMES := 0.9
const BREATH := 0.40
## Reading time where there is no voice, or none is wanted: this long, and so much for a letter (s).
const LINE := Vector2(1.5, 0.056)
const PUSH := 0.035
const AVOIDS := 0.24
const LIGHTS := 0.75
const FAR_BELOW := Vector3(0.0, -900.0, 0.0)
## Who is who: their node in the village, and what they are called.
const CAST := {
	"malli": ["Welcome/Malli", "Malli"], "keeper": ["Life/TheBanyanKeeper", "The Banyan Keeper"],
	"anu": ["Life/Anu", "Anu"], "meera": ["Life/Meera", "Meera"], "kumar": ["Life/Kumar", "Kumar"], "ravi": ["Life/Ravi", "Ravi"],
	"aunty": ["Life/Villager", "Aunty"], "uncle": ["Life/Villager2", "Uncle"], "crier": ["Life/Villager3", "The crier"], "neighbour": ["Life/Villager4", "The neighbour"],
	"granny": ["Life/Villager5", "Granny"], "boy": ["Life/Villager6", "The boy"], "girl": ["Life/Villager7", "The little girl"]}

var area: BlockoutArea
var player: VillagePlayer
var camera: FollowCamera
## The buttons and signs that make room meanwhile.
var signs: Array[Node] = []
var after: Callable
var _open := false
var _skips := false
var _hidden: Array[Node] = []
var _eye: Camera3D
var _shot := Transform3D()
var _held := false
var _since := 0.0
var _slides := Vector3.ZERO
var _tween: Tween
var _flies: Tween
var _root: Control
var _bars: Array[ColorRect] = []
var _shade: TextureRect
var _name: Label
var _line: Label
var _skip: Button
var _answers: VBoxContainer
## At night a little warm light goes with the lens, as from a lamp somebody holds.
var _lamp: OmniLight3D
var _side := Vector3.ZERO
var _with := ""
var _last := ""
var _kind := ""
var _reach := 6.0
var _skeletons := {}

func setup() -> void:
	name = "Film"
	layer = LAYER_
	visible = false
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_touched)
	add_child(_root)
	_shade = TextureRect.new()
	var from := GradientTexture2D.new()
	from.fill_from = Vector2(0, 0)
	from.fill_to = Vector2(0, 1)
	from.width = 8
	from.height = 128
	from.gradient = Gradient.new()
	from.gradient.set_color(0, Color(0.04, 0.02, 0.01, 0.0))
	from.gradient.set_color(1, Color(0.04, 0.02, 0.01, 0.78))
	_shade.texture = from
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color(0.015, 0.01, 0.01)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		_bars.append(bar)
	_name = _words(33, VillageSkin.GOLD)
	_line = _words(47, VillageSkin.CREAM)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_answers = VBoxContainer.new()
	_answers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_answers.alignment = BoxContainer.ALIGNMENT_END
	_answers.add_theme_constant_override("separation", 18)
	_root.add_child(_answers)
	_skip = _plate("Skip", _on_skip)
	_skip.name = "Skip"
	_root.add_child(_skip)
	_eye = Camera3D.new()
	_eye.near = 0.08
	add_child(_eye)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.72, 0.42)
	_lamp.omni_attenuation = 0.9
	_lamp.visible = false
	_eye.add_child(_lamp)
	_lamp.position = Vector3(-0.9, 0.55, -0.2)
	_lay_bars(0.0)
	set_process(false)

func _words(points: int, colour: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	VillageSkin.words(l, points, colour)
	l.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.01, 0.9))
	l.add_theme_constant_override("shadow_outline_size", 12)
	_root.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	return l

static func _plate(words: String, does: Callable, points := 34) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 80.0
	VillageSkin.words(b, points)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, VillageSkin.plate(80.0, state == "pressed"))
	b.connect(&"pressed", AmbientAudioManager.play_ui_feedback)
	b.connect(&"pressed", does)
	return b

## How far the bars are in, and everything that keeps clear of them.
func _lay_bars(share: float) -> void:
	var high := _root.size.y if _root.size.y > 10.0 else 1080.0
	var bar := high * BAR * share
	_bars[0].offset_bottom = bar
	_bars[1].offset_top = -bar
	_shade.offset_top = -bar - 330.0
	_shade.modulate.a = share
	_line.offset_left = 420.0
	_line.offset_right = -420.0
	_line.offset_top = -bar - 176.0
	_line.offset_bottom = -bar - 20.0
	_name.offset_top = -bar - 226.0
	_name.offset_bottom = -bar - 180.0
	_skip.position = Vector2(_root.size.x - _skip.size.x - 70.0, 16.0)
	_skip.modulate.a = share * 0.75

func is_open() -> bool:
	return _open

# ------------------------------------------------------------------ who
func node_of(who: String) -> Node3D:
	return area.get_node(CAST[who][0]) as Node3D if CAST.has(who) else player

func _skeleton_of(who: String) -> Skeleton3D:
	if not _skeletons.has(who) or not is_instance_valid(_skeletons[who]):
		var body: Node = node_of(who) if CAST.has(who) else player.get_node(^"Visual/Character")
		_skeletons[who] = body.find_children("*", "Skeleton3D", true, false)[0]
	return _skeletons[who]

## The middle of their face, in the world.
func face_of(who: String) -> Vector3:
	var s := _skeleton_of(who)
	return s.global_transform * s.get_bone_global_pose(s.find_bone("Head")).origin + Vector3.UP * 0.09

## They say it, with their own voice and hands; how long it takes (s).
func says(who: String, words: String) -> float:
	var one := node_of(who)
	var takes := 0.0
	if one is BlockoutHost:
		takes = (one as BlockoutHost).tells(words)
	elif one is VillagePerson:
		takes = (one as VillagePerson).says(words)
	return takes

func _hush(who: String) -> void:
	var one := node_of(who)
	if one is BlockoutHost:
		(one as BlockoutHost).falls_silent()
	elif one is VillagePerson:
		var p := one as VillagePerson
		if p.voice != null:
			p.voice.hush()
		if p._act == &"talk":
			p._act_left = minf(p._act_left, 0.05)

# ------------------------------------------------------------------ beginning and end
## The bars come, and the lens leaves one's back and goes to `with`.
func begin(with := "") -> void:
	if not _open:
		_open = true
		_skips = false
		visible = true
		_line.text = ""
		_name.text = ""
		_hidden.clear()
		for n in signs:
			if is_instance_valid(n) and bool(n.get("visible")):
				n.set("visible", false)
				_hidden.append(n)
		InputManager._end_joystick()
		player.set_movement_locked(true)
		player.velocity = Vector3.ZERO
		var had := camera._camera
		_shot = had.global_transform
		_eye.global_transform = _shot
		_eye.fov = had.fov
		_eye.current = true
		_held = false
		_slides = Vector3.ZERO
		_go_bars(1.0)
		set_process(true)
	_with = with
	_last = ""
	_kind = ""
	_side = Vector3.ZERO
	if with != "":
		_turn_to_each_other(with)
		_go_to(with, "two", COMES)
		await _wait(COMES * 0.8)

func _go_bars(to: float) -> void:
	if _tween != null:
		_tween.kill()
	var from := _shade.modulate.a
	_tween = create_tween()
	_tween.tween_method(_lay_bars, from, to, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## The bars go, and one is behind oneself again.
func end() -> void:
	if not _open:
		return
	_name.text = ""
	_line.text = ""
	_held = false
	_slides = Vector3.ZERO
	camera.snap_to_target()
	_go_bars(0.0)
	_fly(camera._camera.global_transform, camera._camera.fov, 0.8 if not _skips else 0.25)
	for n in _hidden:
		if is_instance_valid(n):
			n.set("visible", true)
	await _flies.finished
	_open = false
	_skips = false
	visible = false
	set_process(false)
	camera._camera.current = true
	player.set_movement_locked(false)
	if after.is_valid():
		after.call()

func _turn_to_each_other(who: String) -> void:
	face(node_of(who).global_position)

## One looks there.
func face(at: Vector3) -> void:
	var way := at - player.global_position
	if Vector2(way.x, way.z).length() > 0.2:
		player._facing_angle = atan2(-way.x, -way.z)

# ------------------------------------------------------------------ what is said
## Each line: [who, words] or [who, words, how it is said, which shot]. Nobody's name: it is told.
func talk(lines: Array) -> void:
	for l: Array in lines:
		if _skips:
			return
		await _say(l[0], l[1], l[3] if l.size() > 3 else "")

func _say(who: String, words: String, shot: String) -> void:
	if CAST.has(who):
		if shot != "stay":
			_go_to(who, shot if shot != "" else _next_shot(who), 0.0)
		_turn_to_each_other(who)
	_last = who
	_name.text = CAST[who][1] if CAST.has(who) else ""
	_line.text = words
	_line.modulate.a = 0.0
	_name.modulate.a = 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(_line, "modulate:a", 1.0, 0.18)
	t.tween_property(_name, "modulate:a", 1.0, 0.18)
	var takes := says(who, words) if CAST.has(who) else 0.0
	var share := float(VillageChoices.of("line_seconds")) / float(VillageChoices.USUAL["line_seconds"])
	var reads := (LINE.x + LINE.y * words.length()) * share
	if takes > 0.0 and int(VillageChoices.of("voices")) > 0:
		reads = takes + BREATH
	await _wait_or_touch(maxf(reads, 1.0))
	if CAST.has(who):
		_hush(who)

## They go on, and the lens comes nearer; another speaks, and it looks over one's shoulder at them.
func _next_shot(who: String) -> String:
	if who == _last:
		return "near" if _kind != "near" else "over"
	return "over"

func _wait(seconds: float) -> void:
	if not _skips:
		await get_tree().create_timer(seconds).timeout

func _wait_or_touch(seconds: float) -> void:
	var clock := get_tree().create_timer(seconds)
	var gone := [false]
	var goes := func() -> void: gone[0] = true
	_touched.connect(goes, CONNECT_ONE_SHOT)
	while clock.time_left > 0.0 and not gone[0] and not _skips:
		await get_tree().process_frame
	if _touched.is_connected(goes):
		_touched.disconnect(goes)

## What one answers: which of them, from 0 on.
func choose(answers: Array) -> int:
	_line.text = ""
	_name.text = ""
	var shown := _skips
	_skips = false
	if _with != "":
		_go_to("", "over", 0.0)
	_skip.visible = false
	_answers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_answers.offset_bottom = -_root.size.y * BAR - 34.0
	_answers.offset_left = _root.size.x * 0.5 - 470.0
	_answers.offset_right = -_root.size.x * 0.5 + 470.0
	for i in answers.size():
		var b := _plate(answers[i], func() -> void: _chosen.emit(i), 37)
		b.name = "Answer%d" % i
		b.modulate.a = 0.0
		_answers.add_child(b)
		create_tween().tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.12 * i + (0.0 if shown else 0.15))
	var which: int = await _chosen
	for b in _answers.get_children():
		_answers.remove_child(b)
		b.queue_free()
	_skip.visible = true
	return which

func _on_touched(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		_touched.emit()

func _on_skip() -> void:
	_skips = true

# ------------------------------------------------------------------ the lens
func _process(delta: float) -> void:
	_since += delta
	RenderingServer.global_shader_parameter_set(&"wg_player_position", FAR_BELOW)      # no crown, no roof opens for one now
	if _held:
		var at := _shot
		if not VillageChoices.of("calm"):
			at.origin += (-_shot.basis.z * PUSH + _slides) * _since + _shot.basis.x * 0.006 * sin(_since * 0.9) + _shot.basis.y * 0.004 * sin(_since * 1.3)
		_eye.global_transform = at

func _fly(to: Transform3D, fov: float, seconds: float) -> void:
	if _flies != null:
		_flies.kill()
	_flies = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flies.tween_property(_eye, "global_transform", to, seconds)
	_flies.tween_property(_eye, "fov", fov, seconds)

func _take(to: Transform3D, fov: float, seconds: float) -> void:
	_shot = to
	_since = 0.0
	var night := smoothstep(17.9, 19.3, VillageDay.hour()) + 1.0 - smoothstep(5.0, 6.4, VillageDay.hour())
	_lamp.visible = night > 0.02
	_lamp.light_energy = LIGHTS * night
	_lamp.omni_range = _reach
	if seconds <= 0.0 or VillageChoices.of("calm"):
		if _flies != null:
			_flies.kill()
		_eye.global_transform = to
		_eye.fov = fov
		_held = true
		return
	_held = false
	_fly(to, fov, seconds)
	_flies.finished.connect(func() -> void:
		_since = 0.0
		_held = true, CONNECT_ONE_SHOT)

## A picture of its own: from there to there; `slides` is how it moves meanwhile (m/s).
func look(from: Vector3, to: Vector3, fov := 40.0, seconds := 0.0, slides := Vector3.ZERO) -> void:
	_slides = slides
	_reach = clampf(from.distance_to(to) + 3.5, 5.0, 13.0)
	_take(Transform3D(Basis(), from).looking_at(to), fov, seconds)
	_kind = "own"

func hold(seconds: float) -> void:
	if not _skips:
		await _wait_or_touch(seconds)

## Words under a picture, without a name.
func tell(words: String, seconds := 0.0) -> void:
	await _say("", words, "stay")
	if seconds > 0.0:
		await hold(seconds)

func _go_to(who: String, kind: String, seconds: float) -> void:
	var s := face_of(who)
	var other := _with if who == "" else "" if _last == who or _last == "" or not CAST.has(_last) else ""
	var l := face_of(other)
	if s.distance_to(l) < 0.3:
		l = s + camera.global_basis.z
	var way := s - l
	way.y = 0.0
	if _side == Vector3.ZERO:
		_side = way.normalized().cross(Vector3.UP)
		if _side.dot(camera.global_basis.x) < 0.0:
			_side = -_side
	var best := []
	for want: String in [kind, "near", "over", "two", "high"]:
		for turn: float in [0.0, 0.45, -0.35, 0.9]:
			for flip: float in [1.0, -1.0]:
				var one := _spot(want, s, l, turn, flip)
				if _is_clear(one[0], s, who, other):
					best = one
					break
			if not best.is_empty():
				break
		if not best.is_empty():
			break
	if best.is_empty():
		best = _spot("high", s, l, 0.0, 1.0)
	_kind = kind
	_reach = 6.0
	_slides = Vector3.ZERO
	_take(Transform3D(Basis(), best[0]).looking_at(best[1]), best[2], seconds)

## Where the lens stands, what it looks at, and how wide it sees.
func _spot(kind: String, s: Vector3, l: Vector3, turn: float, flip: float) -> Array:
	var way := s - l
	var up := Vector3(0, way.y, 0)
	way.y = 0.0
	var far := way.length()
	way = way / maxf(far, 0.01)
	var side := way.cross(Vector3.UP)
	if side.dot(_side) < 0.0:
		side = -side
	side *= flip
	var from := Vector3.ZERO
	var to := s - Vector3.UP * 0.20
	var fov := 34.0
	match kind:
		"over":
			if far < 3.6:
				from = l - way * 1.02 + side * 0.56 + Vector3.UP * 0.12
				to = s - side * 0.075 * (far + 0.7) - Vector3.UP * 0.24
			else:
				from = s - way * 2.7 + side * 0.8 - Vector3.UP * 0.05
		"near":
			from = s - way * 1.40 + side * 0.80 + Vector3.UP * 0.02
			to = s - side * 0.10 - Vector3.UP * 0.15
			fov = 31.0
		"two":
			far = minf(far, 4.0)
			var mid := s - way * far * 0.5 - up * 0.5
			from = mid + side * (2.1 + far * 0.75) - way * 0.5 + Vector3.UP * 0.12
			to = mid - Vector3.UP * 0.30
			fov = 38.0
		"wide":
			far = minf(far, 5.0)
			var mid := s - way * far * 0.5 - up * 0.5
			from = mid + side * (3.4 + far * 0.8) - way * 1.6 + Vector3.UP * 0.9
			to = mid - Vector3.UP * 0.35
			fov = 44.0
		_:
			from = s - way * 2.3 + side * 0.9 + Vector3.UP * 1.1
			to = s - Vector3.UP * 0.3
			fov = 40.0
	if turn != 0.0:
		from = s + (from - s).rotated(Vector3.UP, turn * flip * signf(side.dot(way.cross(Vector3.UP)) + 0.001))
	return [from, to, fov]

## Those who stand there with a body of their own are no walls.
func _bodies() -> Array[RID]:
	var all: Array[RID] = [player.get_rid()]
	for who: String in ["malli", "keeper"]:
		all.append((node_of(who) as CollisionObject3D).get_rid())
	return all

## Nothing solid between, nobody else in the way, and not in the ground.
func _is_clear(from: Vector3, s: Vector3, who: String, other: String) -> bool:
	var space := player.get_world_3d().direct_space_state
	for pair: Array in [[s, from], [from, s], [from + Vector3.UP * 0.4, from - Vector3.UP * 0.35]]:
		var ray := PhysicsRayQueryParameters3D.create(pair[0], pair[1], PhysicsLayers.WORLD)
		ray.exclude = _bodies()
		if not space.intersect_ray(ray).is_empty():
			return false
	for one: String in CAST.keys() + [""]:
		if one == who:
			continue
		var body := node_of(one)
		if not body.visible or body.global_position.distance_to(s) > 9.0:
			continue
		var head := face_of(one)
		var on := Geometry3D.get_closest_point_to_segment(head, from, s)
		var room := AVOIDS if one != other else 0.20
		if Vector2(on.x - head.x, on.z - head.z).length() < room + 0.05 * on.distance_to(from) and head.y > on.y - 0.55 and (one != other or on.distance_to(from) > 0.5 and on.distance_to(from) < 0.9 and Vector2(on.x - head.x, on.z - head.z).length() < 0.2):
			return false
	return true
