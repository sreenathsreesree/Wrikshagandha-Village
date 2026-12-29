extends RefCounted
class_name TimePreview

## Time of Day for development and environment testing (Options → World
## Settings, 2026-12-02). A presentation override only: WorldClock stays the
## one clock and is never set or skipped from here.
##
## While `fixed` is on, WorldSimulation stops advancing WorldClock (the saved
## day and fraction wait, untouched) and presents `fraction` to the area's
## TimeOfDay instead, so the whole world — sun, sky, ambient light, shadows,
## fog, and everything that follows the day's phase — shows the chosen time
## and it does not move. Turning `fixed` off restores the automatic day/night
## cycle from where WorldClock stood.
##
## Session only, like the seated mute (R4): never saved, so no save, settings
## or migration code knows it. Static, so it holds across area changes (the
## house and back, a reloaded Meadow); every launch starts fixed at 12:00 PM.

## 6:00 AM … 12:00 AM (midnight), in minutes of the day.
const MIN_MINUTES := 360
const MAX_MINUTES := 1440
const DEFAULT_MINUTES := 720  # 12:00 PM, full daylight
const STEP_MINUTES := 15

static var fixed: bool = true
static var minutes: int = DEFAULT_MINUTES
## Between one minute and the next (0 to 1), for whoever lets the chosen time pass by
## itself (VillageDay); nothing here changes it.
static var between: float = 0.0

## The chosen time as a day fraction. Midnight (1440) is presented just before
## the day's end, so it stays in the night phase (0.0 would read as dawn).
static func get_fraction() -> float:
	return minf((float(minutes) + between) / 1440.0, 0.9999)

static func set_minutes(value: int) -> void:
	minutes = clampi(value, MIN_MINUTES, MAX_MINUTES)
	between = 0.0

## What WorldSimulation presents for a clock fraction.
static func presented(clock_fraction: float) -> float:
	return get_fraction() if fixed else clock_fraction

## "12:00 PM" for a minute of the day (0 … 1440).
static func format_minutes(value: int) -> String:
	var hour := (value / 60) % 24
	var minute := value % 60
	var suffix := "AM" if hour < 12 else "PM"
	var hour12 := hour % 12
	if hour12 == 0:
		hour12 = 12
	return "%d:%02d %s" % [hour12, minute, suffix]
