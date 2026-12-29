extends Node3D
class_name VillageLamps

## The lamps on the lake, on Lamp Night only (VillageCalendar). When the Keeper's story
## is over, everybody goes down to the washing steps, each with a small light in both
## palms; one after another they kneel and set a lamp on the water, and it goes out
## among the others. One's own goes between them. When all are far out, one more light
## is seen, on the other side, where nobody lives. It is never quite in the same place,
## and goes out when a boat comes near. Who it is, the village does not know. Neither is
## it told here.
##
## Then palms together, a last look, and everybody takes a light home with them: from
## the lake they go apart along the lanes, and before each door one stays burning
## (founder, 28 December 2026: they shall not be left standing there).

signal mine_was_set
signal other_light_seen
signal went_home(who: VillagePerson)

const FROM := 19.5
const LATEST := 21.6
## They stay this long after the other light has answered, or after one's own when it does not (s).
const STAY := 30.0
const MOST := 46
const EVERY := 0.9
## Room for those that are still carried in somebody's hand.
const CARRIED := 14
const WARM := Color(1.0, 0.51, 0.14)
const FAR := Color(1.0, 0.66, 0.34)
## The lake: its middle (x, z) and how far it reaches from there, a little inside the edge.
const LAKE := Vector4(52.0, 36.0, 31.4, 24.2)
## So long after one's own lamp the other light answers (s).
const ANSWERS_AFTER := 19.0
const GOES_OUT_WITHIN := 27.0
const FLAME := 0.17

@export var bowl: Mesh
## Where the people stand on the shore, by name: [place, way they look].
@export var stands: Dictionary = {}
@export var offer: VillageLampOffer
@export var glow: OmniLight3D
@export var water := 0.75
## The far shore, one place for each night.
@export var far_places: PackedVector3Array

var day: VillageDay
var player: VillagePlayer
var people: Array[VillagePerson] = []
## Is it such a night?
var festival := false
var _lamps: Array = []                                   # [start, way, age, seed]
var _bowls: MultiMeshInstance3D
var _flames: MultiMeshInstance3D
var _halos: MultiMeshInstance3D
var _paths: MultiMeshInstance3D
var _theirs := {}
var _let_go := {}
var _calls := false
var _over := false
var _owed := 0.0
var _mine_age := -1.0
var _far_light := 0.0
var _far_shown := false
## In Part One: a light over there that nobody else sees; and it is the story that says when it answers.
var shows_far := false
var answers := true
## It is waved to and fro.
var waves := 0.0
var _clock := 0.0
var _music: AudioStreamPlayer

func _ready() -> void:
	set_physics_process(false)                           # until the day lives

func live(of_day: VillageDay, of_player: VillagePlayer, folk: Array[VillagePerson]) -> void:
	day = of_day
	player = of_player
	people = folk
	_bowls = _add(VillageGlow.many(MOST + CARRIED, bowl, false))
	_flames = _add(VillageGlow.many(MOST + CARRIED, VillageGlow.flame(), true))
	_halos = _add(VillageGlow.many(MOST + CARRIED + 1, VillageGlow.air(1.0), true))
	_paths = _add(VillageGlow.many(MOST + 1, VillageGlow.path(), true))
	_music = AudioStreamPlayer.new()
	_music.stream = preload("res://assets/village/sounds/waters.ogg")
	_music.bus = BlockoutTuning.MUSIC
	_music.volume_db = -60.0
	add_child(_music)
	offer.attend(self, player)
	day.new_morning.connect(_on_new_morning)
	_begin_the_day()
	if day.has_done("lamp"):
		_mine_age = 999.0
		_over = true
	set_physics_process(true)

func _add(node: MultiMeshInstance3D) -> MultiMeshInstance3D:
	add_child(node)
	return node

func _begin_the_day() -> void:
	festival = VillageCalendar.is_lamp_night(day.number)

func _on_new_morning(_day: int) -> void:
	_lamps.clear()
	_theirs.clear()
	_let_go.clear()
	_calls = false
	_over = false
	_mine_age = -1.0
	_far_light = 0.0
	_far_shown = false
	shows_far = false
	answers = true
	waves = 0.0
	_music.stop()
	_begin_the_day()

func is_time() -> bool:
	return festival and VillageDay.hour() >= FROM

func can_set_mine() -> bool:
	return is_time() and _mine_age < 0.0

## One's own is on the water.
func mine_is_set() -> bool:
	return _mine_age >= 0.0

## One's own lamp is set and the light has answered: a light to take home.
func is_over() -> bool:
	return _over

func how_many() -> int:
	return _lamps.size()

func other_light() -> float:
	return _far_light

func _physics_process(delta: float) -> void:
	_clock += delta
	if not is_time() and _lamps.is_empty() and not _over and not shows_far and _far_light <= 0.0:
		_show(0, 0)
		return
	if not _calls and is_time():
		_calls = true
		if not _over:
			_everybody_comes()
	_people_set_theirs()
	_more_of_them(delta)
	_answer(delta)
	_drift(delta)

