extends Resource
class_name VillageStoryBook

## The stories someone in the village can tell, as data: each has an id, a
## title, a thing that stands for it (VillageGoods), its lines in order, and
## "keep", the one useful thing to take home.
## Who tells them.
@export var teller: String = "Malli"
@export var stories: Array[Dictionary] = []

func find(id: String) -> Dictionary:
	for s in stories:
		if s.id == id:
			return s
	return {}
