class_name OsUI
extends Screen
## Установка системы: монитор, флешки под ним и кнопка питания. Правила и последствия в core/os_setup.gd,
## здесь экраны, которые студент потом увидит на настоящем компьютере.

const DARK := Color("#1b2338")
const PAPER := Color("#f1f3f7")
const TREE := ["Процессор", "Дисковые устройства", "Видеоадаптер", "Мониторы", "Клавиатура"]
const COPY := ["Копирование файлов", "Подготовка файлов к установке", "Установка компонентов", "Установка обновлений", "Завершение"]
const TIPS := ["Можно сходить за чаем. В Китай.", "Осталось 3 минуты. Как и вчера.", "Убираем лишнее. Вас пока оставили.", "Настраиваем настройки настроек.", "Почти готово. Мы так всем говорим."]
const LICENSE := "1. Вы не читаете этот текст. Мы не удивлены.\n2. Система может перезагрузиться в любой момент. Чаще всего во время зачёта.\n3. Все ваши файлы принадлежат вам. Все ваши нервы принадлежат нам.\n4. Устанавливая систему, вы подтверждаете, что сделали копию данных. Точно сделали?\n5. Кнопка «Отмена» отменяет ваши надежды, но не установку."

var os: OsSetup
var screen: Panel
var box: Control             # содержимое монитора, перерисовывается целиком
var say_l: Label
var desk: HBoxContainer      # флешки и кнопка питания
var bios_i := 0
var _t := 0.0                # сколько ещё ждёт экран загрузки
var _wait: Label
var _busy := false
var _form := {}              # что студент уже набрал в полях


func build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(UI.INK, .9)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var body := Panel.new()                    # корпус монитора
	body.set_anchors_and_offsets_preset(PRESET_CENTER)
	body.position = Vector2(-520, -348)
	body.size = Vector2(1040, 556)
	body.add_theme_stylebox_override("panel", UI.style(Color("#2a3350"), Color("#070d1d"), 6, 18, 0))
	add_child(body)
	screen = Panel.new()
	screen.position = Vector2(24, 22)
	screen.size = Vector2(992, 512)
	screen.clip_contents = true
	body.add_child(screen)
	desk = HBoxContainer.new()
	desk.alignment = BoxContainer.ALIGNMENT_CENTER
	desk.add_theme_constant_override("separation", 8)
	desk.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	desk.offset_top = -138
	desk.offset_bottom = -94
	add_child(desk)
	say_l = UI.centered(UI.label("Флешки на столе. Нужную вставь, остальные не трогай.", 20))
	say_l.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	say_l.offset_top = -86
	say_l.offset_left = 120
	say_l.offset_right = -120
	add_child(say_l)
	show_page()


func _teach() -> bool:
	return Game.flags.get("show", "") == "lab:11" and main.level.id == "lab"


## Сделать шаг и перерисовать то, что изменилось.
func do(cmd: String, a = null) -> void:
	if _busy and cmd != "plug" and cmd != "reset": return
	var n := os.log.size()
	var was := os.step
	var t := os.act(cmd, a)
	var bad := os.log.size() > n
	if t: say_l.text = t
	say_l.add_theme_color_override("font_color", UI.BAD if bad else UI.WHITE)
	if bad:
		Sfx.play("bad")
		Game.toast.emit("%s  (-%d)" % [os.log.back().text, os.log.back().p], "bad")
	elif was != os.step and os.step == "post": Sfx.play("beep", -4, 1.2)
	else: Sfx.play("click")
	if was != os.step: _form = {}
	main.level.save_bench()
	show_page()


## Жёлтая рамка: сюда показывает препод.
func _hint(c: Control, cmd: String, a = null) -> void:
	if not _teach(): return
	var n := os.next()
	if n[0] != cmd or (cmd != "user" and cmd != "name" and a != null and n[1] != a): return
	var s := UI.style(Color.TRANSPARENT, Color("#ffb400"), 4, 6, 0)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.add_child(p)


