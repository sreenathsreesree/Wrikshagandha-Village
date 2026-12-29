extends Interactable
class_name VillageSmallThing

## Something small to touch, there only while `is_there` says so: one's own shelf of
## keepsakes, and what lies beside the cot one morning (VillageToday).

signal touched

const TOUCHES_NOTHING := 0

var is_there: Callable

func _ready() -> void:
	remove_on_harvest = false

func _get_interaction_verbs() -> Array[Verb]:
	var verbs: Array[Verb] = []
	if is_there.is_valid() and bool(is_there.call()):
		verbs.append(Verb.USE)
	return verbs

func interact() -> bool:
	if _get_interaction_verbs().is_empty():
		return false
	touched.emit()
	return true

func update_proximity(_t: float) -> void:
	pass

## One made while the game goes on: its words, how near one must be (m), how high they stand.
static func make(words: String, reach: float, height: float) -> VillageSmallThing:
	var thing := VillageSmallThing.new()
	thing.collision_layer = PhysicsLayers.INTERACTABLES
	thing.collision_mask = TOUCHES_NOTHING
	var ball := CollisionShape3D.new()
	ball.name = "CollisionShape3D"
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = reach
	ball.position.y = 0.6
	thing.add_child(ball)
	VillagePrompts.offer(thing, words, height)
	thing.set_meta(BlockoutPrompts.REACHES, maxf(BlockoutPrompts.NEAR, reach + 0.4))
	thing.set_meta(BlockoutPrompts.STANDS_BACK, -4.0)    # it is only there for now: before a seat that is always there
	return thing
