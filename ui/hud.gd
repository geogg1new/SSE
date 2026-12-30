class_name Hud
extends Control
## Всё, что поверх 3D: день и деньги, подсказка у прицела, панель инструментов, цели, сообщения.

var game_main
var info: PanelContainer
var l1: Label
var l2: Label
var l3: Label
var prompt: Label
var prompt_box: PanelContainer
var toasts: VBoxContainer
var goals: PanelContainer
var goals_box: VBoxContainer
var bar: HBoxContainer
var help: Label
var breath: ColorRect        # силы на бег
var work: WorkSite
var worn: VBoxContainer      # маска и пылесос: видно всегда и сразу
var steps: PanelContainer    # шаги: показ препода или замена провода
var steps_box: VBoxContainer
var _worn_key := ""
var _steps_key := ""
var _upd := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	info = UI.panel(Color(UI.NAVY, .82), UI.LINE, 12)
	info.position = Vector2(18, 16)
	info.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(info)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	info.add_child(v)
	l1 = UI.label("", 21, UI.WHITE, true)
	l2 = UI.label("", 16, UI.MUTED)
	l3 = UI.label("", 16, UI.GOOD)
	for l in [l1, l2, l3]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(l)
	prompt_box = UI.panel(Color(UI.INK, .85), UI.BLUE, 10)
	prompt_box.set_anchors_and_offsets_preset(PRESET_CENTER)
	prompt_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(prompt_box)
	prompt = UI.label("", 18)
	prompt.autowrap_mode = TextServer.AUTOWRAP_OFF
	prompt_box.add_child(prompt)
	toasts = VBoxContainer.new()
	toasts.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	toasts.offset_top = 18
	toasts.offset_left = 430
	toasts.offset_right = -330
	toasts.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(toasts)
	goals = UI.panel(Color(UI.NAVY, .82), UI.LINE, 12)
	goals.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	goals.offset_left = -300
	goals.offset_top = 16
	goals.offset_right = -18
	goals.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(goals)
	goals_box = VBoxContainer.new()
	goals_box.add_theme_constant_override("separation", 3)
	goals_box.custom_minimum_size.x = 256
	goals.visible = false
	goals.add_child(goals_box)
	bar = HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	bar.offset_top = -96
	bar.offset_bottom = -34
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 5)
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bar)
	help = UI.centered(UI.label("", 15, UI.MUTED))
	help.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	help.offset_top = -28
	help.add_theme_constant_override("outline_size", 6)
	help.add_theme_color_override("font_outline_color", UI.INK)
	add_child(help)
	breath = ColorRect.new()
	breath.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	breath.offset_left = -110
	breath.offset_right = 110
	breath.offset_top = -40
	breath.offset_bottom = -34
	breath.pivot_offset = Vector2(110, 3)
	breath.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(breath)
	worn = VBoxContainer.new()
	worn.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	worn.offset_left = 18
	worn.offset_top = -112
	worn.offset_bottom = -30
	worn.add_theme_constant_override("separation", 5)
	worn.mouse_filter = MOUSE_FILTER_IGNORE
	worn.visible = false
	add_child(worn)
	steps = UI.panel(Color(UI.NAVY, .9), Color("#ffd23a"), 12)
	steps.position = Vector2(18, 122)
	steps.mouse_filter = MOUSE_FILTER_IGNORE
	steps.visible = false
	add_child(steps)
	steps_box = VBoxContainer.new()
	steps_box.custom_minimum_size.x = 292
	steps_box.add_theme_constant_override("separation", 4)
	steps.add_child(steps_box)
	Game.toast.connect(toast)
	Game.message_came.connect(func(o):
		Sfx.play("phone")
		toast("LOX: %s. «%s»  (L: открыть)" % [Game.client(o.client).name if o.client else "Отдел кадров", o.title], "lox"))


