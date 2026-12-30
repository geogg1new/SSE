class_name Site
## Рабочее место: стена, приборы, кабели, соединения. Чистая логика без картинки:
## её же использует автотест, который собирает все задания без единого экрана.

signal happened(code: String, text: String, critical: bool)

## Опорные цены ошибок в баллах.
const PENALTY := {"shock": 30, "cut_live": 30, "cut_dead": 20, "live_work": 10, "main_trip": 10, "burnt": 12, "short": 10,
	"diag": 6, "ragged": 6, "no_goggles": 5, "no_vac": 4, "loose": 3, "pe_color": 6, "bearing": 10, "no_sign": 5, "no_check": 5, "dmm": 6, "hint": 5, "reset": 12, "waste": 6, "wreck": 12, "ruin": 20}
const DC := {"lamp12": ["+", "-"], "strip12": ["+", "-"], "ctrl": ["12V", "GND"], "reader": ["12V", "GND"], "lockm": ["+", "-"], "locke": ["+", "-"], "turn": ["12V", "GND"]}
const SWITCHES := ["sw1", "sw2", "swpass"]

var wall := WallGrid.new()
const CORD := 1.6            # докуда достаёт шнур прибора с вилкой, м
var memo := []               # снятые кабели: куда были подключены их жилы
var devs := {}               # id -> {id, item, t, pos, on, burnt, parent, slot, st}
var past := {}               # клетки штроб, из которых кабель уже вынули: это не «лишние дыры»
var cabs := {}               # id -> {id, item, a, b, path, mode, len, broken, ends}
var conns := []              # [{a, b, tight, wire}]: концы "прибор.КЛЕММА" или "@кабель.a.0"
var log := []                # [{code, text, crit}]
var door := {}               # {x, w}: слева от двери снаружи, справа внутри
var checked := {}            # какие клеммы проверили указателем
var chalk := []              # мел: [{k: "line"|"box"|"x", ...}], стирается, на приёмку не влияет
var level := Vector2.INF     # лазерный уровень, оставленный на стене
var tone := ""               # на какой жиле висит генератор прозвонки
var out := -1.0              # правее этой отметки улица, -1: улицы нет
var zone := 2                # какую дверь держит этот контроллер: номер из Cards.ZONE
var swiped := {}             # какие карты уже прикладывали: карта -> пустило или нет
var hosts := {}               # адреса, которые уже заняты в этой сети: адрес -> кто
var circ := Circuit.new()
var _n := 0


# --- Приборы ---

func new_id(prefix: String) -> String:
	_n += 1
	while devs.has(prefix + str(_n)) or cabs.has(prefix + str(_n)):
		_n += 1
	return prefix + str(_n)


func add(item: String, pos: Vector2, id := "", parent := "", slot := 0) -> Dictionary:
	var it := Parts.item(item)
	if id == "":
		id = new_id("d")
	var d := {"id": id, "item": item, "t": it.t, "pos": pos, "on": it.t not in ["breaker1", "breaker2", "rcd", "dif", "vrel"] and it.t not in SWITCHES,
		"burnt": false, "parent": parent, "slot": slot, "st": {}}
	devs[id] = d
	adopt(d)
	return d


## Концы кабелей, которые остались торчать после снятого прибора, достаются новому на том же месте.
func adopt(d: Dictionary) -> void:
	if d.parent != "": return
	var r := Rect2(d.pos - size_of(d) / 2, size_of(d)).grow(.15)
	for l in loose_ends():
		var c: Dictionary = cabs[l.cab]
		if c["b" if l.end == "a" else "a"] != d.id and r.has_point(l.pos): c[l.end] = d.id
	for m in memo:                                     # кабель вынули раньше, чем сменили прибор
		for e in ["a", "b"]:
			if not devs.has(m[e]) and m.was.keys().any(func(k): return k[0] == e and r.has_point(m.was[k].pos)): m[e] = d.id


## Концы кабелей без прибора: [{cab, end, pos}].
func loose_ends() -> Array:
	var out := []
	for c in cabs.values():
		for e in ["a", "b"]:
			if not devs.has(c[e]): out.append({"cab": c.id, "end": e, "pos": wall.center(c.path[0 if e == "a" else -1])})
	return out


func size_of(d: Dictionary) -> Vector2:
	return Parts.size(d.t)


func footprint(d: Dictionary) -> Array:
	if d.parent != "":
		return footprint(devs[d.parent])
	if d.t == "box68":
		return wall.circle_cells(d.pos, .045)
	return wall.rect_cells(d.pos, size_of(d) if Parts.T[d.t].mount != "ceil" else Vector2(size_of(d).x, .08))


