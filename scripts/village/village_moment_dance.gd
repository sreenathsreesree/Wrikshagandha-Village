extends VillageMoment
class_name VillageMomentDance

## The ring round the pattern: a drum, clapping, and one place kept free. Whoever steps
## in is carried along; a touch is a clap, and one that falls on the beat sends flowers
## up. There is no wrong one.

const BEAT := 0.6
const BAR := 2.4
## In the clip the hands meet here, and then every other beat (s).
const CLAPS_AT := 0.172
const SWAYS := 0.36
const LASTS := 92.0
const JOIN := "There is a place next to me! Come in, nobody counts the steps!"
const WHAT_A_DAY := "My feet are finished. My feet want more."

var ring: VillageDanceRing
var work: VillageDanceWork
var _music: AudioStreamPlayer3D
var _clock := 0.0
var _since := 0.0
var _dances := false
var _asked := false
var _petals: CPUParticles3D

func setup() -> void:
	id = "dance"
	hours = Vector2(18.31, 18.88)
	patience = 70.0
	called = "The ring dance"
	ring = festival.area.get_node("Seats/DanceRing") as VillageDanceRing
	place = ring.middle
	ring.player = festival.player
	ring.spot = func() -> Vector3: return _spot(0.0)
	ring.is_ready = func() -> bool: return is_on() and _dances and not ring.is_occupied()
	_music = AudioStreamPlayer3D.new()
	_music.stream = preload("res://assets/village/sounds/dance.ogg")
	_music.unit_size = 14.0
	_music.max_distance = 90.0
	_music.bus = BlockoutTuning.MUSIC
	festival.area.add_child(_music)
	_music.position = place + Vector3.UP * 1.5
	_petals = make_petals()
	festival.area.add_child(_petals)
	work = VillageDanceWork.new()
	work.ring = ring
	work.moment = self
	work.player = festival.player
	work.hud = festival.today.shell.hud
	add_child(work)
	work.setup()
	set_process(false)

