class_name CrimpUI
extends Control
## Обжим витой пары: восемь жил надо разложить по контактам 1-8. Порядок игра не подсказывает.

signal done(order: Array)

var slots := []              # контакт -> номер жилы или -1
var pool := []               # порядок жил на столе
var sel := -1
var rj := false
var box: Rect2
var show_order := false       # препод показывает: над контактами цвет нужной жилы


func open(is_socket: bool) -> void:
	rj = is_socket
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	slots = [-1, -1, -1, -1, -1, -1, -1, -1]
	pool = range(8)
	pool.shuffle()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	v.offset_left = -380
	v.offset_right = 380
	v.offset_top = -118
	v.offset_bottom = -16
	add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for b in [["Заделать" if rj else "Обжать", _go, true], ["Вытащить всё", func():
			slots.fill(-1)
			queue_redraw(), false], ["Отмена", func(): done.emit([]), false]]:
		var q := UI.button(b[0], b[1], b[2], 20)
		q.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(q)
	v.add_child(UI.centered(UI.label("Клик по жиле, потом по контакту. Забыл порядок: методичка «Витая пара» или плакат в подвале.", 15, UI.MUTED)))


func _go() -> void:
	if slots.has(-1):
		Game.toast.emit("Не все жилы на местах", "bad")
		return
	done.emit(slots.duplicate())


func _slot(i: int) -> Rect2:
	return Rect2(size.x / 2 - 232 + i * 58, 150, 52, 170)


func _core(i: int) -> Rect2:
	return Rect2(size.x / 2 - 232 + i * 58, 430, 44, 120)


func _gui_input(e: InputEvent) -> void:
	accept_event()
	if not (e is InputEventMouseButton and e.pressed): return
	for i in 8:
		if _core(i).has_point(e.position) and not slots.has(pool[i]):
			sel = pool[i]
			Sfx.play("click", -8)
		if _slot(i).has_point(e.position):
			if slots[i] >= 0 and sel < 0: slots[i] = -1
			elif slots[i] < 0 and sel >= 0:
				slots[i] = sel
				sel = -1
				Sfx.play("click")
	queue_redraw()


func _wire(r: Rect2, c: int) -> void:
	var n: String = Parts.item("utp5").cores[c]
	var full := {"б-ор": Color("#f08a24"), "б-зел": Color("#2fae66"), "б-син": Color("#2f7bff"), "б-кор": Color("#8a5230")}
	draw_rect(r.grow(3), UI.INK)
	draw_rect(r, Parts.color(n) if not full.has(n) else Color("#f4f6fb"))
	if full.has(n):
		for k in int(r.size.y / 26) + 1:
			var y := r.position.y + k * 26
			var pts := PackedVector2Array([Vector2(r.position.x, y + 14), Vector2(r.end.x, y), Vector2(r.end.x, y + 11), Vector2(r.position.x, y + 25)])
			for j in 4: pts[j].y = clampf(pts[j].y, r.position.y, r.end.y)
			if absf(pts[0].y - pts[3].y) > 1 and absf(pts[1].y - pts[2].y) > 1: draw_colored_polygon(pts, full[n])
	draw_rect(Rect2(r.position, Vector2(6, r.size.y)), Color(1, 1, 1, .25))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UI.INK, .88))
	var f := UI.heading_font(800)
	var t := "Разложи жилы по контактам 1-8, схема T568B"
	draw_string(f, Vector2(size.x / 2 - f.get_string_size(t, 0, -1, 28).x / 2, 72), t, 0, -1, 28, UI.WHITE)
	var b := Rect2(size.x / 2 - 262, 112, 524, 250)
	draw_style_box(UI.style(Color("#cfd8ea"), UI.INK, 5, 16, 0), b)
	draw_style_box(UI.style(Color("#6f93c8"), UI.INK, 3, 6, 0), b.grow(-14))
	for i in 8:
		var r := _slot(i)
		draw_style_box(UI.style(Color("#9fc0ea"), UI.INK, 2, 3, 0), r)
		draw_style_box(UI.style(Color("#e8b030"), UI.INK, 2, 3, 0), Rect2(r.position + Vector2(8, -12), Vector2(36, 34)))
		if show_order:
			_wire(Rect2(r.position + Vector2(16, -34), Vector2(20, 18)), [0, 1, 2, 3, 4, 5, 6, 7][i])
		if slots[i] >= 0: _wire(Rect2(r.position + Vector2(12, 24), Vector2(28, 144)), slots[i])
		draw_string(f, r.position + Vector2(20, 192), str(i + 1), 0, -1, 20, UI.INK)
		var c := _core(i)
		if not slots.has(pool[i]):
			_wire(Rect2(c.position + Vector2(8, 0), Vector2(28, 120)), pool[i])
			if sel == pool[i]: draw_rect(c.grow(4), Color("#ffd23a"), false, 4)
	draw_style_box(UI.style(Color("#2f7bff"), UI.INK, 4, 8, 0), Rect2(size.x / 2 - 60, 566, 120, 34))
