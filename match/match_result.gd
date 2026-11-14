class_name MatchResult
extends Node
## Who won, once someone has.

signal decided

var winner: Team:
	set(value):
		if winner != value:
			winner = value
			decided.emit()

## Sent over the network in place of `winner`.
var winner_path: String:
	get:
		return winner.resource_path if winner else ""
	set(value):
		winner = null if value.is_empty() else load(value) as Team
