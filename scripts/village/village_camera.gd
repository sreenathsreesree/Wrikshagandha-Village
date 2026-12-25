extends FollowCamera
class_name VillageCamera

## The game's camera with a little more freedom in the village: it may come
## closer and look nearer to level, because here the sky, the trees and the
## people's faces are worth seeing. Elsewhere (close off) it is FollowCamera
## exactly.

const CLOSE_NEAREST := 4.2
const CLOSE_PITCH_MAX_DEGREES := -5.0

var close: bool = false

func set_zoom_distance(distance: float) -> void:
	if not close or _settle_active or _spring_arm == null:
		super(distance)
		return
	_zoom_distance = clampf(distance, CLOSE_NEAREST, ZOOM_MAX_DISTANCE)
	_apply_arm_length()

func _apply_look(delta: float) -> void:
	if not close:
		super(delta)
		return
	if _settle_active or _look == Vector2.ZERO or _spring_arm == null:
		return
	_set_yaw(wrapf(rotation.y - deg_to_rad(_look.x * stick_yaw_degrees_per_second * delta), -PI, PI))
	var pitch := _spring_arm.rotation.x - deg_to_rad(_look.y * stick_pitch_degrees_per_second * delta)
	_set_pitch(clampf(pitch, deg_to_rad(STANDING_PITCH_MIN_DEGREES), deg_to_rad(CLOSE_PITCH_MAX_DEGREES)))
