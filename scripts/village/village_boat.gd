extends VillageSeat
class_name VillageBoat

## The small boat at the washing steps (founder, 27 December 2026). One steps in,
## takes the paddle and goes once round the lake, slowly, by oneself: there is no
## steering and nothing to reach, only the water, the sky and the village seen from
## outside. The view goes round with the boat and can be turned like anywhere else.
## Back at the steps it rests a little and, if one stays, goes round again. Standing
## up out on the water, the screen darkens for a moment and one is at the steps.
##
## The paddle is where the hands are (the clip "row"); the boat is driven by it: it
## gains a little while the blade is in the water and glides in between.

enum Doing { TIED, BOARDS, GLIDES, RESTS, LEAVES }

## The hull, with its bow at -Z: this moves; the seat's own node stays at the steps.
@export var hull: Node3D
@export var paddle: Node3D
@export var rope: Node3D
@export var dip: AudioStream
## Once round, over the ground (x, any height, z), from the mooring back to it. (Of
## three numbers each: a list of two is empty in the packed game, Godot 4.7.2.)
@export var way_round: PackedVector3Array

## Where one sits in the boat, and where the feet are.
const BOARD := Vector3(-0.13, 0.44, 0.90)
const FEET := -0.01
const GETS_IN := 1.7
const STEPS_OUT := 1.3
const FAST := 1.12
const SLOW := 0.62
const PULL := 0.42
const DRAG := 0.20
## So far before the steps the boat begins to turn round and come in (m).
const COMES_IN := 9.0
const RESTS_FOR := 9.0
const TURNS := 0.55
const VIEW_FOLLOWS := 0.9
const RINGS := 9
const RING_LASTS := 2.6
const CHARACTER := ^"Visual/Character"

signal set_off
signal came_round

var doing := Doing.TIED
var _player: VillagePlayer
var _camera: VillageCamera
var _veil: TransitionFade
var _curve := Curve3D.new()
var _tied: Transform3D
var _lies: Transform3D
var _along := 0.0
var _speed := 0.0
var _yaw := 0.0
var _clock := 0.0
var _wait := 0.0
var _from := Vector3.ZERO
var _put_at := Vector3.ZERO
var _deep := false
var _skeleton: Skeleton3D
var _fingers := {}
var _rings: Array[MeshInstance3D] = []
var _next_ring := 0
var _bow_ring := 0.0
var _sound: AudioStreamPlayer3D
var _lapping: AudioStreamPlayer3D

func _ready() -> void:
	super()
	carries = true
	_tied = hull.transform
	_lies = paddle.transform
	_yaw = hull.rotation.y
	_draw_the_way()
	_sound = _voice(dip, -15.0)
	_lapping = _voice(preload("res://assets/village/sounds/pond.ogg"), -16.0)
	for i in RINGS:
		_rings.append(_make_ring())

func attend(player: VillagePlayer, camera: VillageCamera, veil: TransitionFade) -> void:
	_player = player
	_camera = camera
	_veil = veil

