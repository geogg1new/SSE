class_name MenuUI
extends Screen
## Главное меню.

var stand: Node3D


func build() -> void:
	can_close = false
	var bg := TextureRect.new()
	bg.texture = Kit.pic("city")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(.55, .6, .8)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var c := SubViewportContainer.new()
	c.stretch = true
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.offset_left = 470
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	var v := SubViewport.new()
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	c.add_child(v)
	_scene(v)
	var p := UI.panel(Color(UI.NAVY, .93), UI.BLUE, 26)
	p.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	p.offset_left = 60
	p.offset_right = 480
	p.offset_top = 60
	p.offset_bottom = -60
	add_child(p)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 12)
	p.add_child(b)
	txt(b, "SSE 3D", 64, UI.WHITE, true)
	txt(b, "Special Student Edition. СКС, СКУД, видеонаблюдение и одна бровь на двоих.", 17, UI.MUTED)
	var last: Dictionary = DB.last_active_player()
	if last:
		btn(b, "Продолжить: %s, день %d" % [last.name, last.day], func():
			Game.load_player(last.id)
			main.play(), true, 21)
	var e := LineEdit.new()
	e.placeholder_text = "Имя студента"
	e.max_length = 24
	e.add_theme_font_size_override("font_size", 20)
	b.add_child(e)
	btn(b, "Новый семестр", func():
		var n := e.text.strip_edges()
		if n == "":
			e.grab_focus()
			e.placeholder_text = "Впиши имя, в журнал надо"
			return
		Game.new_game(n)
		main.play()
		main.card("Комната 13, 8:30", "Пятнадцать дней: лекция, практика руками, вечером заказы на LOX.\n\nWASD идти, мышь смотреть, E действие.\nL телефон, J журнал, Esc меню.\n\nКолледж за дверью и налево по улице. Каску дадут там.", [["Встаю", null]]), not last, 21)
	btn(b, "Настройки", func(): main.open(SettingsUI.new()), false, 19)
	btn(b, "Выход", main.quit, false, 19)


func _scene(v: SubViewport) -> void:
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0, 0, 0, 0)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("#6a86d8")
	e.environment.ambient_light_energy = .6
	v.add_child(e)
	stand = Node3D.new()
	v.add_child(stand)
	var k := DirectionalLight3D.new()
	k.light_color = Color("#ffcf8a")
	k.rotation = Vector3(-.7, .6, 0)
	k.light_energy = 1.2
	stand.add_child(k)
	Kit.lamp_light(stand, Vector3(-1.5, 2, 1.5), UI.BLUE, 3, 6)
	var x := [["te", 0.0, 0.0], ["di", -.95, .35], ["ai", .95, .35], ["ro", 1.75, -.3], ["sa", -1.75, -.3]]
	for q in x:
		var n := Person.new()
		stand.add_child(n)
		n.setup(q[0])
		n.position = Vector3(q[1], 0, q[2])
		n.pose = {"te": "arms", "sa": "phone"}.get(q[0], "stand")
		n.look_at_pos = Vector3(0, 1.6, 6)
	var c := Camera3D.new()
	c.position = Vector3(0, 1.35, 4.6)
	c.fov = 42
	v.add_child(c)
	c.look_at(Vector3(0, .95, 0))
