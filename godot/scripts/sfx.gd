class_name Sfx
extends Node
## Plays the effects rendered from the prototype's synth (assets/sfx). A small pool lets sounds overlap.

const NAMES := ["jump", "wj", "land", "eat", "hit", "alert", "sweep", "stomp", "snap", "unlock", "exit", "sizzle", "die", "gate", "locked", "whoosh", "dash", "skid", "throw", "splat", "squish", "clang", "roar", "crash", "slam", "steam", "thunder", "check", "bossHit", "ui", "tick", "step", "combo", "tip", "back"]

var muted := false
var silent := false  # the menu demo plays without sound
var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _amb: AudioStreamPlayer


func _ready() -> void:
	for n in NAMES:
		var path := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_amb = AudioStreamPlayer.new()
	_amb.bus = "Amb"
	add_child(_amb)


func play(n: String, vol_db := 0.0, pitch := 1.0) -> void:
	if muted or silent or not _streams.has(n):
		return
	for p in _pool:
		if not p.playing:
			p.stream = _streams[n]
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return


## Same sound, slightly different pitch each time, so repeats don't grate.
func play_v(n: String, vol_db := 0.0, spread := 0.07) -> void:
	play(n, vol_db, 1.0 + randf_range(-spread, spread))


func ambience(theme: String) -> void:
	var s: AudioStreamWAV = load("res://assets/sfx/amb_%s.wav" % theme)
	if s == null:
		return
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = s.data.size() / 2
	_amb.stream = s
	_amb.volume_db = -4.0
	_amb.play()


## Master mute (the M key); per-bus volumes come from the settings.
func set_muted(m: bool) -> void:
	muted = m
	AudioServer.set_bus_mute(0, m)