## Где прибор можно поставить. Возвращает {ok, why, pos, parent, slot}.
func fit(item: String, p: Vector2) -> Dictionary:
	var it := Parts.item(item)
	var t: String = it.t
	var mount: String = Parts.T[t].mount
	var s := Parts.size(t)
	var bad := func(why: String) -> Dictionary: return {"ok": false, "why": why, "pos": p, "parent": "", "slot": 0}
	match mount:
		"hole":
			for hl in wall.holes:
				if hl.distance_to(p) < .07:
					for d in devs.values():
						if d.t == "box68" and d.pos.distance_to(hl) < .02:
							return bad.call("Тут подрозетник уже стоит")
					return {"ok": true, "why": "", "pos": hl, "parent": "", "slot": 0}
			return bad.call("Нужно отверстие коронкой 68")
		"box":
			for d in devs.values():
				if d.t == "box68" and d.pos.distance_to(p) < .08:
					if child_of(d.id) != "":
						return bad.call("Подрозетник занят")
					return {"ok": true, "why": "", "pos": d.pos, "parent": d.id, "slot": 0}
			return bad.call("Нужен подрозетник")
		"rail":
			for d in devs.values():
				if d.t.begins_with("panel") and Rect2(d.pos - size_of(d) / 2, size_of(d)).grow(.02).has_point(p):
					var slot := slot_at(d, p, Parts.T[t].w)
					if slot < 0:
						return bad.call("На рейке тут занято")
					return {"ok": true, "why": "", "pos": slot_pos(d, slot, Parts.T[t].w), "parent": d.id, "slot": slot}
			return bad.call("Это ставят на рейку в щиток")
		"ceil":
			if p.y < wall.h - .35:
				return bad.call("Светильник вешают под потолок")
			p = Vector2(clampf(p.x, s.x / 2, wall.w - s.x / 2), wall.h - .03)
	if t == "cam":                                     # камера садится на свою монтажную коробку
		for d in devs.values():
			if d.t == "cbox" and d.pos.distance_to(p) < .1:
				if child_of(d.id) != "": return bad.call("На коробке уже висит камера")
				return {"ok": true, "why": "", "pos": d.pos, "parent": d.id, "slot": 0}
	p = Vector2(clampf(p.x, s.x / 2, wall.w - s.x / 2), clampf(p.y, s.y / 2, wall.h - s.y / 2 if mount != "ceil" else wall.h))
	if mount != "ceil":
		p = wall.center(wall.cell(p)) - Vector2(.0125, .0125)
	if door and absf(p.x - door.x) < door.w / 2 + s.x / 2 and p.y < 2.05 + s.y / 2 and t not in ["lockm", "reed"]:
		return bad.call("Тут дверь")
	for d in devs.values():
		if d.parent == "" and Rect2(d.pos - size_of(d) / 2, size_of(d)).grow(-.004).intersects(Rect2(p - s / 2, s)):
			return bad.call("Мешает: " + Parts.item(d.item).n)
	if mount == "niche":
		var cells := wall.rect_cells(p, s)
		var deep := 0
		for c in cells:
			if wall.at(c) >= .09:
				deep += 1
		if it.a.embed == 1 and deep < cells.size() * .97:
			return bad.call("Ниша готова на %d%%. Нужно %d х %d см, глубина 10 см" % [int(100.0 * deep / cells.size()), roundi(s.x * 100), roundi(s.y * 100)])
	return {"ok": true, "why": "", "pos": p, "parent": "", "slot": 0}


func child_of(id: String) -> String:
	for d in devs.values():
		if d.parent == id:
			return d.id
	return ""


func slot_pos(panel: Dictionary, slot: int, width: int) -> Vector2:
	var rows: int = Parts.T[panel.t].rows
	var y: float = .055 if rows == 1 else (.11 if slot < 12 else -.05)
	return panel.pos + Vector2((slot % 12 - 6 + width / 2.0) * Parts.MOD, y)


func slot_at(panel: Dictionary, p: Vector2, width: int) -> int:
	var rows: int = Parts.T[panel.t].rows
	var busy := {}
	for d in devs.values():
		if d.parent == panel.id:
			for i in Parts.T[d.t].w:
				busy[d.slot + i] = true
	var row := 0 if rows == 1 or p.y > panel.pos.y + .03 else 1
	var want := clampi(roundi((p.x - panel.pos.x) / Parts.MOD + 6 - width / 2.0), 0, 12 - width)
	for off in 12:
		for s in [want - off, want + off]:
			if s < 0 or s + width > 12:
				continue
			var free := true
			for i in width:
				free = free and not busy.has(row * 12 + s + i)
			if free:
				return row * 12 + s
	return -1


## Снять прибор. Нельзя, пока к нему подключены провода.
func remove(id: String) -> String:
	var e := held(id)
	if e == "": devs.erase(id)
	return e


