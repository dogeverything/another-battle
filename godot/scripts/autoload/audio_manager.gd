extends Node

var muted: bool = false
var _bgm_decks: Array[AudioStreamPlayer] = []
var _active_deck: int = 0
var _crossfading: bool = false
var _voice_player: AudioStreamPlayer
var _tick_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}
var _bgm_cache: Dictionary = {}
var _voice_cache: Dictionary = {}
var _current_bgm_key: String = ""
var _bgm_tween: Tween = null

const BGM_VOLUME_DB := -11.0
const SILENT_DB := -42.0
const LOOP_CROSSFADE_SEC := 2.2

const BGM_PATHS := {
	"menu": "res://assets/sound/bgm_menu.ogg",
	"battle": "res://assets/sound/bgm_battle.ogg"
}

const SFX_PATHS := {
	"cannon": "res://assets/sound/cannon_shot.mp3",
	"splash": "res://assets/sound/water_splash.mp3",
	"sunk": "res://assets/sound/ship_sunk.mp3",
	"smoke": "res://assets/sound/smoke_bomb.mp3",
	"victory": "res://assets/sound/victory.mp3",
	"match_found": "res://assets/sound/match_found.mp3",
	"tick": "res://assets/sound/clock_tick.mp3"
}

func _ready() -> void:
	for i in range(2):
		var deck := AudioStreamPlayer.new()
		deck.bus = "Master"
		deck.volume_db = BGM_VOLUME_DB
		deck.finished.connect(_on_deck_finished.bind(i))
		add_child(deck)
		_bgm_decks.append(deck)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	_voice_player.volume_db = -2.0
	add_child(_voice_player)

	_tick_player = AudioStreamPlayer.new()
	_tick_player.bus = "Master"
	_tick_player.volume_db = -4.0
	add_child(_tick_player)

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
	_sfx_cache["ui_click"] = _build_tick_sfx()
	if _sfx_cache.has("tick"):
		var tick_stream = _sfx_cache["tick"]
		if tick_stream is AudioStreamMP3:
			tick_stream.loop = true
		_tick_player.stream = tick_stream
	else:
		_tick_player.stream = _sfx_cache["ui_click"]

static func _build_tick_sfx() -> AudioStreamWAV:
	# Synthesizes a crisp 38ms mechanical stopwatch tick in memory (zero external file needed)
	var sample_rate := 22050
	var count := int(sample_rate * 0.038)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var env := exp(-t * 145.0)
		var s := (sin(t * TAU * 2350.0) * 0.65 + sin(t * TAU * 4700.0) * 0.35) * env
		var val := clampi(int(round(s * 24000.0)), -32768, 32767)
		data.encode_s16(i * 2, val)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav

func _get_bgm_stream(track_key: String) -> AudioStream:
	if _bgm_cache.has(track_key):
		return _bgm_cache[track_key]
	if not BGM_PATHS.has(track_key):
		return null
	var path: String = BGM_PATHS[track_key]
	if not ResourceLoader.exists(path):
		return null
	var stream = load(path)
	if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
		stream.loop = false
	if stream != null:
		_bgm_cache[track_key] = stream
	return stream

func _process(_delta: float) -> void:
	if muted or _crossfading or _current_bgm_key == "":
		return
	var cur := _bgm_decks[_active_deck]
	if not cur.playing or cur.stream == null:
		return
	var total_len := cur.stream.get_length()
	if total_len <= LOOP_CROSSFADE_SEC + 1.0:
		return
	var pos := cur.get_playback_position()
	if total_len - pos <= LOOP_CROSSFADE_SEC:
		_crossfade_to_stream(cur.stream, LOOP_CROSSFADE_SEC)

func _on_deck_finished(deck_idx: int) -> void:
	# Safety fallback if a short track finishes without triggering crossfade
	if deck_idx == _active_deck and not _crossfading and not muted and _current_bgm_key != "":
		var cur := _bgm_decks[_active_deck]
		if cur.stream != null:
			cur.volume_db = BGM_VOLUME_DB
			cur.play()

