class_name Demo
extends Node3D
## Препод показывает работу по шагам, студент повторяет за ним. Шаги берутся из решения задания (sol),
## проверяется настоящая стена студента. Сам показ ничего на стене не меняет: рисуются только подсказки.

const SHOW := 2.4            # сколько секунд длится сам показ, с
const CORE := {"кор": "Коричневая", "син": "Синяя", "ж/з": "Жёлто-зелёная", "чёр": "Чёрная", "сер": "Серая", "крас": "Красная", "зел": "Зелёная", "бел": "Белая", "жёл": "Жёлтая", "ор": "Оранжевая"}
const STICKY := ["gear", "vac", "det", "off", "sign", "check", "cut", "rem", "unsign"]     # сделал один раз и забыл

var w: WorkSite
var sim: Site                # та же стена, но уже готовая: оттуда места приборов и путь кабеля
var steps := []              # [{kind, text, ...}]
var i := 0
var link := []               # две точки, которые надо соединить вблизи: [конец жилы, клемма]
var assign := {}             # кого из уже висящих приборов считать каким из решения
var letters := {}            # группы клемм в распаячной коробке: буква решения -> буква студента
var map := {}                # имя прибора из решения -> прибор студента
var cabs := {}               # имя кабеля из решения -> {id, flip}
var _gone := {}              # номера сделанных одноразовых шагов
var _t := 0.0
var _tick := 0.0
var _det := 0.0
var _ghost: Node3D
var _path := []              # по чему едет светящаяся точка
var _ball: MeshInstance3D
var _teach: Npc


func start(site: WorkSite) -> Demo:
	w = site
	name = "demo"
	var j := w.job
	sim = Jobs.build(j, w.site.wall.mat)
	var pre := sim.devs.duplicate()
	var live: bool = sim.devs.values().any(func(d): return d.t == "feed" and d.on)
	Robot.run(sim, j.sol)
	_plan(j, pre, live)
	_ghost = Node3D.new()
	add_child(_ghost)
	for n in w.level.npcs:
		if n.who == _who(): _teach = n
	i = -1
	_sync()
	return self


## Кто показывает: учитель дня, а у турникета сам Амперыч.
func _who() -> String:
	return "te" if w.level.id == "hall" else Game.teacher()


## Номер «места» в цикле показа: 0 рука у первой точки, 1 у второй.
func at() -> float:
	return smoothstep(0, 1, clampf(fmod(_t, 2.6) / 1.3, 0, 1))


func again() -> void:
	_show()


func stop() -> void:
	Game.flags.erase("show")
	w.demo = null
	if _teach and is_instance_valid(_teach): _teach.fixed = false
	Game.toast.emit("Показ остановлен. Вернуть его можно в задании (Tab)", "")
	queue_free()


func step() -> Dictionary:
	return steps[i] if i >= 0 and i < steps.size() else {}


# --- План показа ---

func _add(kind: String, text: String, more := {}) -> void:
	var s := {"kind": kind, "text": text}
	s.merge(more)
	steps.append(s)


func _n(id: String) -> String:
	return Parts.item(sim.devs[id].item).n if sim.devs.has(id) else id


