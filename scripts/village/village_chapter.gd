extends Node
class_name VillageChapter

## What the missions of a chapter have in common: short words for what VillageStory does.
## A line is [who, words, how it is said (for the voices), which shot]; the voices are made
## from these lines (tools/art/village/voices/from_story.py).

var story: VillageStory

func film() -> VillageFilm:
	return story.film

func talk(lines: Array) -> void:
	await story.film.talk(lines)

func choose(answers: Array) -> int:
	return await story.film.choose(answers)

func over() -> void:
	await story.film.end()

func wait(seconds: float) -> void:
	await story.wait(seconds)

func until(what: Callable) -> void:
	await story.until(what)

func one() -> VillagePlayer:
	return story.player

func at(who: String) -> Vector3:
	return story.film.node_of(who).global_position

## Dark, something is changed where nobody sees it, and light again.
func behind_the_dark(what: Callable, words := "") -> void:
	await story.cards.dark(true, 0.6)
	await what.call()
	if words != "":
		await story.film.tell(words)
	await wait(0.3)
	story.cards.dark(false, 0.9)