func show_page() -> void:
	_desk()
	if box:
		screen.remove_child(box)
		box.queue_free()
	box = Control.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	screen.add_child(box)
	_wait = null
	_t = 0
	_busy = false
	screen.add_theme_stylebox_override("panel", UI.style(_color(), Color.TRANSPARENT, 0, 2, 0))
	call("_p_" + os.step)
	if os.ask: _question()


func _color() -> Color:
	if os.step in ["post", "nodisk", "usb"]: return Color("#05070d")
	if os.step == "bios": return Color("#0b2a6b")
	return Color("#1c4fa8") if os.sys == "win" else Color("#3a2352")


# --- Стол под монитором ---

func _desk() -> void:
	wipe(desk)
	for id in OsSetup.STICKS:
		var inn: bool = os.usb == id
		var b := btn(desk, ("В компьютере: " if inn else "") + OsSetup.STICKS[id], func(): do("plug", id), false, 15, false)
		UI.paint(b, Color("#1f6a48") if inn else {"win": Color("#1c4fa8"), "nix": Color("#4a2d68"), "drv": Color("#5a4a18"), "serik": Color("#5a2030")}[id], UI.WHITE if inn else UI.LINE)
		b.tooltip_text = "Вытащить флешку" if inn else "Вставить флешку"
		_hint(b, "plug", id)
	var p := btn(desk, "Питание", func(): do("reset"), false, 15, false)
	_hint(p, "reset")
	if main.level.id != "lab": return
	btn(desk, "Начать заново", main.level.restart_bench, false, 15, false)
	btn(desk, "Показать (сразу -50%)" if not Game.helped("lab:11") else ("Не показывать" if _teach() else "Показать"), func():
		if _teach(): Game.flags.erase("show")
		else: Game.help("lab:11")
		if os.step != "copy": show_page()
		else: _desk(), false, 15, false)


# --- Кирпичики ---

func _mono(t: String, pos: Vector2, c := Color("#d3e0f7"), fs := 20) -> Label:
	var l := UI.label(t, fs, c)
	l.position = pos
	l.size.x = 900
	box.add_child(l)
	return l


func _place(c: Control, pos: Vector2, s: Vector2) -> Control:
	c.position = pos
	c.custom_minimum_size = s
	c.size = s
	return c


## Светлое окно программы. Возвращает [содержимое, ряд кнопок].
func _window(title: String, s := Vector2(720, 420), close := false) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.style(PAPER, Color("#0a1024"), 2, 6 if os.sys == "win" else 12, 0))
	if close: s.x = 550                              # между значками и листком
	_place(p, Vector2(182, 14) if close else (Vector2(992, 512) - s) / 2, s)
	box.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UI.style(Color("#dfe4ee") if os.sys == "win" else Color("#2b2238"), Color.TRANSPARENT, 0, 5, 8))
	v.add_child(bar)
	var br := row(bar)
	txt(br, title, 16, DARK if os.sys == "win" else UI.WHITE)
	if close:
		var x := _button(br, "Закрыть", func(): do("close"))
		x.custom_minimum_size.y = 24
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + k, 20)
	m.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(m)
	var in_ := VBoxContainer.new()
	in_.add_theme_constant_override("separation", 10)
	m.add_child(in_)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 9)
	c.size_flags_vertical = SIZE_EXPAND_FILL
	in_.add_child(c)
	var r := row(in_, 10)
	r.alignment = BoxContainer.ALIGNMENT_END
	return [c, r]


