extends Button
class_name VillageGaitButton

## One round button by the right thumb: tap to run, tap again to walk. It
## shows the pace the player is in now, with a gold ring while running.

const SIZE := 150.0
const INK := Color(1.0, 0.97, 0.90)
const GOLD := Color(0.98, 0.76, 0.32)
## A small figure in lines: joints on a 100 x 100 field; [thickness, points...].
const WALKING := [[11.0, 50, 33, 47, 57], [8.5, 47, 56, 57, 73, 58, 90], [8.5, 47, 56, 42, 74, 32, 87], [6.5, 50, 36, 60, 46, 64, 56], [6.5, 49, 36, 39, 46, 38, 57]]
const RUNNING := [[11.5, 56, 32, 46, 54], [8.5, 46, 54, 63, 63, 57, 83], [8.5, 46, 54, 40, 72, 20, 73], [6.5, 55, 35, 66, 47, 77, 40], [6.5, 54, 35, 39, 36, 34, 50]]
const HEAD_AT := {false: Vector2(52, 19), true: Vector2(63, 18)}

var player: VillagePlayer

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = custom_minimum_size
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(_on_pressed)
	player.pace_changed.connect(_on_pace_changed)
	player.animation_state_changed.connect(_on_player_state_changed)

func _on_pace_changed(_running: bool) -> void:
	queue_redraw()

func _on_player_state_changed(state: int, _previous: int) -> void:
	visible = state != Player.AnimState.SEATED

func _on_pressed() -> void:
	AmbientAudioManager.play_ui_feedback()
	player.set_running(not player.running)

func _draw() -> void:
	var on := player != null and player.running
	var middle := size * 0.5
	var r := SIZE * 0.5 - 4.0
	draw_circle(middle, r, Color(0.16, 0.13, 0.10, 0.62), true, -1.0, true)
	draw_arc(middle, r - 2.0, 0.0, TAU, 64, GOLD if on else Color(INK, 0.75), 6.0 if on else 3.5, true)
	var unit := SIZE / 100.0 * 0.72
	var corner := middle - Vector2(50, 56) * unit
	var ink := GOLD if on else INK
	for line: Array in (RUNNING if on else WALKING):
		var points := PackedVector2Array()
		for i in range(1, line.size(), 2):
			points.append(corner + Vector2(line[i], line[i + 1]) * unit)
		draw_polyline(points, ink, float(line[0]) * unit, true)
		for p in points:
			draw_circle(p, float(line[0]) * unit * 0.5, ink, true, -1.0, true)
	draw_circle(corner + HEAD_AT[on] * unit, 9.5 * unit, ink, true, -1.0, true)
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, SIZE - 17.0), "Run" if on else "Walk", HORIZONTAL_ALIGNMENT_CENTER, SIZE, 25, ink)
