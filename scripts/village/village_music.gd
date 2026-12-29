extends Node
class_name VillageMusic

## The story's music: one piece at a time, and one goes softly over into the next. All of it
## grows out of one old song, the one Ravi hums in his field (VillageRiceWork.SONG).

const PIECES := {
	"theme": [preload("res://assets/village/sounds/theme.ogg"), -9.0], "tale": [preload("res://assets/village/sounds/tale.ogg"), -8.0],
	"run": [preload("res://assets/village/sounds/run.ogg"), -9.0], "quiet": [preload("res://assets/village/sounds/quiet.ogg"), -12.0],
	"warm": [preload("res://assets/village/sounds/warm.ogg"), -13.0], "lamps": [preload("res://assets/village/sounds/lamps.ogg"), -7.0]}

var now := ""
var _players: Array[AudioStreamPlayer] = []
var _which := 0
var _tweens: Array[Tween] = [null, null]

func _ready() -> void:
	name = "Music"
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = BlockoutTuning.MUSIC
		p.volume_db = -60.0
		add_child(p)
		_players.append(p)

func play(piece: String, seconds := 2.5) -> void:
	if piece == now:
		return
	now = piece
	_fade(_which, -60.0, seconds)
	if piece == "":
		return
	_which = 1 - _which
	var p := _players[_which]
	p.stream = PIECES[piece][0]
	p.volume_db = -40.0
	p.play()
	_fade(_which, PIECES[piece][1], seconds)

func _fade(i: int, to: float, seconds: float) -> void:
	if _tweens[i] != null:
		_tweens[i].kill()
	var p := _players[i]
	_tweens[i] = create_tween()
	_tweens[i].tween_property(p, "volume_db", to, maxf(seconds, 0.05)).set_trans(Tween.TRANS_SINE)
	if to <= -60.0:
		_tweens[i].tween_callback(p.stop)
