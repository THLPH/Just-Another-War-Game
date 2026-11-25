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
	solo_button.pressed.connect(_on_solo_pressed)
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	Network.join_failed.connect(_on_join_failed)
	message_label.text = Network.last_message

# Every entry remembers which map to use and which save to continue, if any
func _list_wars() -> void:
	for path in SaveFiles.list():
		var state := SaveFiles.read(path)
		if not state.is_empty():
			var map := MapData.parse(state["map"])
			_add_war("Continue %s, %s (played %s)" % [map.display_name,
					GameClock.format_time(state["clock"]["hours"]), _format_date(FileAccess.get_modified_time(path))],
					map, path)
	for path in MapFiles.list():
		var map := MapFiles.read(path)
		if map.errors.is_empty():
			_add_war("New war: %s" % map.display_name, map, "")
			if path == MapFiles.DEFAULT and SaveFiles.list().is_empty():
				war_picker.select(war_picker.item_count - 1)
		else:
			_add_war("Broken map: %s" % path.get_file(), map, "")

func _add_war(label: String, map: MapData, save_path: String) -> void:
	war_picker.add_item(label)
	war_picker.set_item_metadata(war_picker.item_count - 1, {"map": map, "save_path": save_path})

func _format_date(unix_time: int) -> String:
	var local_time := unix_time + int(Time.get_time_zone_from_system()["bias"]) * 60
	return Time.get_datetime_string_from_unix_time(local_time, true).left(16)

# Null if the picked map can't be played
func _get_picked_map() -> MapData:
	var map: MapData = war_picker.get_selected_metadata()["map"]
	if map.errors.is_empty():
		return map
	message_label.text = "This map has problems:\n%s" % "\n".join(map.errors.slice(0, 5))
	return null

func _on_solo_pressed() -> void:
	var map := _get_picked_map()
	if map != null:
		Network.start_solo(map, war_picker.get_selected_metadata()["save_path"])

func _on_host_pressed() -> void:
	var map := _get_picked_map()
	if map != null and Network.host(password_edit.text, map, war_picker.get_selected_metadata()["save_path"]) != OK:
		message_label.text = "Couldn't host. Is another match already running on this PC?"

func _on_join_pressed() -> void:
	var address := address_edit.text.strip_edges()
	if address.is_empty():
		message_label.text = "Enter the host's address first."
	elif Network.join(address, password_edit.text) != OK:
		message_label.text = "That address doesn't look right."
	else:
		message_label.text = "Connecting..."
		_set_buttons_disabled(true)

func _on_join_failed() -> void:
	message_label.text = Network.last_message
	_set_buttons_disabled(false)

func _set_buttons_disabled(is_disabled: bool) -> void:
	for button in [solo_button, host_button, join_button]:
		button.disabled = is_disabled
