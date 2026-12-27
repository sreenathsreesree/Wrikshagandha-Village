extends Node
class_name VillageSound

## What the village sounds like: a breeze with birds by day, crickets by
## night, easing from one to the other with the light. Footsteps go through
## the game's own hook (AmbientAudioManager.footstep_sound), and sitting down
## brings the birds (or crickets) closer through its rest hook; both are set only
## while the player is here. The mute button shown while seated quiets all of it. All of it is original, made by tools/art/village/make_sounds.py.

@export var day: AudioStream
@export var night: AudioStream
@export var steps: Array[AudioStream] = []
@export var day_db: float = -11.0
@export var night_db: float = -13.0
## A sound with its own place (the pond), quieted with the rest.
@export var placed: AudioStreamPlayer3D

const SILENT := -60.0
## How much farther away the outdoors sounds from inside the house (dB).
const INDOORS_DB := -9.0
const EASE := 0.6

var _day_player: AudioStreamPlayer
var _night_player: AudioStreamPlayer
var _daylight := 1.0
var _heard := 0.0
var _step_stream: AudioStreamRandomizer
var _player: Player
var _placed_db := 0.0
var _loud := 1.0
## 0 out of doors, 1 inside the house.
var indoors := 0.0

func _ready() -> void:
	_day_player = _loop(day)
	_night_player = _loop(night)
	if placed != null:
		_placed_db = placed.volume_db
	_step_stream = AudioStreamRandomizer.new()
	_step_stream.random_pitch = 1.12
	_step_stream.random_volume_offset_db = 2.0
	for s in steps:
		_step_stream.add_stream(-1, s)

func _enter_tree() -> void:
	_heard = 0.0
	if _day_player != null:
		_day_player.play()
		_night_player.play()
	_set_hooks.call_deferred(true)

func _exit_tree() -> void:
	_set_hooks(false)

func listen(player: Player) -> void:
	_player = player

func _set_hooks(here: bool) -> void:
	AmbientAudioManager.rest_ambience = _resting_stream() if here else null
	if not steps.is_empty():
		AmbientAudioManager.footstep_sound = _step_stream if here else null

func _resting_stream() -> AudioStream:
	return day if _daylight > 0.5 else night

func _loop(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = SILENT
	add_child(p)
	p.play()
	return p

## Hears the day clock: 0..1.
func apply_time(fraction: float) -> void:
	var hour := fraction * 24.0
	_daylight = smoothstep(5.2, 6.4, hour) * (1.0 - smoothstep(18.2, 19.6, hour))
	if is_inside_tree():
		AmbientAudioManager.rest_ambience = _resting_stream()

func _process(delta: float) -> void:
	_heard = move_toward(_heard, 1.0, delta * EASE)
	var muted := AmbientAudioManager.is_rest_ambience_muted() and _player != null and _player.get_animation_state() == Player.AnimState.SEATED
	_loud = move_toward(_loud, 0.0 if muted else 1.0, delta * EASE)
	var farther := INDOORS_DB * indoors
	_mix(_day_player, _daylight * _heard * _loud, day_db + farther, delta)
	_mix(_night_player, (1.0 - _daylight) * _heard * _loud, night_db + farther, delta)
	if placed != null:
		_mix(placed, _loud, _placed_db + farther, delta)

## p is an AudioStreamPlayer or an AudioStreamPlayer3D.
func _mix(p: Node, amount: float, full_db: float, delta: float) -> void:
	var goal := linear_to_db(maxf(amount, 0.001)) + full_db
	p.set(&"volume_db", lerpf(p.get(&"volume_db"), maxf(goal, SILENT), 1.0 - exp(-3.0 * delta)))
