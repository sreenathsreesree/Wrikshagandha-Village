extends Control
class_name VillageSwitch

## On or off: a small plate with a knob that slides across, and the word
## itself, so it never depends on colour alone.

signal turned(on: bool)

var on := false:
	set(v):
		on = v
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventMouseButton
	if touch != null and touch.pressed and touch.button_index == MOUSE_BUTTON_LEFT:
		on = not on
		AmbientAudioManager.play_ui_feedback()
		turned.emit(on)
		accept_event()

func _draw() -> void:
	var tall := size.y
	VillagePage.pill(self, Rect2(Vector2.ZERO, size), on)
	var knob := Vector2(size.x - tall * 0.5 if on else tall * 0.5, tall * 0.5)
	VillageSkin.draw(self, "round", knob, tall * 0.80)
	draw_circle(knob, 7.0, Color("f0c778") if on else Color("7a5a3a"))
	var points := 28
	draw_string(VillageSkin.font(), Vector2(0.0 if on else tall * 0.80, tall * 0.5 + 9.0), "On" if on else "Off", HORIZONTAL_ALIGNMENT_CENTER, size.x - tall * 0.80, points, VillageSkin.GOLD if on else Color(VillageSkin.CREAM, 0.7))
