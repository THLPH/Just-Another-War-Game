class_name CombatSystem
extends Node
## Makes enemy units fight when they're in range. All combat rules live here.

## Damage multiplier for units holding a city they own.
@export_range(0.0, 1.0) var garrison_damage_taken: float = 0.75
@export var roster: UnitRoster

func _physics_process(delta: float) -> void:
	# Work out every hit before dealing any, so nobody gets an edge from going first
	var damage: Dictionary[Unit, float] = {}
	for unit in roster.units:
		var enemies := _get_enemies_in_range(unit)
		unit.movement.is_blocked = _is_way_blocked(unit, enemies)
		if not enemies.is_empty():
			var target := _get_closest(unit, enemies)
			damage[target] = damage.get(target, 0.0) + _get_dps(unit, target) * delta

	for unit in damage:
		unit.health.take_damage(damage[unit])

func _get_dps(attacker: Unit, target: Unit) -> float:
	var dps := attacker.type.damage_per_second
	if target.is_garrisoned():
		dps *= garrison_damage_taken
	return dps

func _get_enemies_in_range(unit: Unit) -> Array[Unit]:
	return roster.units.filter(func(other: Unit):
		return unit.is_enemy_of(other) \
				and unit.global_position.distance_to(other.global_position) <= unit.type.attack_range)

# Only enemies ahead stop a unit, so it can always retreat the way it came
func _is_way_blocked(unit: Unit, enemies: Array[Unit]) -> bool:
	var heading := unit.movement.get_heading()
	return enemies.any(func(enemy: Unit):
		return heading.dot(enemy.global_position - unit.global_position) > 0.0)

func _get_closest(unit: Unit, others: Array[Unit]) -> Unit:
	var closest := others[0]
	for other in others:
		if unit.global_position.distance_squared_to(other.global_position) \
				< unit.global_position.distance_squared_to(closest.global_position):
			closest = other
	return closest
