class_name Supply
extends Node
## What a unit carries with it, in hours it can keep going without getting more.

var maximum: float = 1.0
var hours_left: float = 1.0

func setup(max_hours: float) -> void:
	maximum = max_hours
	hours_left = max_hours

func use(hours: float) -> void:
	hours_left = maxf(hours_left - hours, 0.0)

func refill(hours: float) -> void:
	hours_left = minf(hours_left + hours, maximum)

func is_full() -> bool:
	return hours_left >= maximum

func is_empty() -> bool:
	return hours_left <= 0.0
