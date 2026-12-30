class_name Chalk
extends Node3D
## Мел и лазерный уровень на рабочей стене. Линии и контуры стираются и ни на что не влияют,
## но инструмент к ним прилипает: по ним ровно режут и ровно вешают.

const WHITE := Color("#eef3ff")
const NEAR := .035           # с какого расстояния инструмент прилипает к линии, м
var w: WorkSite
var mode := 0                # 0 линия и крестик, 1 контур прибора
var hit := ""                # к чему сейчас прилип прицел, для подсказки
var _box: Node3D             # нарисованное
var _live: Node3D            # то, что рисуют прямо сейчас
var _from := Vector2.INF
var _rmb := false


func setup(work: WorkSite) -> Chalk:
	w = work
	_box = Node3D.new()
	add_child(_box)
	_live = Node3D.new()
	add_child(_live)
	redraw()
	return self


# --- Прилипание ---

## Линии, по которым можно выровняться: [вертикальные x, горизонтальные y].
func _axes() -> Array:
	var xs := []
	var ys := []
	if w.site.level != Vector2.INF:
		xs.append([w.site.level.x, "по уровню"])
		ys.append([w.site.level.y, "по уровню"])
	for m in w.site.chalk:
		match m.k:
			"line":
				if absf(m.a.x - m.b.x) < .004: xs.append([m.a.x, "по мелу"])
				if absf(m.a.y - m.b.y) < .004: ys.append([m.a.y, "по мелу"])
			"x", "box":
				xs.append([m.p.x, "по мелу"])
				ys.append([m.p.y, "по мелу"])
	return [xs, ys]


## Подтянуть точку к уровню, мелу и меткам задания.
func snap(p: Vector2, marks := false) -> Vector2:
	hit = ""
	if marks:
		for m in Jobs.marks_left(w.site, w.job):
			if p.distance_to(Vector2(m[0], m[1])) < .07:
				hit = "по метке"
				return Vector2(m[0], m[1])
	var ax := _axes()
	for i in 2:
		var best := NEAR
		for q in ax[i]:
			if absf(q[0] - p[i]) < best:
				best = absf(q[0] - p[i])
				hit = q[1]
				p[i] = q[0]
	return p


## Контур ниши рядом с точкой, если его уже обвели: {p, s}.
func niche(p: Vector2, r := .5) -> Dictionary:
	var best := {}
	for m in w.site.chalk:
		if m.k == "box" and m.get("niche", false) and Rect2(m.p - m.s / 2, m.s).grow(.06).has_point(p) and p.distance_to(m.p) < r: best = m
	return best


## Прямоугольник, по которому ведут болгарку: середины крайних клеток ниши.
func rail(p: Vector2) -> Rect2:
	var m := niche(p)
	if m.is_empty(): return Rect2()
	var g := w.site.wall
	var a := g.center(g.cell(m.p - m.s / 2 + Vector2(.004, .004)))
	var b := g.center(g.cell(m.p + m.s / 2 - Vector2(.004, .004)))
	return Rect2(a, b - a)


# --- Рисование ---

func add(m: Dictionary) -> void:
	if m.get("niche", false):                          # контур ниши один: новый заменяет старый
		w.site.chalk = w.site.chalk.filter(func(q): return not q.get("niche", false) or q.p.distance_to(m.p) > .5)
	w.site.chalk.append(m)
	if w.site.chalk.size() > 60: w.site.chalk.pop_front()
	Sfx.play("paper", -10, 1.6)
	redraw()


func outline(item: String, p: Vector2) -> Dictionary:
	var it := Parts.item(item)
	var g := w.site.wall
	var s := Parts.size(it.t)
	p = Vector2(clampf(p.x, s.x / 2, g.w - s.x / 2), clampf(p.y, s.y / 2, g.h - s.y / 2))
	var deep: bool = it.t.begins_with("panel") and it.a.embed == 1
	if deep: p = g.center(g.cell(p)) - Vector2(.0125, .0125)
	return {"k": "box", "p": p, "s": s, "t": it.n, "niche": deep}