func _voice(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.stream = stream
	v.volume_db = db
	v.unit_size = 4.0
	v.max_distance = 20.0
	v.bus = BlockoutTuning.THINGS
	hull.add_child(v)
	return v

## A soft line through the places, without a corner anywhere.
func _draw_the_way() -> void:
	var n := way_round.size()
	for i in n + 1:
		var here := way_round[i % n] * Vector3(1, 0, 1)
		var bend := (way_round[(i + 1) % n] - way_round[(i + n - 1) % n]) / 6.0
		if i == 0:                                       # off along the bow
			bend = -_tied.basis.z * 1.6
		elif i == n:                                     # and in from the lake
			bend = (here - way_round[n - 1]) / 3.0
		bend.y = 0.0
		_curve.add_point(here + Vector3(0, _tied.origin.y, 0), -bend, bend)

func how_far() -> float:
	return _along / _curve.get_baked_length()

func is_out() -> bool:
	return Vector2(hull.position.x - _tied.origin.x, hull.position.z - _tied.origin.z).length() > 0.7

func set_occupied(on: bool) -> void:
	super(on)
	if on and doing == Doing.TIED and _player != null:
		doing = Doing.BOARDS
		_wait = 0.0
		_from = _player.global_position
		_put_at = _from
		_player.velocity = Vector3.ZERO
		_player.set_physics_process(false)               # from here on the boat carries them
		rope.visible = false
		_lapping.play()
	elif not on and doing != Doing.TIED:
		_go_ashore()

# ------------------------------------------------------------------ on the water
func _physics_process(delta: float) -> void:
	_clock += delta
	_age_the_rings(delta)
	match doing:
		Doing.TIED:
			_rock(0.5)
			return
		Doing.BOARDS:
			_wait += delta
			if _wait >= GETS_IN:
				doing = Doing.GLIDES
				_along = 0.0
				_speed = 0.0
				set_off.emit()
		Doing.GLIDES:
			_glide(delta)
		Doing.RESTS:
			_wait -= delta
			if _wait <= 0.0:
				doing = Doing.GLIDES
				_along = 0.0
	_rock(1.0)
	_carry(delta)
	_hold_the_paddle()

func _glide(delta: float) -> void:
	var left := _curve.get_baked_length() - _along
	var most := lerpf(0.22, FAST, smoothstep(0.0, COMES_IN, left))
	var least := minf(SLOW, most)
	_speed += (PULL if _deep else -DRAG * _speed) * delta
	if _speed < least:
		_speed = minf(least, _speed + 0.45 * delta)
	elif _speed > most:
		_speed = maxf(most, _speed - 0.7 * delta)
	_along += _speed * delta
	if left <= 0.03:
		_along = _curve.get_baked_length()
		_speed = 0.0
		doing = Doing.RESTS
		_wait = RESTS_FOR
		came_round.emit()
	var at := _curve.sample_baked(_along, true)
	var ahead := _curve.sample_baked(minf(_along + 0.8, _curve.get_baked_length()), true) - _curve.sample_baked(maxf(_along - 0.4, 0.0), true)
	var course := atan2(-ahead.x, -ahead.z)
	if left < COMES_IN:                                  # she turns as she drifts in, and lies as she lay
		course = _tied.basis.get_euler().y
	var was := _yaw
	var turn := wrapf(course - _yaw, -PI, PI)
	_yaw += clampf(turn, -1.0, 1.0) * TURNS * delta * (1.0 if left >= COMES_IN else 0.75)
	hull.position = Vector3(at.x, _tied.origin.y, at.z)
	if _camera != null and _camera._settle_tween == null:
		_camera._set_yaw(_camera.rotation.y + (_yaw - was) * VIEW_FOLLOWS)
	_bow_ring -= _speed * delta
	if _bow_ring <= 0.0:
		_bow_ring = 0.85
		_ring_at(hull.to_global(Vector3(0, 0, -1.75)), 0.8, 0.20)

func _rock(much: float) -> void:
	hull.rotation = Vector3(0.014 * sin(_clock * 0.9) * much, _yaw, 0.026 * sin(_clock * 1.23 + 0.6) * much)
	hull.position.y = _tied.origin.y + 0.014 * sin(_clock * 1.05)

## Whoever sits in it goes where it goes.
func _carry(delta: float) -> void:
	if _player == null or doing in [Doing.TIED, Doing.LEAVES]:
		return
	var there := hull.global_transform * Vector3(BOARD.x, FEET, BOARD.z)
	if _player.global_position.distance_to(_put_at) > 1.0:      # set down somewhere else
		return
	var share := smoothstep(0.0, 1.0, _wait / GETS_IN) if doing == Doing.BOARDS else 1.0
	_put_at = _from.lerp(there, share)
	_player.global_position = _put_at
	_player._facing_angle = _yaw
	_player.visual.rotation.y = lerp_angle(_player.visual.rotation.y, _yaw, 1.0 - exp(-7.0 * delta)) if doing == Doing.BOARDS else _yaw

func get_sitting_transform() -> Transform3D:
	if doing in [Doing.TIED, Doing.LEAVES]:
		return super()
	return Transform3D(Basis(Vector3.UP, _yaw), hull.global_transform * BOARD)

func get_tilt() -> float:
	return hull.rotation.x

# ------------------------------------------------------------------ the paddle
func _hold_the_paddle() -> void:
	if _skeleton == null or not is_instance_valid(_skeleton):
		_skeleton = _player.get_node(CHARACTER).find_child("Skeleton3D", true, false) as Skeleton3D
		_fingers.clear()
		for side: String in ["l", "r"]:
			_fingers[side] = [_skeleton.find_bone("middle_01_" + side), _skeleton.find_bone("middle_03_" + side)]
	if doing != Doing.GLIDES or _wait_for_hands():
		_let_it_lie()
		return
	var top := _fist("l")
	var low := _fist("r")
	var down := (low - top).normalized()
	var flat := _player.visual.global_basis.x            # the blade is flat against the way
	var side := (flat - down * flat.dot(down)).normalized()
	paddle.global_transform = Transform3D(Basis(side, -down, side.cross(-down)), top - down * 0.05)
	var tip := top + down * 1.45
	var under := tip.y < hull.global_position.y - 0.02
	if under and not _deep:
		_ring_at(Vector3(tip.x, 0, tip.z), 1.5, 0.42)
		_sound.pitch_scale = randf_range(0.88, 1.12)
		_sound.play()
	elif _deep and not under:
		_ring_at(Vector3(tip.x, 0, tip.z), 1.0, 0.26)
	_deep = under

## The clip has only just begun: the hands are not on it yet.
func _wait_for_hands() -> bool:
	return (_player.get_node(CHARACTER) as VillageCharacter)._carried < 0.98 or _fist("l").distance_to(_fist("r")) > 0.75

func _fist(side: String) -> Vector3:
	var a: Array = _fingers[side]
	return _skeleton.global_transform * ((_skeleton.get_bone_global_pose(a[0]).origin + _skeleton.get_bone_global_pose(a[1]).origin) * 0.5)

func _let_it_lie() -> void:
	_deep = false
	paddle.transform = _lies

# ------------------------------------------------------------------ ashore
func _go_ashore() -> void:
	var out := is_out()
	doing = Doing.LEAVES
	_let_it_lie()
	if out:
		await _veil.cover()
	var with_us := _player.global_position.distance_to(_put_at) < 1.0
	if out:
		_tie_up()
		if with_us:
			_player.place_at(get_seat_transform())
	elif with_us:
		var tween := create_tween()
		tween.tween_property(_player, "global_position", get_seat_transform().origin, STEPS_OUT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tween.finished
		_tie_up()
	else:
		_tie_up()
	_player.set_physics_process(true)
	if out:
		_veil.reveal()

func _tie_up() -> void:
	doing = Doing.TIED
	hull.transform = _tied
	_yaw = _tied.basis.get_euler().y
	_along = 0.0
	_speed = 0.0
	rope.visible = true
	_lapping.stop()

# ------------------------------------------------------------------ rings on the water
func _make_ring() -> MeshInstance3D:
	var tones := Gradient.new()
	tones.offsets = PackedFloat32Array([0.0, 0.62, 0.80, 0.90, 1.0])
	tones.colors = PackedColorArray([Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0)])
	var look := GradientTexture2D.new()
	look.gradient = tones
	look.fill = GradientTexture2D.FILL_RADIAL
	look.fill_from = Vector2(0.5, 0.5)
	look.fill_to = Vector2(1.0, 0.5)
	look.width = 64
	look.height = 64
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = look
	paint.albedo_color = Color(1, 1, 1, 0)
	var sheet := QuadMesh.new()
	sheet.orientation = PlaneMesh.FACE_Y
	sheet.size = Vector2.ONE * 2.0
	sheet.material = paint
	var ring := MeshInstance3D.new()
	ring.mesh = sheet
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.top_level = true
	ring.visible = false
	add_child(ring)
	return ring

func _ring_at(where: Vector3, wide: float, strong: float) -> void:
	var ring := _rings[_next_ring]
	_next_ring = (_next_ring + 1) % RINGS
	ring.global_position = Vector3(where.x, _tied.origin.y + 0.004 * _next_ring - 0.005, where.z)
	ring.set_meta(&"age", 0.0)
	ring.set_meta(&"wide", wide)
	ring.set_meta(&"strong", strong)
	ring.visible = true

func _age_the_rings(delta: float) -> void:
	for ring in _rings:
		if not ring.visible:
			continue
		var age := float(ring.get_meta(&"age")) + delta / RING_LASTS
		ring.set_meta(&"age", age)
		ring.visible = age < 1.0
		ring.scale = Vector3.ONE * lerpf(0.12, float(ring.get_meta(&"wide")), sqrt(minf(age, 1.0)))
		var light := 0.35 + 0.65 * clampf(sin((TimePreview.presented(WorldClock.get_fraction()) - 0.25) * TAU), 0.0, 1.0)      # nothing shines at night
		((ring.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color(light, light, light, float(ring.get_meta(&"strong")) * (1.0 - age))
