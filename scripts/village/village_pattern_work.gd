extends VillageCloseWork
class_name VillagePatternWork

## Drawing it: a finger lets the powder run, eight lines answer; a dot that is touched
## takes turmeric and gives a note, each a little higher. When one says it is done,
## marigolds are set down from the middle outwards and everything rings.

signal finished

const TOUCHES := 0.075
const SCALE := [1.0, 1.125, 1.25, 1.5, 1.6667, 2.0]

var pattern: VillagePattern
var _finger := false
var _last := Vector2.ZERO
var _aim := Vector2.ZERO
var _coloured: Array[Vector2] = []
var _note: AudioStreamPlayer
var _bloom: AudioStreamPlayer
var _sand: AudioStreamPlayer
var _drawn := 0.0
var _done := false

func setup() -> void:
	name = "PatternWork"
	seat = pattern
	lens = pattern.lens
	lens_fov = 38.0
	at_the_side = true
	super()
	_note = _player_of(preload("res://assets/village/sounds/note.wav"), -8.0)
	_note.max_polyphony = 6
	_bloom = _player_of(preload("res://assets/village/sounds/bloom.wav"), -9.0)
	_sand = _player_of(preload("res://assets/village/sounds/wheel.wav"), -60.0)
	_sand.pitch_scale = 2.6
	set_process(false)

func _player_of(sound: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = sound
	p.volume_db = db
	p.bus = BlockoutTuning.THINGS
	add_child(p)
	return p

func _begins() -> void:
	_done = false
	_drawn = 0.0
	_coloured.clear()
	say_above("Draw with one finger, from dot to dot.")
	clear_the_row()
	add_button("Sweep it away", _sweep)
	add_button("It is ready", _finish, true)
	add_button("Get up", player.stand)
	_sand.play()
	set_process(true)

func _leaves() -> void:
	set_process(false)
	_finger = false
	_sand.stop()
	if not _done and _drawn > 0.0:
		pattern.sweep()

func _sweep() -> void:
	pattern.sweep()
	_coloured.clear()
	_drawn = 0.0

## Where a finger is, on the ground, in the pattern's own measure.
func _on_the_ground(at: Vector2) -> Vector2:
	var from := _eye.project_ray_origin(at)
	var way := _eye.project_ray_normal(at)
	var flat := pattern.sheet.global_transform.affine_inverse()
	from = flat * from
	way = flat.basis * way
	if absf(way.y) < 0.001:
		return Vector2.INF
	var hit := from - way * (from.y / way.y)
	return Vector2(hit.x, hit.z)

func _on_touched(event: InputEvent) -> void:
	if _done:
		return
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_finger = press.pressed
		if _finger:
			_aim = _on_the_ground(press.position)
			_last = _aim
			_touch_dots(_aim, _aim)
		return
	var move := event as InputEventMouseMotion
	if move != null and _finger:
		_aim = _on_the_ground(move.position)

func _process(delta: float) -> void:
	var goes := _finger and _last.is_finite() and _aim.is_finite() and _last.distance_to(_aim) > 0.004
	if goes:
		var next := _last.lerp(_aim, 1.0 - exp(-22.0 * delta))      # a hand does not shake as a finger on glass does
		next = next.limit_length(VillagePattern.SPAN * 0.485)
		pattern.let_run(_last, next)
		_touch_dots(_last, next)
		_drawn += _last.distance_to(next)
		_last = next
	_sand.volume_db = move_toward(_sand.volume_db, -22.0 if goes else -60.0, delta * (160.0 if goes else 90.0))

func _touch_dots(from: Vector2, to: Vector2) -> void:
	for dot: Vector2 in VillagePattern.DOTS:
		if _coloured.has(dot):
			continue
		for at in VillagePattern.eight(dot * VillagePattern.APART):
			if Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at) < TOUCHES:
				_coloured.append(dot)
				pattern.colour(dot)
				_note.pitch_scale = SCALE[(_coloured.size() - 1) % SCALE.size()]
				_note.play()
				if VillageChoices.of("vibrate"):
					Input.vibrate_handheld(12)
				break

func _opens(i: int) -> void:
	pattern.open(VillagePattern.DOTS[i])
	_note.pitch_scale = SCALE[i % SCALE.size()]
	_note.play()

func _finish() -> void:
	if _done:
		return
	_done = true
	_finger = false
	if _drawn < 0.4:                                     # nothing drawn: Meera's own hand, once round
		var ring: Array[Vector2] = [Vector2(1, 0), Vector2(2, 1), Vector2(3, 0)]
		for i in ring.size() - 1:
			pattern.let_run(ring[i] * VillagePattern.APART, ring[i + 1] * VillagePattern.APART)
	for dot: Vector2 in VillagePattern.DOTS:
		if not _coloured.has(dot):
			pattern.colour(dot)
	say_above("")
	clear_the_row()
	_bloom.play()
	for i in VillagePattern.DOTS.size():                 # it opens from the middle outwards, each with its note
		var blossom := create_tween()
		blossom.tween_interval(0.10 + 0.26 * i)
		blossom.tween_callback(_opens.bind(i))
	var t := create_tween()
	t.tween_interval(0.35)
	for p in pattern.petals:
		p.scale = Vector3.ONE * 0.01
		p.visible = true
		t.tween_property(p, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_fly(lens.global_transform.translated(Vector3(0, 0.55, 0)), 46.0, 3.0)
	await get_tree().create_timer(2.6).timeout
	pattern.keep()
	finished.emit()
	if not _open:
		return
	await get_tree().create_timer(1.2).timeout
	if _open:
		add_button("Get up", player.stand, true)