## One petal: pointed at both ends, a little bent.
static func _petal(long: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := [Vector3(0, -0.5, 0), Vector3(0.32, -0.05, 0.10), Vector3(0.24, 0.30, 0.10), Vector3(0, 0.5, 0), Vector3(-0.24, 0.30, 0.10), Vector3(-0.32, -0.05, 0.10)]
	for i in range(1, 5):
		for v: Vector3 in [e[0], e[i], e[i + 1]]:
			tool.set_color(Color.WHITE)
			tool.add_vertex(v * long)
	return tool.commit()

## Marigold petals, thrown up once.
static func make_petals() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 26
	p.lifetime = 2.6
	p.explosiveness = 0.92
	var leaf := _petal(0.085)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leaf.surface_set_material(0, paint)
	p.mesh = leaf
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3.UP
	p.spread = 34.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.1
	p.gravity = Vector3(0.3, -2.6, 0.2)
	p.damping_min = 0.8
	p.damping_max = 1.6
	p.particle_flag_rotate_y = true
	p.angular_velocity_min = -220.0
	p.angular_velocity_max = 220.0
	p.angle_max = 360.0
	var tones := Gradient.new()
	tones.offsets = PackedFloat32Array([0.0, 0.4, 0.75, 1.0])
	tones.colors = PackedColorArray([Color("f6ab34"), Color("ffcf4a"), Color("fbf3e2"), Color("e8662c")])
	p.color_initial_ramp = tones
	return p

func _flame() -> VillageMomentFlame:
	return festival.moment("flame") as VillageMomentFlame

func _sway() -> float:
	return SWAYS * sin(TAU * _clock / (BAR * 8.0))

## Place `k` of the ring just now; 0 is one's own.
func _spot(k: float) -> Vector3:
	return VillageMomentFlame.slot(place, k + _sway() * VillageMomentFlame.SLOTS / TAU)

## The first lamp may still be burning its way round: they begin when that is done.
func look(now: float, seconds: float) -> void:
	if state == State.NOT_YET and _flame().is_on():
		return
	super(now, seconds)

func _call() -> void:
	_since = 0.0
	_clock = 0.0
	_dances = false
	_asked = false
	_gather()

func _gather() -> void:
	var all := VillageMomentFlame.ROUND
	for i in all.size():
		var p := festival.person(all[i])
		if not p.taken and not festival.is_with_one(p):
			bring(p, VillageMomentFlame.slot(place, i + 1.0), place - VillageMomentFlame.slot(place, i + 1.0))

func _those_here() -> Array[VillagePerson]:
	var here: Array[VillagePerson] = []
	for i in VillageMomentFlame.ROUND.size():
		var p := festival.person(VillageMomentFlame.ROUND[i])
		if p.taken and (p.led or p.has_come() and VillageFestival.flat(p.position, VillageMomentFlame.slot(place, i + 1.0)) < 0.8):
			here.append(p)
	return here

func _while_calling(seconds: float) -> void:
	_since += seconds
	_gather()
	if not _dances and _since > 2.0 and _those_here().size() >= 7:
		_start()
	if _dances:
		_everybody_in()
		if not _asked and one_is_near(13.0) and not festival.is_busy() and _since > 6.0:
			_asked = true
			festival.says(festival.person("Anu"), "Anu", JOIN)

func _start() -> void:
	_dances = true
	_clock = 0.0
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", -3.0, 1.6)
	set_process(true)

func _everybody_in() -> void:
	for p in _those_here():
		if not p.led and _music.playing:
			p.in_a_hurry = false
			p.stands_as = &"dance"
			p.lead(true)

func _process(delta: float) -> void:
	_clock += delta
	if _music.playing:                                   # what is heard leads
		var heard := _music.get_playback_position()
		var apart := wrapf(heard - fmod(_clock, _music.stream.get_length()), -_music.stream.get_length() * 0.5, _music.stream.get_length() * 0.5)
		_clock += apart * minf(1.0, 3.0 * delta)
	for i in VillageMomentFlame.ROUND.size():
		var p := festival.person(VillageMomentFlame.ROUND[i])
		if p.led:
			var at := _spot(i + 1.0)
			p.step_to(at, place - at)
			p.keep_time(_clock + CLAPS_AT)
	if not ring.is_occupied():
		ring.position = _spot(0.0)

## How far from a beat this moment is (s).
func off_the_beat() -> float:
	return absf(wrapf(_clock, -BEAT * 0.5, BEAT * 0.5))

func throw_petals(at: Vector3) -> void:
	_petals.global_position = at
	_petals.restart()
	_petals.emitting = true

func has_one() -> bool:
	return work.is_open()

func _go_on(seconds: float) -> void:
	_since += seconds
	_everybody_in()
	if _since > LASTS:
		festival.day.did(id)
		_music.volume_db = -3.0
		_it_ends(true)

func _begin() -> void:
	_since = minf(_since, LASTS - 48.0)                  # whoever comes late still has some of it

func _it_ends(with_one: bool) -> void:
	var out := create_tween()
	out.tween_property(_music, "volume_db", -50.0, 2.6)
	out.tween_callback(_music.stop)
	end(with_one)
	_dances = false
	festival.day.glide_to(VillagePerson.sits_from + 0.01, 9.0)      # straight to their places round the tree
	await wait(1.4)
	set_process(false)
	for p in _those_here():
		p.lead(false)
		p.stands_as = &""
		p.act(&"cheer", 1.7)
	if ring.is_occupied():
		festival.player.stand()
	await wait(0.9)
	festival.says(festival.person("Villager5"), "Granny", WHAT_A_DAY)
	await wait(1.6)
	for n: String in VillageMomentFlame.ROUND:
		let_go(festival.person(n))

func _without_one() -> void:
	_it_ends(false)

func _tidy() -> void:
	if _music == null:
		return
	_music.stop()
	_dances = false
	set_process(false)
	for n: String in VillageMomentFlame.ROUND:
		var p := festival.person(n)
		p.lead(false)
		if p.stands_as == &"dance":
			p.stands_as = &""