func _plan(j: Dictionary, pre: Dictionary, live: bool) -> void:
	var sol: Array = j.sol
	var dig: bool = sol.any(func(o): return o.begins_with("cab ") and not o.ends_with(" duct") or (o.begins_with("dev ") and Parts.T[Parts.item(o.split(" ")[2]).t].mount in ["hole", "box", "niche"]))
	if live:
		_add("off", "Сначала безопасность: подойди к вводу и опусти рубильник (клик по нему)", {"dev": "f"})
		_add("sign", "Повесь плакат «Не включать»: E по вводу, кнопка справа", {"dev": "f", "close": true})
	if sim.devs.values().any(func(d): return d.t == "feed"):
		_add("check", "Проверь: кнопка «Указатель напряжения», потом клик по клемме. Должно быть темно", {"dev": "f", "close": true})
	if dig:
		_add("gear", "Надень очки и маску: клавиша G")
		_add("vac", "Включи пылесос: клавиша V")
	if j.has("hidden"): _add("det", "Детектор (2): поводи им по стене три секунды, найди чужой кабель", {"pos": Vector2(j.hidden[0][0][0], 1.2)})
	var on := []
	var seen := {}
	var swipes := []
	for op in sol:
		var a: PackedStringArray = op.split(" ", false)
		match a[0]:
			"dev": _plan_dev(a[1])
			"mod":
				_add("dev", "Щиток крупно (E), кнопка «Поставить на рейку», колесом выбери «%s» и щёлкни сюда" % _n(a[1]), {"id": a[1], "host": a[3], "close": true})
			"cab":
				var c: Dictionary = sim.cabs.get(a[1], {})
				if c.is_empty(): continue
				var who := "%s и %s" % [_n(c.a) if sim.child_of(c.a) == "" else _n(sim.child_of(c.a)), _n(c.b) if sim.child_of(c.b) == "" else _n(sim.child_of(c.b))]
				if c.mode == "groove": _add("groove", "Штроборез (4): веди по светящейся линии, держи ЛКМ. Линия без разрывов", {"cab": a[1]})
				_add("cab", "Кабель (8): колесом выбери «%s»%s. Щёлкни по очереди: %s" % [Parts.item(c.item).n, ", M: кабель-канал" if c.mode == "duct" and not j.get("surface", false) else "", who], {"cab": a[1]})
			"end":
				for k in a.size() - 3:
					if a[k + 3] == "-": continue
					_add("wire", "%s жила: клик по ней (1), потом по клемме (2) и держи, пока винт не затянется" % CORE.get(Parts.item(sim.cabs[a[1]].item).cores[k], "Эта"), {"a": "@%s.%s.%d" % [a[1], a[2], k], "b": a[k + 3], "close": true})
			"utp":
				_add("utp", "Витая пара: клик по штекеру (1), потом по порту (2). Жилы разложи по цветным меткам", {"cab": a[1], "end": a[2], "b": a[3], "close": true})
			"con":
				var both: bool = a[1].begins_with("@") and a[2].begins_with("@")
				var how := "клик по одной жиле, потом по другой: между ними встанет клемма"
				if not both:
					var wire: String = a[3] if a.size() > 3 else "puv_l"
					how = "перемычка «%s» (клавиша %d), клик по первой клемме, потом по второй" % [{"puv_l": "фаза", "puv_n": "ноль", "puv_pe": "земля"}.get(wire, "фаза"), ["puv_l", "puv_n", "puv_pe"].find(wire) + 1]
				_add("wire", "Соедини: " + how, {"a": a[1], "b": a[2], "close": true})
			"tag": _add("tag", "Маркер: кнопка «Подписать», щёлкни по кабелю. Потом такую же метку на второй конец", {"cab": a[1], "close": true})
			"ring":
				var u: bool = Parts.item(sim.cabs[a[1]].item).get("utp", 0)
				_add("ring", "LAN-тестер: кнопка «Прозвонить», щёлкни по кабелю. Восемь лампочек должны пройти по порядку" if u else "Прозвонка: кнопка «Прозвонить», щёлкни по жиле. Потом та же жила на втором конце: должна запищать", {"cab": a[1], "close": true})
			"cut":
				if not seen.has(op): _add("cut", "Отключи старые провода отсюда: правая кнопка по проводу или клемме", {"b": a[1], "close": true})
				seen[op] = true
			"rem": _add("rem", "Сними старый прибор: наведись на него и нажми X", {"dev": a[1], "close": pre.has(a[1]) and pre[a[1]].parent != ""})
			"set":
				if a[2] == "on" and a[3] == "1": on.append(a[1])
				elif a[2] in ["akb", "hdd"]: _add("press", "Щёлкни по самому блоку: %s встанет внутрь" % ("аккумулятор" if a[2] == "akb" else "диск"), {"dev": a[1], "field": a[2], "close": true})
			"card": swipes.append(a[1])
			"ip": _add("ip", "Кнопка «Адрес, шлюз и ping». Введи: адрес %s, маска %s, шлюз %s" % [a[2], a[3], a[4]], {"dev": a[1], "st": {"ip": a[2], "mask": a[3], "gw": a[4]}, "close": true})
	if "closed" in j.goals and dig: _add("plaster", "Шпатель (0): заделай все канавки, держи ЛКМ")
	if "marks" in j.goals: _add("marks", "Тут по заданию метка мелом, а прибора рядом нет. Свой, что в стороне, сними (X) и перевесь сюда", {"mark": true})
	if live: _add("unsign", "Сними плакат: E по вводу, та же кнопка", {"dev": "f", "close": true})
	if live or "f" in on: _add("on", "Включи ввод: клик по рубильнику", {"dev": "f"})
	for id in on:
		if id != "f": _add("on", "Подними рычаг: %s" % _n(id), {"dev": id, "close": sim.devs[id].parent != ""})
	for c in swipes:
		var q: Dictionary = Cards.LIST[c]
		_add("card", "Считыватель: кнопка «Приложить карту», выбери «%s». %s" % [q.n, "Должно открыться" if Cards.check(c, sim.zone, 600).ok else "Должен быть отказ"],
			{"card": c, "dev": sim.devs.keys().filter(func(k): return sim.devs[k].t == "reader")[0], "close": true})
	_add("end", "Готово. Нажми Tab и сдай работу")


