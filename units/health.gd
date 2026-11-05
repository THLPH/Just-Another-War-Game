class_name Health
extends Node
## Hit points for whatever it's attached to.

signal changed
signal died ## Host only

var maximum: float = 1.0
var current: float = 1.0:
	set(value):
		current = value
		changed.emit()

func setup(max_health: float) -> void:
	maximum = max_health
	current = max_health

func take_damage(amount: float) -> void:
	if current <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	if current <= 0.0:
		died.emit()

func get_fraction() -> float:
	return current / maximum
