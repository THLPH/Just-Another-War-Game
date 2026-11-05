extends Node
## Starts, joins and leaves matches. Autoloaded as `Network`.
##
## The host runs the whole simulation, everyone else sends orders and shows the result.
## Solo is just hosting with nobody else connected, so there's only one kind of match.
##
## Dedicated server: godot --headless --path . -- --server --password=secret

const PORT = 7777
const MAX_CLIENTS = 16
## Bump this when old and new builds can't play together anymore.
const PROTOCOL_VERSION = 1
## Seconds before giving up on a host that stopped answering.
const TIMEOUT = 10.0
const MATCH_SCENE = "res://match/match.tscn"
const MENU_SCENE = "res://ui/main_menu.tscn"

## True when running as a server with nobody playing on this machine.
var is_dedicated: bool = false
## Why the last match ended, for the menu to show.
var last_message: String = ""

var _password: String = ""
var _is_client: bool = false # Playing in someone else's match
var _is_match_loaded: bool = false
var _is_host_waiting: bool = false # The host is waiting for our password

@onready var _api: SceneMultiplayer = multiplayer

func _ready() -> void:
	_api.auth_callback = _on_auth_received
	_api.auth_timeout = TIMEOUT
	_api.peer_authenticating.connect(_on_peer_authenticating)
	_api.peer_authentication_failed.connect(func(_id: int): _on_connection_lost("Couldn't join the host."))
	_api.connection_failed.connect(_on_connection_lost.bind("Couldn't reach the host."))
	_api.server_disconnected.connect(_on_connection_lost.bind("Lost connection to the host."))

	if "--server" in OS.get_cmdline_user_args():
		_start_dedicated.call_deferred()

func start_solo() -> void:
	_enter_match(OfflineMultiplayerPeer.new(), "")

func host(password: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_CLIENTS)
	if error == OK:
		_enter_match(peer, password)
	return error

func join(address: String, password: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, PORT)
	if error == OK:
		var timeout_ms := int(TIMEOUT * 1000)
		peer.get_peer(MultiplayerPeer.TARGET_PEER_SERVER).set_timeout(0, timeout_ms, timeout_ms)
		_enter_match(peer, password)
		_is_client = true
	return error

## False while still waiting for the host to let us in.
func is_in_match() -> bool:
	return not _is_client or MultiplayerPeer.TARGET_PEER_SERVER in _api.get_peers()

func leave(message: String = "") -> void:
	last_message = message
	_is_client = false
	_is_match_loaded = false
	_is_host_waiting = false
	_api.multiplayer_peer.close()
	_api.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)

## The match calls this once it's ready to receive the host's units and cities.
func notify_match_loaded() -> void:
	_is_match_loaded = true
	_try_finish_joining()

func _enter_match(peer: MultiplayerPeer, password: String) -> void:
	last_message = ""
	_password = password
	_api.multiplayer_peer = peer
	get_tree().change_scene_to_file(MATCH_SCENE)

func _start_dedicated() -> void:
	is_dedicated = true
	var password := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--password="):
			password = argument.trim_prefix("--password=")
	var error := host(password)
	if error != OK:
		printerr("Couldn't start the server on port %d: %s" % [PORT, error_string(error)])
		get_tree().quit(1)
		return
	print("Server running on UDP port %d" % PORT)

func _on_peer_authenticating(_id: int) -> void:
	if _is_client:
		_is_host_waiting = true
		_try_finish_joining()

# The host starts sending units the moment we're in, so the match has to be loaded first
func _try_finish_joining() -> void:
	if _is_match_loaded and _is_host_waiting:
		_is_host_waiting = false
		_api.send_auth(MultiplayerPeer.TARGET_PEER_SERVER, var_to_bytes([PROTOCOL_VERSION, _password]))
		_api.complete_auth(MultiplayerPeer.TARGET_PEER_SERVER)

func _on_auth_received(id: int, data: PackedByteArray) -> void:
	if _is_client:
		leave(data.get_string_from_utf8()) # Hosts only send something back to turn us away
		return
	var refusal := _get_refusal(bytes_to_var(data))
	if refusal.is_empty():
		_api.complete_auth(id)
	else:
		_api.send_auth(id, refusal.to_utf8_buffer())

func _get_refusal(credentials: Variant) -> String:
	if not (credentials is Array and credentials.size() == 2):
		return "The host didn't understand us."
	if not is_same(credentials[0], PROTOCOL_VERSION):
		return "You and the host have different game versions."
	if not is_same(credentials[1], _password):
		return "Wrong password."
	return ""

func _on_connection_lost(message: String) -> void:
	if _is_client:
		_is_client = false # One lost connection can set off several signals
		leave.call_deferred(message)
