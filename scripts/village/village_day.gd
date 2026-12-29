extends Node
class_name VillageDay

## One day in the village (founder, 27 December 2026: "one day is the main
## experience"). The light goes from dawn to night in about forty minutes, slower
## where there is much to do, and at night it waits: nobody is sent to bed. The day
## remembers what one has done in it, with a small photograph of each, and when one
## lies down it becomes a page to keep (VillageDayPage) and the next one begins.
##
## What there is to do is told by VillageTasks; here is only what was done, and what is
## not done is not missing.
## Kept in VillageNotes ("day"), the photographs beside it (user://day/).

signal something_was_done(id: String)
signal hour_came(hour: float)
signal new_morning(day: int)

const KEPT := "day"
const PLACE := "user://day"
const DAWN := 405.0
## The hour of the village, and how many minutes of ours it takes to come to it.
const HOURS := [[6.75, 0.0], [8.0, 4.5], [10.0, 11.5], [12.0, 18.5], [14.0, 23.5], [17.0, 31.0], [18.6, 36.0], [20.0, 41.0], [22.0, 47.0]]
const PHOTO := Vector2i(640, 400)
const SAVES_EVERY := 15.0
## What a day can hold, in its own order: the words on its page.
const THINGS := {
	"water": "Malli gave me water before she asked my name.",
	"garland": "I laid the last garland at the roots of the great tree.",
	"story": "I sat down beside Malli, and she told me a story.",
	"pattern": "I drew the morning at Meera's door, with one finger.",
	"rice": "I planted a row of rice. Ravi hummed, and I hummed back.",
	"cow": "A cow ate from my hands. Her breath was warm.",
	"dog": "The dog has decided that I am all right.",
	"seed": "I put a very small seed in the ground.",
	"tree": "I gave the little tree its water.",
	"pot": "I made a pot. It leans, and it is mine.",
	"boat": "I went once round the lake, and nobody was waiting.",
	"still": "I sat before the great tree and did nothing at all.",
	"swing": "I went higher on the swing than I had meant to.",
	"cows": "Gauri has flowers on her brow and bells on her feet, and I put them there.",
	"meal": "We all ate from leaves on the ground, and I went along the row with the rice.",
	"kept": "They had kept some of the feast for me, folded in a leaf.",
	"seek": "I counted to ten, and three children were gone.",
	"kite": "I held the wind on a string.",
	"mangoes": "Five mangoes ran away. I caught them all.",
	"granny": "I gave Granny my arm for a little way. She says that I am from here now.",
	"riddle": "Uncle had a riddle for me. I knew it, or nearly.",
	"stone": "A small girl showed me a secret stone. I have told nobody, only this page.",
	"errand": "I carried a wet pot through the whole village, and it is still a pot.",
	"flame": "They let me light the first lamp. From that one came all the others.",
	"dance": "There was a place in the ring, and it was mine.",
	"gathering": "Everyone came to the tree in the evening. There was room for me.",
	"lamp": "I set my lamp on the water among everybody's.",
	"home_light": "I took a light home from the lake, and it is burning at my door.",
}

## Set by the settings board: false holds the light where it is.
static var goes_by := true
## Which day it is, for whatever happens once a day (VillageSeedBed).
static var today := "day 1"

var player: Player
var view: Viewport
## What stands before the world on the screen: hidden while a photograph is taken.
var before_the_world: Array[Node] = []
## Asked every moment: is something open, so that time should wait?
var waits: Callable
var number := 1
## Not while the title shows an evening that is none (VillageTitle).
var keeps := true
var _done: Array = []
var _told := {}
var _owed := 0.0
var _hour := -1.0
var _glides_to := -1.0
var _glide := 0.0

func _init() -> void:
	name = "Day"

## Where the last visit left off; a first visit begins at dawn.
func begin() -> void:
	var kept := VillageNotes.kept(KEPT)
	if kept.has("number") and not kept.has("feast_from"):      # kept before there was a Lamp Night: it is the next day that begins
		var before: Array = kept.get("done", []) if kept.get("done") is Array else []
		if not before.is_empty():
			var days: Dictionary = VillageNotes.kept("days")
			days[str(int(kept.number))] = before
			VillageNotes.keep("days", days)
		kept = {"number": int(kept.number) + 1, "feast_from": int(kept.number) + 1}
	number = maxi(1, int(kept.get("number", 1)))
	VillageCalendar.first = clampi(int(kept.get("feast_from", 1)), 1, number)
	today = "day %d" % number
	_done = (kept.get("done", []) as Array).filter(func(id: Variant) -> bool: return THINGS.has(id))
	_told = kept.get("told", {}) if kept.get("told") is Dictionary else {}
	var minute := float(kept.get("minute", DAWN))
	put_clock(minute if minute >= DAWN and minute <= _last_minute() else DAWN)