## Что мешает снять прибор: провода, кабель или то, что стоит внутри. Пусто: ничего.
func held(id: String) -> String:
	for c in conns:
		if c.a.begins_with(id + ".") or c.b.begins_with(id + "."):
			return "Сначала отключи провода"
	for c in cabs.values():
		if c.ends.a.get("port", "").begins_with(id + ".") or c.ends.b.get("port", "").begins_with(id + "."):
			return "Сначала вынь штекер: ПКМ по нему"
	if child_of(id) != "":
		return "Внутри ещё что-то стоит"
	return ""


# --- Кабели ---

func lay(item: String, a: String, b: String, mode := "groove", id := "") -> Dictionary:
	var host_a := host(a)
	var host_b := host(b)
	if host_a == host_b:
		return {"ok": false, "why": "Начало и конец в одном месте"}
	var path := []
	if mode == "groove":
		path = wall.route(footprint(devs[host_a]), footprint(devs[host_b]))
		if path.is_empty():
			return {"ok": false, "why": "Штроба не доходит: вырежи путь целиком или заделанное вскрой"}
	else:
		path = elbow(devs[host_a].pos, devs[host_b].pos)
	if id == "":
		id = new_id("c")
	var c := {"id": id, "item": item, "a": host_a, "b": host_b, "path": path, "mode": mode, "len": path.size() * WallGrid.CELL + .3,
		"broken": false, "ends": {"a": {}, "b": {}}}
	cabs[id] = c
	for m in memo:                                     # такой же конец-начало уже был: новый кабель помнит места старого
		if m.item == item and ((m.a == host_a and m.b == host_b) or (m.a == host_b and m.b == host_a)):
			c.was = {}
			for k in m.was: c.was[k if m.a == host_a else ("b" if k[0] == "a" else "a") + k.substr(1)] = m.was[k]
			memo.erase(m)
			break
	return {"ok": true, "why": "", "cab": c}


# --- Память о старых местах жил ---

## Запомнить, куда подключён этот конец, пока его не отключили. Ключ: "a.0" для жилы, "a" для штекера.
func remember(end: String) -> void:
	for c in conns:
		if c.a != end and c.b != end: continue
		for q in [[c.a, c.b], [c.b, c.a]]:
			if not q[0].begins_with("@"): continue
			var a: PackedStringArray = q[0].substr(1).split(".")
			if not cabs.has(a[0]): continue
			var to: String = q[1]
			var d: Dictionary = {} if to.begins_with("@") else devs[to.get_slice(".", 0)]
			if not cabs[a[0]].has("was"): cabs[a[0]].was = {}
			cabs[a[0]].was["%s.%s" % [a[1], a[2]]] = {"to": to, "pos": d.pos if d else Vector2.ZERO}


func remember_plug(cab: String, end: String) -> void:
	var p: String = cabs[cab].ends[end].get("port", "")
	if p == "": return
	if not cabs[cab].has("was"): cabs[cab].was = {}
	cabs[cab].was[end] = {"to": p, "pos": devs[p.get_slice(".", 0)].pos}


## Клемма, где жила сидела раньше. Прибор сменили: та же клемма у нового на том же месте. Пусто: нечего показать.
func was_at(cab: String, key: String) -> String:
	var c: Dictionary = cabs[cab]
	if not c.get("was", {}).has(key): return ""
	if key.length() == 1:
		if c.ends[key]: return ""
	elif conn_of("@%s.%s" % [cab, key]): return ""
	var w: Dictionary = c.was[key]
	var to: String = w.to
	if to.begins_with("@"): return to if cabs.has(to.substr(1).get_slice(".", 0)) and not conn_of(to) else ""
	if devs.has(to.get_slice(".", 0)): return to
	var t := to.get_slice(".", 1)
	var best := ""
	var near := 1e9
	for d in devs.values():
		if host(d.id) == c[key[0]] and Parts.terms(d.t).has(t) and w.pos.distance_to(d.pos) < near:
			near = w.pos.distance_to(d.pos)
			best = d.id + "." + t
	return best


## Прибор, к которому физически приходит кабель: механизм живёт в подрозетнике, автомат в щитке.
func host(id: String) -> String:
	return devs[id].parent if devs[id].parent != "" else id


func elbow(a: Vector2, b: Vector2) -> Array:
	var ca := wall.cell(a)
	var cb := wall.cell(b)
	ca = ca.clamp(Vector2i.ZERO, Vector2i(wall.nx - 1, wall.ny - 1))
	cb = cb.clamp(Vector2i.ZERO, Vector2i(wall.nx - 1, wall.ny - 1))
	var mid := Vector2i(ca.x, cb.y) if ca.y < cb.y else Vector2i(cb.x, ca.y)
	var out := wall.line_cells(ca, mid)
	out.append_array(wall.line_cells(mid, cb).slice(1))
	return out


