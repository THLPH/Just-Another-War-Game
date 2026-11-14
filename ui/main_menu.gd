extends Control
## Start screen: solo, host or join.

@export var war_picker: OptionButton
@export var solo_button: Button
@export var host_button: Button
@export var join_button: Button
@export var address_edit: LineEdit
@export var password_edit: LineEdit
@export var message_label: Label

func _ready() -> void:
	_list_wars()
	solo_button.pressed.connect(func(): Network.start_solo(war_picker.get_selected_metadata()))
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	message_label.text = Network.last_message

func _list_wars() -> void:
	war_picker.add_item("New war")
	war_picker.set_item_metadata(0, "")
	for path in SaveFiles.list():
		var state := SaveFiles.read(path)
		if state.is_empty():
			continue
		var saved_at := Time.get_datetime_string_from_unix_time(
				FileAccess.get_modified_time(path) + Time.get_time_zone_from_system()["bias"] * 60, true)
		war_picker.add_item("%s (played %s)" % [GameClock.format_time(state["clock"]["hours"]), saved_at.left(16)])
		war_picker.set_item_metadata(war_picker.item_count - 1, path)

func _on_host_pressed() -> void:
	if Network.host(password_edit.text, war_picker.get_selected_metadata()) != OK:
		message_label.text = "Couldn't host. Is another match already running on this PC?"

func _on_join_pressed() -> void:
	var address := address_edit.text.strip_edges()
	if address.is_empty():
		message_label.text = "Enter the host's address first."
	elif Network.join(address, password_edit.text) != OK:
		message_label.text = "That address doesn't look right."
