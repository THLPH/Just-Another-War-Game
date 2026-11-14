class_name GameClock
extends Node
## Game time. At 1x an hour in the game is a real hour.
## Everything in the simulation runs off `ticked`, so speed and pausing just work.

## Host only, so anything driven by it only runs on the host.
signal ticked(hours: float)
signal speed_changed

const PAUSED = 0
const NORMAL_SPEED = 1
const SPEEDS: Array[int] = [PAUSED, NORMAL_SPEED, 2, 4, 8, 16, 24]
## An hour per second, for trying things out. Only there when running from the editor.
const TEST_SPEED = 3600

## Hours since the war began.
var hours: float = 0.0
var speed: int = NORMAL_SPEED:
	set(value):
		if speed != value:
			speed = value
			speed_changed.emit()

static func get_available_speeds() -> Array[int]:
	var speeds := SPEEDS.duplicate()
	if OS.has_feature("editor"):
		speeds.append(TEST_SPEED)
	return speeds

static func format_time(at_hours: float) -> String:
	var minutes := int(at_hours * 60)
	return "Day %d, %02d:%02d" % [minutes / 1440 + 1, minutes / 60 % 24, minutes % 60]

static func format_duration(duration_hours: float) -> String:
	var minutes := ceili(maxf(duration_hours, 0.0) * 60)
	return "%dh %02dm" % [minutes / 60, minutes % 60]

func save_state() -> Dictionary:
	return {"hours": hours, "speed": speed}

func load_state(state: Dictionary) -> void:
	hours = state["hours"]
	speed = state["speed"]

func _physics_process(delta: float) -> void:
	var passed := delta * speed / 3600.0
	hours += passed # Players' clocks run along too, the host just corrects them
	if passed > 0.0 and multiplayer.is_server():
		ticked.emit(passed)
