class_name SongPlayer
extends Node

## Plays one tune at a time by name. Normally from assets/audio/music. The browser version made by
## tools/release.py plays the small MIDI files instead, through tools/web/midi_player.js.

signal finished

const DIR := "res://assets/audio/music/%s.ogg"

var playing: bool:
	get: return bool(_midi.playing) and not _held if _midi else _player.playing

var _player: AudioStreamPlayer       ## recorded music
var _midi: JavaScriptObject          ## or a voice of the MIDI player
var _on_end: JavaScriptObject        ## has to be kept, or the browser cannot call back
var _held := false
var _song := ""
var _loop := false
var _db := 0.0
var _bus_db := 0.0

static func uses_midi() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.get_interface("HelioMidi") != null

func _ready() -> void:
	if uses_midi():
		_midi = JavaScriptBridge.get_interface("HelioMidi").voice()
		_on_end = JavaScriptBridge.create_callback(func(_args: Array) -> void: finished.emit())
		_midi.ended = _on_end
	else:
		_player = AudioStreamPlayer.new()
		_player.bus = "Music"
		_player.finished.connect(finished.emit)
		add_child(_player)

## Chooses the tune; play() starts it from the beginning.
func choose(song: String, loop: bool) -> void:
	_song = song
	_loop = loop
	if _midi:
		return
	var path := DIR % song
	_player.stream = load(path) if ResourceLoader.exists(path) else null
	if _player.stream == null:
		push_warning("Missing audio: " + path)
	elif _player.stream is AudioStreamOggVorbis:
		(_player.stream as AudioStreamOggVorbis).loop = loop

func play() -> void:
	hold(false)
	if _midi:
		_midi.play(_song, _loop)
	elif _player.stream:
		_player.play()

func stop() -> void:
	if _midi:
		_midi.stop()
	else:
		_player.stop()

## Pauses the tune, or lets it go on where it was.
func hold(on: bool) -> void:
	_held = on
	if _midi:
		_midi.pause(on)
	else:
		_player.stream_paused = on

func set_volume(db: float) -> void:
	_db = db
	if _midi:
		_midi.volume(db_to_linear(_db + _bus_db))
	else:
		_player.volume_db = db

## The browser's MIDI player knows nothing of Godot's volume settings, so they are handed on.
func set_bus_volume(db: float) -> void:
	_bus_db = db
	set_volume(_db)
