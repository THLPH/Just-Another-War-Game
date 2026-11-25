class_name CombatRules
## How hard units hit. Used by real battles and by the AI's simulated ones, so they agree.

## Damage multiplier for units holding a city they own.
const GARRISON_DAMAGE_TAKEN = 0.75

static func get_damage_per_hour(attacker: UnitType, _target: UnitType, is_target_garrisoned: bool) -> float:
	return attacker.damage_per_hour * (GARRISON_DAMAGE_TAKEN if is_target_garrisoned else 1.0)