## Кабель замурован: по дороге есть заштукатуренные клетки. Под самими приборами не считается.
func buried(id: String) -> bool:
	var c: Dictionary = cabs[id]
	if c.mode != "groove": return false
	var skip := {}
	for h in [c.a, c.b]:
		if devs.has(h):
			for q in footprint(devs[h]): skip[q] = true
	return c.path.any(func(q): return not skip.has(q) and wall.at(q) == 0)


## Жилы и штекеры этого кабеля, которые ещё куда-то подключены.
func wired(id: String) -> Array:
	var out := []
	for e in ["a", "b"]:
		if cabs[id].ends[e]: out.append("@%s.%s.0" % [id, e])
		for i in Parts.item(cabs[id].item).cores.size():
			var k := "@%s.%s.%d" % [id, e, i]
			if conn_of(k) and not k in out: out.append(k)
	return out


## Кабель вынули совсем. Его штроба остаётся, но испорченной стеной не считается.
func pull(id: String) -> void:
	for k in wired(id): remember(k)
	for e in ["a", "b"]: remember_plug(id, e)
	if cabs[id].get("was", {}): memo.append({"item": cabs[id].item, "a": cabs[id].a, "b": cabs[id].b, "was": cabs[id].was})
	if cabs[id].mode == "groove":
		for c in cabs[id].path:
			for x in range(-2, 3):
				for y in range(-2, 3): past[c + Vector2i(x, y)] = true
	cut_cable(id)


func cut_cable(id: String) -> void:
	conns = conns.filter(func(c): return not c.a.begins_with("@" + id + ".") and not c.b.begins_with("@" + id + "."))
	cabs.erase(id)


## Концы кабелей, пришедших в этот прибор: [{cab, end}].
func ends_at(dev_id: String) -> Array:
	var h := host(dev_id)
	var out := []
	for c in cabs.values():
		for e in ["a", "b"]:
			if c[e] == h:
				out.append({"cab": c.id, "end": e})
	return out


# --- Соединения ---

func connect_wire(a: String, b: String, tight := true, wire := "") -> String:
	if a == b:
		return "Это одна и та же клемма"
	for c in conns:
		if (c.a == a and c.b == b) or (c.a == b and c.b == a):
			return "Уже соединено"
	for e in [a, b]:
		var n := 0
		for c in conns:
			if c.a == e or c.b == e:
				n += 1
		if e.begins_with("@") and n >= 1:
			return "Эта жила уже занята"
		if n >= (1 if is_single(e) else 2):
			return "В клемму больше не влезет"
	conns.append({"a": a, "b": b, "tight": tight, "wire": wire})
	return ""


func is_single(e: String) -> bool:
	if e.begins_with("@"):
		return true
	var d: Dictionary = devs[e.get_slice(".", 0)]
	return d.t == "jbox" or d.t.begins_with("panel")


func disconnect_wire(end: String) -> bool:
	for i in range(conns.size() - 1, -1, -1):
		if conns[i].a == end or conns[i].b == end:
			conns.remove_at(i)
			return true
	return false


func conn_of(end: String) -> Dictionary:
	for c in conns:
		if c.a == end or c.b == end:
			return c
	return {}


## Витая пара: порядок из 8 жил в разъёме. order[контакт] = номер жилы.
func plug_utp(cab: String, end: String, port: String, order: Array) -> String:
	for c in cabs.values():
		for e in ["a", "b"]:
			if c.ends[e].get("port", "") == port:
				return "Порт занят"
	cabs[cab].ends[end] = {"port": port, "order": order}
	cabs[cab].erase("tested")
	return ""


func good_link(c: Dictionary) -> bool:
	return not c.broken and c.ends.a and c.ends.b and c.ends.a.order == c.ends.b.order and split_ok(c.ends.a.order)


## Пары не должны быть разорваны: контакты 1-2, 3-6, 4-5, 7-8 это жилы одной пары.
static func split_ok(order: Array) -> bool:
	if order.size() != 8:
		return false
	var pair := {0: 0, 1: 0, 2: 1, 5: 1, 3: 2, 4: 2, 6: 3, 7: 3}
	for p in [[0, 1], [2, 5], [3, 4], [6, 7]]:
		if pair[int(order[p[0]])] != pair[int(order[p[1]])]:
			return false
	return true


# --- Маркировка и прозвонка ---

## Кабель подписан: одна и та же метка с двух концов, и больше ни у кого такой нет.
func tagged(id: String) -> bool:
	var t: Dictionary = cabs[id].get("tag", {})
	if t.get("a", "") == "" or t.get("a", "") != t.get("b", ""): return false
	return not cabs.values().any(func(c): return c.id != id and t.a in c.get("tag", {}).values())


