extends Node

signal connected()
signal disconnected()
signal connection_error(reason: String)
signal message_received(msg_type: String, payload: Dictionary)

# Replace with your deployed Render.com WebSocket URL (e.g. "wss://another-battle-ws.onrender.com")
const DEFAULT_WEB_SERVER_URL := "wss://another-battle-ws.onrender.com"

var server_url: String = "ws://127.0.0.1:3006"
var _socket: WebSocketPeer = null
var _was_connected: bool = false
var _connecting: bool = false
var _connect_timer: float = 0.0
var _ping_timer: float = 0.0

func _ready() -> void:
	if OS.has_feature("web"):
		server_url = DEFAULT_WEB_SERVER_URL
		var query_ws = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('ws') || ''")
		if query_ws is String and query_ws.strip_edges() != "":
			server_url = query_ws.strip_edges()

func is_connected_to_server() -> bool:
	return _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN

func is_connecting() -> bool:
	return _connecting and _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING

func connect_to_server(url: String = "") -> void:
	if url.strip_edges() != "":
		server_url = url.strip_edges()
	disconnect_from_server(false)

	_socket = WebSocketPeer.new()
	var err := _socket.connect_to_url(server_url)
	if err != OK:
		_socket = null
		_connecting = false
		connection_error.emit(Loc.pick("Không thể khởi tạo kết nối WebSocket (%s).", "Unable to start WebSocket connection (%s).") % server_url)
		return
	_connecting = true
	_was_connected = false
	_connect_timer = 0.0

func disconnect_from_server(emit_signal: bool = true) -> void:
	if _socket != null:
		if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN or _socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
			_socket.close()
		_socket = null
	var prev_connected := _was_connected
	_was_connected = false
	_connecting = false
	if emit_signal and prev_connected:
		disconnected.emit()

func send_message(msg_type: String, payload: Dictionary = {}) -> bool:
	if not is_connected_to_server():
		return false
	var text := JSON.stringify({"type": msg_type, "payload": payload})
	return _socket.send_text(text) == OK

func _process(delta: float) -> void:
	if _socket == null:
		return

	_socket.poll()
	var state := _socket.get_ready_state()

	if state == WebSocketPeer.STATE_CONNECTING:
		_connect_timer += delta
		if _connect_timer > 45.0:
			disconnect_from_server(false)
			connection_error.emit(Loc.pick("Hết thời gian kết nối tới %s. Vui lòng bấm Kết nối lại!", "Connection timed out to %s. Please click Connect again!") % server_url)
		return

	if state == WebSocketPeer.STATE_OPEN:
		if _connecting:
			_connecting = false
			_was_connected = true
			_ping_timer = 0.0
			connected.emit()
		_ping_timer += delta
		if _ping_timer >= 15.0:
			_ping_timer = 0.0
			send_message("PING", {})
		while _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN and _socket.get_available_packet_count() > 0:
			var raw := _socket.get_packet().get_string_from_utf8()
			var parsed = JSON.parse_string(raw)
			if parsed is Dictionary:
				var msg_type := String(parsed.get("type", ""))
				if msg_type == "PONG":
					continue
				var payload: Dictionary = parsed.get("payload", {}) if parsed.get("payload", {}) is Dictionary else {}
				if msg_type != "":
					message_received.emit(msg_type, payload)
		return

	if state == WebSocketPeer.STATE_CLOSED:
		var was_conn := _was_connected
		var was_trying := _connecting
		_socket = null
		_was_connected = false
		_connecting = false
		if was_trying:
			if OS.has_feature("web"):
				connection_error.emit(Loc.pick("Không thể kết nối tới %s (máy chủ có thể đang khởi động, hãy thử Kết nối lại).", "Cannot connect to %s (server may be waking up, please retry).") % server_url)
			else:
				connection_error.emit(Loc.pick("Không thể kết nối tới %s. Hãy chạy `npm run dev:server`!", "Cannot connect to %s. Make sure `npm run dev:server` is running!") % server_url)
		elif was_conn:
			disconnected.emit()
