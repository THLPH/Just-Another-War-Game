extends Label
## Tells the player which side they're on.

@export var seats: Seats

func _ready() -> void:
	seats.local_team_changed.connect(_update)
	multiplayer.connected_to_server.connect(_update)
	_update()

func _update() -> void:
	if not Network.is_in_match():
		text = "Connecting..."
	elif seats.local_team == null:
		text = "Spectating"
	else:
		text = "You are %s" % seats.local_team.display_name
