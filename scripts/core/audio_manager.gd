extends Node

## Music, jingles and sound effects. Files are looked up by name in assets/audio;
## replace a file (or rerun tools/audio/gen_audio.py) to change a sound.

const MUSIC_DIR := "res://assets/audio/music/%s.ogg"
const SFX_DIR := "res://assets/audio/sfx/%s.wav"
const VOICES := 12

var _music: AudioStreamPlayer
var _jingle: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _track := ""
var _recent: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	_music = _player("Music")
	_jingle = _player("Music")
	_jingle.finished.connect(resume_music)
	for i in VOICES:
		_voices.append(_player("SFX"))

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func _stream(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
		if _cache[path] == null:
			push_warning("Missing audio: " + path)
	return _cache[path]

func play_sfx(n: String, volume_db: float = 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_recent.get(n, -1000)) < 35:      # identical sounds in the same instant just get louder
		return
	_recent[n] = now
	var s := _stream(SFX_DIR % n)
	if s == null:
		return
	var pick := _voices[0]
	for v in _voices:
		if not v.playing:
			pick = v
			break
		if v.get_playback_position() > pick.get_playback_position():
			pick = v
	pick.stream = s
	pick.volume_db = volume_db
	pick.play()

func play_music(track: String) -> void:
	if track == _track and (_music.playing or _jingle.playing):
		return
	_track = track
	var s := _stream(MUSIC_DIR % track)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_music.stream = s
	_music.volume_db = 0.0
	_music.stream_paused = false
	if s and not _jingle.playing:
		_music.play()

## One-shot tune. The music stops underneath it, or pauses and picks up again afterwards.
func play_jingle(n: String, stop_music: bool) -> void:
	if stop_music:
		_music.stop()
		_track = ""
	else:
		_music.stream_paused = true
	_jingle.stream = _stream(MUSIC_DIR % n)
	_jingle.play()

func resume_music() -> void:
	if _track == "":
		return
	_jingle.stop()
	_music.stream_paused = false
	if not _music.playing:
		_music.play()

func stop_music() -> void:
	_track = ""
	_music.stop()
	_jingle.stop()

func duck(on: bool) -> void:
	_music.volume_db = -9.0 if on else 0.0

func set_bus_volume(bus: String, db: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, db)
		AudioServer.set_bus_mute(i, db <= -79.0)
