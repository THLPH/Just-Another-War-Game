class_name CombatSystem
extends Node
## Makes units at war fight when they're in range. See CombatRules for how hard they hit.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var diplomacy: Diplomacy
@export var clock: GameClock

# Units by map square, so each one only has to look at the squares around it
var _grid: Dictionary[Vector2i, Array] = {}
var _square_size: float

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(hours: float) -> void:
	_fill_grid()
	# Work out every hit before dealing any, so nobody gets an edge from going first
	var damage: Dictionary[Unit, float] = {}
	for unit in roster.units:
		var enemies := _get_enemies_in_range(unit)
		unit.movement.is_blocked = _is_way_blocked(unit, enemies)
		if not enemies.is_empty():
			var target := _get_closest(unit, enemies)
			damage[target] = damage.get(target, 0.0) \
					+ CombatRules.get_damage_per_hour(unit.type, target.type, target.is_garrisoned()) * hours

	for unit in damage:
		unit.health.take_damage(damage[unit])

func _fill_grid() -> void:
	_grid.clear()
	var longest_range := 1.0
	for unit in roster.units:
		longest_range = maxf(longest_range, unit.type.attack_range_km)
	_square_size = longest_range / world_map.data.km_per_unit
	for unit in roster.units:
		_grid.get_or_add(_get_square(unit), []).append(unit)

func _get_square(unit: Unit) -> Vector2i:
	return Vector2i((unit.position / _square_size).floor())

func _get_enemies_in_range(unit: Unit) -> Array[Unit]:
	var enemies: Array[Unit] = []
	var square := _get_square(unit)
	for x in range(square.x - 1, square.x + 2):
		for y in range(square.y - 1, square.y + 2):
			for other: Unit in _grid.get(Vector2i(x, y), []):
				if other.team != unit.team and diplomacy.is_at_war(unit.team, other.team) \
						and _get_distance_km(unit, other) <= unit.type.attack_range_km:
					enemies.append(other)
	return enemies

# Only enemies ahead stop a unit, so it can always retreat the way it came
func _is_way_blocked(unit: Unit, enemies: Array[Unit]) -> bool:
	var heading := unit.movement.get_heading()
	return enemies.any(func(enemy: Unit):
		return heading.dot(enemy.position - unit.position) > 0.0)

func _get_closest(unit: Unit, others: Array[Unit]) -> Unit:
	var closest := others[0]
	for other in others:
		if _get_distance_km(unit, other) < _get_distance_km(unit, closest):
			closest = other
	return closest

func _get_distance_km(a: Unit, b: Unit) -> float:
	return world_map.get_distance_km(a.position, b.position)