## Какую метку клеить следующей: сначала ту, что ждёт пару, потом новую.
func next_tag() -> String:
	var n := {}
	for c in cabs.values():
		for t in c.get("tag", {}).values(): n[t] = n.get(t, 0) + 1
	for t in n:
		if n[t] == 1: return t
	for i in range(1, 100):
		if not n.has("К%d" % i): return "К%d" % i
	return "К1"


## Прозвонка силового или слаботочного кабеля. Первый щелчок вешает генератор, второй слушает.
## Возвращает {say, ok, beep}: ok значит, что кабель проверен от конца до конца.
func ring(core: String) -> Dictionary:
	var a: PackedStringArray = core.substr(1).split(".")
	if absf(volt(core)) > 5: return {"say": "Жила под напряжением. Прозвонка работает только там, где тока нет", "ok": false, "hot": true}
	var t: PackedStringArray = tone.substr(1).split(".") if tone else PackedStringArray()
	if not t or not cabs.has(t[0]) or cabs[t[0]][t[1]] == cabs[a[0]][a[1]]:
		tone = core
		return {"say": "Генератор висит на этой жиле. Иди ко второму концу и слушай щупом", "ok": false, "set": true}
	if circ.same(tone, core):
		var same: bool = t[0] == a[0]
		if same: cabs[a[0]].tested = true
		tone = ""
		return {"say": "ПИЩИТ. Это тот самый кабель, жила цела" if same else "Пищит, но это другой кабель: они где-то соединены", "ok": same, "beep": true}
	if t[0] == a[0] and t[2] == a[2]:
		return {"say": "ТИШИНА. Кабель тот, жила та, а сигнала нет: внутри обрыв", "ok": false, "cut": true}
	return {"say": "Тишина. Это другая жила или другой кабель", "ok": false}


## LAN-тестер: какая жила ближнего конца пришла на какой контакт дальнего. Пусто: второй конец не обжат.
func lan(cab: String) -> Array:
	var c: Dictionary = cabs[cab]
	if not c.ends.a or not c.ends.b: return []
	var out_ := []
	for i in 8: out_.append(-1 if c.broken else c.ends.b.order.find(c.ends.a.order[i]))
	c.tested = good_link(c)
	return out_


# --- Расчёт ---

## Считает цепь, выбивает защиту и жжёт то, что должно сгореть.
## tests: дополнительные нагрузки [[клемма, клемма, омы]]. dry: только посчитать, ничего не менять насовсем.
func solve(tests := [], dry := false) -> Array:
	var tripped := []
	var saved := {}
	for d in devs.values():
		saved[d.id] = [d.on, d.burnt]
	for step in 14:
		_build(tests)
		circ.solve()
		var again := false
		for d in devs.values():          # блоки питания включаются после расчёта сети
			if d.t in ["psu12", "psudin", "ppsu"] and not d.burnt:
				var ac := absf(volt(d.id + ".L") - volt(d.id + ".N")) > 180
				var run: bool = ac or (d.t == "ppsu" and d.st.get("akb", false))
				if d.st.get("run", false) != run:
					d.st.run = run
					again = true
		if again and step < 10:
			continue
		for d in devs.values():
			if d.t == "ctrl":
				var p: bool = dc(d) > 10
				if d.st.get("live", false) != p:
					d.st.live = p
					again = true
		if again and step < 10:
			continue
		var hit := _protect()
		if hit.is_empty():
			break
		tripped.append_array(hit)
	for d in devs.values():              # пропало питание: перезагрузилось и отвисло
		if d.st.get("hung", false) and not has_power(d): d.st.hung = false
	if dry:
		for id in saved:
			devs[id].on = saved[id][0]
			devs[id].burnt = saved[id][1]
	return tripped