func _button(p: Node, t: String, f: Callable, main_ := false, fs := 16) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", fs)
	b.custom_minimum_size.y = fs * 2.1
	var c := (Color("#1c6fe0") if os.sys != "nix" else Color("#a8461e")) if main_ else Color("#dfe4ee")
	for k in [["normal", 0.0], ["hover", .12], ["pressed", -.12], ["disabled", 0.0]]:
		b.add_theme_stylebox_override(k[0], UI.style(c.lightened(k[1]) if k[1] >= 0 else c.darkened(-k[1]), Color("#8d99b3"), 1, 3 if os.sys == "win" else 9, 7))
	b.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#1c6fe0"), 2, 3, 7))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, UI.WHITE if main_ else DARK)
	b.add_theme_color_override("font_disabled_color", Color("#8d99b3"))
	b.pressed.connect(f)
	p.add_child(b)
	return b


## Кнопка, которая делает шаг.
func _step(p: Node, t: String, cmd: String, a = null, main_ := false) -> Button:
	var b := _button(p, t, func(): do(cmd, a), main_)
	_hint(b, cmd, a)
	return b


func _line(p: Node, t: String, fs := 17, c := DARK) -> Label:
	return txt(p, t, fs, c)


func _field(p: Node, title: String, key_: String, secret := false, def := "") -> LineEdit:
	var h := row(p)
	var l := UI.label(title, 17, DARK)
	l.custom_minimum_size.x = 210
	h.add_child(l)
	var e := LineEdit.new()
	e.text = _form.get(key_, def)
	e.secret = secret
	e.size_flags_horizontal = SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 17)
	e.add_theme_stylebox_override("normal", UI.style(Color.WHITE, Color("#8d99b3"), 1, 3, 6))
	e.add_theme_stylebox_override("focus", UI.style(Color.TRANSPARENT, Color("#1c6fe0"), 2, 3, 6))
	e.add_theme_color_override("font_color", DARK)
	e.add_theme_color_override("caret_color", DARK)
	e.text_changed.connect(func(t): _form[key_] = t)
	_form[key_] = e.text
	h.add_child(e)
	return e


func _pick(p: Node, title: String, l: Array) -> void:
	var h := row(p)
	var t := UI.label(title, 17, DARK)
	t.custom_minimum_size.x = 210
	h.add_child(t)
	var o := OptionButton.new()
	for i in l: o.add_item(i)
	o.size_flags_horizontal = SIZE_EXPAND_FILL
	o.add_theme_font_size_override("font_size", 16)
	for k in ["normal", "hover", "pressed"]: o.add_theme_stylebox_override(k, UI.style(Color.WHITE, Color("#8d99b3"), 1, 3, 7))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: o.add_theme_color_override(k, DARK)
	h.add_child(o)


# --- До системы ---

func _p_post() -> void:
	var c := Color("#7fb2ff")
	_mono("ПЛАТА-МАМА 3000", Vector2(50, 50), c, 40)
	_mono("Процессор: 8 ядер, 41 °C\nПамять: 16 ГБ, парой\nДиски: SSD 500 ГБ, %s\nUSB: %s" % ["8 ТБ" if os.home else "8 ТБ и 8 ТБ", OsSetup.STICKS.get(os.usb, "пусто")], Vector2(50, 130))
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	_place(r, Vector2(50, 400), Vector2(700, 40))
	box.add_child(r)
	_step(r, "DEL: настройки платы", "bios")
	_step(r, "Ничего не нажимать, пусть грузится", "go")
	_wait = _mono("", Vector2(50, 455), UI.MUTED, 17)
	_t = 12


