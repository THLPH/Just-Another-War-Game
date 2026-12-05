class_name BuildAdvisor
extends RefCounted
## Works out which unit type would help a team most right now, judging by what it's up
## against and what it already has.

## Every type scores at least a bit, so no army ends up completely one-sided.
const BASE_SCORE = 0.15

static func pick_type(team: Team, own_units: Array[Unit], enemy_units: Array[Unit]) -> UnitType:
	var best: UnitType = null
	var best_score := 0.0
	for type in team.unit_types:
		var score := (BASE_SCORE + _get_value_for_money(type, enemy_units)) / (1.0 + _count(type, own_units))
		score *= randf_range(0.7, 1.3) # So neighbors don't all build the same thing
		if score > best_score:
			best = type
			best_score = score
	return best

# How long it takes them to kill it, times how much it does to them in that time, for the price
static func _get_value_for_money(type: UnitType, enemy_units: Array[Unit]) -> float:
	if enemy_units.is_empty():
		return 0.0
	var damage_dealt := 0.0
	var damage_taken := 0.0
	for enemy in enemy_units:
		damage_dealt += type.damage_per_hour.get(enemy.type.target_class, 0.0) * enemy.type.get_price() / enemy.type.max_health
		# Outranging someone means they can't shoot back
		if enemy.type.attack_range_km >= type.attack_range_km:
			damage_taken += enemy.type.damage_per_hour.get(type.target_class, 0.0)
	var count := enemy_units.size()
	return damage_dealt / count * type.max_health / (damage_taken / count + 2.0) / type.get_price() / 10.0

static func _count(type: UnitType, units: Array[Unit]) -> int:
	return units.filter(func(unit: Unit): return unit.type == type).size()
