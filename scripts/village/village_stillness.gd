extends Node
class_name VillageStillness

## Sitting on the ground before the great tree: after a breath the village grows
## quieter, a tanpura and a bamboo flute begin, far off and slow, and they go on
## for as long as one stays. A few words the first time in a while, then nothing.
## Standing up, the music fades and the village comes back.

signal was_still

const MUSIC_DB := -9.0
const BEGINS_AFTER := 1.6
const COMES_IN := 6.0
const GOES := 3.5
## Still for this long, it is remembered in the journal (s).
const REMEMBERED_AFTER := 25.0
## For another place (the boat): its own music, words, and name in the notes.
var music: AudioStream = preload("res://assets/village/sounds/stillness.ogg")
var note := "still"
var words := ["Let your shoulders come down.", "Breathe in with the leaves. And out.", "There is nothing to do here. Stay as long as you like."]
const WORDS_FROM := 5.0
const WORDS_APART := 9.0

var player: Player
var is_seat: Callable
var say: Callable
var _music: AudioStreamPlayer
var _tween: Tween
var _still := -1.0
var _said := 0
var _told := false

func setup() -> void:
	name = note.capitalize()
	_music = AudioStreamPlayer.new()
	_music.stream = music
	_music.bus = BlockoutTuning.MUSIC
	_music.volume_db = -60.0
	add_child(_music)
	var clock := Timer.new()
	clock.wait_time = 0.2
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)

func is_still() -> bool:
	return _still >= 0.0

func _look() -> void:
	var now := player.get_animation_state() == Player.AnimState.SEATED and bool(is_seat.call())
	if now and _still < 0.0:
		_still = 0.0
		_said = 0
		_told = false
	elif not now and _still >= 0.0:
		_still = -1.0
		_fade(-60.0, GOES)
	if _still < 0.0:
		return
	var before := _still
	_still += 0.2
	if before < BEGINS_AFTER and _still >= BEGINS_AFTER:
		if not _music.playing:
			_music.play()
		_fade(MUSIC_DB, COMES_IN)
	if _said < words.size() and _still >= WORDS_FROM + WORDS_APART * _said:
		if VillageNotes.turn(note) < 3:               # those who come often need no words
			say.call(words[_said])
		_said += 1
	if not _told and _still >= REMEMBERED_AFTER:
		_told = true
		VillageNotes.take_turn(note)
		was_still.emit()

func _fade(db: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_music, "volume_db", db, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if db > -60.0 else Tween.EASE_IN)
	if db <= -60.0:
		_tween.tween_callback(_music.stop)