func _p_bios() -> void:
	bios_i = clampi(bios_i, 0, os.order.size() - 1)
	_mono("НАСТРОЙКИ ПЛАТЫ      Загрузка", Vector2(40, 26), Color.WHITE, 26)
	_mono("Плата ищет систему сверху вниз. Загрузится с первого устройства, на котором что-то найдёт.", Vector2(40, 72), Color("#d3e0f7"), 18)
	for i in os.order.size():
		var n: String = os.order[i]
		if n == OsSetup.FLASH: n = "USB: " + (OsSetup.STICKS[os.usb] if os.usb else "пусто")
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		_place(h, Vector2(40, 128 + i * 56), Vector2(640, 44))
		box.add_child(h)
		var b := btn(h, "%d.  %s" % [i + 1, n], func():
			bios_i = i
			show_page(), false, 18)
		UI.paint(b, Color("#c9d6f2") if i == bios_i else Color("#123a86"), Color.TRANSPARENT)
		if i == bios_i: for k in ["font_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(k, DARK)
		var u := btn(h, "Выше", func():
			bios_i = maxi(i - 1, 0)
			do("lift", i), false, 15, false)
		_hint(u, "lift", i)
		btn(h, "Ниже", func():
			bios_i = mini(i + 1, os.order.size() - 1)
			do("down", i), false, 15, false)
	var s := btn(box, "F10: сохранить и выйти", func(): do("save"), false, 18)
	_place(s, Vector2(40, 330), Vector2(320, 44))
	_hint(s, "save")
	_mono("Стрелки: выбрать.   + и -: двигать.   F10: сохранить.\n\nВремя 10:24   Процессор 41 °C   Вентилятор 900 об/мин   Батарейка 3,0 В", Vector2(40, 410), Color("#a9c8ff"), 17)


func _p_nodisk() -> void:
	_mono("Нет загрузочного устройства.\nВставьте загрузочный диск и перезагрузите компьютер _", Vector2(40, 40), Color("#e8e8e8"), 22)


func _p_virus() -> void:
	_mono("Старая система загрузилась. Лучше бы не грузилась.", Vector2(40, 24), UI.WHITE, 20)
	for i in 6:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.style(Color("#ffe14a") if i % 2 else Color("#ff5a7a"), DARK, 3, 4, 14))
		_place(p, Vector2(60 + (i * 271) % 620, 80 + (i * 97) % 300), Vector2(280, 90))
		box.add_child(p)
		txt(p, ["ВЫ ВЫИГРАЛИ МИЛЛИОН", "Срочно обновите мышь", "Ваш компьютер замёрз. Согреть?", "Одинокие роутеры рядом с вами", "Нажмите, чтобы не нажимать", "Дядя из Африки оставил вам шахту"][i], 18, DARK, true)


func _p_usb() -> void:
	if os.usb == "nix":
		_mono("ПИНГВИНИКС, меню загрузки", Vector2(40, 40), Color.WHITE, 26)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		_place(v, Vector2(40, 110), Vector2(560, 200))
		box.add_child(v)
		_step(v, "Установить систему", "key")
		_step(v, "Попробовать без установки", "try")
		_step(v, "Загрузиться с диска", "skip")
	else:
		_mono("Нажмите любую клавишу для загрузки с USB", Vector2(40, 40), Color("#e8e8e8"), 24)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		_place(h, Vector2(40, 110), Vector2(500, 40))
		box.add_child(h)
		_step(h, "Нажать клавишу", "key")
	_wait = _mono("", Vector2(40, 330), Color("#e8e8e8"), 20)
	_t = 10


# --- Установщик ---

func _title() -> String:
	return "Установка: " + OsSetup.STICKS.get(os.sys, "")


func _p_lang() -> void:
	var w := _window(_title(), Vector2(700, 380))
	_line(w[0], "Форточки 12 с половиной" if os.sys == "win" else "Пингвиникс 26", 30, Color("#1c4fa8") if os.sys == "win" else Color("#a8461e"))
	_pick(w[0], "Язык системы", ["Русский", "Кыргызча", "English", "Язык жестов"])
	_pick(w[0], "Формат времени и денег", ["Кыргызстан", "Казахстан", "Другой"])
	_pick(w[0], "Раскладка клавиатуры", ["Русская", "Английская"])
	_step(w[1], "Далее", "next", null, true)


func _p_start() -> void:
	var w := _window(_title(), Vector2(620, 340))
	w[0].alignment = BoxContainer.ALIGNMENT_CENTER
	var c := CenterContainer.new()
	w[0].add_child(c)
	var b := _step(c, "Установить", "next", null, true)
	b.custom_minimum_size = Vector2(240, 60)
	_step(w[1], "Восстановление системы", "repair")
	w[1].alignment = BoxContainer.ALIGNMENT_BEGIN


