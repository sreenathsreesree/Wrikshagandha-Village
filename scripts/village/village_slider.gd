extends Control
class_name VillageSlider

## A groove in the wood, brass as far as it is filled, and a round knob: any
## number between two ends, in steps. The thumb may land anywhere on it.

signal moved(value: int)

const KNOB := 58.0

var from := 0
var to := 100
var step := 5
var value := 50:
	set(v):
		value = clampi(v, from, to)
		queue_redraw()

var _held := false

func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventMouseButton
	if touch != null and touch.button_index == MOUSE_BUTTON_LEFT:
		_held = touch.pressed
		if touch.pressed:
			_go(touch.position.x)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _held:
		_go((event as InputEventMouseMotion).position.x)
		accept_event()

func _go(x: float) -> void:
	var share := clampf((x - KNOB * 0.5) / maxf(size.x - KNOB, 1.0), 0.0, 1.0)
	var next := from + int(round(share * float(to - from) / step)) * step
	if next != value:
		value = next
		moved.emit(value)

func _draw() -> void:
	var y := size.y * 0.5
	var a := Vector2(KNOB * 0.5, y)
	var b := Vector2(size.x - KNOB * 0.5, y)
	var at := a.lerp(b, float(value - from) / maxf(to - from, 1))
	for line: Array in [[a, b, Color("0f0805"), 18.0], [a, b, Color("3a2415"), 12.0], [a, at, Color("d9a552"), 12.0], [a - Vector2(0, 3), at - Vector2(0, 3), Color("f6d797"), 3.0]]:
		draw_line(line[0], line[1], line[2], line[3])
		draw_circle(line[0], float(line[3]) * 0.5, line[2])
		draw_circle(line[1], float(line[3]) * 0.5, line[2])
	VillageSkin.draw(self, "lit" if _held else "round", at, KNOB)
	draw_circle(at, 7.0, Color("f0c778"))
