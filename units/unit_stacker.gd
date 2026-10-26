class_name UnitStacker
extends Node
## Lines up units parked in the same city so they don't hide each other.

const SPACING = 24.0

@export var roster: UnitRoster

var _is_queued: bool = false

func _ready() -> void:
	roster.unit_added.connect(func(_unit: Unit): _queue_restack())
	roster.unit_removed.connect(func(_unit: Unit): _queue_restack())
	roster.parking_changed.connect(_queue_restack)
	_queue_restack()

# Wait until the end of the frame so a whole group finishes moving out first
func _queue_restack() -> void:
	if not _is_queued:
		_is_queued = true
		_restack.call_deferred()

func _restack() -> void:
	_is_queued = false
	var parked: Dictionary[City, Array] = {}
	for unit in roster.units:
		if not unit.is_moving():
			parked.get_or_add(unit.get_current_city(), []).append(unit)

	for stack in parked.values():
		var first_x: float = -SPACING * (stack.size() - 1) / 2.0
		for i in stack.size():
			stack[i].counter.position = Vector2(first_x + i * SPACING, 0)