func _p_key() -> void:
	var w := _window(_title())
	_line(w[0], "Активация", 26)
	_line(w[0], "Введите ключ продукта. Он выглядит так: XXXXX-XXXXX-XXXXX-XXXXX.")
	_field(w[0], "Ключ продукта", "key")
	var s := PanelContainer.new()                  # наклейка на корпусе
	s.add_theme_stylebox_override("panel", UI.style(Color("#f5dc7a"), Color("#8a7430"), 2, 3, 12))
	w[0].add_child(s)
	_line(s, "Наклейка на корпусе:  " + OsSetup.KEY, 17)
	_step(w[1], "У меня нет ключа", "nokey")
	_button(w[1], "Далее", func(): do("key", _form.key), true)


func _p_edition() -> void:
	var w := _window(_title())
	_line(w[0], "Какую систему установить?", 26)
	for e in [["home", "Форточки Домашние", "для дома: без удалённого доступа"], ["pro", "Форточки Профессиональные", "для работы: можно подключиться издалека"]]:
		_step(w[0], "%s      64 бита, %s" % [e[1], e[2]], "next", e[0]).alignment = HORIZONTAL_ALIGNMENT_LEFT


func _p_license() -> void:
	var w := _window(_title())
	_line(w[0], "Условия лицензии", 26)
	var s := scroll(w[0])
	_line(s, LICENSE, 16)
	var c := _step(w[0], ("[ x ]" if os.agreed else "[    ]") + "   Я прочитал и принимаю условия", "agree")
	c.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var n := _step(w[1], "Далее", "next", null, true)
	if not os.agreed: n.modulate.a = .5


func _p_type() -> void:
	var w := _window(_title())
	_line(w[0], "Выберите тип установки", 26)
	for e in [["upgrade", "Обновление", "Файлы и программы остаются на месте. Нужна работающая прошлая система."], ["custom", "Выборочная", "Чистая установка. Диски и разделы выбираешь сам."]]:
		_step(w[0], e[1], e[0]).alignment = HORIZONTAL_ALIGNMENT_LEFT
		_line(w[0], e[2], 15, Color("#4a5670"))


func _p_disks() -> void:
	var w := _window(_title(), Vector2(860, 470))
	_line(w[0], "Где установить систему?", 24)
	var h := row(w[0])
	for q in [["Имя", 500], ["Размер", 120], ["Тип", 130]]:
		var l := UI.label(q[0], 15, Color("#4a5670"))
		l.custom_minimum_size.x = q[1]
		h.add_child(l)
	for i in os.disks.size():
		for j in os.disks[i].parts.size():
			var p: Dictionary = os.disks[i].parts[j]
			var on: bool = os.sel == [i, j]
			var b := Button.new()
			b.custom_minimum_size.y = 36
			for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, UI.style(Color("#bcd6ff") if on else (Color.WHITE if k == "normal" else Color("#e2ecfb")), Color("#c3ccdc"), 1, 2, 4))
			b.pressed.connect(func(): do("sel", [i, j]))
			w[0].add_child(b)
			var r := HBoxContainer.new()
			r.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			r.offset_left = 8
			r.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(r)
			for q in [["%s: %s" % [os.disks[i].n if os.sys == "win" else "sd" + "abcd"[i], p.t], 500], [_gb(p.gb), 120], [{"free": "", "old": "Основной", "data": "Основной", "fat": "USB", "part": "Основной"}[p.kind], 130]]:
				var l := UI.label(q[0], 16, DARK)
				l.custom_minimum_size.x = q[1]
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				l.mouse_filter = MOUSE_FILTER_IGNORE
				r.add_child(l)
			_hint(b, "sel", [i, j])
	var t := row(w[0], 8)
	_step(t, "Удалить", "del")
	_step(t, "Форматировать", "fmt")
	var cur := os.part()
	if cur and cur.kind == "free":
		var e := LineEdit.new()
		e.text = str(int(cur.gb))
		e.custom_minimum_size.x = 90
		e.add_theme_stylebox_override("normal", UI.style(Color.WHITE, Color("#8d99b3"), 1, 3, 6))
		e.add_theme_color_override("font_color", DARK)
		_button(t, "Создать раздел, ГБ:", func(): do("new", e.text))
		t.add_child(e)
	_step(w[1], "Далее", "next", null, true)