func _crossfade_to_stream(next_stream: AudioStream, duration: float) -> void:
	var prev_idx := _active_deck
	var next_idx := 1 - _active_deck
	var prev_deck := _bgm_decks[prev_idx]
	var next_deck := _bgm_decks[next_idx]

	_active_deck = next_idx
	_crossfading = true

	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()

	next_deck.stop()
	next_deck.stream = next_stream
	next_deck.volume_db = SILENT_DB
	next_deck.play()

	_bgm_tween = create_tween()
	_bgm_tween.set_parallel(true)
	_bgm_tween.tween_property(next_deck, "volume_db", BGM_VOLUME_DB, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if prev_deck.playing:
		_bgm_tween.tween_property(prev_deck, "volume_db", SILENT_DB, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_bgm_tween.chain().tween_callback(func() -> void:
		if prev_idx != _active_deck:
			prev_deck.stop()
		_crossfading = false
	)

func play_bgm(track_key: String = "menu") -> void:
	var target_key := track_key if BGM_PATHS.has(track_key) else "menu"
	var next_stream := _get_bgm_stream(target_key)
	if next_stream == null:
		return

	var cur := _bgm_decks[_active_deck]
	if _current_bgm_key == target_key and cur.playing:
		return

	_current_bgm_key = target_key

	if muted:
		if _bgm_tween != null and _bgm_tween.is_valid():
			_bgm_tween.kill()
		_crossfading = false
		for d in _bgm_decks:
			d.stop()
		cur.stream = next_stream
		return

	if cur.playing:
		_crossfade_to_stream(next_stream, 0.9)
	else:
		if _bgm_tween != null and _bgm_tween.is_valid():
			_bgm_tween.kill()
		_crossfading = false
		cur.stream = next_stream
		cur.volume_db = SILENT_DB
		cur.play()
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(cur, "volume_db", BGM_VOLUME_DB, 0.75)

func ensure_bgm_playing() -> void:
	if _current_bgm_key == "":
		play_bgm("menu")
	elif not muted:
		var cur := _bgm_decks[_active_deck]
		if cur.stream != null and not cur.playing:
			cur.volume_db = BGM_VOLUME_DB
			cur.play()

func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)
	if muted:
		stop_countdown_tick()
	else:
		ensure_bgm_playing()

func start_countdown_tick() -> void:
	if muted or _tick_player == null or _tick_player.stream == null:
		return
	if not _tick_player.playing:
		_tick_player.play()

func stop_countdown_tick() -> void:
	if _tick_player != null and _tick_player.playing:
		_tick_player.stop()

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

func _play_voice_path(path: String) -> bool:
	var stream = _voice_cache.get(path, null)
	if stream == null and ResourceLoader.exists(path):
		stream = load(path)
		if stream != null:
			_voice_cache[path] = stream
	if stream != null:
		_voice_player.stop()
		_voice_player.stream = stream
		_voice_player.play()
		return true
	return false

func play_commander_voice(commander_id: String, variant: String = "select") -> void:
	if muted:
		return
	var cmd := GameConstants.get_commander(commander_id)
	var prefix := String(cmd.get("voicePrefix", "kael_vance"))
	var path := "res://assets/sound/voices/%s_%s.mp3" % [prefix, variant]
	if not ResourceLoader.exists(path) and variant == "skill":
		path = "res://assets/sound/voices/%s_select.mp3" % prefix
	_play_voice_path(path)

func play_soldier_voice(commander_id: String, skill_key: String) -> void:
	if muted:
		return
	var cmd := GameConstants.get_commander(commander_id)
	var lang := String(cmd.get("language", "en"))
	var key := skill_key.to_lower()
	for ext in ["mp3", "wav"]:
		var path := "res://assets/sound/voices/soldier_%s_%s.%s" % [lang, key, ext]
		if _play_voice_path(path):
			return
	play_sfx("ui_click", 1.3, -8.0)
