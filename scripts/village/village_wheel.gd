extends VillageSeat
class_name VillageWheel

## Kumar's wheel, before his shed (founder, 27 December 2026). One sits down on the
## ground at it, the wheel begins to turn with a lump of clay on it, and the screen
## becomes the clay (VillagePottery). Here is only what is there: the wheel, the
## clay, the light of the kiln. Getting up, a lump is ready for the next one.

@export var wheel: Node3D
@export var clay: MeshInstance3D
@export var glow: OmniLight3D
## What is seen of it all, while one works: this near, from the other side.
@export var lens: Marker3D
@export var hum: AudioStream

const FAST := 7.5
var turning := false
var _pace := 0.0
var _sound: AudioStreamPlayer3D

func _ready() -> void:
	super()
	clay.mesh = VillagePot.shape(VillagePot.lump(), 0.0)
	clay.material_override = VillagePot.paint(true)
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = hum
	_sound.volume_db = -60.0
	_sound.unit_size = 3.0
	_sound.max_distance = 12.0
	_sound.bus = BlockoutTuning.THINGS
	add_child(_sound)
	set_physics_process(false)

func _get_interaction_verbs() -> Array[Verb]:
	var none: Array[Verb] = []
	return none if VillageStory.forbids("pot") else super()

func set_occupied(on: bool) -> void:
	super(on)
	turn(on)

func turn(on: bool) -> void:
	turning = on
	set_physics_process(true)
	if on and not _sound.playing:
		_sound.play()

func _physics_process(delta: float) -> void:
	_pace = move_toward(_pace, FAST if turning else 0.0, delta * (3.2 if turning else 2.4))
	wheel.rotation.y = fmod(wheel.rotation.y + _pace * delta, TAU)
	_sound.volume_db = linear_to_db(maxf(_pace / FAST, 0.001)) - 17.0
	_sound.pitch_scale = 0.55 + 0.45 * _pace / FAST
	if _pace <= 0.0 and not turning:
		_sound.stop()
		set_physics_process(false)
