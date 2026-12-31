extends Node

var game_mode: String = GameConstants.MODE_PVE_AI
var player_name: String = "Chỉ Huy"

# Player 0 (You / P1) and Player 1 (AI / P2 / Online Opponent)
var commanders: Array[String] = ["SPLITTER", "SONAR"]
var commander_was_random: Array[bool] = [false, false]
var boards: Array = [{}, {}]

# Selected Map & Terrain seed
var selected_map_id: String = GameConstants.DEFAULT_MAP_ID
var map_seed: int = 0

# Local PvP / Deploy flow tracking
var active_setup_player: int = 0
var current_turn: int = 0

# Online PvP tracking
var online_player_index: int = 0
var online_room_code: String = ""
var online_is_host: bool = false
var online_is_quick_match: bool = false
var online_players: Array = []
var pending_invite_room_code: String = ""

# Match result & stats
var winner_index: int = 0
var match_stats: Dictionary = {}

var _scene_cache: Dictionary = {}

func _ready() -> void:
	_reset_stats()
	if OS.has_feature("web"):
		_parse_web_invite_room_code()

func _parse_web_invite_room_code() -> void:
	var raw_code = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('room') || ''")
	if raw_code == null:
		return
	var code := String(raw_code).strip_edges().to_upper()
	var clean := ""
	for i in range(code.length()):
		var ch := code.substr(i, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			clean += ch
	if clean.length() >= 3 and clean.length() <= 8:
		pending_invite_room_code = clean
		JavaScriptBridge.eval("try { var u = new URL(window.location.href); u.searchParams.delete('room'); window.history.replaceState({}, '', u.toString()); } catch(e) {}")

func _reset_stats() -> void:
	match_stats = {
		"shotsFired": [0, 0],
		"shotsHit": [0, 0],
		"maxStreak": [0, 0],
		"turnsPlayed": 0
	}

func reset_match(mode: String) -> void:
	game_mode = mode
	commanders = ["SPLITTER", "SONAR"]
	commander_was_random = [false, false]
	boards = [{}, {}]
	selected_map_id = GameConstants.DEFAULT_MAP_ID
	map_seed = randi() & 0x7FFFFFFF
	online_is_quick_match = false
	active_setup_player = 0
	current_turn = 0
	winner_index = 0
	_reset_stats()

func set_selected_map(map_id: String, seed_val: int = -1) -> void:
	selected_map_id = map_id if GameConstants.MAPS.has(map_id) else GameConstants.DEFAULT_MAP_ID
	if seed_val >= 0:
		map_seed = seed_val
	else:
		map_seed = randi() & 0x7FFFFFFF

func get_map_config() -> Dictionary:
	return GameConstants.get_map(selected_map_id)

func apply_planned_traps_for_match() -> void:
	CommanderSkills.apply_planned_traps_to_enemy(boards[0], boards[1])
	CommanderSkills.apply_planned_traps_to_enemy(boards[1], boards[0])

func precache_scene(path: String, packed: PackedScene) -> void:
	if packed != null:
		_scene_cache[path] = packed

func go_to_scene(path: String) -> void:
	if not _scene_cache.has(path):
		var packed := load(path)
		if packed is PackedScene:
			_scene_cache[path] = packed
	var cached = _scene_cache.get(path, null)
	if cached is PackedScene:
		get_tree().change_scene_to_packed(cached)
	else:
		get_tree().change_scene_to_file(path)

func return_to_menu(leave_online_room: bool = false) -> void:
	if leave_online_room and game_mode == GameConstants.MODE_ONLINE_PVP and NetworkManager.is_connected_to_server():
		NetworkManager.send_message("LEAVE_ROOM", {})
	NetworkManager.disconnect_from_server(false)
	go_to_scene(GameConstants.SCENE_MENU)

func get_my_index() -> int:
	if game_mode == GameConstants.MODE_ONLINE_PVP:
		return online_player_index
	return 0
