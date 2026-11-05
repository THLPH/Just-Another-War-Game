class_name HostOnly
extends Node
## Everything under this node only runs on the host. Game rules and the AI go here.

func _enter_tree() -> void:
	if not multiplayer.is_server():
		process_mode = Node.PROCESS_MODE_DISABLED
