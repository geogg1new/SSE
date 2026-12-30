class_name LessonUI
extends Screen
## Лекция: карточки с быстрым вопросом, потом тест. Тот же экран принимает рубежный контроль.

const TEST := 5
const RK := 10
var rk := 0                  # 0 лекция, 1 или 2 рубежный контроль
var cards := []
var ci := 0
var qs := []
var qi := 0
var right := 0
var body: VBoxContainer
var bar: ProgressBar
var who := "te"
var id := 1                  # номер лекции: день или урок сверх календаря


func build() -> void:
	can_close = false
	who = Game.teacher()
	id = Game.lesson_id()
	body = frame("Рубежный контроль %d" % rk if rk else Game.lesson(id).title, Vector2(1100, 660), .9)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	bar.add_theme_stylebox_override("background", UI.style(UI.INK, UI.INK, 0, 4, 0))
	bar.add_theme_stylebox_override("fill", UI.style(UI.BLUE, UI.BLUE, 0, 4, 0))
	body.add_child(bar)
	body = scroll(body, 14)
	if rk: _start_test()
	else:
		cards = Game.lesson(id).cards
		_intro()


func _step(n: float, of: float) -> void:
	bar.max_value = of
	bar.create_tween().tween_property(bar, "value", n, .25)
	wipe(body)


## Начало: видеоурок или сразу карточки. После видео можно идти на тест.
func _intro() -> void:
	_step(0, cards.size() + TEST)
	var sec := 0.0
	for n in cards.size(): sec += FilmUI.length(id, n)
	var seen: bool = Game.flags.get("film%d" % id, false)
	_teacher("Экран видишь? Смотри. Потом спрошу." if not seen else "Посмотрели. Теперь проверим, что осталось в голове.")
	var h := row(body, 24)
	FilmUI.clip(h, id, 0, 560)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	h.add_child(v)
	txt(v, "Видеоурок, %s" % FilmUI.mmss(sec), 26, UI.WHITE, true)
	txt(v, "Вся тема в движении. Можно мотать, ставить на паузу и смотреть ещё раз из методички (H).", 18, UI.MUTED)
	btn(v, "Смотреть ещё раз" if seen else "Смотреть видеоурок", func():
		var f := FilmUI.new()
		f.day = id
		main.open(f)
		f.closed.connect(_intro), not seen, 21)
	btn(v, "Разобрать по карточкам", _card, seen, 19)
	if seen: btn(v, "Сразу на тест", _start_test, false, 19)


func _teacher(t: String) -> void:
	var h := row(body, 16)
	var p := Portrait.new()
	h.add_child(p)
	p.show_who(who, 130)
	p.person.say_for(3)
	var l := UI.panel(Color("#f5f2e6"), UI.INK, 14)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(l)
	l.add_child(UI.label(t, 19, UI.INK))


func _card() -> void:
	_step(ci, cards.size() + TEST)
	var c: Dictionary = cards[ci]
	Sfx.play("paper", -6)
	var said: Array = Game.talk.cards.get(str(id), [])
	_teacher(said[ci] if ci < said.size() else "Слушай и запоминай.")
	var h := row(body, 20)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	h.add_child(v)
	txt(v, c.t, 28, UI.WHITE, true)
	txt(v, c.x, 20)
	FilmUI.clip(h, id, ci, 520)
	if c.has("ask"):
		btn(body, "Вопрос по теме", func(): _quick(c.ask), true, 20)
	else:
		btn(body, "Дальше", _next_card, true, 20)


func _quick(a: Dictionary) -> void:
	wipe(body)
	txt(body, a.q, 25, UI.WHITE, true)
	_options(a.a, func(ok: bool):
		var v: Dictionary = Game.talk.voices.get(who, {})
		var l: Array = v.get("quick_ok" if ok else "quick_no", Game.talk["quick_ok" if ok else "quick_no"])
		txt(body, l.pick_random(), 20, UI.GOOD if ok else UI.BAD, true)
		txt(body, a.why, 19, UI.MUTED)
		btn(body, "Дальше", _next_card, true, 20))


## Кнопки ответов: первый в данных верный, на экране порядок случайный.
func _options(a: Array, done: Callable) -> void:
	var order := range(a.size())
	order.shuffle()
	var bs := []
	for i in order:
		var b := btn(body, a[i], Callable(), false, 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.set_meta("ok", i == 0)
		bs.append(b)
	for b in bs:
		b.pressed.connect(func():
			for x in bs:
				x.disabled = true
				if x.get_meta("ok"): UI.paint(x, Color("#1f7a55"), UI.GOOD)
			if not b.get_meta("ok"): UI.paint(b, Color("#7a2a36"), UI.BAD)
			Sfx.play("good" if b.get_meta("ok") else "bad", -6)
			done.call(b.get_meta("ok")))


func _next_card() -> void:
	ci += 1
	if ci < cards.size(): _card()
	else: _start_test()


func _start_test() -> void:
	if rk: qs = DB.get_questions(Game.player_id, 1 if rk == 1 else 8, 7 if rk == 1 else 14, RK, 0 if rk == 1 else 16)
	else: qs = DB.get_questions(Game.player_id, id if id != 15 else 1, id, TEST, 16 if id == 15 else 0)
	_step(cards.size(), cards.size() + qs.size())
	var v: Dictionary = Game.talk.voices.get(who, {})
	_teacher("Десять вопросов. Списывать не у кого, все такие же." if rk else v.get("to_test", Game.talk.to_test))
	btn(body, "Начать", _question, true, 22)


func _question() -> void:
	_step(cards.size() + qi, cards.size() + qs.size())
	var q: Dictionary = qs[qi]
	txt(body, "Вопрос %d из %d" % [qi + 1, qs.size()], 17, UI.MUTED)
	txt(body, q.text, 26, UI.WHITE, true)
	_options(q.options, func(ok: bool):
		DB.add_answer(Game.player_id, q.id, ok)
		if ok: right += 1
		var v: Dictionary = Game.talk.voices.get(who, {})
		var k: String = "right" if ok else ("wrong_deadly" if q.critical else "wrong")
		txt(body, v.get(k, Game.talk[k]).pick_random(), 20, UI.GOOD if ok else UI.BAD, true)
		txt(body, q.explanation, 19, UI.MUTED)
		qi += 1
		btn(body, "Дальше", _question if qi < qs.size() else _finish, true, 20))


func _finish() -> void:
	_step(1, 1)
	var pc := 100.0 * right / qs.size()
	txt(body, "%d из %d" % [right, qs.size()], 52, UI.WHITE, true)
	var v: Dictionary = Game.talk.voices.get(who, {})
	_teacher(v.get("after_test", Game.talk.after_test)["high" if pc >= 80 else ("mid" if pc >= 50 else "low")])
	if rk:
		DB.set_grade(Game.player_id, Game.day, "rk%d" % rk, pc * .25)
		txt(body, "За РК%d: %.1f балла из 25. Итог курса сейчас: %.1f" % [rk, pc * .25, Game.total_score()], 20)
	else:
		Game.flags["test%d" % id] = pc
		txt(body, "Тест даёт 30% оценки за день. Остальное сделают руки." if id < 16 else "Практики к этому уроку нет. В оценку дня идёт среднее двух тестов.", 20)
	Game.add_minutes(90)
	Game.finish_stage()
	btn(body, "Готово", close, true, 22)