func _plan_dev(id: String) -> void:
	var d: Dictionary = sim.devs.get(id, {})
	if d.is_empty(): return
	var mount: String = Parts.T[d.t].mount
	if mount in ["hole", "box"]:
		_add("hole", "Коронка (5): наведись на круг и держи ЛКМ, пока пробка не вылетит", {"pos": d.pos, "box": id if mount == "hole" else d.parent})
		var box: String = id if mount == "hole" else d.parent
		_add("dev", "Монтаж (9): колесом выбери «%s» и щёлкни в отверстие" % _n(box), {"id": box})
		if mount == "hole": return
	elif mount == "niche" and Parts.item(d.item).a.embed == 1:
		_add("niche", "Ниша: болгаркой (6) вырежи контур, потом перфоратором (7) выбей середину", {"id": id})
	_add("dev", "Монтаж (9): колесом выбери «%s» и щёлкни сюда" % _n(id), {"id": id})


# --- Что уже сделано ---

## Клемма или жила из решения -> то же место на стене студента. Пусто: ещё не поставлено.
func real(t: String) -> String:
	if t.begins_with("@"):
		var a: PackedStringArray = t.substr(1).split(".")
		if not cabs.has(a[0]): return ""
		return "@%s.%s.%s" % [cabs[a[0]].id, end_of(a[0], a[1]), a[2]]
	var id := t.get_slice(".", 0)
	var k := t.get_slice(".", 1)
	if letters.has(id): k = letters[id][k[0]] + k.substr(1)
	return map[id] + "." + k if map.has(id) else ""


## У коммутатора и роутера порты одного ряда равны: важно, что не WAN и не UP.
func same_port(a: String, b: String) -> bool:
	return a != "" and b != "" and a.get_slice(".", 0) == b.get_slice(".", 0) and a.get_slice(".", 1).rstrip("0123456789") == b.get_slice(".", 1).rstrip("0123456789")


func free_port(p: String) -> String:
	if p == "": return p
	var busy := []
	for c in w.site.cabs.values():
		for e in ["a", "b"]: busy.append(c.ends[e].get("port", ""))
	if not p in busy: return p
	for k in Parts.terms(w.site.devs[p.get_slice(".", 0)].t):
		var q: String = p.get_slice(".", 0) + "." + k
		if same_port(q, p) and not q in busy: return q
	return p


