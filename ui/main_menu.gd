extends Control
## Start screen: solo, host or join.

@export var war_picker: OptionButton
@export var unit_set_picker: OptionButton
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

func _list_wars() -> void:
	for path in SaveFiles.list():
		var state := SaveFiles.read(path)
		if not state.is_empty():
			_add_war("Continue %s, %s (played %s)" % [state["map_name"],
					GameClock.format_time(state["clock"]["hours"]), _format_date(FileAccess.get_modified_time(path))],
					{"save_path": path})
	var has_saves := war_picker.item_count > 0
	for path in ContentFiles.list(ContentFiles.MAPS):
		_add_war("New war: %s" % _read_name(path), {"map_path": path})
		if path == ContentFiles.DEFAULT_MAP and not has_saves:
			war_picker.select(war_picker.item_count - 1)
	for path in ContentFiles.list(ContentFiles.UNIT_SETS):
		unit_set_picker.add_item("Units: %s" % _read_name(path))
		unit_set_picker.set_item_metadata(unit_set_picker.item_count - 1, path)
		if path == ContentFiles.DEFAULT_UNIT_SET:
			unit_set_picker.select(unit_set_picker.item_count - 1)
	war_picker.item_selected.connect(func(_index: int): _update_unit_set_picker())
	_update_unit_set_picker()

func _add_war(label: String, war: Dictionary) -> void:
	war_picker.add_item(label)
	war_picker.set_item_metadata(war_picker.item_count - 1, war)

# Saved wars keep the units they started with
func _update_unit_set_picker() -> void:
	unit_set_picker.disabled = not war_picker.get_selected_metadata().has("map_path")

func _read_name(path: String) -> String:
	var file := DataFile.new()
	file.parse(FileAccess.get_file_as_string(path))
	return file.display_name if file.errors.is_empty() else "%s (broken)" % path.get_file()

func _format_date(unix_time: int) -> String:
	var local_time := unix_time + int(Time.get_time_zone_from_system()["bias"]) * 60
	return Time.get_datetime_string_from_unix_time(local_time, true).left(16)

# Null if it can't be played
func _get_picked_setup() -> WarSetup:
	var war: Dictionary = war_picker.get_selected_metadata()
	var setup: WarSetup
	if war.has("save_path"):
		setup = SaveFiles.read_setup(war["save_path"])
	else:
		setup = WarSetup.from_files(war["map_path"], unit_set_picker.get_selected_metadata())
	if setup.get_errors().is_empty():
		return setup
	message_label.text = "This war can't start:\n%s" % "\n".join(setup.get_errors().slice(0, 5))
	return null

func _get_picked_save_path() -> String:
	return war_picker.get_selected_metadata().get("save_path", "")

func _on_solo_pressed() -> void:
	var setup := _get_picked_setup()
	if setup != null:
		Network.start_solo(setup, _get_picked_save_path())

func _on_host_pressed() -> void:
	var setup := _get_picked_setup()
	if setup != null and Network.host(password_edit.text, setup, _get_picked_save_path()) != OK:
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
