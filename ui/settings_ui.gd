class_name SettingsUI
extends Screen


func build() -> void:
	var v := frame("Настройки", Vector2(680, 600))
	_slider(v, "Громкость", 0, 1, Sfx.volume, func(x): Sfx.volume = x)
	_slider(v, "Мышь", .0006, .005, Game.sens, func(x): Game.sens = x)
	_check(v, "Музыка", Sfx.music_on, func(x): Sfx.music_on = x)
	txt(v, "Графика (целиком сменится за следующей дверью)", 19)
	var h := row(v)
	var bs := []
	for i in 3:
		bs.append(btn(h, ["Простая", "Средняя", "Красивая"][i], func():
			Settings.choose(i)
			if main.level: Settings.effects(main.level.env)
			Settings.save_all()
			for j in 3: UI.paint(bs[j], UI.BLUE if j == i else UI.NAVY, UI.BLUE if j == i else UI.LINE), i == Settings.q, 17))
	_check(v, "Упрощать картинку самой, если тормозит", Settings.auto, func(x):
		Settings.auto = x
		if not x: Settings.step = 0
		Settings.quality())
	_check(v, "Смаз при беге", Settings.blur, func(x): Settings.blur = x)
	_check(v, "Полный экран", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, Settings.full)


func _slider(v: Node, t: String, a: float, b: float, x: float, f: Callable) -> void:
	txt(v, t, 19)
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = (b - a) / 50
	s.value = x
	s.custom_minimum_size.y = 26
	s.value_changed.connect(func(y):
		f.call(y)
		Settings.save_all())
	v.add_child(s)


func _check(v: Node, t: String, on: bool, f: Callable) -> void:
	var c := CheckButton.new()
	c.text = t
	c.button_pressed = on
	c.add_theme_font_size_override("font_size", 19)
	c.toggled.connect(func(y):
		f.call(y)
		Settings.save_all())
	v.add_child(c)