## Всё сошлось, хоть и не так, как у препода: показывать больше нечего.
var _seen_state := 0
var _all_ok := false
func _ready_all() -> bool:
	var h := Hud.goals_state(w)
	if h != _seen_state:
		_seen_state = h
		_all_ok = w.result().done
	return _all_ok


func end_of(cab: String, e: String) -> String:
	return e if not cabs[cab].flip else ("b" if e == "a" else "a")


## Одинаковые места: любая клемма той же шины или той же группы в коробке.
func _group(t: String) -> String:
	if t == "" or t.begins_with("@"): return t
	var d: Dictionary = w.site.devs.get(t.get_slice(".", 0), {})
	if d.is_empty(): return ""
	var k := t.get_slice(".", 1)
	if d.t.begins_with("panel"): k = "PE" if k.begins_with("PE") else "N"
	elif d.t == "jbox": k = k[0]
	return d.id + "." + k


func joined(a: String, b: String) -> bool:
	var ga := _group(a)
	var gb := _group(b)
	if ga == "" or gb == "": return false
	for c in w.site.conns:
		var x := _group(c.a)
		var y := _group(c.b)
		if (x == ga and y == gb) or (x == gb and y == ga): return true
	return false


## Свободная клемма той же группы: занятую показывать нечестно.
func free_term(t: String) -> String:
	if t == "" or t.begins_with("@") or not w.site.is_single(t) or not w.site.conn_of(t): return t
	var d: Dictionary = w.site.devs[t.get_slice(".", 0)]
	for k in Parts.terms(d.t):
		var q: String = d.id + "." + k
		if _group(q) == _group(t) and not w.site.conn_of(q): return q
	return t


func _find_dev(id: String) -> String:
	return assign.get(id, "")


## Годится ли прибор студента на роль прибора из решения: тот же или той же службы и не слабее.
static func same_job(a: Dictionary, b: Dictionary) -> bool:
	if a.item == b.item: return true
	if a.t != b.t: return false
	var x: Dictionary = Parts.item(a.item).get("a", {})
	var y: Dictionary = Parts.item(b.item).get("a", {})
	return x.get("In", 0) == y.get("In", 0) and x.get("leak", 0) == y.get("leak", 0) and x.get("Io", 0) <= y.get("Io", 0) and x.get("embed", 0) == y.get("embed", 0) and x.get("out", 0) <= y.get("out", 0)


## Раздаёт роли тому, что уже висит: сначала самые близкие пары, поэтому свой прибор в другом месте не просят поставить второй раз.
func _match() -> void:
	assign = {}
	var ids := []
	for s in steps:
		if s.kind == "dev": ids.append(s.id)
	for deep in 2:                                     # сначала то, что на стене, потом то, что внутри
		var pairs := []
		for id in ids:
			var d: Dictionary = sim.devs[id]
			if (d.parent != "") != (deep == 1): continue
			for q in w.site.devs.values():
				if (q.parent != "") != (deep == 1) or w._pre.has(q.id) or not same_job(d, q): continue
				if deep and q.parent != assign.get(d.parent, d.parent): continue
				pairs.append([d.pos.distance_to(q.pos) + (0.0 if q.item == d.item else .5) + (absi(q.slot - d.slot) * .02 if deep else 0.0), id, q.id])
		pairs.sort_custom(func(a, b): return a[0] < b[0])
		var used := {}
		for p in pairs:
			if assign.has(p[1]) or used.has(p[2]): continue
			assign[p[1]] = p[2]
			used[p[2]] = true


