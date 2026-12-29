extends VillageRoundButton
class_name VillageTouchPlate

## A plate with round ends and a word, which hears every finger for itself as the round
## buttons do: the right thumb may touch it while the left one walks.

var box := Vector2(230, 64)
var points := 29

static func with_word(word: String, of_size: Vector2) -> VillageTouchPlate:
	var p := VillageTouchPlate.new()
	p.caption = word
	p.box = of_size
	return p

func _ready() -> void:
	super()
	custom_minimum_size = box
	size = box
	pivot_offset = box * 0.5
	VillageTouchPlate.keep_from_what_is_below(self)

func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(5.0).has_point(point)

func _draw() -> void:
	VillagePage.pill(self, Rect2(Vector2.ZERO, size), _finger != NOBODY)
	var font := VillageSkin.font()
	var tall := int(points * VillageSkin.reading)
	var wide := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	var room := size.x - size.y * 0.8
	if wide > room:
		tall = int(tall * room / wide)
	draw_string(font, Vector2(0, size.y * 0.5 + tall * 0.32), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, tall, VillageSkin.CREAM)

## The finger that is heard here is also a mouse to the screen (this project's setting):
## whatever lies below, a page of work for the hands, must not feel it as well.
static func keep_from_what_is_below(button: Control) -> void:
	var shield := Control.new()
	shield.mouse_filter = Control.MOUSE_FILTER_STOP
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(shield)
