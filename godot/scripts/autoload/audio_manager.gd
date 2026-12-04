extends Node

var muted: bool = false
var _bgm_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}
var _bgm_cache: Dictionary = {}
var _current_bgm_key: String = ""
var _bgm_tween: Tween = null

const BGM_VOLUME_DB := -11.0

const BGM_PATHS := {
	"menu": "res://assets/sound/bgm_menu.wav",
	"battle": "res://assets/sound/bgm_battle.wav",
	"fallback": "res://assets/sound/background.mp3"
}

const SFX_PATHS := {
	"cannon": "res://assets/sound/cannon_shot.mp3",
	"splash": "res://assets/sound/water_splash.mp3",
	"sunk": "res://assets/sound/ship_sunk.mp3",
	"smoke": "res://assets/sound/smoke_bomb.mp3",
	"victory": "res://assets/sound/victory.mp3"
}

func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = BGM_VOLUME_DB
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	_voice_player.volume_db = -2.0
	add_child(_voice_player)

	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -5.0
		add_child(p)
		_sfx_pool.append(p)

	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_sfx_cache[key] = load(path)

	for key in BGM_PATHS.keys():
		var path: String = BGM_PATHS[key]
		if ResourceLoader.exists(path):
			var stream = load(path)
			if stream is AudioStreamMP3:
				stream.loop = true
			_bgm_cache[key] = stream

func _on_bgm_finished() -> void:
	if not muted and _bgm_player.stream != null:
		_bgm_player.play()

func play_bgm(track_key: String = "menu") -> void:
	var target_key := track_key if _bgm_cache.has(track_key) else "fallback"
	if not _bgm_cache.has(target_key):
		return

	if _current_bgm_key == target_key and _bgm_player.playing:
		return

	_current_bgm_key = target_key
	var next_stream: AudioStream = _bgm_cache[target_key]

	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()

	_bgm_player.stop()
	_bgm_player.stream = next_stream
	if muted:
		return

	_bgm_player.volume_db = -28.0
	_bgm_player.play()
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_bgm_player, "volume_db", BGM_VOLUME_DB, 0.75)

func ensure_bgm_playing() -> void:
	if _current_bgm_key == "":
		play_bgm("menu")
	elif not muted and _bgm_player.stream != null and not _bgm_player.playing:
		_bgm_player.play()

func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)
	if not muted:
		ensure_bgm_playing()

func toggle_mute() -> bool:
	set_muted(not muted)
	return muted

func play_sfx(key: String, pitch_scale: float = 1.0, volume_db: float = -5.0) -> void:
	if muted:
		return
	if not _sfx_cache.has(key):
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = _sfx_cache[key]
			p.pitch_scale = pitch_scale
			p.volume_db = volume_db
			p.play()
			return
	_sfx_pool[0].stream = _sfx_cache[key]
	_sfx_pool[0].pitch_scale = pitch_scale
	_sfx_pool[0].volume_db = volume_db
	_sfx_pool[0].play()

func play_commander_voice(commander_id: String, variant: String = "select") -> void:
	if muted:
		return
	var cmd := GameConstants.get_commander(commander_id)
	var prefix := String(cmd.get("voicePrefix", "kael_vance"))
	var path := "res://assets/sound/voices/%s_%s.wav" % [prefix, variant]
	if ResourceLoader.exists(path):
		var stream = load(path)
		if stream != null:
			_voice_player.stop()
			_voice_player.stream = stream
			_voice_player.play()