## Кадр с мелом в руке.
func work(down: bool) -> String:
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var wipe := rmb and not _rmb
	_rmb = rmb
	if w.aim == Vector2.INF:
		_drop()
		return ""
	var p := snap(w.aim, true)
	if wipe:
		_wipe(w.aim)
		_drop()
		return ""
	var help := "\nПКМ  стереть   M  " + ("контур прибора" if mode == 0 else "линия")
	if mode == 1:
		var id := w.chosen("mount")
		if id == "": return "Обводить нечего: приборов с собой нет" + help
		var m := outline(id, p)
		Kit.clear(_live)
		_draw(_live, m, .7)
		if Input.is_action_just_pressed("fire"): add(m)
		return "Мел: контур, %s\nЛКМ  обвести   колесо: другой прибор\nСередина: %d см от пола, %d см от угла" % [m.t, roundi(m.p.y * 100), roundi(m.p.x * 100)] + help
	if down and _from == Vector2.INF: _from = p
	if _from == Vector2.INF: return "Мел: от пола %d см, от угла %d см%s\nЛКМ  крестик, с протяжкой линия" % [roundi(p.y * 100), roundi(p.x * 100), "  (%s)" % hit if hit else ""] + help
	var m := _line(_from, p)
	if down:
		Kit.clear(_live)
		_draw(_live, m, .7)
		return "Линия %d см. Shift: наискосок" % roundi(m.a.distance_to(m.b) * 100) if m.k == "line" else "Веди, получится линия. Отпусти, будет крестик"
	_drop()
	add(m)
	return ""


func _line(a: Vector2, b: Vector2) -> Dictionary:
	if not Input.is_physical_key_pressed(KEY_SHIFT):
		if absf(a.x - b.x) > absf(a.y - b.y): b.y = a.y
		else: b.x = a.x
	return {"k": "x", "p": a} if a.distance_to(b) < .04 else {"k": "line", "a": a, "b": b}


func _drop() -> void:
	_from = Vector2.INF
	Kit.clear(_live)


func idle() -> void:
	if _from != Vector2.INF or _live.get_child_count(): _drop()


func _wipe(p: Vector2) -> void:
	var best := -1
	var near := .07
	for i in w.site.chalk.size():
		var m: Dictionary = w.site.chalk[i]
		var d := 9.0
		match m.k:
			"line": d = p.distance_to(Geometry2D.get_closest_point_to_segment(p, m.a, m.b))
			"x": d = p.distance_to(m.p)
			"box":
				var r := Rect2(m.p - m.s / 2, m.s)
				d = 0.05 if r.has_point(p) else p.distance_to(p.clamp(r.position, r.end))
		if d < near:
			near = d
			best = i
	if best < 0: return
	w.site.chalk.remove_at(best)
	Sfx.play("paper", -10, .8)
	redraw()


func redraw() -> void:
	Kit.clear(_box)
	for m in w.site.chalk: _draw(_box, m, .4)


func _bar(n: Node3D, a: Vector2, b: Vector2, e: float) -> void:
	var q := Kit.box(n, Vector3(a.distance_to(b) + .006, .007, .0016), Vector3((a.x + b.x) / 2, (a.y + b.y) / 2, .0035), WHITE, "", 0, 1, e)
	q.rotation.z = (b - a).angle()


func _draw(n: Node3D, m: Dictionary, e: float) -> void:
	match m.k:
		"line":
			_bar(n, m.a, m.b, e)
			var mid: Vector2 = (m.a + m.b) / 2
			Kit.text(n, "%d см" % roundi(m.a.distance_to(m.b) * 100), Vector3(mid.x + (.07 if absf(m.a.x - m.b.x) < .01 else 0.0), mid.y + .035, .005), .04, WHITE)
		"x":
			for k in [-1, 1]: _bar(n, m.p - Vector2(.03, .03 * k), m.p + Vector2(.03, .03 * k), e)
			Kit.text(n, "%d" % roundi(m.p.y * 100), Vector3(m.p.x + .07, m.p.y, .005), .04, WHITE)
		"box":
			var r := Rect2(m.p - m.s / 2, m.s)
			var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			for i in 4: _bar(n, c[i], c[(i + 1) % 4], e)
			for k in [-1, 1]: _bar(n, m.p - Vector2(.012, .012 * k), m.p + Vector2(.012, .012 * k), e)
			Kit.text(n, "ниша %d х %d, глубина 10" % [roundi(m.s.x * 100), roundi(m.s.y * 100)] if m.get("niche", false) else "%d х %d" % [roundi(m.s.x * 100), roundi(m.s.y * 100)], Vector3(m.p.x, r.end.y + .035, .005), .035, WHITE)
