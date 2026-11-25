class_name Diplomacy
extends Node
## Who's at war with whom. Everyone starts at peace. Neutral cities have no friends.

signal changed
signal war_declared(attacker: Team, defender: Team)

@export var world_map: WorldMap

## Sent over the network and saved: "attacker>defender" for every war.
var wars := PackedStringArray():
	set(value):
		var known := wars
		wars = value
		_pairs.clear()
		for war in wars:
			var sides := war.split(">")
			_pairs[_get_key(sides[0], sides[1])] = true
		changed.emit()
		for war in wars:
			if war not in known:
				var sides := war.split(">")
				war_declared.emit(world_map.get_team(sides[0]), world_map.get_team(sides[1]))

var _pairs: Dictionary[String, bool] = {}

func is_at_war(a: Team, b: Team) -> bool:
	return a != null and b != null and _get_key(a.id, b.id) in _pairs

func get_enemies(team: Team) -> Array[Team]:
	return world_map.teams.filter(func(other: Team): return is_at_war(team, other))

## Host only.
func declare_war(attacker: Team, defender: Team) -> void:
	if attacker != defender and not is_at_war(attacker, defender):
		wars = wars + PackedStringArray(["%s>%s" % [attacker.id, defender.id]])

func _get_key(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if a < b else [b, a])