## Студент мог завести те же провода в другую группу клемм. Это не ошибка: показ подстраивается под него.
func _match_groups() -> void:
	letters = {}
	for id in map:
		if not sim.devs.has(id) or sim.devs[id].t != "jbox": continue
		var to := {}
		for c in sim.conns:
			for q in [[c.a, c.b], [c.b, c.a]]:
				if not q[0].begins_with("@") or q[1].get_slice(".", 0) != id: continue
				var g: String = q[1].get_slice(".", 1)[0]
				var r := real(q[0])
				if to.has(g) or r == "": continue
				var there: Dictionary = w.site.conn_of(r)
				if not there: continue
				var t: String = there.b if there.a == r else there.a
				if t.get_slice(".", 0) == map[id] and not to.values().has(t.get_slice(".", 1)[0]): to[g] = t.get_slice(".", 1)[0]
		for g in ["A", "B", "C", "D"]:
			if to.has(g): continue
			for x in [g, "A", "B", "C", "D"]:
				if not to.values().has(x) and not to.has(g): to[g] = x
		letters[id] = to


## Куда ставить прибор на стене студента: в его отверстие и в его щиток, а не туда, где они стоят в решении.
func spot(id: String) -> Vector2:
	var d: Dictionary = sim.devs[id]
	if d.t == "box68":
		var best := Vector2.INF
		for h in w.site.wall.holes:
			if w.site.devs.values().any(func(q): return q.t == "box68" and q.pos.distance_to(h) < .02): continue
			if best == Vector2.INF or h.distance_to(d.pos) < best.distance_to(d.pos): best = h
		return best if best != Vector2.INF else d.pos
	if d.parent != "" and map.has(d.parent) and w.site.devs.has(map[d.parent]): return w.site.devs[map[d.parent]].pos + d.pos - sim.devs[d.parent].pos
	return d.pos


## Куда пойдёт кабель между приборами студента.
func way(cab: String) -> Array:
	var c: Dictionary = sim.cabs[cab]
	if not map.has(c.a) or not map.has(c.b): return c.path
	var a: Vector2 = w.site.devs[w.site.host(map[c.a])].pos
	var b: Vector2 = w.site.devs[w.site.host(map[c.b])].pos
	if a.distance_to(sim.devs[c.a].pos) < .05 and b.distance_to(sim.devs[c.b].pos) < .05: return c.path
	return w.site.elbow(a, b)


static func same_cable(a: String, b: String) -> bool:
	if a == b: return true
	var x := Parts.item(a)
	var y := Parts.item(b)
	return x.cores == y.cores and x.sec <= y.sec and x.get("utp", 0) == y.get("utp", 0) and x.get("flex", 0) == y.get("flex", 0) and not y.get("bad", 0)


func _find_cab(id: String) -> Dictionary:
	if cabs.has(id): return cabs[id]
	var c: Dictionary = sim.cabs[id]
	if not map.has(c.a) or not map.has(c.b): return {}
	var a := w.site.host(map[c.a])
	var b := w.site.host(map[c.b])
	for q in w.site.cabs.values():
		if not same_cable(c.item, q.item) or cabs.values().any(func(x): return x.id == q.id): continue
		if q.a == a and q.b == b: return {"id": q.id, "flip": false}
		if q.a == b and q.b == a: return {"id": q.id, "flip": true}
	return {}


