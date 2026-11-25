class_name MatchResult
extends Node
## Who won, once someone has.

signal decided

@export var world_map: WorldMap

var winner: Team:
	set(value):
		if winner != value:
			winner = value
			decided.emit()

## Sent over the network in place of `winner`.
var winner_id: String:
	get:
		return winner.id if winner else ""
	set(value):
		winner = world_map.get_team(value)
