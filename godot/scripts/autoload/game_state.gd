extends Node

var game_mode: String = GameConstants.MODE_PVE_AI
var player_name: String = "Chỉ Huy"

# Player 0 (You / P1) and Player 1 (AI / P2 / Online Opponent)
var commanders: Array[String] = ["SPLITTER", "SONAR"]
var commander_was_random: Array[bool] = [false, false]
var boards: Array = [{}, {}]

# Local PvP / Deploy flow tracking
var active_setup_player: int = 0
var current_turn: int = 0

# Online PvP tracking
var online_player_index: int = 0
var online_room_code: String = ""
var online_is_host: bool = false
var online_players: Array = []

# Match result & stats
var winner_index: int = 0
var match_stats: Dictionary = {
	"shotsFired": [0, 0],
	"shotsHit": [0, 0],
	"maxStreak": [0, 0],
	"turnsPlayed": 0,
	"winnerName": "",
	"loserName": ""
}

func reset_match(mode: String) -> void:
	game_mode = mode
	commanders = ["SPLITTER", "SONAR"]
	commander_was_random = [false, false]
	boards = [{}, {}]
	active_setup_player = 0
	current_turn = 0
	winner_index = 0
	match_stats = {
		"shotsFired": [0, 0],
		"shotsHit": [0, 0],
		"maxStreak": [0, 0],
		"turnsPlayed": 0,
		"winnerName": "",
		"loserName": ""
	}

var _scene_cache: Dictionary = {}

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

func get_my_index() -> int:
	if game_mode == GameConstants.MODE_ONLINE_PVP:
		return online_player_index
	return 0