func _build(tests: Array) -> void:
	circ = Circuit.new()
	for c in conns:
		circ.join(c.a, c.b)
	for c in cabs.values():
		var cores: Array = Parts.item(c.item).cores
		if not c.broken:
			for i in cores.size():
				circ.join("@%s.a.%d" % [c.id, i], "@%s.b.%d" % [c.id, i])
	for d in devs.values():
		var p: String = d.id + "."
		if d.burnt:
			continue
		var a: Dictionary = Parts.item(d.item).get("a", {})
		match d.t:
			"feed":
				if d.on:
					circ.source("#L", 230)
					circ.source("#N", 0)
					circ.branch("#L", p + "L", .05, p + "main")
					circ.branch(p + "N", "#N", .01, p + "n")
				circ.source("#G", 0)
				circ.branch(p + "PE", "#G", .01, p + "g")
			"bat12":
				circ.source(p + "#", 12)
				circ.source(p + "-", 0)
				circ.branch(p + "#", p + "+", .1, p + "main")
			"breaker1":
				if d.on: circ.branch(p + "IN", p + "OUT", .01, p + "l")
			"breaker2", "rcd", "dif", "meter":
				if d.on:
					circ.branch(p + "L", p + "OL", .01, p + "l")
					circ.branch(p + "N", p + "ON", .01, p + "n")
			"vrel":
				if d.on: circ.branch(p + "L", p + "OL", .01, p + "l")
			"sw1":
				if d.on: circ.branch(p + "IN", p + "OUT", .01, p + "l")
			"sw2":
				if d.st.get("k1", d.on): circ.branch(p + "IN", p + "O1", .01, p + "1")
				if d.st.get("k2", d.on): circ.branch(p + "IN", p + "O2", .01, p + "2")
			"swpass":
				circ.branch(p + "IN", p + ("O1" if d.on else "O2"), .01, p + "l")
			"jbox":
				for g in "ABCD":
					for i in [2, 3, 4]:
						circ.join(p + g + "1", p + g + str(i))
			"panel12", "panel24":
				for i in range(2, 9):
					circ.join(p + "N1", p + "N%d" % i)
					circ.join(p + "PE1", p + "PE%d" % i)
			"lampw", "lampc":
				circ.branch(p + "L", p + "N", 52900.0 / a.W, p + "load")
			"chand":
				circ.branch(p + "L1", p + "N", 52900.0 / a.W, p + "load1")
				circ.branch(p + "L2", p + "N", 52900.0 / a.W, p + "load2")
			"psu12", "psudin", "ppsu":
				circ.branch(p + "L", p + "N", 900, p + "ac")
				if d.st.get("run", false):
					circ.source(p + "#", 12.2)
					circ.source(p + "-", 0)
					circ.branch(p + "#", p + "+", .08, p + "dc")
			"lamp12", "strip12", "reader", "lockm", "locke":
				var t: Array = DC[d.t]
				circ.branch(p + t[0], p + t[1], 144.0 / a.W, p + "load")
			"turn":
				circ.branch(p + "12V", p + "GND", 144.0 / a.W, p + "load")
				circ.branch(p + "+", p + "-", 36, p + "bar")
			"ctrl":
				circ.branch(p + "12V", p + "GND", 48, p + "load")
				circ.branch(p + "COM", p + "GND", .01, p + "com")
				if d.st.get("live", false) and lock_powered(d) and not d.st.get("hung", false):
					circ.branch(p + "12V", p + "LOCK", .01, p + "relay")
			"emerg", "firem":
				if not d.st.get("trip", false): circ.branch(p + "1", p + "2", .01, p + "nc")
			"exitb":
				if d.st.get("press", false): circ.branch(p + "1", p + "2", .01, p + "no")
	for i in tests.size():
		circ.branch(tests[i][0], tests[i][1], tests[i][2], "test%d" % i)


## Приложили карту к считывателю. Контроллер смотрит в базу и решает: {dead, ok, open, say}.
## Открытую дверь та же разрешённая карта закрывает сразу, а карта охраны держит её открытой до следующего раза.
func swipe(card: String, minute: int) -> Dictionary:
	for c in devs.values():
		if c.t != "ctrl": continue
		for r in devs.values():
			if r.t != "reader" or dc(r) < 10 or dc(c) < 10 or c.st.get("hung", false): continue
			if not circ.same(c.id + ".D0", r.id + ".D0") or not circ.same(c.id + ".D1", r.id + ".D1"): continue
			var q := Cards.check(card, zone, minute)
			var n: String = Cards.LIST[card].n
			swiped[card] = q.ok
			if not q.ok: return {"dead": false, "ok": false, "open": c.st.get("open", false), "say": "«%s»: отказ, %s" % [n, q.why]}
			if c.st.get("open", false) and (not c.st.get("hold", false) or q.hold):
				c.st.open = false
				c.st.hold = false
				return {"dead": false, "ok": true, "open": false, "say": "«%s»: закрыто" % n}
			c.st.hold = c.st.get("hold", false) or q.hold
			c.st.open = true
			return {"dead": false, "ok": true, "open": true, "say": "«%s»: открыто%s" % [n, ", пока карту не приложат снова" if c.st.hold else " на 4 секунды"]}
	return {"dead": true, "ok": false, "open": false, "say": "Считыватель молчит: нет питания или линии до контроллера"}


## Держит ли контроллер напряжение на замке. НО-замок заперт под током, НЗ наоборот.
func lock_powered(ctrl: Dictionary) -> bool:
	var open: bool = ctrl.st.get("open", false)
	for d in devs.values():
		if d.t == "locke":
			return open
	return not open


