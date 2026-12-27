extends Interactable
class_name VillageWellUse

## Drawing water at the well: the brass pot goes down on its rope, the wooden
## wheel turns, a splash far below, and it comes back up full. A small thing to
## do with one's hands; it gives no item and counts nothing.

const TOP := 1.10
const BOTTOM := -0.05
const DOWN_SECONDS := 2.2
const UP_SECONDS := 3.0
const WHEEL_RADIUS := 0.13

@onready var _pot: Node3D = $Pot
@onready var _wheel: Node3D = $Wheel
@onready var _rope: MeshInstance3D = $Rope
@onready var _splash: AudioStreamPlayer3D = $Splash
@onready var _creak: AudioStreamPlayer3D = $Creak
@onready var _drops: CPUParticles3D = $Pot/Drops

var _busy := false

func _ready() -> void:
	remove_on_harvest = false
	_set_height(TOP)

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if not _busy:
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _busy:
		return false
	_busy = true
	_creak.play()
	var tween := create_tween()
	tween.tween_method(_set_height, TOP, BOTTOM, DOWN_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(_splash.play)
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void:
		_drops.emitting = true
		_creak.play())
	tween.tween_method(_set_height, BOTTOM, TOP, UP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		_drops.emitting = false
		_busy = false)
	await tween.finished
	return true

## The pot's height, the rope above it, and the wheel it runs over.
func _set_height(height: float) -> void:
	_pot.position.y = height
	_wheel.rotation.x = (TOP - height) / WHEEL_RADIUS
	var top := _wheel.position.y
	_rope.position.y = (top + height) * 0.5
	_rope.scale.y = maxf(top - height, 0.01)
