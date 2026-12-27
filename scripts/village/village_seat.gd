extends RestSpot
class_name VillageSeat

## A place to sit in the village: the game's RestSpot, used by Main exactly as
## any other, with the spot to walk to kept apart from the spot to sit on. The
## player walks to StandPoint, on open ground just in front; the drawn
## character then settles back onto SeatPoint, whose height is the seat's top.
## So a cot, a stone slab and the edge of the arugu all work, whatever room the
## walkable mesh keeps round them.

## Sitting here, the camera comes round to look over the sitter's shoulder, the
## way they face (the pond), instead of keeping the way the player was looking.
@export var over_the_shoulder: bool = false
## How far to the side of straight behind (radians).
const SHOULDER := 0.35
## Or a view of its own: the camera's yaw in the village (degrees).
@export var own_view: bool = false
@export var view_degrees: float = 0.0

## On the ground, cross-legged, not on something: SeatPoint lies on the ground itself.
@export var on_the_ground: bool = false
## Another way of sitting here than the usual (a clip's name), or none.
@export var clip: String = ""
## It moves, and the one who sits moves with it (a swing, a boat).
var carries := false

@onready var _stand_point: Marker3D = $StandPoint

## Where the player walks to, and the way the sitter faces (-Z).
func get_seat_transform() -> Transform3D:
	return _stand_point.global_transform

## The camera's yaw for this seat, or NAN to leave it alone.
func get_view_yaw() -> float:
	if own_view:
		return deg_to_rad(view_degrees)
	return get_seat_transform().basis.get_euler().y - SHOULDER if over_the_shoulder else NAN

## How far the sitter leans back (+) or forward with it (radians).
func get_tilt() -> float:
	return 0.0

func is_occupied() -> bool:
	return _occupied

## Where the character is drawn sitting.
func get_sitting_transform() -> Transform3D:
	return _seat_point.global_transform