func set_work(w: WorkSite) -> void:
	work = w
	goals.visible = w != null
	bar.visible = w != null
	worn.visible = w != null
	_worn_key = ""
	help.text = "WASD: идти   Shift: бег   E: действие   L: телефон   J: журнал   H: методичка   Esc: меню" if w == null else "1-0 и минус: инструмент   E: крупный план   X: снять   R: заменить провод   Tab: задание и сдача   H: методичка и управление   Esc: меню"
	for c in bar.get_children(): c.queue_free()
	if w == null: return
	for i in WorkSite.TOOLS.size():
		var t: Array = WorkSite.TOOLS[i]
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(71, 62)
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.set_meta("tool", t[0])
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		p.add_child(v)
		var pic := TextureRect.new()
		var pn: String = {"hand": "t_driver", "cable": "w_reel", "mount": "f_wire", "chalk": "chalk"}.get(t[0], Parts.items().get(t[0], {"pic": "dot"}).pic)
		pic.texture = Kit.pic(pn)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size.y = 30
		v.add_child(pic)
		var open: bool = Game.unlocked(t[0])
		if not open: pic.modulate = Color(.12, .17, .3)
		v.add_child(UI.centered(UI.label("%s %s" % ["1234567890-"[i], t[1]] if open else "день %d" % Game.UNLOCK[t[0]], 11, UI.MUTED)))
		bar.add_child(p)
	paint_bar()
	if not w.tool_changed.is_connected(paint_bar): w.tool_changed.connect(paint_bar)


func paint_bar() -> void:
	for p in bar.get_children():
		if not p.has_meta("tool"): continue
		var t: String = p.get_meta("tool")
		var on: bool = t == work.tool
		p.add_theme_stylebox_override("panel", UI.style(UI.BLUE if on else Color(UI.NAVY, .85), UI.WHITE if on else UI.LINE, 2, 7, 5))
		p.modulate.a = 1.0 if work.can(t) else (.35 if Game.unlocked(t) else .8)


func toast(t: String, kind := "") -> void:
	var c: Color = {"bad": UI.BAD, "good": UI.GOOD, "lox": Color("#c8f03a"), "think": Color("#f5f2e6"), "award": Color("#ffd23a"), "oops": Color("#ff8a3a")}.get(kind, UI.BLUE)
	if kind in ["award", "oops"]: Sfx.play("good" if kind == "award" else "blip2", -4)
	var p := UI.panel(Color("#2a1650") if kind == "lox" else (Color("#f5f2e6") if kind == "think" else Color(UI.INK, .92)), c, 10)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	var l := UI.centered(UI.label(t, 17, UI.INK if kind == "think" else UI.WHITE))
	p.add_child(l)
	toasts.add_child(p)
	while toasts.get_child_count() > 4:
		var o := toasts.get_child(0)
		toasts.remove_child(o)
		o.queue_free()
	var tw := p.create_tween()
	tw.tween_interval(3.2 + t.length() * .03)
	tw.tween_property(p, "modulate:a", 0, .4)
	tw.tween_callback(p.queue_free)


func ask(t: String) -> void:
	prompt_box.visible = t != ""
	if t != prompt.text:
		prompt.text = t
		prompt_box.reset_size()
	var s := prompt_box.get_combined_minimum_size()
	prompt_box.position = Vector2(size.x / 2 - s.x / 2, size.y / 2 + 44)
	queue_redraw()


