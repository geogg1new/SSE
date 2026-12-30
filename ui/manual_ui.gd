class_name ManualUI
extends Screen
## Методички: шаги, схема, числа и типичные ошибки. Плюс конспект пройденных лекций.

var start := ""
var left: VBoxContainer
var page: VBoxContainer


func build() -> void:
	key = KEY_H
	var v := frame("Методички", Vector2(1200, 680))
	var h := row(v, 18)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	left = scroll(h, 4)
	left.get_parent().size_flags_horizontal = SIZE_FILL
	left.get_parent().custom_minimum_size.x = 290
	page = scroll(h, 10)
	if not _all().has(start): start = Game.handbook.keys()[0]
	_list()
	show_page(start)


func _all() -> Dictionary:
	return Game.handbook.merged(Game.manuals)


func _list() -> void:
	wipe(left)
	txt(left, "Начни отсюда", 18, UI.WHITE, true)
	for k in Game.handbook:
		var b := btn(left, Game.handbook[k].t, func(): show_page(k), k == start, 15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	txt(left, "Работы", 18, UI.WHITE, true)
	for k in Game.manuals:
		var b := btn(left, Game.manuals[k].t, func(): show_page(k), k == start, 15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	txt(left, "Лекции по дням", 18, UI.WHITE, true)
	for d in range(1, Game.days.size() + 1):
		_lecture(d, d)
		for e in Game.extra: if int(e.after) == d: _lecture(int(e.day), d)


func _lecture(n: int, d: int) -> void:
	btn(left, "%d. %s" % [d, Game.lesson(n).title], func(): _notes(n), false, 14).alignment = HORIZONTAL_ALIGNMENT_LEFT


func show_page(k: String) -> void:
	start = k
	Sfx.play("paper", -8)
	_list()
	wipe(page)
	(page.get_parent() as ScrollContainer).scroll_vertical = 0
	var m: Dictionary = _all()[k]
	txt(page, m.t, 30, UI.WHITE, true)
	txt(page, m.why, 18, UI.MUTED)
	if m.has("draw"):
		var s := Scheme.new()
		s.draw_list = m.draw
		page.add_child(s)
	for g in m.get("rows", []):
		txt(page, g[0], 21, UI.WHITE, true)
		for q in g[1]: _key(q[0], q[1])
	for g in m.get("parts", []):
		txt(page, g[0], 21, UI.WHITE, true)
		_steps(g[1])
	for g in m.get("cables", []):
		txt(page, g[0], 21, UI.WHITE, true)
		for q in g[1]: _cable(q[0], q[1])
	_steps(m.get("steps", []))
	if m.has("nums"):
		txt(page, "Числа", 22, UI.WHITE, true)
		for x in m.nums: txt(page, x, 17, UI.GOOD)
	if m.has("bad"): txt(page, "На чём сыплются", 22, UI.WHITE, true)
	for x in m.get("bad", []): txt(page, x, 17, Color("#ffb08a"))


func _steps(l: Array) -> void:
	for i in l.size():
		var h := row(page, 12)
		var n := UI.label(str(i + 1), 24, UI.BLUE, true)
		n.custom_minimum_size.x = 30
		h.add_child(n)
		txt(h, l[i], 18)


func _key(k: String, t: String) -> void:
	var h := row(page, 12)
	if k:
		var p := UI.panel(UI.INK, UI.BLUE, 5)
		p.custom_minimum_size.x = 92
		p.size_flags_vertical = SIZE_SHRINK_BEGIN
		h.add_child(p)
		p.add_child(UI.centered(UI.label(k, 17, UI.WHITE, true)))
	txt(h, t, 18, UI.WHITE if k else UI.MUTED).size_flags_vertical = SIZE_SHRINK_CENTER


func _cable(id: String, t: String) -> void:
	var it := Parts.item(id)
	var h := row(page, 16)
	var s := Cut.new()
	s.it = it
	h.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	txt(v, it.n, 18, UI.WHITE, true)
	txt(v, t, 16, UI.MUTED)


func _notes(d: int) -> void:
	wipe(page)
	(page.get_parent() as ScrollContainer).scroll_vertical = 0
	txt(page, Game.lesson(d).title, 30, UI.WHITE, true)
	btn(page, "Смотреть видеоурок", func():
		var f := FilmUI.new()
		f.day = d
		main.open(f), true, 19)
	for c in Game.lesson(d).cards:
		txt(page, c.t, 21, UI.WHITE, true)
		if c.get("pic"):
			var h := row(page, 10)
			for n in (c.pic if c.pic is Array else [c.pic]):
				if ResourceLoader.exists("res://assets/pic/%s.png" % n): image(h, n, 84)
		txt(page, c.x, 17, UI.MUTED)
		if c.has("ask"): txt(page, "Запомни: " + c.ask.why, 16, UI.GOOD)


## Кусок кабеля со снятой оболочкой: цвета жил те же, что в игре.
class Cut extends Control:
	var it := {}

	func _ready() -> void:
		custom_minimum_size = Vector2(190, 52)

	func _draw() -> void:
		var cores: Array = it.get("cores", [it.wire] if it.has("wire") else [])
		var fat: float = clampf(2.2 + sqrt(float(it.get("sec", 6))) * 1.9, 3, 7) if not it.get("utp", 0) else 2.6
		var black: bool = it.id in ["utpout", "vvg4", "vvg6", "avvg", "vvgfr", "ksreng"]
		if cores.is_empty():                                   # оптика: тонкое волокно в цветной оболочке
			draw_line(Vector2(4, 26), Vector2(150, 26), UI.INK, 11)
			draw_line(Vector2(5, 26), Vector2(149, 26), Color("#f1c232") if it.id == "fiber" else Color("#38b8a8"), 7)
			draw_line(Vector2(150, 26), Vector2(182, 26), Color("#dff4ff"), 2)
			return
		var step: float = minf(fat * 2 + 1.5, 44.0 / cores.size())
		for i in cores.size():
			var y: float = 26 + (i - (cores.size() - 1) / 2.0) * step
			var c := Parts.color(cores[i])
			draw_line(Vector2(80, y), Vector2(166, y), UI.INK, fat * 2 + 2)
			draw_line(Vector2(80, y), Vector2(165, y), c, fat * 2 - 1)
			if cores[i] == "ж/з": draw_dashed_line(Vector2(84, y), Vector2(165, y), Color("#2fae66"), fat, 8)
			draw_line(Vector2(166, y), Vector2(184, y), Color("#c9cfdb") if it.get("alu", 0) or it.get("bad", 0) else Color("#e08a4a"), maxf(fat, 2))
		if it.has("wire"): return
		var hh: float = clampf(cores.size() * step + 6, 18, 48)
		draw_style_box(UI.style(Color("#2a2f40") if black else (Color("#5a8ae0") if it.get("utp", 0) else Color("#dfe4ee")), UI.INK, 2, 6, 0), Rect2(2, 26 - hh / 2, 92, hh))
		if it.get("shield", 0): draw_rect(Rect2(94, 26 - hh / 2 + 3, 14, hh - 6), Color("#aeb8c8"))


## Схема из данных: блоки, провода, лампы. Координаты 0..100 по ширине и 0..40 по высоте.
class Scheme extends Control:
	const COL := {"L": Color("#b0703a"), "N": Color("#3f8bff"), "PE": Color("#a8d83a"), "+": Color("#ff5a4a"), "-": Color("#8a94ad"), "U": Color("#38c8ff"), "G": Color("#ffd23a"), "W": Color("#e8eefb")}
	var draw_list := []

	func _ready() -> void:
		custom_minimum_size = Vector2(800, 330)

	func _p(x: float, y: float) -> Vector2:
		return Vector2(x * size.x / 100, y * 330 / 40.0)

	func _draw() -> void:
		draw_style_box(UI.style(UI.INK, UI.LINE, 2, 8, 0), Rect2(Vector2.ZERO, Vector2(size.x, 330)))
		var f := UI.heading_font(700)
		for d in draw_list:
			if d[0] == "w":
				var pts := PackedVector2Array()
				for i in range(2, d.size(), 2): pts.append(_p(d[i], d[i + 1]))
				draw_polyline(pts, UI.INK, 8)
				draw_polyline(pts, COL[d[1]], 4, true)
				if d[1] == "PE":
					for i in pts.size() - 1: draw_dashed_line(pts[i], pts[i + 1], Color("#2fae66"), 4, 9)
		for d in draw_list:
			match d[0]:
				"b":
					var r := Rect2(_p(d[1], d[2]), _p(d[3], d[4]))
					draw_style_box(UI.style(UI.NAVY, UI.WHITE, 2, 6, 0), r)
					var ln: PackedStringArray = d[5].split("\n")
					for i in ln.size():
						var w := f.get_string_size(ln[i], 0, -1, 15).x
						draw_string(f, r.get_center() + Vector2(-w / 2, 5 + (i - (ln.size() - 1) / 2.0) * 18), ln[i], 0, -1, 15, UI.WHITE)
				"o":
					var c := _p(d[1], d[2])
					draw_circle(c, 17, UI.INK)
					draw_arc(c, 17, 0, TAU, 32, Color("#ffd23a"), 3, true)
					for a in [PI / 4, -PI / 4]: draw_line(c - Vector2(12, 0).rotated(a), c + Vector2(12, 0).rotated(a), Color("#ffd23a"), 3, true)
				"d": draw_circle(_p(d[1], d[2]), 6, UI.WHITE)
				"t":
					var q := _p(d[1], d[2])
					draw_string_outline(f, q, d[3], 0, -1, 14, 5, UI.INK)
					draw_string(f, q, d[3], 0, -1, 14, UI.MUTED)
				"568":
					var full := {"о": Color("#f08a24"), "з": Color("#2fae66"), "с": Color("#2f7bff"), "к": Color("#8a5230")}
					var nm := ["бело-оранжевый", "оранжевый", "бело-зелёный", "синий", "бело-синий", "зелёный", "бело-коричневый", "коричневый"]
					var cc := ["Бо", "о", "Бз", "с", "Бс", "з", "Бк", "к"]
					for i in 8:
						var r := Rect2(_p(5 + i * 11.4, 5), Vector2(size.x * .05, 180))
						var c: Color = full[cc[i].right(1)]
						draw_rect(r.grow(2), UI.INK)
						draw_rect(r, Color.WHITE if cc[i].length() > 1 else c)
						if cc[i].length() > 1:
							for k in 5: draw_rect(Rect2(r.position + Vector2(0, 8 + k * 36), Vector2(r.size.x, 17)), c)
						draw_string(f, r.position + Vector2(r.size.x / 2 - 6, 212), str(i + 1), 0, -1, 24, UI.WHITE)
						draw_string(f, r.position + Vector2(-14, 240), nm[i].replace("бело-", "бело-\n"), 0, -1, 11, UI.MUTED)
