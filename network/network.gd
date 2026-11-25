extends Node
## Starts, joins and leaves matches. Autoloaded as `Network`.
##
## The host runs the whole simulation, everyone else sends orders and shows the result.
## Solo is just hosting with nobody else connected, so there's only one kind of match.
##
## Dedicated server: godot --headless --path . -- --server --password=secret
## It carries on with the latest saved war, add --new to start over, and
## --map=res://maps/channel.json to pick a map.

## About to leave the match, everything is still there.
signal leaving
## Couldn't join after all. `last_message` says why.
signal join_failed

const PORT = 7777
const MAX_CLIENTS = 16
## Bump this when old and new builds can't play together anymore.
const PROTOCOL_VERSION = 3
## Seconds before giving up on a host that stopped answering.
const TIMEOUT = 10.0
const JOIN_TIMEOUT = 30.0 ## Longer, the host sends the map in this time
const MATCH_SCENE = "res://match/match.tscn"
const PLAYER_ID_FILE = "user://player_id.txt"
const MENU_SCENE = "res://ui/main_menu.tscn"

## True when running as a server with nobody playing on this machine.
var is_dedicated: bool = false
## Why the last match ended, for the menu to show.
var last_message: String = ""
## The saved war to continue, or empty for a new one.
var save_path: String = ""
## The map being played.
var map_data: MapData

var _password: String = ""
var _player_ids: Dictionary[int, String] = {} # Host only, by network ID
var _is_client: bool = false # Playing in someone else's match
var _is_let_in: bool = false # The host accepted us and sent the map

@onready var _api: SceneMultiplayer = multiplayer

func _ready() -> void:
	_api.auth_callback = _on_auth_received
	_api.auth_timeout = JOIN_TIMEOUT
	_api.peer_disconnected.connect(func(id: int): _player_ids.erase(id))
	_api.peer_authenticating.connect(_on_peer_authenticating)
	_api.peer_authentication_failed.connect(func(_id: int): _on_connection_lost("Couldn't join the host."))
	_api.connection_failed.connect(_on_connection_lost.bind("Couldn't reach the host."))
	_api.server_disconnected.connect(_on_connection_lost.bind("Lost connection to the host."))

	if "--server" in OS.get_cmdline_user_args():
		_start_dedicated.call_deferred()

func start_solo(map: MapData, war_path: String = "") -> void:
	map_data = map
	save_path = war_path
	_use_peer(OfflineMultiplayerPeer.new(), "")
	get_tree().change_scene_to_file(MATCH_SCENE)

func host(password: String, map: MapData, war_path: String = "") -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_CLIENTS)
	if error == OK:
		map_data = map
		save_path = war_path
		_use_peer(peer, password)
		get_tree().change_scene_to_file(MATCH_SCENE)
	return error

## The match starts once the host has let us in and sent the map.
func join(address: String, password: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, PORT)
	if error == OK:
		var timeout_ms := int(TIMEOUT * 1000)
		peer.get_peer(MultiplayerPeer.TARGET_PEER_SERVER).set_timeout(0, timeout_ms, timeout_ms)
		_use_peer(peer, password)
		_is_client = true
	return error

## Host only. Stays the same between sessions, so players get their own nation back.
func get_player_id(peer: int) -> String:
	return _player_ids[peer]

func leave(message: String = "") -> void:
	leaving.emit()
	last_message = message
	_close_connection()
	get_tree().change_scene_to_file(MENU_SCENE)

## The match calls this once it's ready to receive the host's units and cities.
func notify_match_loaded() -> void:
	if _is_client:
		_api.complete_auth(MultiplayerPeer.TARGET_PEER_SERVER)

func _use_peer(peer: MultiplayerPeer, password: String) -> void:
	last_message = ""
	_password = password
	_api.multiplayer_peer = peer
	_player_ids = {MultiplayerPeer.TARGET_PEER_SERVER: _get_own_player_id()}

func _start_dedicated() -> void:
	is_dedicated = true
	var password := ""
	var map_path := MapFiles.DEFAULT
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--password="):
			password = argument.trim_prefix("--password=")
		elif argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	var saves := SaveFiles.list()
	var is_new := saves.is_empty() or "--new" in OS.get_cmdline_user_args()
	var map := MapFiles.read(map_path) if is_new else MapData.parse(SaveFiles.read(saves[0])["map"])
	if not map.errors.is_empty():
		printerr("Can't use this map:\n%s" % "\n".join(map.errors))
		get_tree().quit(1)
		return
	var error := host(password, map, "" if is_new else saves[0])
	if error != OK:
		printerr("Couldn't start the server on port %d: %s" % [PORT, error_string(error)])
		get_tree().quit(1)
		return
	print("Server running on UDP port %d" % PORT)

# Joining goes: we send our credentials, the host answers with the map, we load the match.
# Only then are we really in, because the host starts sending units that very moment
func _on_peer_authenticating(_id: int) -> void:
	if _is_client:
		_api.send_auth(MultiplayerPeer.TARGET_PEER_SERVER,
				var_to_bytes([PROTOCOL_VERSION, _password, _get_own_player_id()]))

func _on_auth_received(id: int, data: PackedByteArray) -> void:
	if _is_client:
		_on_host_answered(bytes_to_var(data))
		return
	var credentials = bytes_to_var(data)
	var refusal := _get_refusal(credentials)
	if refusal.is_empty():
		_player_ids[id] = _make_unique(credentials[2])
		var map := map_data.text.to_utf8_buffer()
		_api.send_auth(id, var_to_bytes(["", map.size(), map.compress(FileAccess.COMPRESSION_ZSTD)]))
		_api.complete_auth(id)
	else:
		_api.send_auth(id, var_to_bytes([refusal]))

func _on_host_answered(answer: Array) -> void:
	if not answer[0].is_empty():
		_on_connection_lost(answer[0])
		return
	map_data = MapData.parse(answer[2].decompress(answer[1], FileAccess.COMPRESSION_ZSTD).get_string_from_utf8())
	if map_data.errors.is_empty():
		_is_let_in = true
		get_tree().change_scene_to_file(MATCH_SCENE)
	else:
		_on_connection_lost("The host's map doesn't work with this version.")

func _get_refusal(credentials: Variant) -> String:
	if not (credentials is Array and credentials.size() == 3 and credentials[2] is String):
		return "The host didn't understand us."
	if not is_same(credentials[0], PROTOCOL_VERSION):
		return "You and the host have different game versions."
	if not is_same(credentials[1], _password):
		return "Wrong password."
	return ""

func _on_connection_lost(message: String) -> void:
	if _is_client:
		_is_client = false # One lost connection can set off several signals
		if _is_let_in:
			leave.call_deferred(message)
		else:
			_give_up_joining.call_deferred(message)

# Still in the menu, so there's no match to leave
func _give_up_joining(message: String) -> void:
	last_message = message
	_close_connection()
	join_failed.emit()

func _close_connection() -> void:
	_is_client = false
	_is_let_in = false
	_api.multiplayer_peer.close()
	_api.multiplayer_peer = OfflineMultiplayerPeer.new()

func _get_own_player_id() -> String:
	if not FileAccess.file_exists(PLAYER_ID_FILE):
		var file := FileAccess.open(PLAYER_ID_FILE, FileAccess.WRITE)
		file.store_string(Crypto.new().generate_random_bytes(16).hex_encode())
		file.close()
	return FileAccess.get_file_as_string(PLAYER_ID_FILE)

# Two copies of the game on one PC share an ID, tell them apart so both get a seat
func _make_unique(player_id: String) -> String:
	while player_id in _player_ids.values():
		player_id += "+"
	return player_id
