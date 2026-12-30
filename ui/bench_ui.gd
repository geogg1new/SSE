class_name BenchUI
extends Screen
## Сборка компьютера крупным планом: мышь берёт деталь со стола и ставит на место.

var view: PcView
var b: PcBuild
var say_l: Label
var hint: Label
var cursor := Vector2(400, 360)
var spot := Vector2.INF       # точка стола под мышью
var hov := ""                 # место или деталь под мышью
var _back := Transform3D()
var _cam: Camera3D


func build() -> void:
	b = view.build
	closed.connect(_leave)
	main.hud.help.visible = false
	var top := UI.panel(Color(UI.INK, .93), UI.LINE, 16)
	top.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	top.offset_left = -300
	add_child(top)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	top.add_child(v)
	txt(v, "Сборка компьютера", 24, UI.WHITE, true)
	txt(v, "Собери и включи. Нужны процессор, охлаждение, две планки памяти, SSD, два диска и кабели.", 16, UI.MUTED)
	say_l = txt(v, "Железо на столе. Мозги принёс? Процессор считается.", 18)
	say_l.size_flags_vertical = SIZE_EXPAND_FILL
	btn(v, "Включить", power, true, 20)
	if main.level.id == "lab": btn(v, "Покажи, я повторю (сразу -50%)", func():
		if _teach(): Game.flags.erase("show")
		else: Game.help("lab:11"), false, 16)
	if main.level.id == "lab": btn(v, "Начать заново", main.level.restart_bench, false, 16)
	btn(v, "Методичка", func():
		var m := ManualUI.new()
		m.start = "server"
		main.open(m), false, 16)
	btn(v, "Отойти  (Esc)", close, false, 16)
	txt(v, "ЛКМ: взять деталь, потом щёлкнуть по месту. ПКМ: положить. ПКМ с процессором в руке: повернуть.", 14, UI.MUTED)
	hint = UI.label("", 17, UI.WHITE, true)
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.add_theme_color_override("font_outline_color", UI.INK)
	hint.add_theme_constant_override("outline_size", 8)
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hint)
	_cam = main.level.player.cam
	_back = _cam.transform
	var eye := view.global_transform * Vector3(.19, .98, .56)
	var to := Transform3D(Basis.looking_at(view.global_transform * Vector3(.19, 0, .03) - eye), eye)
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(_cam, "global_transform", to, .35)
	main.level.player.hold("")


func _teach() -> bool:
	return Game.flags.get("show", "") == "lab:11"


## Препод показывает: кольцо 1 на детали, кольцо 2 на месте, стрелка между ними.
func _draw() -> void:
	if not _teach() or b.done: return
	var n := b.next()
	var f := UI.heading_font(800)
	var t := Time.get_ticks_msec() / 1000.0
	var beat := 4 * absf(sin(t * 3))
	var y := Color("#ffd23a")
	var at := func(p: Vector2) -> Vector2: return _cam.unproject_position(view.to_global(Vector3(p.x, .05, p.y)))
	var pts := []
	if n[0] and view.hand != n[0]: pts.append(at.call(PcView.HOME[n[0]]))
	if n[1]: pts.append(at.call((PcView.ZONE[n[1]] as Rect2).get_center()))
	for q in pts:
		draw_arc(q, 34 + beat, 0, TAU, 32, UI.INK, 9, true)
		draw_arc(q, 34 + beat, 0, TAU, 32, y, 5, true)
	if pts.size() == 2:
		var k := smoothstep(0, 1, clampf(fmod(t, 2.4) / 1.4, 0, 1))
		draw_dashed_line(pts[0], pts[1], y, 4, 14)
		draw_circle(pts[0].lerp(pts[1], k), 11, UI.INK)
		draw_circle(pts[0].lerp(pts[1], k), 8, Color("#ffcf9a"))
	var w := f.get_string_size(n[2], 0, -1, 24).x
	var p := Vector2((size.x - 300 - w) / 2, size.y - 40)
	draw_style_box(UI.style(UI.INK, y, 3, 8, 0), Rect2(p - Vector2(16, 30), Vector2(w + 32, 44)))
	draw_string(f, p, n[2], 0, -1, 24, UI.WHITE)


func _leave() -> void:
	view.hand = ""
	view.sync()
	main.hud.help.visible = true
	if is_instance_valid(_cam): _cam.transform = _back


func _input(e: InputEvent) -> void:
	if e is InputEventMouse: cursor = e.position


func _process(_dt: float) -> void:
	queue_redraw()
	if not is_instance_valid(_cam) or main.stack.is_empty() or main.stack.back() != self: return
	var o := view.to_local(_cam.project_ray_origin(cursor))
	var d := view.global_basis.inverse() * _cam.project_ray_normal(cursor)
	var p := o + d * ((.05 - o.y) / d.y)
	spot = Vector2(p.x, p.z)
	hov = view.zone_at(spot) if absf(spot.x) < .34 or spot.x > .5 and spot.y < -.15 else view.part_at(spot)
	if cursor.x > size.x - 300: hov = ""
	if view.hand:
		var q := o + d * ((.24 - o.y) / d.y)
		view.parts[view.hand].position = Vector3(q.x, .22, q.z)
	var t: String = PcBuild.ZONES[hov] if PcBuild.ZONES.has(hov) and _over_zone() else PcBuild.TOOLS.get(hov, "")
	if view.hand: t = PcBuild.TOOLS[view.hand] + (": " + t if t else "")
	hint.text = t
	hint.position = cursor + Vector2(20, -30)


func _over_zone() -> bool:
	return absf(spot.x) < .34 or spot.x > .5 and spot.y < -.15


func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed: return
	cursor = e.position
	_process(0)
	if e.button_index == MOUSE_BUTTON_LEFT: click()
	elif e.button_index == MOUSE_BUTTON_RIGHT:
		if view.hand == "cpu":
			b.turn()
			view.parts.cpu.rotation.y = -b.cpu_rot * PI / 2
			Sfx.play("click", -4, 1.2)
		elif view.hand: drop()


func click() -> void:
	if not _over_zone():
		if hov == "strap": _tell(b.act("strap", ""), "click")
		elif hov:
			view.hand = hov
			Sfx.play("click")
		elif view.hand: drop()
		view.sync()
		return
	if hov == "": return
	var r := b.act(view.hand, hov)
	if r.get("placed", false): view.hand = ""
	_tell(r, "breaker" if hov == "plug" else "screw" if r.get("placed", false) else "")


func drop() -> void:
	view.hand = ""
	Sfx.play("click", -6, .9)
	view.sync()


func _tell(r: Dictionary, snd := "") -> void:
	if r.get("say", ""): say_l.text = r.say
	say_l.add_theme_color_override("font_color", UI.BAD if r.get("bad", false) else (UI.GOOD if r.get("good", false) else UI.WHITE))
	if r.get("bad", false):
		Sfx.play("spark" if b.plugged else "bad")
		Game.toast.emit("%s  (-%d)" % [b.log.back().text, b.log.back().p], "bad")
	elif snd: Sfx.play(snd)
	view.sync()
	main.level.save_bench()
	if r.get("shock", false):
		main.zap()
		Sfx.play("zap")
		DB.add_violation(Game.player_id, Game.day, b.log.back().text, b.shocks > 1)
		if b.shocks >= 2: main.hospital(b.log.back().text)


func power() -> void:
	if b.done: return
	var r := b.power_on()
	_tell(r, "beep" if r.get("good", false) else "")
	if not b.done: return
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree(): return
	close()
	main.level.open_bench()
