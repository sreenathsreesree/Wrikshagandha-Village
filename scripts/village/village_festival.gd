extends Node
class_name VillageFestival

## The day's director. On Lamp Night (VillageCalendar) a whole day leads to the lake: the
## crier goes round, a cow is dressed, everybody eats together under the great tree, the
## children want to be looked for, kites are up, the first lamp is lit, they dance, they
## listen, they go down to the water. On other days one or two of these take place.
##
## Nobody can miss a day by walking about in it: people come to where one is and say
## what is going on; the round map shows it with a small flower; the larger moments wait,
## and the light waits with them; what one does not come to is kept for one, or comes
## again another day.

const ORDER := ["cows", "meal", "seek", "kite", "flame", "dance", "lake"]

var today: VillageToday
var area: BlockoutArea
var day: VillageDay
var player: VillagePlayer
var finery: VillageFinery
var crier: VillageCrier
var small: VillageSmallMoments
var moments: Array[VillageMoment] = []
var square := Vector3.ZERO
var is_lamp_night := false
var _people := {}

func setup(of_today: VillageToday) -> void:
	name = "Festival"
	today = of_today
	area = today.area
	day = today.day
	player = today.player
	square = (area.get_node("Square") as Node3D).position
	for p: Node in area.get_node("Life").get_children():
		if p is VillagePerson:
			_people[String(p.name)] = p
	finery = area.get_node("Festival") as VillageFinery
	finery.live(player)
	crier = VillageCrier.new()
	crier.festival = self
	crier.person = person("Villager3")
	add_child(crier)
	crier.setup()
	for m: VillageMoment in [VillageMomentCows.new(), VillageMomentMeal.new(), VillageMomentSeek.new(), VillageMomentKite.new(), VillageMomentFlame.new(), VillageMomentDance.new(), VillageMomentLake.new()]:
		m.festival = self
		add_child(m)
		m.setup()
		moments.append(m)
	small = VillageSmallMoments.new()
	small.festival = self
	add_child(small)
	begin_the_day()
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_look_round.bind(0.5))
	add_child(clock)

func begin_the_day() -> void:
	is_lamp_night = VillageCalendar.is_lamp_night(day.number)
	VillagePerson.sits_from = 18.92 if VillageCalendar.holds(day.number, "dance") else 16.9
	finery.dress(is_lamp_night)
	for m in moments:
		m.new_day()
	crier.new_day()
	small.new_day()

func moment(id: String) -> VillageMoment:
	for m in moments:
		if m.id == id:
			return m
	return null

func person(called: String) -> VillagePerson:
	return _people.get(called) as VillagePerson

func people() -> Array:
	return _people.values()

## At work beside one just now (VillageFriend): nobody calls them away.
func is_with_one(p: VillagePerson) -> bool:
	return today.friends.any(func(f: VillageFriend) -> bool: return f.person == p and (f.with_me or f._speaking))

func says(p: VillagePerson, who: String, words: String) -> float:
	today.say.call(words, who)
	return p.says(words)

func hears(words: String, who := "") -> void:
	today.say.call(words, who)

func _look_round(seconds: float) -> void:
	var now := VillageDay.hour()
	for m in moments:
		if m.state != VillageMoment.State.NOT_YET or VillageCalendar.holds(day.number, m.id):
			m.look(now, seconds)
	if is_lamp_night and not VillageStory.on or crier.is_out():
		crier.look(now, seconds)
	small.look(now, seconds)

## Shall the light wait for what is going on?
func holds_time() -> bool:
	var now := VillageDay.hour()
	return moments.any(func(m: VillageMoment) -> bool: return m.holds_time(now))

## Is one in the middle of something, so that nobody should come up just now?
func is_busy() -> bool:
	return player.get_animation_state() == Player.AnimState.SEATED or today.is_open() or today.is_talking() or moments.any(func(m: VillageMoment) -> bool: return m.has_one()) or player._movement_locked or small != null and small.has_one()

## Whatever is done with the hands or feet in them (VillageCloseWork).
func works() -> Array:
	return moments.filter(func(m: VillageMoment) -> bool: return m.get("work") != null).map(func(m: VillageMoment) -> VillageCloseWork: return m.get("work"))

## What is going on just now, for the map: [what it is called, where].
func what_is_on() -> Array:
	var all := []
	for m in moments:
		if m.is_on() and m.called != "":
			all.append([m.called, m.place])
	var here := small.what_is_on()
	if not here.is_empty():
		all.push_front(here)
	if today.lamps.can_set_mine():
		all.append(["Lamps on the lake", area.to_local(today.lamps.offer.global_position)])
	return all

## A place to walk to, about so far from one and not before one's eyes; INF if there is none.
func out_of_sight(far: float) -> Vector3:
	var map := area.get_world_3d().navigation_map
	var one := player.global_position
	var lens := get_viewport().get_camera_3d()
	var back := lens.global_basis.z if lens != null else Vector3.BACK
	back.y = 0.0
	back = back.normalized()
	for turn: float in [0.0, 0.6, -0.6, 1.1, -1.1, 1.6, -1.6]:
		for share: float in [1.0, 0.75]:
			var at := NavigationServer3D.map_get_closest_point(map, one + back.rotated(Vector3.UP, turn) * far * share)
			if flat(at, one) < 9.0 or absf(at.y - one.y) > 5.0:
				continue
			var way := NavigationServer3D.map_get_path(map, at, one, true)
			var long := 0.0
			for i in way.size() - 1:
				long += way[i].distance_to(way[i + 1])
			if way.size() > 1 and long < far * 2.2 and way[-1].distance_to(one) < 2.5:
				return area.to_local(at)
	return Vector3.INF

static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
