extends RestSpot
class_name VillageSeat

## A place to sit in the village: the game's RestSpot, used by Main exactly as
## any other, with the spot to walk to kept apart from the spot to sit on. The
## player walks to StandPoint, on open ground just in front; the drawn
## character then settles back onto SeatPoint, whose height is the seat's top.
## So a cot, a stone slab and the edge of the arugu all work, whatever room the
## walkable mesh keeps round them.

@onready var _stand_point: Marker3D = $StandPoint

## Where the player walks to, and the way the sitter faces (-Z).
func get_seat_transform() -> Transform3D:
	return _stand_point.global_transform

## Where the character is drawn sitting.
func get_sitting_transform() -> Transform3D:
	return _seat_point.global_transform
