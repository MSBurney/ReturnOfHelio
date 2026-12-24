extends Node

## Music, jingles and sound effects. Files are looked up by name in assets/audio;
## replace a file (or rerun tools/audio/gen_audio.py) to change a sound.

const SFX_DIR := "res://assets/audio/sfx/%s.wav"
const VOICES := 12

var _music := SongPlayer.new()
var _jingle := SongPlayer.new()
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
	add_child(_music)
	add_child(_jingle)
	_jingle.finished.connect(resume_music)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)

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
	_music.stop()
	_music.choose(track, true)
	if not _jingle.playing:
		_music.play()

## One-shot tune. The music stops underneath it, or pauses and picks up again afterwards.
func play_jingle(n: String, stop_music: bool) -> void:
	if stop_music:
		_music.stop()
		_track = ""
	else:
		_music.hold(true)
	_jingle.choose(n, false)
	_jingle.play()

func resume_music() -> void:
	if _track == "":
		return
	_jingle.stop()
	_music.hold(false)
	if not _music.playing:
		_music.play()

func stop_music() -> void:
	_track = ""
	_music.stop()
	_jingle.stop()

## Quieter music under the pause menu. Changing scenes always ends it, see GameState.go().
func duck(on: bool) -> void:
	_music.set_volume(-9.0 if on else 0.0)

func set_bus_volume(bus: String, db: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, db)
		AudioServer.set_bus_mute(i, db <= -79.0)
	var music := AudioServer.get_bus_volume_db(0) + AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	_music.set_bus_volume(music)
	_jingle.set_bus_volume(music)
