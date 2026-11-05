extends Button
## Back to the menu. If you're hosting, this ends the match for everyone.

func _ready() -> void:
	pressed.connect(Network.leave)