static func _gb(n: float) -> String:
	return "%d ГБ" % n if n < 1000 else ("%.1f ТБ" % (n / 1024)).replace(".", ",")


func _question() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, .45)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.add_child(dim)
	var w := _window("Внимание", Vector2(560, 250))
	var n: String = os.part().get("t", "") if os.step == "disks" else ("ФОТО, НЕ ТРОГАТЬ" if os.home else "АРХИВ ДЕКАНАТА")
	_line(w[0], "Раздел «%s». Все данные на нём будут потеряны. Продолжить?" % n, 19)
	_step(w[1], "Да", "yes")
	_step(w[1], "Нет", "no")


func _p_copy() -> void:
	var w := _window(_title(), Vector2(700, 400))
	_line(w[0], "Установка", 26)
	var l := []
	for c in COPY: l.append(_line(w[0], "      " + c))
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 20
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UI.style(Color("#c9d0de"), Color.TRANSPARENT, 0, 4, 0))
	bar.add_theme_stylebox_override("fill", UI.style(Color("#2fae66"), Color.TRANSPARENT, 0, 4, 0))
	w[0].add_child(bar)
	var tip := _line(w[0], "", 16, Color("#4a5670"))
	var me := box
	for i in COPY.size():
		tip.text = TIPS[i]
		l[i].text = ">    " + COPY[i]
		var t := bar.create_tween()
		t.tween_property(bar, "value", [22, 61, 63, 99, 100][i], .8)
		await t.finished
		if not is_inside_tree() or box != me: return
		l[i].text = "+    " + COPY[i]
	do("copied")


func _p_reboot() -> void:
	var w := _window(_title(), Vector2(620, 300))
	_line(w[0], "Компьютер сейчас перезагрузится", 24)
	_line(w[0], "Первая часть установки закончена.")
	_step(w[1], "Перезагрузить сейчас", "go", null, true)


# --- Первый запуск ---

func _p_region() -> void:
	var w := _window("Первый запуск", Vector2(700, 380))
	_line(w[0], "Давайте знакомиться", 26)
	_pick(w[0], "Страна", ["Кыргызстан", "Казахстан", "Другая"])
	_pick(w[0], "Сеть", ["Нет подключения: сетевая карта не найдена"])
	_line(w[0], "Интернета пока нет. Можно продолжить без него.", 16, Color("#4a5670"))
	_step(w[1], "У меня нет интернета", "next", null, true)


func _p_name() -> void:
	var w := _window("Первый запуск", Vector2(700, 380))
	_line(w[0], "Как назвать компьютер?", 26)
	_line(w[0], "По этому имени его будут искать в сети. Латиница, цифры, дефис.")
	var e := _field(w[0], "Имя компьютера", "name")
	e.text_submitted.connect(func(_x): do("name", _form.name))
	e.grab_focus.call_deferred()
	_hint(_button(w[1], "Далее", func(): do("name", _form.name), true), "name")