func _everybody_comes() -> void:
	var late := VillageDay.hour() > FROM + 0.25
	for p in people:
		if stands.has(String(p.name)):
			var where: Array = stands[String(p.name)]
			p.in_a_hurry = true
			p.carries_a_lamp = true
			if late:
				p.put_at(where[0], where[1])
			else:
				p.be_at(where[0], where[1])
	_music.play()
	create_tween().tween_property(_music, "volume_db", -11.0, 12.0)

func _people_set_theirs() -> void:
	var since := _mine_age - ANSWERS_AFTER if _far_shown else _mine_age
	if not _over and not VillageStory.on and (_mine_age > 0.0 and since > STAY or VillageDay.hour() > LATEST and _mine_age < 0.0 and _theirs.size() > 0 and player.global_position.distance_to(offer.global_position) > 30.0):
		_over = true
		_all_go_home()
	if _over:
		return
	for p in people:
		var called := String(p.name)
		if stands.has(called) and p.has_come() and not _theirs.has(called) and VillageFestival.flat(p.position, stands[called][0]) < 1.6:
			_theirs[called] = true
			_offers(p)

func _offers(p: VillagePerson) -> void:
	await get_tree().create_timer(randf_range(0.4, 3.0)).timeout
	if _over:
		return
	p.act(&"offer", 3.4)
	await get_tree().create_timer(1.75).timeout
	_let_go[String(p.name)] = true
	p.carries_a_lamp = false
	var where: Array = stands[String(p.name)]
	set_afloat((where[0] as Vector3) + (where[1] as Vector3).normalized() * 0.85)

## Palms together towards the water, and home, each in their own time, with a light.
func all_go_home() -> void:
	_over = true
	_all_go_home()

func _all_go_home() -> void:
	var i := 0
	for p in people:
		_goes_home(p, 0.6 + 1.7 * i + randf())
		i += 1

func _goes_home(p: VillagePerson, after: float) -> void:
	await get_tree().create_timer(after).timeout
	if not _over:
		return
	p.act(&"greet", 2.6)
	await get_tree().create_timer(2.7).timeout
	if not _over:
		return
	_let_go.erase(String(p.name))
	p.in_a_hurry = false
	p.carries_a_lamp = true
	p.go_home()
	went_home.emit(p)

## A lamp on the water: from here it finds its own way out.
func set_afloat(at: Vector3, away := Vector3(0.80, 0.0, 0.60)) -> void:
	if _lamps.size() >= MOST:
		return
	var out := away.rotated(Vector3.UP, randf_range(-0.62, 0.62))
	_lamps.append([Vector3(at.x, water, at.z), out * randf_range(9.0, 38.0), 0.0, randf()])

func set_mine(at: Vector3) -> void:
	set_afloat(at)
	_mine_age = 0.0
	mine_was_set.emit()

## From other steps and other houses along the shore: more than one had thought.
func _more_of_them(delta: float) -> void:
	if _over or _theirs.size() < 4 and _mine_age < 0.0:
		return
	_owed += delta
	if _owed > (EVERY if _mine_age >= 0.0 else EVERY * 3.0) and _lamps.size() < (MOST if _mine_age >= 0.0 else MOST / 2):
		_owed = 0.0
		var a := deg_to_rad(randf_range(146.0, 238.0))    # all along the near shore
		set_afloat(Vector3(LAKE.x + cos(a) * LAKE.z, water, LAKE.y + sin(a) * LAKE.w), Vector3(-cos(a), 0.0, -sin(a)))

## The light that is nobody's.
func _answer(delta: float) -> void:
	var before := _mine_age
	if _mine_age >= 0.0:
		_mine_age += delta
	var close := player.global_position.distance_to(to_global(far_place())) < GOES_OUT_WITHIN
	var burns := (_mine_age > ANSWERS_AFTER and answers or shows_far) and not close
	_far_light = move_toward(_far_light, 1.0 if burns else 0.0, delta * (0.22 if burns else 0.9))
	if (before <= ANSWERS_AFTER or VillageStory.on) and _mine_age > ANSWERS_AFTER and answers and _mine_age < 900.0 and not _far_shown:
		_far_shown = true
		other_light_seen.emit()

func far_place() -> Vector3:
	var a := far_places[(day.number - 1) % far_places.size()]
	var b := far_places[day.number % far_places.size()]
	return a.lerp(b, 0.10 + 0.10 * sin(_clock * 0.045)) + (b - a).normalized() * waves * sin(_clock * 2.6) + Vector3.UP * waves * 0.4 * absf(cos(_clock * 2.6))

