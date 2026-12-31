extends Node
## AudioDirector — plays generated ambience, mood music and one-shot effects.
## All streams live in res://assets/audio and are plain WAV files.

const AUDIO_DIR := "res://assets/audio/"
const SFX_VOICES := 12

var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _music_name: String = ""
var _amb: Dictionary = {}            # name -> AudioStreamPlayer
var _amb_target: Dictionary = {}     # name -> target linear volume
var _sfx: Array = []
var _sfx_next: int = 0
var _heartbeat: AudioStreamPlayer
var _heartbeat_level: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _make_player("Music")
	_heartbeat = _make_player("Heartbeat")
	for i in SFX_VOICES:
		_sfx.append(_make_player("Sfx%d" % i))


func _process(delta: float) -> void:
	for name in _amb.keys():
		var p: AudioStreamPlayer = _amb[name]
		var target: float = float(_amb_target.get(name, 0.0))
		var cur := db_to_linear(p.volume_db) if p.playing else 0.0
		cur = move_toward(cur, target, delta * 0.8)
		if cur <= 0.001 and target <= 0.0:
			if p.playing:
				p.stop()
		else:
			if not p.playing:
				p.play()
			p.volume_db = linear_to_db(maxf(cur, 0.0001))


func _make_player(node_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	add_child(p)
	return p


func _stream(sound: String) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	var path := AUDIO_DIR + sound + ".wav"
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	else:
		push_warning("Missing audio: %s" % path)
	_streams[sound] = s
	return s


func _looped(sound: String) -> AudioStream:
	var s := _stream(sound)
	if s is AudioStreamWAV and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s


# ------------------------------------------------------------------ Music
func play_music(sound: String, volume_db: float = -6.0) -> void:
	if _music_name == sound and _music.playing:
		return
	_music_name = sound
	var s := _looped(sound)
	if s == null:
		return
	_music.stream = s
	_music.volume_db = volume_db
	_music.play()


func stop_music() -> void:
	_music_name = ""
	_music.stop()


# ------------------------------------------------------------------ Ambience
func set_ambience(levels: Dictionary) -> void:
	# levels: { "amb_rain": linear 0..1, ... }. Anything not listed fades out.
	for name in _amb.keys():
		_amb_target[name] = float(levels.get(name, 0.0))
	for name in levels.keys():
		if not _amb.has(name):
			var p := _make_player("Amb_" + name)
			p.stream = _looped(name)
			_amb[name] = p
			_amb_target[name] = 0.0
			p.volume_db = -60.0
		_amb_target[name] = float(levels[name])


func stop_all_ambience() -> void:
	for name in _amb.keys():
		_amb_target[name] = 0.0


# ------------------------------------------------------------------ SFX
func sfx(sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _stream(sound)
	if s == null:
		return
	var p: AudioStreamPlayer = _sfx[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func footstep() -> void:
	sfx("footstep_%d" % (1 + randi() % 3), -9.0, randf_range(0.9, 1.1))


# ------------------------------------------------------------------ Heartbeat
func set_heartbeat(level: float) -> void:
	_heartbeat_level = clampf(level, 0.0, 1.0)
	if _heartbeat_level <= 0.02:
		if _heartbeat.playing:
			_heartbeat.stop()
		return
	if not _heartbeat.playing:
		_heartbeat.stream = _looped("heartbeat")
		_heartbeat.play()
	_heartbeat.volume_db = lerpf(-30.0, -6.0, _heartbeat_level)
	_heartbeat.pitch_scale = lerpf(0.85, 1.3, _heartbeat_level)
