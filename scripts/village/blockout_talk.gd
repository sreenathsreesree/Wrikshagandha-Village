extends NpcTalk
class_name BlockoutTalk

## Talking with Malli: the game's own talk, whose last button may say what is
## really being done ("Give flowers", "Take it").

func _get_interaction_verbs() -> Array[Verb]:
	var host := get_parent() as BlockoutHost
	if VillageStory.on or host != null and not host.has_something_to_say():
		return [] as Array[Verb]
	return super()

func interact() -> bool:
	if not await super():
		return false
	var host := get_parent() as BlockoutHost
	if host != null and _panel != null and _panel.get_speaker() == self:
		host.panel_opened(_panel)
	return true