func _done(s: Dictionary) -> bool:
	var site := w.site
	var d: Dictionary = site.devs.get(map.get(s.get("dev", ""), ""), {})
	match s.kind:
		"gear": return w.gear
		"vac": return w.vac
		"det": return _det > 3
		"off": return d.is_empty() or not d.on
		"sign": return d.get("st", {}).get("plaque", false)
		"unsign": return not d.get("st", {}).get("plaque", false)
		"check": return not site.checked.is_empty()
		"hole": return _find_dev(s.box) != "" or spot(s.box) != sim.devs[s.box].pos or site.wall.holes.any(func(h): return h.distance_to(s.pos) < .05)
		"niche": return site.devs.has(map.get(s.id, "")) or _find_dev(s.id) != "" or site.fit(sim.devs[s.id].item, sim.devs[s.id].pos).ok
		"dev":
			var id := _find_dev(s.id)
			if id: map[s.id] = id
			return id != ""
		"groove":
			var c: Dictionary = sim.cabs[s.cab]
			if _find_cab(s.cab): return true
			if not map.has(c.a) or not map.has(c.b): return false
			return not site.wall.route(site.footprint(site.devs[site.host(map[c.a])]), site.footprint(site.devs[site.host(map[c.b])])).is_empty()
		"cab":
			var c := _find_cab(s.cab)
			if c: cabs[s.cab] = c
			return not c.is_empty()
		"tag": return cabs.has(s.cab) and site.tagged(cabs[s.cab].id)
		"ring": return cabs.has(s.cab) and site.cabs[cabs[s.cab].id].get("tested", false)
		"card": return site.swiped.has(s.card)
		"wire": return joined(real(s.a), real(s.b))
		"utp":
			if not cabs.has(s.cab): return false
			var e: Dictionary = site.cabs[cabs[s.cab].id].ends[end_of(s.cab, s.end)]
			return same_port(e.get("port", ""), real(s.b)) and Site.split_ok(e.order)
		"cut": return d.is_empty() and not site.conn_of(s.b)
		"rem": return not site.devs.has(s.dev)
		"press": return d.get("st", {}).get(s.field, false)
		"ip": return not d.is_empty() and Net.wrong(d.st, site.hosts, true) == "" or s.st.keys().all(func(k): return d.get("st", {}).get(k, "") == s.st[k])
		"plaster": return w.result().goals.all(func(g): return g.ok or not g.t.begins_with("Стена заделана"))
		"on": return d.get("on", false)
		"marks": return Jobs.marks_left(site, w.job).is_empty()
	return false


## С первого шага и до первого несделанного. Снял прибор, который уже стоял: показ вернётся к нему.
func _sync() -> void:
	map = {}
	cabs = {}
	_match()
	for id in w._pre:
		if w.site.devs.has(id): map[id] = id
	for c in w.site.cabs.values():                     # кабели, которые висели до нас
		if sim.cabs.has(c.id) and sim.cabs[c.id].item == c.item and not steps.any(func(s): return s.kind == "cab" and s.cab == c.id): cabs[c.id] = {"id": c.id, "flip": false}
	for s in steps:                                    # всё, что уже висит, известно сразу, а не по очереди шагов
		if s.kind == "dev" and _find_dev(s.id): map[s.id] = _find_dev(s.id)
	for s in steps:
		if s.kind == "cab" and not cabs.has(s.cab):
			var c := _find_cab(s.cab)
			if c: cabs[s.cab] = c
	_match_groups()
	var n := 0
	while n < steps.size():
		var s: Dictionary = steps[n]
		if not _gone.has(n):
			if not _done(s): break
			if s.kind in STICKY: _gone[n] = true
		n += 1
	if n < steps.size() - 1 and _ready_all(): n = steps.size() - 1
	if n == i:
		if step().get("kind", "") in ["tag", "ring"] and _host() != _at_host: _show()      # второй конец того же кабеля
		return
	var forward := n > i and i >= 0
	i = n
	if forward: Sfx.play("good", -8)
	_show()


# --- Показ ---

func _place() -> Vector2:
	var s := step()
	if s.has("pos"): return s.pos
	if s.has("id"): return spot(s.id)
	if s.has("cab"): return w.site.wall.center(way(s.cab)[0])
	if s.has("mark") and Jobs.marks_left(w.site, w.job): return Vector2(Jobs.marks_left(w.site, w.job)[0][0], Jobs.marks_left(w.site, w.job)[0][1])
	if s.has("dev") and w.site.devs.has(map.get(s.dev, "")): return w.site.devs[map[s.dev]].pos
	return Vector2.INF