## Маска и пылесос: табличка меняется в тот же миг, а не после проверки.
func _show_worn() -> void:
	if not work or not is_instance_valid(work) or not worn.visible: return
	var need: bool = work.dust > .05
	var k := "%s%s%s%d" % [work.gear, work.vac, need, roundi(work.dust * 10)]
	if k == _worn_key: return
	_worn_key = k
	Kit.clear(worn)
	for q in [["p_gog", "Очки и маска: %s  (G)" % ("НАДЕТЫ" if work.gear else "СНЯТЫ"), work.gear], ["t_vac", "Пылесос: %s  (V)" % ("ВКЛЮЧЁН" if work.vac else "ВЫКЛЮЧЕН"), work.vac]]:
		var bad: bool = need and not q[2]
		var p := UI.panel(Color("#14503c") if q[2] else (Color("#6a2430") if bad else Color(UI.NAVY, .9)), UI.GOOD if q[2] else (UI.BAD if bad else UI.LINE), 6)
		p.mouse_filter = MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 7)
		p.add_child(h)
		Screen.image(h, Parts.items().get(q[0], {"pic": "dot"}).pic, 22)
		var l := UI.label(q[1], 13, UI.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(l)
		worn.add_child(p)


func _show_steps() -> void:
	var w: WorkSite = work if work and is_instance_valid(work) else null
	var c := {}
	var g := []
	if w and w.demo: c = w.demo.card()
	elif w: g = w.guide()
	steps.visible = not c.is_empty() or not g.is_empty()
	steps.size.y = 0                       # высота по тексту: перенос строк считается только после раскладки
	var k := str(c, g)
	if k == _steps_key: return
	_steps_key = k
	Kit.clear(steps_box)
	if c:
		steps_box.add_child(UI.label(c.title, 16, Color("#ffd23a"), true))
		steps_box.add_child(UI.label(c.text, 17, UI.WHITE))
		if c.why: steps_box.add_child(UI.label("Зачем: " + c.why, 15, Color("#a9ecc6")))
		steps_box.add_child(UI.label(c.more, 13, UI.MUTED))
	elif g:
		steps_box.add_child(UI.label("Замена провода", 17, Color("#ffd23a"), true))
		var now := true
		for s in g:
			steps_box.add_child(UI.label(("●  " if s[1] else "○  ") + s[0], 15, UI.GOOD if s[1] else (UI.WHITE if now else UI.MUTED)))
			if not s[1]: now = false


func _process(dt: float) -> void:
	_show_worn()
	_upd -= dt
	if _upd > 0: return
	_upd = .4
	_show_steps()
	l1.text = "День %d.  %s" % [Game.day, Game.today().title]
	l2.text = Game.goal_text()
	toasts.offset_left = maxf(info.size.x + 40, size.x / 2 - 260)
	toasts.offset_right = -maxf(330, size.x / 2 - 260)
	var pl: Player = game_main.level.player if game_main.level else null
	breath.visible = pl != null and pl.stamina < 1     # полоска сил видна, только когда их меньше полных
	if breath.visible:
		breath.scale.x = pl.stamina
		breath.color = UI.BAD if pl.tired else UI.BLUE
	l3.text = "%s    %d тг    Сытость %d    Репутация %d" % [Game.clock(), Game.money, Game.food, Game.rep]
	l3.add_theme_color_override("font_color", UI.BAD if Game.food < 20 else UI.GOOD)
	if work and is_instance_valid(work) and work.job and goals.visible: fill_goals()


var _goal_key := ""
func fill_goals() -> void:
	var key := str(goals_state(work))
	if work.tool in ["t_putty", "t_chaser", "t_grind", "t_hammer"]: key += str(int(Time.get_ticks_msec() / 2000))
	if key == _goal_key: return
	_goal_key = key
	Kit.clear(goals_box)
	goals_box.add_child(UI.label(work.job.title, 19, UI.WHITE, true))
	for g in work.result().goals:
		goals_box.add_child(UI.label(("●  " if g.ok else "○  ") + g.t, 14, UI.GOOD if g.ok else UI.MUTED))
	if work.site.penalty() > 0: goals_box.add_child(UI.label("Замечания: -%d" % work.site.penalty(), 14, UI.BAD))
	goals.offset_bottom = goals.offset_top


## Отпечаток всего, что видит приёмка: провода, штекеры, настройки приборов (адрес компьютера тоже), метки на кабелях.
static func goals_state(w: WorkSite) -> int:
	var s := w.site
	var cabs := s.cabs.values().map(func(c): return [c.id, c.a, c.b, c.broken, c.ends, c.get("tag", {}), c.get("tested", false)])
	return hash([s.conns, s.devs, s.swiped, cabs, s.log.size(), s.wall.flag if w.tool != "t_putty" else 0])


func _draw() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		draw_circle(size / 2, 4, UI.INK)
		draw_circle(size / 2, 2.4, UI.WHITE)
