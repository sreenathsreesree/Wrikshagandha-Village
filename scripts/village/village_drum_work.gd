extends CanvasLayer
class_name VillageDrumWork

## The crier's drum in one's own hands: rings close in on the skin, and one beats when they
## meet its edge. Each door has a longer call than the last. Whoever misses many of them
## hears it once more, a little slower; nobody has to be a drummer.

const LAYER_ := 10
## When the beats fall, in beats; a small one is for the edge of the skin.
const CALLS := [
	[0.0, 1.0, 2.0, 2.5, 3.0],
	[0.0, 0.5, 1.0, 2.0, 3.0, 3.5],
	[0.0, 1.0, 1.5, 2.0, 3.0, 3.5, 4.0],
	[0.0, 0.5, 1.0, 2.0, 2.5, 3.0, 4.0, 4.5, 5.0],
	[0.0, 0.5, 1.0, 2.0, 2.5, 3.0, 4.0, 4.5, 5.0, 6.0, 7.0]]
const BEAT := 0.56
const COMES := 1.25
const LENIENT := 0.19
const ENOUGH := 0.6
const SKIN := 165.0

var _root: Control
var _says: Label
var _times: Array = []
var _hit := {}
var _clock := -100.0
var _flash := 0.0
var _good := 0.0
var _dum: AudioStreamPlayer
var _tak: AudioStreamPlayer
var _slower := 1.0

func beats(story: VillageStory, which: int) -> void:
	name = "DrumWork"
	layer = LAYER_
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_touched)
	_root.draw.connect(_draw_it)
	add_child(_root)
	_says = Label.new()
	_says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	VillageSkin.words(_says, 46)
	_says.add_theme_color_override("font_shadow_color", Color(0.08, 0.03, 0.01, 0.9))
	_says.add_theme_constant_override("shadow_outline_size", 14)
	_root.add_child(_says)
	_says.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_says.offset_top = 120.0
	_says.offset_bottom = 200.0
	for d: Array in [["_dum", preload("res://assets/village/sounds/drum_dum.wav")], ["_tak", preload("res://assets/village/sounds/drum_tak.wav")]]:
		var p := AudioStreamPlayer.new()
		p.stream = d[1]
		p.volume_db = -3.0
		p.max_polyphony = 5
		p.bus = BlockoutTuning.THINGS
		add_child(p)
		set(d[0], p)
	story.shell.village_hud.visible = false
	story.player.set_movement_locked(true)
	story.player.pose(&"drum")
	_says.text = "Beat when the ring meets the skin." if which < 2 else ""
	while true:
		await _once(CALLS[which])
		var share := float(_hit.size()) / _times.size()
		if share >= ENOUGH or _slower > 1.5:
			break
		_slower += 0.3
		_says.text = "Once more, a little slower."
	_says.text = ["Good!", "They hear it!", "Louder than the crows!", "The whole lane hears it!", "Everybody comes!"][which]
	await get_tree().create_timer(0.9).timeout
	story.player.pose(&"")
	story.shell.village_hud.visible = true
	story.player.set_movement_locked(false)

func _once(call_: Array) -> void:
	_times = call_.map(func(t: float) -> float: return t * BEAT * _slower + COMES + 0.7)
	_hit.clear()
	_clock = 0.0
	while _clock < float(_times[-1]) + 0.6:
		await get_tree().process_frame

func _process(delta: float) -> void:
	_clock += delta
	_flash = move_toward(_flash, 0.0, delta * 4.0)
	_good = move_toward(_good, 0.0, delta * 2.4)
	if _root != null:
		_root.queue_redraw()

func _on_touched(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	_flash = 1.0
	var best := -1
	for i in _times.size():
		if not _hit.has(i) and absf(_clock - float(_times[i])) < LENIENT * _slower and (best < 0 or absf(_clock - float(_times[i])) < absf(_clock - float(_times[best]))):
			best = i
	if best >= 0:
		_hit[best] = true
		_good = 1.0
	(_dum if best < 0 or best % 2 == 0 else _tak).play()
	if VillageChoices.of("vibrate"):
		Input.vibrate_handheld(18)

func _middle() -> Vector2:
	return Vector2(_root.size.x * 0.5, _root.size.y - 270.0)

func _draw_it() -> void:
	var at := _middle()
	var big := SKIN * (1.0 - 0.05 * _flash)
	_root.draw_circle(at + Vector2(0, 14), big + 26.0, Color(0.05, 0.02, 0.01, 0.35))
	_root.draw_circle(at, big + 22.0, Color("6b2a16"))
	for k in 16:
		var a := TAU * k / 16.0
		_root.draw_line(at + Vector2(cos(a), sin(a)) * (big + 4.0), at + Vector2(cos(a), sin(a)) * (big + 22.0), Color("e8c48a"), 5.0, true)
	_root.draw_circle(at, big, Color("f1ddb4").lerp(Color("fff6dc"), _flash))
	_root.draw_circle(at, big * 0.42, Color(0.36, 0.20, 0.12, 0.30 + 0.25 * _flash))
	_root.draw_arc(at, big, 0.0, TAU, 72, Color("ffb43c", 0.9), 7.0, true)
	if _good > 0.0:
		_root.draw_arc(at, big + 70.0 * (1.0 - _good), 0.0, TAU, 72, Color(1.0, 0.86, 0.5, _good), 10.0, true)
	for i in _times.size():
		var left := float(_times[i]) - _clock
		if _hit.has(i) or left > COMES or left < -0.12:
			continue
		var r := big + 330.0 * left / COMES
		_root.draw_arc(at, maxf(r, 10.0), 0.0, TAU, 96, Color(1.0, 0.95, 0.82, clampf(1.0 - left / COMES, 0.12, 0.95)), lerpf(4.0, 9.0, 1.0 - clampf(left / COMES, 0.0, 1.0)), true)
	for i in _times.size():
		var x := at.x + (i - (_times.size() - 1) * 0.5) * 40.0
		_root.draw_circle(Vector2(x, at.y + SKIN + 62.0), 10.0, VillageSkin.GOLD if _hit.has(i) else Color(1, 1, 1, 0.28))
