extends Control
## Start screen: solo, host or join.

@export var solo_button: Button
@export var host_button: Button
@export var join_button: Button
@export var address_edit: LineEdit
@export var password_edit: LineEdit
@export var message_label: Label

func _ready() -> void:
	solo_button.pressed.connect(Network.start_solo)
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	message_label.text = Network.last_message

func _on_host_pressed() -> void:
	if Network.host(password_edit.text) != OK:
		message_label.text = "Couldn't host. Is another match already running on this PC?"

func _on_join_pressed() -> void:
	var address := address_edit.text.strip_edges()
	if address.is_empty():
		message_label.text = "Enter the host's address first."
	elif Network.join(address, password_edit.text) != OK:
		message_label.text = "That address doesn't look right."
