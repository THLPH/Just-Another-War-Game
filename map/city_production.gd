class_name CityProduction
extends Node
## Units being built in a city, one at a time.

signal changed

var queue: Array[UnitType] = []
## When the first unit in the queue is done, in hours on the game clock.
var ready_at: float = 0.0

## Sent over the network in place of `queue`.
var queue_paths: PackedStringArray:
	get:
		return PackedStringArray(queue.map(func(type: UnitType): return type.resource_path))
	set(value):
		queue.assign(Array(value).map(func(path: String): return load(path)))
		changed.emit()

func enqueue(type: UnitType, now: float) -> void:
	queue.append(type)
	if queue.size() == 1:
		ready_at = now + type.build_hours
	changed.emit()

## Takes the next finished unit out of the queue, or returns null if there isn't one.
func pop_finished(now: float) -> UnitType:
	if queue.is_empty() or now < ready_at:
		return null
	var finished: UnitType = queue.pop_front()
	if not queue.is_empty():
		ready_at += queue[0].build_hours
	changed.emit()
	return finished

func clear() -> void:
	queue.clear()
	changed.emit()

func save_state() -> Dictionary:
	return {"queue": queue_paths, "ready_at": ready_at}

func load_state(state: Dictionary) -> void:
	ready_at = state["ready_at"]
	queue_paths = state["queue"]