func _p_user() -> void:
	var w := _window("Первый запуск", Vector2(700, 400))
	_line(w[0], "Кто будет пользоваться компьютером?", 26)
	_line(w[0], "За этим паролем вся жизнь клиента: почта, фото, банк." if os.home else "За этим паролем все камеры колледжа.")
	_field(w[0], "Имя", "login", false, "student")
	var e := _field(w[0], "Пароль", "p1", true)
	_field(w[0], "Пароль ещё раз", "p2", true).text_submitted.connect(func(_x): do("user", _form.duplicate()))
	if _teach(): _line(w[0], "Препод: от восьми знаков, буквы вместе с цифрами. Придумай сам, я отвернулся.", 16, Color("#a8461e"))
	e.grab_focus.call_deferred()
	_hint(_button(w[1], "Далее", func(): do("user", _form.duplicate()), true), "user")


# --- Рабочий стол ---

func _p_desktop() -> void:
	var l := [["dev", "Устройства"], ["disk", "Диски"], ["upd", "Обновления"]]
	if not os.home: l.append(["rec", "Видеосервер"])
	for i in l.size():
		var b := btn(box, l[i][1], func(): do("open", l[i][0]), false, 16)
		_place(b, Vector2(18, 18 + i * 74), Vector2(150, 60))
		if l[i][0] == "dev" and not os.driver: UI.paint(b, Color("#6a5410"), Color("#ffd23a"))
		_hint(b, "open", l[i][0])
	var note := PanelContainer.new()                  # листок на мониторе
	note.add_theme_stylebox_override("panel", UI.style(Color("#f5dc7a"), Color("#8a7430"), 1, 2, 12))
	_place(note, Vector2(742, 16), Vector2(234, 60))
	box.add_child(note)
	_line(note, "Перед сдачей:\n" + "\n".join(os.todo().map(func(t): return ("[x] " if t[1] else "[  ] ") + t[0])), 16)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", UI.style(Color("#10182c"), Color.TRANSPARENT, 0, 0, 0))
	_place(bar, Vector2(0, 468), Vector2(992, 44))
	box.add_child(bar)
	var off := btn(bar, "Работа закончена", func(): do("off"), false, 15, false)
	_place(off, Vector2(6, 3), Vector2(190, 38))
	_hint(off, "off")
	var st := UI.label("%s   Сеть: %s   10:24" % [os.pc, "есть" if os.driver else "нет, устройство не найдено"], 16, UI.WHITE if os.driver else Color("#ffd23a"))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(st, Vector2(400, 10), Vector2(580, 24))
	bar.add_child(st)
	if os.win: call("_w_" + os.win)


func _w_dev() -> void:
	var w := _window("Диспетчер устройств", Vector2(640, 420), true)
	for t in TREE: _line(w[0], "    " + t, 16)
	if os.driver:
		_line(w[0], "    Сетевая карта: работает", 16, Color("#1f7a4a"))
		return
	_line(w[0], " !  Ethernet-контроллер: драйвер не установлен", 17, Color("#b0401a"))
	_line(w[0], "Обновить драйвер:", 16, Color("#4a5670"))
	_step(w[0], "Найти автоматически в интернете", "auto")
	if os.usb == "": _line(w[0], "Указать папку: флешек в компьютере нет", 16, Color("#4a5670"))
	else: _step(w[0], "Указать папку: E:\\ %s" % {"win": "установщик", "nix": "установщик", "drv": "ethernet, с сайта производителя платы", "serik": "besplatno-drayver-bez-sms.exe"}[os.usb], "folder", os.usb)


func _w_upd() -> void:
	var w := _window("Центр обновлений", Vector2(640, 380), true)
	match os.upd:
		0:
			_line(w[0], "Последняя проверка: никогда", 20)
			_step(w[1], "Проверить обновления", "check", null, true)
		1:
			_line(w[0], "Найдено обновлений: 3", 20)
			for t in ["Закрыта дыра в удалённом доступе", "Закрыта дыра, которую открыло прошлое обновление", "Новые обои с котом"]: _line(w[0], "   " + t, 16)
			_step(w[1], "Больше не напоминать", "never")
			_step(w[1], "Установить", "install", null, true)
		2:
			_line(w[0], "Обновления установлены. Нужна перезагрузка.", 20)
			_step(w[1], "Перезагрузить", "restart", null, true)
		3: _line(w[0], "У вас последняя версия. До четверга.", 20, Color("#1f7a4a"))