func _show(afloat: int, held: int) -> void:
	_bowls.multimesh.visible_instance_count = afloat + held
	_flames.multimesh.visible_instance_count = afloat + held
	_halos.multimesh.visible_instance_count = afloat + 1 + held if afloat + held > 0 or _far_light > 0.0 else 0
	_paths.multimesh.visible_instance_count = afloat + 1 if afloat > 0 or _far_light > 0.0 else 0

func _drift(delta: float) -> void:
	var lens := get_viewport().get_camera_3d()
	var eye := to_local(lens.global_position) if lens != null else Vector3.ZERO
	var night := smoothstep(18.6, 19.9, VillageDay.hour())
	var near := 0.0
	for i in _lamps.size():
		var l: Array = _lamps[i]
		l[2] = float(l[2]) + delta
		var age := float(l[2])
		var r := float(l[3])
		var at := (l[0] as Vector3) + (l[1] as Vector3) * (1.0 - exp(-age / 30.0)) + Vector3(sin(age * 0.11 + r * 40.0), 0.0, cos(age * 0.09 + r * 70.0)) * (0.6 * minf(age / 12.0, 1.0))
		at.y = water + 0.010 * sin(age * 1.4 + r * 20.0)
		var tip := 0.05 * sin(age * 1.1 + r * 9.0)
		var burns := smoothstep(0.0, 0.8, age)
		_bowls.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r * TAU + age * 0.05).rotated(Vector3.RIGHT, tip), at))
		_flames.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * FLAME * (0.85 + 0.25 * r)), at + Vector3(0, 0.045, 0)))
		_flames.multimesh.set_instance_color(i, Color(r, 0, 0, burns))
		_light(i, at, eye, burns * _breath(r) * (0.45 + 0.55 * night), WARM)
		near += clampf(1.0 - Vector2(at.x - glow.position.x, at.z - glow.position.z).length() / 9.0, 0.0, 1.0)
	var n := _lamps.size()
	_light(n, far_place(), eye, _far_light * (0.85 + 0.15 * sin(_clock * 2.3) * sin(_clock * 0.7)), FAR)
	_show(n, _in_their_hands(n, night))
	glow.light_energy = lerpf(glow.light_energy, minf(near, 5.0) * 0.15 * night, 1.0 - exp(-1.2 * delta))

## A flame is never quite still.
func _breath(r: float) -> float:
	return 0.90 + 0.07 * sin(_clock * (3.1 + 2.0 * r) + r * 60.0) + 0.05 * sin(_clock * 7.3 + r * 9.0)

func _light(i: int, at: Vector3, eye: Vector3, much: float, colour: Color) -> void:
	var is_far := i == _lamps.size()
	var up := Vector3(0, 0.11 if not is_far else 0.0, 0)
	_halos.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.78 if not is_far else 2.1)), at + up))
	_halos.multimesh.set_instance_color(i, Color(colour.r, colour.g, colour.b, much * (0.42 if not is_far else 0.85)))
	var way := Vector3(eye.x - at.x, 0.0, eye.z - at.z)
	var far := maxf(way.length(), 0.01)
	way /= far
	var long := clampf(far * 0.16, 0.7, 6.0) * (1.0 if not is_far else 2.2)
	var wide := maxf(0.20, far * 0.011) * (1.0 if not is_far else 1.3)
	var foot := Vector3(at.x, water + 0.012, at.z) + way * (long * 0.5 + 0.05 if not is_far else 4.0 + long * 0.5)
	_paths.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP.cross(way) * wide, Vector3.UP, way * long), foot))
	_paths.multimesh.set_instance_color(i, Color(colour.r, colour.g * 0.86, colour.b * 0.7, much * (0.55 if not is_far else 0.8)))

## Everybody goes with a small light in both palms; from far off it is only the lights
## that are seen, one behind the other: down to the water, and later home.
func _in_their_hands(n: int, night: float) -> int:
	var held := 0
	for p in people:
		if held >= CARRIED or not p.carries_a_lamp or p.is_sitting() or not p.visible:
			continue
		var at := to_local(p.palms())
		var r := fposmod(String(p.name).hash() * 0.00137, 1.0)
		_bowls.multimesh.set_instance_transform(n + held, Transform3D(Basis().scaled(Vector3.ONE * 0.62), at))
		_flames.multimesh.set_instance_transform(n + held, Transform3D(Basis().scaled(Vector3.ONE * FLAME * 0.8), at + Vector3.UP * 0.026))
		_flames.multimesh.set_instance_color(n + held, Color(r, 0, 0, 1.0))
		_halos.multimesh.set_instance_transform(n + 1 + held, Transform3D(Basis().scaled(Vector3.ONE * 0.85), at + Vector3.UP * 0.09))
		_halos.multimesh.set_instance_color(n + 1 + held, Color(WARM.r, WARM.g, WARM.b, _breath(r) * (0.35 + 0.55 * night) * 0.5))
		held += 1
	return held
