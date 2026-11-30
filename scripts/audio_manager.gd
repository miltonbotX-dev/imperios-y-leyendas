extends Node

const SETTINGS_PATH := "user://settings.json"

var muted := false
var music_muted := false
var sfx_muted := false
var _music: AudioStreamPlayer
var _streams: Dictionary = {}


func _ready() -> void:
	_load_settings()
	_streams = {
		"music": load("res://assets/audio/music_ayllu.ogg"),
		"ui": load("res://assets/audio/sfx_ui.ogg"),
		"build": load("res://assets/audio/sfx_build.ogg"),
		"collect": load("res://assets/audio/sfx_collect.ogg"),
		"upgrade": load("res://assets/audio/sfx_upgrade.ogg"),
		"alert": load("res://assets/audio/sfx_alert.ogg"),
		"quest": load("res://assets/audio/sfx_quest.ogg"),
		"ready": load("res://assets/audio/sfx_ready.ogg"),
	}
	_music = AudioStreamPlayer.new()
	var music_stream = _streams["music"]
	if music_stream != null:
		music_stream = music_stream.duplicate()
		if "loop" in music_stream:
			music_stream.loop = true
		_music.stream = music_stream
	_music.volume_db = -10.0
	_music.bus = "Master"
	add_child(_music)
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.sfx_needed.connect(play)
	tree_exiting.connect(_cleanup)


func music_on() -> bool:
	return not muted and not music_muted


func sfx_on() -> bool:
	return not muted and not sfx_muted


func start_music() -> void:
	if not music_on():
		if _music.playing:
			_music.stop()
		return
	if not _music.playing:
		_music.play()


func stop_music() -> void:
	_music.stop()


func play(kind: String) -> void:
	if kind == "music":
		start_music()
		return
	if not sfx_on():
		return
	if not _streams.has(kind) or _streams[kind] == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _streams[kind]
	p.volume_db = -4.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func toggle_mute() -> void:
	set_muted(not muted)


func set_muted(value: bool) -> void:
	muted = value
	_save_settings()
	_apply()


func set_music_muted(value: bool) -> void:
	music_muted = value
	if not music_muted:
		muted = false
	_save_settings()
	_apply()


func set_sfx_muted(value: bool) -> void:
	sfx_muted = value
	if not sfx_muted:
		muted = false
	_save_settings()
	_apply()


func _apply() -> void:
	if music_on():
		start_music()
	else:
		stop_music()


func _cleanup() -> void:
	if _music != null:
		_music.stop()
	for c in get_children():
		if c is AudioStreamPlayer:
			(c as AudioStreamPlayer).stop()


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		muted = bool(parsed.get("muted", false))
		music_muted = bool(parsed.get("music_muted", false))
		sfx_muted = bool(parsed.get("sfx_muted", false))


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"muted": muted,
		"music_muted": music_muted,
		"sfx_muted": sfx_muted,
	}))