func _protect() -> Array:
	var out := []
	for d in devs.values():              # 230 В на 12-вольтовом приборе: он сгорит раньше, чем моргнёт автомат
		if DC.has(d.t) and not d.burnt and absf(dc(d)) > 16:
			d.burnt = true
			out.append({"id": d.id, "why": "burnt", "i": 0})
	if out:
		return out
	for d in devs.values():
		if d.burnt:
			continue
		var p: String = d.id + "."
		var a: Dictionary = Parts.item(d.item).get("a", {})
		if d.t in ["breaker1", "breaker2", "dif", "rcd"] and d.on:
			var l := absf(circ.amps.get(p + "l", 0.0))
			var diff := absf(absf(circ.amps.get(p + "l", 0.0)) - absf(circ.amps.get(p + "n", 0.0)))
			if d.t in ["rcd", "dif"] and diff > a.leak * .001 * .9:
				d.on = false
				out.append({"id": d.id, "why": "leak", "i": diff})
			elif d.t != "rcd" and l > a.In * 1.13:
				d.on = false
				out.append({"id": d.id, "why": "short" if l > a.In * 5 else "over", "i": l})
	if out:
		var fast := out.filter(func(o): return o.why == "short")   # при коротком первым рвёт самый мелкий автомат
		if fast.size() > 1:
			fast.sort_custom(func(x, y): return Parts.item(devs[x.id].item).a.In < Parts.item(devs[y.id].item).a.In)
			for o in fast.slice(1):
				devs[o.id].on = true
				out.erase(o)
		return out
	for d in devs.values():
		var p: String = d.id + "."
		if d.t == "feed" and d.on and absf(circ.amps.get(p + "main", 0.0)) > 70:
			d.on = false
			out.append({"id": d.id, "why": "main", "i": absf(circ.amps.get(p + "main", 0.0))})
		elif d.t == "bat12" and not d.burnt and absf(circ.amps.get(p + "main", 0.0)) > 30:
			d.burnt = true
			out.append({"id": d.id, "why": "burnt", "i": 99})
		elif d.t in ["psu12", "psudin", "ppsu"] and not d.burnt:
			var a: Dictionary = Parts.item(d.item).a
			if absf(circ.amps.get(p + "dc", 0.0)) > a.Io * 1.3 or absf(volt(p + "+") - volt(p + "-")) > 40:
				d.burnt = true
				d.st.run = false
				out.append({"id": d.id, "why": "burnt", "i": 0})
	return out


func volt(n: String) -> float:
	return circ.volt(n)


func dc(d: Dictionary) -> float:
	var t: Array = DC[d.t]
	return volt(d.id + "." + t[0]) - volt(d.id + "." + t[1])


func lit(d: Dictionary) -> float:
	if d.burnt:
		return 0.0
	var p: String = d.id + "."
	match d.t:
		"lampw", "lampc":
			return clampf(absf(volt(p + "L") - volt(p + "N")) / 230.0, 0, 1)
		"chand":
			return (clampf(absf(volt(p + "L1") - volt(p + "N")) / 230.0, 0, 1) + clampf(absf(volt(p + "L2") - volt(p + "N")) / 230.0, 0, 1)) / 2
		"lamp12", "strip12":
			return clampf(absf(dc(d)) / 12.0, 0, 1) if d.t == "lamp12" or dc(d) > 0 else 0.0
	return 0.0


# --- Сеть ---

func socket_live(d: Dictionary) -> bool:
	return not d.burnt and absf(volt(d.id + ".L") - volt(d.id + ".N")) > 200


## Устройства с вилкой работают, если рядом (до 1.6 м) есть живая розетка.
func powered(d: Dictionary) -> bool:
	if d.burnt:
		return false
	if d.t == "cam":
		var l := link(d.id + ".P")
		return l != "" and devs[l.get_slice(".", 0)].t == "swpoe" and not l.ends_with(".UP") and powered(devs[l.get_slice(".", 0)]) and not link_cable(d.id + ".P").get("bad", false)
	if not Parts.T[d.t].get("plug", false):
		return true
	var p := plug_of(d)
	return p != "" and socket_live(devs[p])


## В какую розетку воткнута вилка прибора: ближайшая живая, а если живых нет, то ближайшая. Пусто: шнур не достаёт.
func plug_of(d: Dictionary) -> String:
	var best := ""
	var rank := 1e9
	if Parts.T[d.t].get("plug", false):
		for s in devs.values():
			if s.t not in ["socket", "dinsock"]: continue
			var r: float = s.pos.distance_to(d.pos)
			if r >= CORD: continue
			if not socket_live(s): r += CORD
			if r < rank:
				rank = r
				best = s.id
	return best


