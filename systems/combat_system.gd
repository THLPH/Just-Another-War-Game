class_name CombatSystem
extends Node
## Makes units at war fight when they're in range. See CombatRules for how that works out.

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
		var target := _pick_target(unit, enemies) if unit.can_fight() else null
		unit.movement.is_engaged = target != null
		if target != null:
			damage[target] = damage.get(target, 0.0) + _get_damage_per_hour(unit, target) * hours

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
						and world_map.get_distance_km(unit.position, other.position) <= unit.type.attack_range_km:
					enemies.append(other)
	return enemies

# Only enemies on the ground ahead stop a unit, so it can always retreat the way it came
func _is_way_blocked(unit: Unit, enemies: Array[Unit]) -> bool:
	if unit.type.flies:
		return false
	var heading := unit.movement.get_heading()
	return enemies.any(func(enemy: Unit):
		return not enemy.movement.is_airborne() and heading.dot(enemy.position - unit.position) > 0.0)

# Null if there's nothing it can hurt
func _pick_target(unit: Unit, enemies: Array[Unit]) -> Unit:
	var best: Unit = null
	var best_damage := 0.0
	var best_health := 0.0
	for enemy in enemies:
		var damage := _get_damage_per_hour(unit, enemy)
		if CombatRules.is_better_target(damage, enemy.health.current, best_damage, best_health):
			best = enemy
			best_damage = damage
			best_health = enemy.health.current
	return best

func _get_damage_per_hour(attacker: Unit, target: Unit) -> float:
	return attacker.get_strength() * CombatRules.get_damage_per_hour(
			attacker.type, target.get_target_class(), target.is_garrisoned())
