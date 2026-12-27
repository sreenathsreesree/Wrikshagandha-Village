extends Control
class_name OptionsScreen

## Options (2026-12-02), opened from the HUD's ⚙. One section for now, World
## Settings: the Time of Day slider (6:00 AM … 12:00 AM) and Fixed time. Both
## only set TimePreview, which WorldSimulation reads every frame, so the
## world's light follows the slider at once. While Fixed time is off the day
## and night cycle runs (the value reads "Day cycle"); moving the slider turns
## Fixed time back on. It never reads or sets WorldClock (D-42).
## A centred sheet in the shared theme, like the Daily Discovery card.

@onready var close_button: Button = $Panel/VBoxContainer/Header/CloseButton
@onready var done_button: Button = $Panel/VBoxContainer/DoneButton
@onready var time_value: Label = $Panel/VBoxContainer/TimeCard/TimeColumn/TimeRow/TimeValue
@onready var time_slider: HSlider = $Panel/VBoxContainer/TimeCard/TimeColumn/TimeSlider
@onready var fixed_button: Button = $Panel/VBoxContainer/FixedCard/FixedRow/FixedButton

var _fill_on: StyleBox
var _fill_off: StyleBox

func _ready() -> void:
	visible = false
	_fill_on = time_slider.get_theme_stylebox("grabber_area")
	_fill_off = _fill_on.duplicate()
	(_fill_off as StyleBoxFlat).bg_color = Color(0.62, 0.56, 0.44, 1.0)
	time_slider.min_value = TimePreview.MIN_MINUTES
	time_slider.max_value = TimePreview.MAX_MINUTES
	time_slider.step = TimePreview.STEP_MINUTES
	close_button.pressed.connect(_on_close_pressed)
	done_button.pressed.connect(_on_close_pressed)
	time_slider.value_changed.connect(_on_slider_changed)
	fixed_button.toggled.connect(_on_fixed_toggled)
	_refresh()

func open() -> void:
	_refresh()
	visible = true

func _on_close_pressed() -> void:
	visible = false

func _on_slider_changed(value: float) -> void:
	TimePreview.fixed = true
	TimePreview.set_minutes(int(value))
	_refresh()

func _on_fixed_toggled(pressed: bool) -> void:
	TimePreview.fixed = pressed
	_refresh()

func _refresh() -> void:
	time_slider.set_value_no_signal(TimePreview.minutes)
	time_value.text = TimePreview.format_minutes(TimePreview.minutes) if TimePreview.fixed else "Day cycle"
	fixed_button.set_pressed_no_signal(TimePreview.fixed)
	fixed_button.text = "On" if TimePreview.fixed else "Off"
	fixed_button.theme_type_variation = &"PrimaryButton" if TimePreview.fixed else &"SecondaryButton"
	var fill := _fill_on if TimePreview.fixed else _fill_off
	time_slider.add_theme_stylebox_override("grabber_area", fill)
	time_slider.add_theme_stylebox_override("grabber_area_highlight", fill)
