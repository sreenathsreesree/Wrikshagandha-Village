extends CanvasLayer
class_name BlockoutMap

## The village's map, opened from its button or from the round little map: the
## village as it is, seen from above, with the names of its places; an arrow
## shows where one stands and which way one faces. While the level is being
## judged, touching a place goes there.

const PICTURE := preload("res://assets/village/ui/village_from_above.png")
const FRAME := 16.0

@export var half: Vector2 = Vector2(64, 64)

var player: Player
var area: BlockoutArea
var camera: FollowCamera
var _sheet: ColorRect
var _picture: TextureRect
var _wood: Panel
var _arrow: Control
var _names: Control
var _title: Label
var _note: Label
var _close: VillageRoundButton
## A place someone asked to be shown (the journal): its name and where; or nothing.
var _shown: Array = []

func _ready() -> void:
	layer = 20
	_sheet = ColorRect.new()
	_sheet.color = Color(0.07, 0.045, 0.03, 0.82)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.visible = false
	add_child(_sheet)
	_wood = Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2b1a10")
	box.border_color = Color("d9ae6a")
	box.set_border_width_all(4)
	box.set_corner_radius_all(22)
	box.shadow_color = Color(0, 0, 0, 0.5)
	box.shadow_size = 22
	_wood.add_theme_stylebox_override("panel", box)
	_wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_wood)
	_picture = TextureRect.new()
	_picture.texture = PICTURE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.gui_input.connect(_on_picture_input)
	_sheet.add_child(_picture)
	_names = Control.new()
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_names.draw.connect(_draw_names)
	_picture.add_child(_names)
	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(func() -> void: VillageSkin.draw(_arrow, "arrow", Vector2.ZERO, 58.0))
	_picture.add_child(_arrow)
	_title = _text("Wrikshagandha", 62, VillageSkin.CREAM)
	_note = _text("The arrow is you.\n\nTouch a place to go there\n(only while we are testing).", 30, Color(VillageSkin.CREAM, 0.72))
	_close = VillageRoundButton.make("close", 104.0, 0.5)
	_close.connect(&"pressed", close)
	_sheet.add_child(_close)

func _text(words: String, points: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	VillageSkin.words(l, points, colour)
	_sheet.add_child(l)
	return l

func is_open() -> bool:
	return _sheet.visible

## The map with one place marked.
func open_at(called: String, x: float, z: float) -> void:
	_shown = [called, x, z]
	open()

func open() -> void:
	_sheet.visible = true
	var room := _sheet.size
	var wide := minf(room.y - 72.0, room.x * 0.62)
	_picture.size = Vector2.ONE * wide
	_picture.position = ((room - _picture.size) * 0.5).round()
	_wood.position = _picture.position - Vector2.ONE * FRAME
	_wood.size = _picture.size + Vector2.ONE * FRAME * 2.0
	_close.put(Vector2(room.x - 110.0, 100.0))
	_title.position = Vector2(84, 74)
	_note.position = Vector2(88, 166)
	_title.visible = _picture.position.x > 480.0
	_note.visible = _title.visible
	_arrow.position = _share(player.global_position) * _picture.size
	_arrow.rotation = -player.visual.global_rotation.y
	_names.queue_redraw()

func close() -> void:
	_sheet.visible = false
	_shown = []

func _share(at: Vector3) -> Vector2:
	var here := area.to_local(at)
	return Vector2(here.x / half.x, here.z / half.y) * 0.5 + Vector2(0.5, 0.5)

## The places' names, each on a small dark ground (written into the level by
## generate_blockout.gd: name, x, z).
func _draw_names() -> void:
	if area == null:
		return
	var font := VillageSkin.font()
	var taken: Array[Rect2] = []
	for p: Array in area.get_meta(&"places", []):
		var at := (Vector2(float(p[1]) / half.x, float(p[2]) / half.y) * 0.5 + Vector2(0.5, 0.5)) * _picture.size
		var wide := font.get_string_size(str(p[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
		at.x = clampf(at.x, wide * 0.5 + 16.0, _picture.size.x - wide * 0.5 - 16.0)
		var spot := Rect2(at - Vector2(wide * 0.5 + 12.0, 16.0), Vector2(wide + 24.0, 32.0))
		for step in 12:                                 # two names never lie on each other
			var hit := taken.filter(func(r: Rect2) -> bool: return r.intersects(spot))
			if hit.is_empty():
				break
			spot.position.y = (hit[0] as Rect2).end.y + 2.0 if step % 2 == 0 or step > 3 else (hit[0] as Rect2).position.y - 34.0
		taken.append(spot)
		at = spot.get_center()
		var ground := StyleBoxFlat.new()
		ground.bg_color = Color(0.13, 0.08, 0.05, 0.80)
		ground.set_corner_radius_all(15)
		_names.draw_style_box(ground, spot)
		_names.draw_string(font, at + Vector2(-wide * 0.5, 7.5), str(p[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, VillageSkin.CREAM)
	if not _shown.is_empty():
		var pin := (Vector2(float(_shown[1]) / half.x, float(_shown[2]) / half.y) * 0.5 + Vector2(0.5, 0.5)) * _picture.size
		_names.draw_circle(pin, 13.0, Color(0.1, 0.05, 0.02, 0.45))
		for o: Array in [[Vector2(3, 5), 112.0, Color(0.1, 0.05, 0.02, 0.55)], [Vector2.ZERO, 118.0, Color("5a1a10")], [Vector2.ZERO, 104.0, Color("ff8a4a")]]:
			VillageSkin.sign(_names, "pin", pin + o[0] - Vector2(0, 46), o[1], o[2])

func _on_picture_input(event: InputEvent) -> void:
	var touch := event as InputEventMouseButton
	if touch == null or not touch.pressed or touch.button_index != MOUSE_BUTTON_LEFT:
		return
	var share := touch.position / _picture.size
	go_to((share.x * 2.0 - 1.0) * half.x, (share.y * 2.0 - 1.0) * half.y)
	close()

## Sets the player down at a place of the map, on ground they can stand on.
func go_to(x: float, z: float) -> void:
	var there := area.to_global(Vector3(x, area.ground_at(x, z), z))
	there = NavigationServer3D.map_get_closest_point(area.get_world_3d().navigation_map, there)
	player.stand()
	player.place_at(Transform3D(Basis(), there + Vector3.UP * 0.1))
	camera.snap_to_target()
