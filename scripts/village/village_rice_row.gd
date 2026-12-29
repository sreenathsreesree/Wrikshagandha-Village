extends VillageSeat
class_name VillageRiceRow

## A row of rice in Ravi's field, planted by hand, stepping backwards through the mud
## (founder's plan, 27 December 2026). Each seedling plays the next note of a song and
## Ravi, one row over, hums it back. The rows stay: they grow a little every day of
## the village and turn gold after some. What a finger does is VillageRiceWork's.

const MANY := 12
const STEP := 0.40
const NOTES := "rice_rows"
const ROWS := 4
const GROWS := [1.0, 1.15, 1.32, 1.48, 1.58, 1.62]
const GREEN := Color(0.58, 0.95, 0.30)
const GOLD := Color(1.0, 0.80, 0.34)
## How deep one stands, below the water (m).
const DEEP := 0.20

@export var seedlings: MultiMeshInstance3D
## Where the first seedling goes, and the way the row runs (in the area).
@export var from := Vector3.ZERO
@export var along := Vector3.RIGHT
@export var beside := Vector3.BACK
@export var splash: AudioStream

var day: VillageDay
var player: VillagePlayer
var veil: TransitionFade
var _at := 0.0
var _goes_to := 0.0
var _in := false
var _enters := 0.0
var _from := Vector3.ZERO
var _put := Vector3.ZERO
var _rows: Array = []
var _now := 0

func _ready() -> void:
	super()
	carries = true
	on_the_ground = true

func live(of_day: VillageDay, of_player: VillagePlayer, of_veil: TransitionFade) -> void:
	day = of_day
	player = of_player
	veil = of_veil
	_rows = (VillageNotes.kept(NOTES).get("all", []) as Array).filter(func(d: Variant) -> bool: return d is int)
	day.new_morning.connect(_on_new_morning)
	draw_all()

func _on_new_morning(_day: int) -> void:
	draw_all()

func _get_interaction_verbs() -> Array[Verb]:
	var none: Array[Verb] = []
	return super() if day != null and not day.has_done("rice") and VillageDay.hour() < 18.0 and not VillageStory.forbids("rice") else none

## Which strip of the field is planted today: each day the next one.
func strip() -> int:
	return _rows.size() % ROWS

func place_of(k: float, row: int, ravis: bool) -> Vector3:
	return from + along * (STEP * k) + beside * (row * 1.35 + (0.85 if ravis else 0.0))

func set_occupied(on: bool) -> void:
	super(on)
	if on and player != null:
		_in = true
		_enters = 0.0
		_at = 0.0
		_goes_to = 0.0
		_now = 0
		_from = player.global_position
		_put = _from
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
	elif not on and _in:
		_go_out()

func _physics_process(delta: float) -> void:
	if not _in or player.global_position.distance_to(_put) > 1.0:
		return
	_enters += delta / 1.6
	_at = move_toward(_at, _goes_to, delta * 1.5)
	var here := spot()
	_put = _from.lerp(here, smoothstep(0.0, 1.0, _enters)) if _enters < 1.0 else here
	player.global_position = _put
	var way := -along
	player._facing_angle = atan2(-way.x, -way.z)
	player.visual.rotation.y = lerp_angle(player.visual.rotation.y, player._facing_angle, 1.0 - exp(-7.0 * delta))

## Where the feet are: a step behind the seedling that is next, going backwards.
func spot() -> Vector3:
	return get_parent_node_3d().to_global(place_of(_at + 1.0, strip(), false)) - Vector3(0, DEEP, 0)

func get_sitting_transform() -> Transform3D:
	return Transform3D(player.visual.global_basis, player.global_position) if _in else super()

## A seedling stands; one step back for the next.
func plant(k: int) -> void:
	_now = k + 1
	draw_all()

func step_back() -> void:
	_goes_to = float(_now)

func is_full() -> bool:
	return _now >= MANY

func keep() -> void:
	_rows.append(day.number)
	if _rows.size() > ROWS * 3:
		_rows = _rows.slice(_rows.size() - ROWS * 2)
	VillageNotes.keep(NOTES, {"all": _rows})
	_now = 0
	draw_all()

func _go_out() -> void:
	_in = false
	var with_us := player.global_position.distance_to(_put) < 1.0
	await veil.cover()
	if with_us and player.global_position.distance_to(_put) < 1.0:
		player.place_at(get_seat_transform())
	player.set_physics_process(true)
	_now = 0
	draw_all()
	veil.reveal()

## Every row there is: planted on which day, so high and so golden by now.
func draw_all() -> void:
	var mm := seedlings.multimesh
	var n := 0
	var first := maxi(0, _rows.size() - ROWS)
	for i in range(first, _rows.size()):
		var age := clampi(day.number - int(_rows[i]), 0, 99)
		for k in MANY:
			for ravis: bool in [false, true]:
				n = _plant_one(mm, n, k, i % ROWS, ravis, GROWS[mini(age, GROWS.size() - 1)], GREEN.lerp(GOLD, clampf((age - 3) / 3.0, 0.0, 1.0)))
	for k in _now:
		for ravis: bool in [false, true]:
			n = _plant_one(mm, n, k, strip(), ravis, GROWS[0], GREEN)
	mm.visible_instance_count = n

func _plant_one(mm: MultiMesh, n: int, k: int, row: int, ravis: bool, tall: float, colour: Color) -> int:
	if n >= mm.instance_count:
		return n
	var r := fposmod(sin(k * 12.9 + row * 78.2 + (5.0 if ravis else 0.0)) * 437.5, 1.0)
	mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, r * TAU).scaled(Vector3.ONE * tall * (0.9 + 0.2 * r)), place_of(k, row, ravis) + Vector3(0.05 * (r - 0.5), -0.10, 0.05 * (r - 0.5))))
	mm.set_instance_color(n, colour)
	return n + 1