## Какой прибор препод открывает крупно на этом шаге.
func _host() -> String:
	var s := step()
	if not s.get("close", false): return ""
	var id := ""
	if s.has("dev"): id = map.get(s.dev, "")
	elif s.has("host"): id = map.get(s.host, "")
	elif s.kind == "cut": id = map.get(s.b.get_slice(".", 0), "")
	elif s.kind in ["tag", "ring"] and cabs.has(s.cab):
		var c: Dictionary = w.site.cabs[cabs[s.cab].id]
		var first: bool = c.get("tag", {}).get("a", "") == "" if s.kind == "tag" else not w.site.tone.begins_with("@%s.a" % c.id)
		return c["a" if first else "b"]
	elif s.kind == "utp" and cabs.has(s.cab): return w.site.cabs[cabs[s.cab].id][end_of(s.cab, s.end)]
	elif s.kind == "wire":
		var a := real(s.a)
		if a.begins_with("@"): return w.site.cabs[a.substr(1).get_slice(".", 0)][a.get_slice(".", 1)]
		id = a.get_slice(".", 0)
	return w.site.host(id) if w.site.devs.has(id) else ""


var _at_host := ""


## Кабель, по которому надо щёлкнуть на этом шаге.
func poke() -> String:
	var s := step()
	return cabs[s.cab].id if s.get("kind", "") in ["tag", "ring"] and cabs.has(s.cab) else ""


## Зачем этот шаг: почему такой кабель, что делает прибор, за что отвечает клемма.
func reason() -> String:
	var s := step()
	match s.get("kind", ""):
		"dev", "niche": return Game.why.dev.get(sim.devs[s.id].t, "")
		"cab": return Game.why.cable.get(sim.cabs[s.cab].item, "")
		"wire":
			var out := []
			for t in [s.a, s.b]:
				if t.begins_with("@"): continue
				var d: Dictionary = sim.devs[t.get_slice(".", 0)]
				var k: String = t.get_slice(".", 1)
				if d.t.begins_with("panel"): out.append("%s: %s." % ["Шина земли" if k.begins_with("PE") else "Шина нуля", Game.why.group["PE" if k.begins_with("PE") else "N"]])
				elif d.t == "jbox": out.append("Коробка: %s." % Game.why.group.j)
				else: out.append("%s, клемма %s: %s." % [Parts.item(d.item).n, k, Game.why.term.get(k, "")])
			return " ".join(out) if out else "Жилы одного назначения соединяют между собой, чтобы ток шёл дальше."
	return Game.why.step.get(s.get("kind", ""), "")


