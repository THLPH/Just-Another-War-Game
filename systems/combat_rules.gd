class_name CombatRules
## How hard units hit and what they aim at. Used by real battles and by the AI's simulated
## ones, so they agree.

## Damage multiplier for units holding a city they own.
const GARRISON_DAMAGE_TAKEN = 0.75

## Zero if it can't hit that kind of target at all.
static func get_damage_per_hour(attacker: UnitType, target_class: String, is_target_garrisoned: bool) -> float:
	var damage: float = attacker.damage_per_hour.get(target_class, 0.0)
	return damage * GARRISON_DAMAGE_TAKEN if is_target_garrisoned else damage

## Units shoot whatever they hurt most, and finish off the weakest of those first.
static func is_better_target(damage: float, health: float, best_damage: float, best_health: float) -> bool:
	return damage > best_damage or (damage == best_damage and health < best_health)
