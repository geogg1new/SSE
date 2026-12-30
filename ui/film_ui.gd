class_name FilmUI
extends Screen
## Видеоурок: сцены view/film, субтитры, перемотка и озвучка.
## Озвучка: файлы d01_1.mp3 (день, номер сцены; можно ogg и wav) в папке voice рядом с игрой или в res://assets/voice.
## Есть файл: сцена длится столько, сколько говорит диктор. Нет файла: по длине субтитров.

const PARTS := ["res://view/film/days_01_05.gd", "res://view/film/days_06_10.gd", "res://view/film/days_11_15.gd", "res://view/film/extra.gd"]
var day := 1
var film: FilmKit
var says := []               # текст каждой сцены
var lens := []               # длина каждой сцены, секунды
var voices := []             # AudioStream или null
var i := 0
var time := 0.0              # секунды внутри сцены
var playing := true
var speed := 1.0
var sub: Label
var bar: HSlider
var clock: Label
var play_b: Button
var face: Portrait
var _voice: AudioStreamPlayer
var _drag := false


static func make(d: int) -> FilmKit:
	var f: FilmKit = load(PARTS[(d - 1) / 5]).new()
	f.day = d
	return f


static func length(d: int, n: int) -> float:
	return Game.film[str(d)][n].length() / 14.0 + 1.2


static func voice(d: int, n: int) -> AudioStream:
	var f := "d%02d_%d" % [d, n + 1]
	for dir in [OS.get_executable_path().get_base_dir().path_join("voice"), "res://assets/voice"]:
		for e in ["mp3", "ogg", "wav"]:
			var p := "%s/%s.%s" % [dir, f, e]
			if dir.begins_with("res"):
				if ResourceLoader.exists(p): return load(p)
			elif FileAccess.file_exists(p):
				match e:
					"mp3": return AudioStreamMP3.load_from_file(p)
					"ogg": return AudioStreamOggVorbis.load_from_file(p)
					"wav": return AudioStreamWAV.load_from_file(p)
	return null


func build() -> void:
	says = Game.film[str(day)]
	for n in says.size():
		var s := voice(day, n)
		voices.append(s)
		lens.append(s.get_length() + .7 if s else length(day, n))
	var v := frame("Видеоурок. " + Game.lesson(day).title, Vector2(1000, 706), .93)
	v.add_theme_constant_override("separation", 6)
	film = make(day)
	film.custom_minimum_size = Vector2(832, 468)
	film.size_flags_horizontal = SIZE_SHRINK_CENTER
	film.clip_contents = true
	film.mouse_filter = MOUSE_FILTER_STOP
	film.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: toggle())
	v.add_child(film)
	var h := row(v, 14)
	h.custom_minimum_size.y = 84
	face = Portrait.new()
	h.add_child(face)
	face.show_who(Brain.TEACHER[day], 84)
	sub = txt(h, "", 20)
	sub.size_flags_vertical = SIZE_SHRINK_CENTER
	var c := row(v, 8)
	play_b = btn(c, "Пауза", toggle, true, 16, false)
	play_b.custom_minimum_size.x = 104
	btn(c, "<", func(): jump(i - 1 if time < 1.5 else i), false, 16, false)
	btn(c, ">", func(): jump(i + 1), false, 16, false)
	bar = HSlider.new()
	bar.max_value = total()
	bar.step = .01
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.focus_mode = FOCUS_NONE
	bar.drag_started.connect(func(): _drag = true)
	bar.drag_ended.connect(func(_x):
		_drag = false
		seek(bar.value))
	c.add_child(bar)
	clock = txt(c, "", 16, UI.MUTED)
	clock.size_flags_horizontal = SIZE_SHRINK_END
	clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	var sp := btn(c, "x1", Callable(), false, 16, false)
	sp.pressed.connect(func():
		speed = {1.0: 1.5, 1.5: 2.0, 2.0: 1.0}[speed]
		sp.text = "x%s" % str(speed).trim_suffix(".0")
		_voice.pitch_scale = speed)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	Sfx.quiet(true)
	closed.connect(func(): Sfx.quiet(false))
	jump(0)


