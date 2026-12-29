extends RefCounted
class_name VillageCalendar

## What kind of day it is in the village (founder, 28 December 2026: the lamps go out
## on the lake only on a special occasion, and the first day is one). Lamp Night comes
## with every seventh day, at the full moon; the days between each have something of
## their own to happen, so that no two mornings promise the same.

const LAMP_NIGHT_EVERY := 7
## What the other days bring, in turn, from the second day on: moments by their names
## (VillageFestival.ORDER).
const TURNS := [["seek", "cows"], ["kite", "meal"], ["cows", "seek"], ["meal", "dance"], ["kite", "seek"], ["cows", "kite"]]
const ALL_OF_THEM := ["cows", "meal", "seek", "kite", "flame", "dance", "lake"]

## The day of one's first Lamp Night (VillageDay): one's first day here; for whoever has been
## here before there was one, the next morning.
static var first := 1

static func is_lamp_night(day: int) -> bool:
	if VillageStory.on:
		return VillageStory.lamp_night
	return posmod(day - first, LAMP_NIGHT_EVERY) == 0

## How many days until the next one (0: today).
static func days_until_lamp_night(day: int) -> int:
	if VillageStory.on:                                  # Part One has it on its fourth night
		return maxi(0, VillageStory.CHAPTERS.size() - day)
	return posmod(-(day - first), LAMP_NIGHT_EVERY)

static func holds(day: int, moment: String) -> bool:
	if VillageStory.on:
		return VillageStory.allows.has(moment)
	if is_lamp_night(day):
		return ALL_OF_THEM.has(moment)
	return (TURNS[posmod(day - first - 1, LAMP_NIGHT_EVERY) % TURNS.size()] as Array).has(moment)
