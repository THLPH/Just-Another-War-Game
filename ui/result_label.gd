extends Label
## Announces the winner.

@export var result: MatchResult

func _ready() -> void:
	result.decided.connect(_update)
	_update()

func _update() -> void:
	visible = result.winner != null
	if visible:
		text = "%s wins the war!" % result.winner.display_name