func _w_disk() -> void:
	var w := _window("Управление дисками", Vector2(700, 440), true)
	_line(w[0], "Диск 0, SSD 477 ГБ:  (C:) Система, исправен")
	if os.home:
		_line(w[0], "Диск 1, 7,3 ТБ:  (D:) ФОТО, НЕ ТРОГАТЬ, исправен")
		_step(row(w[0]), "Форматировать диск 1", "wipe")
		return
	_line(w[0], "Диск 1, 7,3 ТБ:  " + ("(V:) Записи, исправен" if os.vol else ("GPT, не распределён" if os.gpt else "не инициализирован")), 17, Color("#1f7a4a") if os.vol else Color("#b0401a"))
	var r := row(w[0])
	if not os.vol:
		if not os.gpt:
			_line(w[0], "Выбери таблицу разделов для диска 1.", 15, Color("#4a5670"))
			_step(r, "Инициализировать: MBR", "init", "mbr")
			_step(r, "Инициализировать: GPT", "init", "gpt")
		else: _step(r, "Создать том (V:) и отформатировать", "vol")
	_line(w[0], "Диск 2, 7,3 ТБ:  (D:) АРХИВ ДЕКАНАТА, исправен")
	_step(row(w[0]), "Форматировать диск 2", "wipe")


func _w_rec() -> void:
	var w := _window("Видеосервер: первый запуск", Vector2(640, 380), true)
	_line(w[0], "Папка для записей с камер", 22)
	if os.rec:
		_line(w[0], "V:\\Записи. Хватит примерно на месяц. Камер подключено: 0. Это задача на завтра.", 17, Color("#1f7a4a"))
		return
	_step(w[0], "C:\\Записи      SSD, 477 ГБ", "rec", "sys").alignment = HORIZONTAL_ALIGNMENT_LEFT
	_step(w[0], "D:\\Записи      АРХИВ ДЕКАНАТА", "rec", "data").alignment = HORIZONTAL_ALIGNMENT_LEFT
	_step(w[0], "V:\\Записи      " + ("7,3 ТБ свободно" if os.vol else "диск не найден"), "rec", "video").alignment = HORIZONTAL_ALIGNMENT_LEFT


func _p_done() -> void:
	Sfx.play("good")
	var w := _window("Готово", Vector2(620, 300))
	_line(w[0], "Компьютер готов. Вирусов: 0. Пока." if os.home else "Видеосервер готов. Камер подключено: 0. Это задача на завтра.", 22)
	_button(w[1], "Готово", func():
		close()
		main.level.bench_done(), true)


# --- Клавиатура и время ---

func _process(dt: float) -> void:
	if _t <= 0 or not _wait: return
	_t -= dt
	_wait.text = ("Загрузка через %d" if os.step == "post" else "Не нажмёшь, загрузится следующее устройство: %d") % ceili(_t)
	if _t <= 0 and not _teach(): do("go" if os.step == "post" else "skip")


func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or e.physical_keycode == KEY_ESCAPE or main.stack.back() != self: return
	var k: int = e.physical_keycode
	match os.step:
		"post": if k in [KEY_DELETE, KEY_F2]: do("bios")
		"usb": do("key")
		"bios":
			match k:
				KEY_UP, KEY_DOWN:
					bios_i = clampi(bios_i + (1 if k == KEY_DOWN else -1), 0, os.order.size() - 1)
					show_page()
				KEY_EQUAL, KEY_KP_ADD:
					var i := bios_i
					bios_i = maxi(i - 1, 0)
					do("lift", i)
				KEY_MINUS, KEY_KP_SUBTRACT:
					var i := bios_i
					bios_i = mini(i + 1, os.order.size() - 1)
					do("down", i)
				KEY_F10: do("save")
				_: return
		_: return
	get_viewport().set_input_as_handled()
