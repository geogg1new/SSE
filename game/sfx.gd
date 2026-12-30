extends Node
## Звук: короткие эффекты, рабочие петли инструмента и музыка.

var volume := .8
var music_on := true
var _pool: Array[AudioStreamPlayer] = []
var _loops := {}
var _music: AudioStreamPlayer
var _cache := {}


func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -16
	add_child(_music)
	_music.stream = _snd("music")
	if _music.stream and "loop" in _music.stream: _music.stream.loop = true
	_music.play()
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, .0001)))
	_music.stream_paused = not music_on


## Во время видеоурока музыка уступает голосу.
func quiet(on: bool) -> void:
	_music.volume_db = -30.0 if on else -16.0


func _snd(n: String) -> AudioStream:
	if not _cache.has(n):
		_cache[n] = load("res://assets/snd/%s.%s" % [n, "wav" if ResourceLoader.exists("res://assets/snd/%s.wav" % n) else "res"])
	return _cache[n]


func play(n: String, db := 0.0, pitch := 1.0) -> void:
	for p in _pool:
		if not p.playing:
			p.stream = _snd(n)
			p.volume_db = db
			p.pitch_scale = pitch
			p.play()
			return


## Петля инструмента: работает, пока каждый кадр вызывают с on = true.
func loop(n: String, on: bool, db := -8.0, pitch := 1.0) -> void:
	if not _loops.has(n):
		if not on: return
		var p := AudioStreamPlayer.new()
		var s := _snd(n).duplicate()
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		p.stream = s
		add_child(p)
		_loops[n] = p
	var q: AudioStreamPlayer = _loops[n]
	q.volume_db = db
	q.pitch_scale = pitch
	if on and not q.playing: q.play()
	elif not on and q.playing: q.stop()


func stop_loops() -> void:
	for n in _loops: _loops[n].stop()
