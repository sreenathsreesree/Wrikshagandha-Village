extends AudioStreamPlayer3D
class_name VillageVoice

## A person's own voice: says a line if there is a recording of exactly those
## words (assets/village/voices/<who>/, named by the words themselves, made by
## tools/art/village/voices; real people's recordings can take their place under
## the same names). Without one the line stays silent and is only read.

const PLACE := "res://assets/village/voices/%s/%s.ogg"
const BUS := &"Voices"

var who := ""
var _fade: Tween

static func of(person: String, height: float) -> VillageVoice:
	var v := VillageVoice.new()
	v.name = "Voice"
	v.who = person
	v.position.y = height
	v.bus = BUS
	v.unit_size = 6.0
	v.max_distance = 30.0
	v.volume_db = 3.0
	v.attenuation_filter_cutoff_hz = 20500.0
	return v

## Says it, instead of whatever was being said; how long it takes (s), 0 if there is no recording.
func say(words: String) -> float:
	var file := PLACE % [who, words.md5_text().left(12)]
	if not ResourceLoader.exists(file):
		hush()
		return 0.0
	if _fade != null:
		_fade.kill()
	volume_db = 3.0
	stream = load(file)
	play()
	return stream.get_length()

## Stops softly.
func hush() -> void:
	if not playing:
		return
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "volume_db", -40.0, 0.18)
	_fade.tween_callback(stop)