func _show() -> void:
	_t = 0
	link = []
	_path = []
	Kit.clear(_ghost)
	_ball = null
	var s := step()
	if s.is_empty(): return
	var host := _host()
	_at_host = host
	if w.focus_host != "" and w.focus_host != host: w.unfocus()
	if host and w.focus_host != host: w.focus(host)
	var p := _place()
	var yellow := Color("#ffd23a")
	match s.kind:
		"hole":
			var r := TorusMesh.new()
			r.inner_radius = .036
			r.outer_radius = .046
			Kit.add(_ghost, r, Kit.mat(yellow, "", 0, 0, 2.0), Vector3(p.x, p.y, .012)).rotation.x = PI / 2
		"dev":
			var v := DeviceView.new()
			_ghost.add_child(v)
			v.setup(sim.devs[s.id], sim)
			v.position += Vector3(p.x - sim.devs[s.id].pos.x, p.y - sim.devs[s.id].pos.y, 0)
			_frame(p, sim.size_of(sim.devs[s.id]), .06, yellow)
		"niche": _frame(p, sim.size_of(sim.devs[s.id]), .02, yellow)
		"groove", "cab":
			var c: Dictionary = sim.cabs[s.cab]
			_path = way(s.cab).map(func(q): return Vector3(sim.wall.center(q).x, sim.wall.center(q).y, .02))
			for k in range(0, _path.size(), 3): Kit.ball(_ghost, .009, _path[k], yellow, "", 0, Vector3.ONE, 1.5)
			_ball = Kit.ball(_ghost, .03, _path[0], Color("#ff9a3a"), "", .003, Vector3.ONE, 2.5)
			if s.kind == "cab":
				for h in [c.a, c.b]:
					if map.has(h): _frame(w.site.devs[w.site.host(map[h])].pos, w.site.size_of(w.site.devs[w.site.host(map[h])]), .07, yellow)
		"wire": link = [real(s.a), free_term(real(s.b))]
		"utp":
			var c: Dictionary = cabs.get(s.cab, {})
			if c: link = ["@%s.%s.0" % [c.id, end_of(s.cab, s.end)], free_port(real(s.b))]
		"cut", "press", "rem", "on", "off", "card":
			var id: String = map.get(s.get("dev", s.get("b", "").get_slice(".", 0)), "")
			if w.site.devs.has(id): _frame(w.site.devs[id].pos, w.site.size_of(w.site.devs[id]), .07, yellow)
		"marks": if p != Vector2.INF: _frame(p, Vector2(.16, .16), .03, yellow)
		"plaster":
			for c in w.site.wall.touched():
				if (c.x + c.y) % 6 == 0 and w.site.wall.at(c) > .004:
					var q := w.site.wall.center(c)
					Kit.ball(_ghost, .009, Vector3(q.x, q.y, .015), yellow, "", 0, Vector3.ONE, 1.5)
	if host == "":
		for id in assign:                              # что уже стоит, того второй раз не надо
			var q: Dictionary = w.site.devs[assign[id]]
			if q.parent == "": _frame(q.pos, w.site.size_of(q), .065, Color("#3ddc84"))
	if host == "" and p != Vector2.INF and not get_tree().paused: _walk(p)
	if _teach and is_instance_valid(_teach):
		var x: float = p.x if p != Vector2.INF else 1.5
		_teach._free()
		_teach.fixed = true
		_teach.go(Vector2(w.position.x + x + (.95 if x < 2.2 else -.95), 1.0))
		_teach.say(s.text.get_slice(":", 0) if s.text.length() > 70 else s.text, 3)


## Подвести студента к месту и повернуть голову туда, где показывают.
func _walk(p: Vector2) -> void:
	var pl := w.level.player
	if not pl: return
	pl.frozen = true
	var to := Vector3(w.position.x + p.x, pl.position.y, 1.45)
	var yaw := wrapf(-pl.yaw, -PI, PI) + pl.yaw
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(pl, "position", to, .7)
	t.tween_property(pl, "yaw", yaw, .7)
	t.tween_property(pl, "pitch", atan2(p.y - 1.62, 1.45), .7)
	t.chain().tween_callback(func(): if w.focus_host == "" and not w.level.get_parent().stack: pl.frozen = false)


func _frame(p: Vector2, s: Vector2, z: float, c: Color) -> void:
	for k in [-1, 1]:
		Kit.box(_ghost, Vector3(s.x + .05, .008, .008), Vector3(p.x, p.y + k * (s.y / 2 + .02), z), c, "", 0, 1, 2.0)
		Kit.box(_ghost, Vector3(.008, s.y + .05, .008), Vector3(p.x + k * (s.x / 2 + .02), p.y, z), c, "", 0, 1, 2.0)


func _process(dt: float) -> void:
	_t += dt
	_ghost.visible = _t < SHOW or fmod(_t, 1.0) < .7
	if _ball and _path: _ball.position = _path[int(at() * (_path.size() - 1))]
	if step().get("kind", "") == "det" and w.tool == "t_det" and w.aim != Vector2.INF: _det += dt
	_tick -= dt
	if _tick < 0:
		_tick = .3
		_sync()


## Для карточки на экране.
func card() -> Dictionary:
	return {"title": "%s показывает, шаг %d из %d" % [Game.people[_who()].name, i + 1, steps.size()], "text": step().get("text", ""), "why": reason(), "more": ("Зелёная рамка: это уже стоит, не трогай.\n" if assign and w.focus_host == "" else "") + "T: показать ещё раз   Y: дальше сам"}