static func _last_minute() -> float:
	return float(HOURS[-1][0]) * 60.0

func put_clock(minute: float) -> void:
	TimePreview.fixed = true
	TimePreview.set_minutes(int(minute))
	TimePreview.between = minute - floorf(minute)

static func minute() -> float:
	return TimePreview.minutes + TimePreview.between

static func hour() -> float:
	return minute() / 60.0

## How many minutes of the village pass in one second here, at this hour.
static func pace(at: float) -> float:
	for k in HOURS.size() - 1:
		if at < float(HOURS[k + 1][0]):
			return (float(HOURS[k + 1][0]) - float(HOURS[k][0])) / (float(HOURS[k + 1][1]) - float(HOURS[k][1]))
	return 0.0                                           # the night waits

## The light goes on to this hour by itself, in so many seconds (never back).
func glide_to(to_hour: float, seconds: float) -> void:
	if (goes_by or VillageStory.on) and to_hour > hour():
		_glides_to = to_hour
		_glide = (to_hour - hour()) * 60.0 / maxf(seconds, 0.1)

func _process(delta: float) -> void:
	if _glides_to > 0.0:
		var on := minf(minute() + _glide * delta, _glides_to * 60.0)
		TimePreview.minutes = int(on)
		TimePreview.between = on - floorf(on)
		if on >= _glides_to * 60.0 - 0.01:
			_glides_to = -1.0
	if goes_by and TimePreview.fixed and not (waits.is_valid() and bool(waits.call())):
		var now := minf(minute() + pace(hour()) * delta, _last_minute())
		TimePreview.minutes = int(now)
		TimePreview.between = now - floorf(now)
	if floorf(hour() * 4.0) != floorf(_hour * 4.0):
		hour_came.emit(hour())
	_hour = hour()
	_owed += delta
	if _owed > SAVES_EVERY:
		save()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST] and is_inside_tree():
		save()

func save() -> void:
	_owed = 0.0
	if not keeps:
		return
	VillageNotes.keep(KEPT, {"number": number, "minute": minute(), "done": _done, "told": _told, "feast_from": VillageCalendar.first})

func has_done(id: String) -> bool:
	return _done.has(id)

func done() -> Array:
	return THINGS.keys().filter(func(id: String) -> bool: return _done.has(id))

## Something small that is said or shown once a day: true the first time.
func once(what: String) -> bool:
	if _told.has(what):
		return false
	_told[what] = true
	save()
	return true

func was_told(what: String) -> bool:
	return _told.has(what)

## It took place: remembered with a photograph, the first time today.
func did(id: String) -> void:
	if _done.has(id) or not THINGS.has(id):
		return
	_done.append(id)
	save()
	something_was_done.emit(id)
	_photograph(id)

## Pictures the day keeps beside itself, by name: its photographs, and what was drawn at the door.
static func keep_picture(called: String, picture: Image) -> void:
	DirAccess.make_dir_recursive_absolute(PLACE)
	if called.ends_with(".png"):
		picture.save_png(PLACE.path_join(called))
	else:
		picture.save_jpg(PLACE.path_join(called), 0.86)

static func has_picture(called: String) -> bool:
	return FileAccess.file_exists(PLACE.path_join(called))

static func kept_picture(called: String) -> Image:
	return Image.load_from_file(PLACE.path_join(called)) if has_picture(called) else null

## What is before one's eyes, without the buttons, small.
func _photograph(id: String) -> void:
	if view == null or DisplayServer.get_name() == "headless" or not RenderingServer.render_loop_enabled:
		return
	var hidden: Array[Node] = []
	for n in before_the_world:
		if is_instance_valid(n) and bool(n.get("visible")):
			n.set("visible", false)
			hidden.append(n)
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	for n in hidden:
		if is_instance_valid(n):
			n.set("visible", true)
	if picture == null or picture.is_empty():
		return
	var shape := float(PHOTO.x) / PHOTO.y
	var cut := Vector2i(int(picture.get_height() * shape), picture.get_height()) if picture.get_width() > picture.get_height() * shape else Vector2i(picture.get_width(), int(picture.get_width() / shape))
	picture = picture.get_region(Rect2i((picture.get_size() - cut) / 2, cut))
	picture.resize(PHOTO.x, PHOTO.y, Image.INTERPOLATE_BILINEAR)
	picture.convert(Image.FORMAT_RGB8)
	keep_picture(id + ".jpg", picture)

## The night is over: another day, and only the memory of this one.
func next_morning() -> void:
	var days: Dictionary = VillageNotes.kept("days")
	days[str(number)] = done()
	VillageNotes.keep("days", days)
	number += 1
	today = "day %d" % number
	_done = []
	_told = {}
	_glides_to = -1.0
	put_clock(DAWN)
	save()
	new_morning.emit(number)
