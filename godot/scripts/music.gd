class_name Music
extends Node
## Two synced stems per track: the base always plays, the top fades in with intensity (vertical layering).
## Tracks crossfade; a hit ducks the music for a moment so the player's feedback wins the mix.

var track := ""
var intensity := false
var volume := 1.0  # linear, from settings
var _duck := 0.0  # dB, eases back to 0
var _base: AudioStreamPlayer
var _top: AudioStreamPlayer
var _tw: Tween


func _ready() -> void:
	_base = _mk()
	_top = _mk()


func _mk() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	add_child(p)
	return p


func play(name: String) -> void:
	if name == track:
		return
	track = name
	var ob := _base
	var ot := _top
	_base = _mk()
	_top = _mk()
	_base.stream = load("res://assets/music/%s_base.wav" % name)
	_top.stream = load("res://assets/music/%s_top.wav" % name)
	_base.volume_db = -40.0
	_top.volume_db = -80.0
	_base.play()
	_top.play()
	if _tw:
		_tw.kill()
	var tw := create_tween().set_parallel()
	tw.tween_property(_base, "volume_db", 0.0, 0.8)
	tw.tween_property(_top, "volume_db", 0.0 if intensity else -80.0, 0.8)
	tw.tween_property(ob, "volume_db", -60.0, 0.6)
	tw.tween_property(ot, "volume_db", -60.0, 0.6)
	tw.chain().tween_callback(func() -> void:
		ob.queue_free()
		ot.queue_free())


func set_intensity(on: bool) -> void:
	if on == intensity:
		return
	intensity = on
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(_top, "volume_db", 0.0 if on else -80.0, 1.0 if on else 2.4)


func duck() -> void:
	_duck = -10.0


func _process(delta: float) -> void:
	_duck = move_toward(_duck, 0.0, delta * 20.0)
	var i := AudioServer.get_bus_index("Music")
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volume, 0.0001)) + _duck)
		AudioServer.set_bus_mute(i, volume <= 0.0)