func total() -> float:
	var s := 0.0
	for x in lens: s += x
	return s


func before(n: int) -> float:
	var s := 0.0
	for k in n: s += lens[k]
	return s


func toggle() -> void:
	if ended():
		jump(0)
		return
	playing = not playing
	_voice.stream_paused = not playing
	_paint()


func ended() -> bool:
	return i == says.size() - 1 and time >= lens[i]


func jump(n: int, at := 0.0) -> void:
	i = clampi(n, 0, says.size() - 1)
	time = at
	playing = true
	_voice.stop()
	_voice.stream = voices[i]
	if voices[i]:
		_voice.stream_paused = false
		_voice.play(minf(at, voices[i].get_length() - .05))
		_voice.pitch_scale = speed
	_paint()


func seek(sec: float) -> void:
	var n := 0
	while n < says.size() - 1 and sec >= lens[n]:
		sec -= lens[n]
		n += 1
	jump(n, minf(sec, lens[n] - .05))


func _paint() -> void:
	play_b.text = "Сначала" if ended() else ("Пауза" if playing else "Смотреть")


## Субтитры идут по предложениям, время делится по их длине.
static func phrase(s: String, k: float) -> String:
	var l := []
	var cur := ""
	for x in s.split(" "):
		cur += (" " if cur else "") + x
		if x.right(1) in [".", "?", "!"] and cur.length() > 34:
			l.append(cur)
			cur = ""
	if cur:
		if l and cur.length() < 26: l[-1] += " " + cur
		else: l.append(cur)
	var at := k * s.length()
	for x in l:
		at -= x.length() + 1
		if at <= 0: return x
	return l[-1]


func _process(dt: float) -> void:
	if main.stack.is_empty(): return
	if playing and not _drag and main.stack.back() == self:
		time += dt * speed
		if time >= lens[i]:
			if i < says.size() - 1: jump(i + 1)
			else:
				time = lens[i]
				playing = false
				_seen()
				_paint()
	film.at_time(day, i, Game.lesson(day).cards[i].t, time, lens[i], playing)
	sub.text = phrase(says[i], clampf(time / (lens[i] - 1.0), 0, .999))
	if playing and time < lens[i] - 1: face.person.say_for(.2)
	if not _drag: bar.set_value_no_signal(before(i) + time)
	clock.text = "%s / %s" % [mmss(bar.value), mmss(total())]


static func mmss(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]


func _seen() -> void:
	Game.flags["film%d" % day] = true


func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or main.stack.is_empty() or main.stack.back() != self: return
	match e.physical_keycode:
		KEY_SPACE: toggle()
		KEY_LEFT: seek(maxf(before(i) + time - 5, 0))
		KEY_RIGHT: seek(minf(before(i) + time + 5, total() - .1))
		_: return
	get_viewport().set_input_as_handled()


## Живая картинка для карточки лекции: одна сцена по кругу, без голоса.
class Clip extends VBoxContainer:
	var film: FilmKit
	var day := 1
	var num := 0
	var time := 0.0

	func _process(dt: float) -> void:
		var d := FilmUI.length(day, num)
		time += dt * 1.15
		if time > d + 1.5: time = 0
		film.at_time(day, num, Game.lesson(day).cards[num].t, minf(time, d - .3), d, false)


static func clip(parent: Node, d: int, n: int, w := 500.0) -> Clip:
	var c := Clip.new()
	c.day = d
	c.num = n
	c.film = make(d)
	c.film.custom_minimum_size = Vector2(w, w * 9 / 16)
	c.film.clip_contents = true
	c.film.mouse_filter = MOUSE_FILTER_IGNORE
	c.add_child(c.film)
	c.size_flags_vertical = SIZE_SHRINK_BEGIN
	parent.add_child(c)
	return c