## Откуда прибор берёт питание, словами.
func power_text(d: Dictionary) -> String:
	if d.t == "cam":
		var l := link(d.id + ".P")
		if l == "": return "Питания нет: витая пара не дошла до коммутатора PoE"
		var up: Dictionary = devs[l.get_slice(".", 0)]
		if up.t != "swpoe": return "Питания нет: на том конце не PoE"
		if l.ends_with(".UP"): return "Питания нет: порт UP его не даёт, нужен P1-P4"
		if not powered(up): return "Питания нет: сам коммутатор обесточен"
		return "Питание: PoE по витой паре" if powered(d) else "Питания нет: кабель не тянет PoE"
	if not Parts.T[d.t].get("plug", false): return ""
	var p := plug_of(d)
	if p == "": return "Вилка болтается: шнур 1,5 м до розетки не достал"
	return "Питание: вилка в розетке" if socket_live(devs[p]) else "Вилка в розетке, но розетка без тока"


## Включено ли само устройство: у контроллера питание 12 В, у остальных вилка.
func has_power(d: Dictionary) -> bool:
	return dc(d) > 10 if d.t == "ctrl" else powered(d)


## Лампочки на корпусе: то, что видит глаз.
func leds(d: Dictionary) -> String:
	if d.t not in ["router", "swpoe", "swit", "ctrl"]: return ""
	if not has_power(d): return "Лампочки не горят"
	return "Лампочки горят, но не мигают" if d.st.get("hung", false) else "Лампочки горят и мигают"


func link_cable(port: String) -> Dictionary:
	for c in cabs.values():
		for e in ["a", "b"]:
			if c.ends[e].get("port", "") == port:
				return Parts.item(c.item)
	return {}


## Порт на другом конце исправного кабеля или "".
func link(port: String) -> String:
	for c in cabs.values():
		for e in ["a", "b"]:
			if c.ends[e].get("port", "") == port and good_link(c):
				return c.ends["b" if e == "a" else "a"].port
	return ""


## Есть ли путь от прибора до типа target через включённые коммутаторы и роутер.
func reaches(from: String, target: String) -> bool:
	var seen := {from: true}
	var queue := [from]
	while queue:
		var id: String = queue.pop_front()
		var d: Dictionary = devs[id]
		if d.t == target and id != from:
			return powered(d)
		if id != from and (d.t not in ["swpoe", "swit", "router"] or not powered(d) or d.st.get("hung", false) and d.t != "router"):
			continue
		for t in Parts.terms(d.t):
			var l := link(id + "." + t)
			if l == "":
				continue
			var other := l.get_slice(".", 0)
			if devs[other].t == "ont" and d.t == "router" and t != "WAN":
				continue             # провайдер включён в LAN: интернета не будет
			if devs[other].t == "ont" and d.t != "router":
				continue
			if not seen.has(other):
				seen[other] = true
				queue.append(other)
	return false


# --- Журнал ошибок ---

func note(code: String, text: String, critical := false) -> void:
	for l in log:
		if l.code == code and l.text == text:
			return
	log.append({"code": code, "text": text, "crit": critical})
	happened.emit(code, text, critical)


## Клетки, вырезанные без дела: рядом нет ни прибора, ни кабеля. before это то, что было до работы.
func waste(before := {}) -> int:
	var t := wall.touched()
	for c in before: t.erase(c)
	for c in past: t.erase(c)
	if t.is_empty(): return 0
	for d in devs.values():
		if d.parent == "":
			for c in wall.rect_cells(d.pos, size_of(d) + Vector2(.16, .16)): t.erase(c)
	for cb in cabs.values():
		if cb.mode != "groove": continue
		for c in cb.path:
			for x in range(-2, 3):
				for y in range(-2, 3): t.erase(c + Vector2i(x, y))
	return t.size()


func penalty() -> int:
	var s := 0
	for l in log:
		s += PENALTY.get(l.code, 5)
	return s


func to_dict() -> Dictionary:
	return {"wall": wall.to_dict(), "devs": devs, "cabs": cabs, "conns": conns, "log": log, "door": door, "n": _n, "hosts": hosts, "past": past, "memo": memo, "chalk": chalk, "level": level, "tone": tone, "out": out, "zone": zone, "swiped": swiped}


static func from_dict(d: Dictionary) -> Site:
	var s := Site.new()
	s.wall = WallGrid.from_dict(d.wall)
	s.devs = d.devs
	s.cabs = d.cabs
	s.conns = d.conns
	s.log = d.log
	s.door = d.door
	s._n = d.n
	s.hosts = d.get("hosts", {})
	s.past = d.get("past", {})
	s.memo = d.get("memo", [])
	s.chalk = d.get("chalk", [])
	s.level = d.get("level", Vector2.INF)
	s.tone = d.get("tone", "")
	s.out = d.get("out", -1.0)
	s.zone = d.get("zone", 2)
	s.swiped = d.get("swiped", {})
	return s
