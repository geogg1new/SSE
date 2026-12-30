class_name FocusUI
extends Control
## Крупный план: мышь, клеммы, жилы. Рисует подписи поверх 3D и переводит клики в действия WorkSite.

const NAMES := {"IN": "вход", "OUT": "выход", "L": "фаза L", "N": "ноль N", "PE": "земля PE", "OL": "выход L", "ON": "выход N", "O1": "выход 1", "O2": "выход 2", "L1": "фаза 1", "L2": "фаза 2",
	"+": "плюс", "-": "минус", "12V": "+12 В", "GND": "GND", "LOCK": "замок +", "COM": "замок - (COM)", "EXIT": "кнопка", "EG": "кнопка GND", "DS": "геркон", "UP": "порт связи", "P": "порт RJ-45", "WAN": "WAN, к провайдеру", "LAN": "LAN"}
var work: WorkSite
var pts := []
var sel := {}                # выбранный первый конец
var hov := {}
var hov_w := {}              # провод, на который навели не у конца, а посередине
var tag := ""                # метка в руке
var said := ""               # что сказала прозвонка
var lamps := []              # LAN-тестер: куда пришла каждая жила
var _row: Control            # куда складывать кнопки: пусто, значит столбиком
var mode := "wire"           # wire, tag, ring, probe, dmm, off (снимать приборы), put (ставить на рейку)
var put_i := 0
var jumper := "puv_l"
var press_t := -1.0          # затяжка винта
var press_to := {}
var dmm := []
var side: VBoxContainer
var buttons := {}
var readout: Label
var why_l: Label             # за что отвечает: под кнопками, чтобы они не прыгали
var crimp: Control
var cursor := Vector2.ZERO    # где мышь, по событиям
var _t := 0.0
var _lever := ""             # рубильник или выключатель этого крупного плана


func open(w: WorkSite) -> void:
	work = w
	cursor = get_viewport().get_mouse_position()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_PASS
	var p := UI.panel(Color(UI.INK, .93), UI.LINE, 16)
	p.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	p.offset_left = -300
	p.mouse_filter = MOUSE_FILTER_STOP
	add_child(p)
	side = VBoxContainer.new()
	side.add_theme_constant_override("separation", 7)
	p.add_child(side)
	var dev: Dictionary = w.site.devs[w.focus_host]
	side.add_child(UI.label(w.title(w.focus_host), 24, UI.WHITE, true))
	readout = UI.label("", 16, UI.MUTED)
	readout.custom_minimum_size.y = 92
	side.add_child(readout)
	_btn("wire", "Подключать руками", func(): set_mode("wire"))
	_btn("probe", "Указатель напряжения", func(): set_mode("probe"))
	if work.can("t_dmm"): _btn("dmm", "Мультиметр: два щупа", func(): set_mode("dmm"))
	_row = _line()
	_btn("tag", "Подписать", func(): set_mode("tag"))
	if work.can("t_dmm") or work.can("t_lan"): _btn("ring", "Прозвонить", func(): set_mode("ring"))
	_row = null
	_btn("off", "Снять прибор или кабель  (X)", func(): set_mode("off"))
	if dev.t.begins_with("panel"):
		if _rail(): _btn("put", "Поставить на рейку", func(): set_mode("put"))
		side.add_child(UI.label("Перемычка", 15, UI.MUTED))
		_row = _line()
		for j in [["puv_l", "1 Фаза", "кор"], ["puv_n", "2 Ноль", "син"], ["puv_pe", "3 Земля", "ж/з"]]:
			_btn(j[0], j[1], func(): _jump(j[0]))
		_row = null
	_lever = w.lever(w.focus_host)
	if _lever:
		for i in (2 if w.site.devs[_lever].t == "sw2" else 1): _btn("lever%d" % (i + 1), "", func(): w.press(_lever, i + 1))
	if dev.t == "feed":
		_btn("sign", "Плакат «Не включать»", w.hang_sign)
	if dev.t == "reader": _btn("card", "Приложить карту", func(): w.press(w.focus_host))
	if dev.t == "pc":
		_btn("net", "Адрес, шлюз и ping", func():
			var n := NetUI.new()
			n.work = w
			n.id = w.focus_host
			_main().open(n))
	for e in w.site.ends_at(w.focus_host):
		if w.site.cabs[e.cab].broken and not buttons.has("swap"): _btn("swap", "Заменить перебитый кабель  (R)", _replace)
	if w.site.leds(dev):
		_btn("boot", "Выключить, 10 секунд, включить", func(): w.reboot(w.focus_host))
	if dev.t == "router":
		_btn("reset", "Сбросить до заводских", func(): w.factory(w.focus_host))
	_btn("exit", "Отойти  (Esc)", func(): w.unfocus())
	why_l = UI.label("", 15, Color("#a9ecc6"))
	side.add_child(why_l)
	side.add_child(UI.label("ЛКМ: жила, потом клемма (держи до щелчка). ПКМ: отключить. R: заменить перебитый. X: снять.", 14, UI.MUTED))
	set_mode("wire")
	_jump("puv_l")


func _main() -> Main:
	return work.level.get_parent()


func _line() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	side.add_child(h)
	return h


func _btn(k: String, t: String, f: Callable) -> void:
	var b := UI.button(t, f, false, 17)
	b.custom_minimum_size.y = 38
	b.focus_mode = FOCUS_NONE
	buttons[k] = b
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	(_row if _row else side).add_child(b)


func set_mode(m: String) -> void:
	mode = m
	sel = {}
	dmm = []
	press_t = -1
	said = ""
	lamps = []
	if m == "tag": tag = work.site.next_tag()
	for k in ["wire", "tag", "ring", "probe", "dmm", "off", "put"]:
		if buttons.has(k): UI.paint(buttons[k], UI.BLUE if k == m else UI.NAVY, UI.WHITE if k == m else UI.LINE)


## Модули, которые можно поставить на рейку прямо сейчас.
func _rail() -> Array:
	return work.choices("mount").filter(func(i): return Parts.T[Parts.item(i).t].mount == "rail")


## Точка стены под курсором, на глубине модулей.
func _wall_at() -> Vector2:
	var cam := work.level.player.cam
	var o := work.to_local(cam.project_ray_origin(cursor))
	var d := work.global_basis.inverse() * cam.project_ray_normal(cursor)
	var z: float = work.views[work.focus_host]._face() + .04
	var p := o + d * ((z - o.z) / d.z)
	return Vector2(p.x, p.y)


## Снять прибор под курсором, а если мышь на жиле, то вынуть её кабель. Сгоревшее в сумку не возвращается.
func _take_off() -> void:
	if hov and hov.has("cab"):
		work.pull(hov.cab)
		return
	if hov_w and work.site.cabs[hov_w.cab].broken:
		work.pull(hov_w.cab)
		return
	var id := _dev_under()
	if id == "": return
	var host := work.focus_host
	if id == host and not work.site.child_of(id) and work.site.devs[id].t != "feed" and not work.site.devs[id].t.begins_with("panel"):
		work.unfocus()
		work.remove(id)
		return
	var burnt: bool = work.site.devs[id].burnt
	var n := work.title(id)
	work.remove(id)
	if not work.site.devs.has(id): Game.toast.emit(n + (": снят и отправлен в мусор" if burnt else ": снят"), "good")


func _put() -> void:
	var c := _rail()
	if c.is_empty():
		Game.toast.emit("На рейку поставить нечего", "bad")
		return
	var e := work.place(c[posmod(put_i, c.size())], _wall_at())
	if e:
		Game.toast.emit(e, "bad")
		Sfx.play("bad", -8)
	else: set_mode("wire")


func _jump(j: String) -> void:
	jumper = j
	for k in ["puv_l", "puv_n", "puv_pe"]:
		if buttons.has(k):
			var c: Color = {"puv_l": Color("#7a4020"), "puv_n": Color("#2456d8"), "puv_pe": Color("#5d7a1e")}[k]
			UI.paint(buttons[k], c if k == j else c.darkened(.55), UI.WHITE if k == j else UI.LINE)


func scr(p: Vector3) -> Vector2:
	return work.level.player.cam.unproject_position(work.to_global(p))


func name_of(p: Dictionary) -> String:
	if p.kind in ["core", "plug"]:
		var c: Dictionary = work.site.cabs[p.cab]
		var other: String = c["b" if p.end == "a" else "a"]
		var t: String = c.get("tag", {}).get(p.end, "")
		var head: String = ("Жила «%s»" % p.color if p.kind == "core" else "Витая пара") + (", метка " + t if t else "")
		if unknown(p.cab): return head + ": чужой кабель, куда идёт, не подписано"
		return head + ", к: " + (work.title(other) if work.site.devs.has(other) else "никуда, прибор снят")
	var t: String = p.id.get_slice(".", 1)
	var d: Dictionary = work.site.devs[p.dev]
	var n: String = NAMES.get(t, t)
	if d.t.begins_with("panel"): n = "шина ноль" if t.begins_with("N") else "шина земля"
	if d.t == "jbox": n = "клемма " + t[0]
	return Parts.item(d.item).n + ": " + n


## Кабель проложили до нас: пока не прозвонил и не подписал, его второй конец это догадка.
func unknown(cab: String) -> bool:
	var c: Dictionary = work.site.cabs[cab]
	return work._pre_cabs.has(cab) and not c.broken and not c.get("tested", false) and not work.site.tagged(cab) and work.can("t_dmm")


## За что отвечает клемма или кабель под мышью. Это устройство прибора, а не ответ на задание.
func role(p: Dictionary) -> String:
	if p.has("cab"): return Game.why.cable.get(work.site.cabs[p.cab].item, "")
	var t: String = p.id.get_slice(".", 1)
	var d: Dictionary = work.site.devs[p.dev]
	if d.t.begins_with("panel"): return Game.why.group["PE" if t.begins_with("PE") else "N"]
	if d.t == "jbox": return Game.why.group.j
	if p.kind == "port" and Game.why.port.has(d.t) and t not in ["UP", "WAN"]: return Game.why.port[d.t]
	return Game.why.term.get(t, "")


func _process(dt: float) -> void:
	_t += dt
	if work.focus_host == "": return
	pts = work.points()
	if crimp: return
	var m := cursor
	hov = {}
	var best := 19.0
	for p in pts:
		var q := scr(p.pos)
		if q.distance_to(m) < best:
			best = q.distance_to(m)
			hov = p
	hov_w = {} if hov or sel or mode != "wire" else _wire_under(m)
	if press_t >= 0:
		press_t += dt
		if press_t > .5: _finish(true)
	_read()
	queue_redraw()


func _read() -> void:
	var s := work.site
	if buttons.has("swap"): buttons.swap.visible = s.ends_at(work.focus_host).any(func(e): return s.cabs[e.cab].broken)
	var t := ""
	if _lever and s.devs.has(_lever):
		var ld: Dictionary = s.devs[_lever]
		for i in 2:
			if not buttons.has("lever%d" % (i + 1)): continue
			var on := work.is_on(ld, i + 1)
			buttons["lever%d" % (i + 1)].text = "%s%s (сейчас %s)" % ["Выключить" if on else "Включить", (" левую" if i == 0 else " правую") if ld.t == "sw2" else "", "вкл" if on else "выкл"]
	if mode == "tag":
		t = "Метка в руке: %s. Колесо: другая.\nЩёлкни по концу кабеля. На втором конце нужна такая же." % tag
		if hov.has("cab"): t = name_of(hov) + "\nЛКМ: " + ("снять метку " if s.cabs[hov.cab].get("tag", {}).get(hov.end, "") == tag else "наклеить ") + tag
	elif mode == "ring":
		t = said if said else ("Генератор висит на другом конце. Щёлкай по жилам: где запищит, та и есть." if s.tone else "Обесточь линию. Щёлкни по жиле: повесишь генератор. Потом слушай на втором конце.\nВитую пару проверит LAN-тестер.")
		if hov.has("cab") and not said: t = name_of(hov)
	elif mode == "probe":
		t = "Коснись клеммы. Сначала проверь указатель на живом вводе."
		if hov and hov.kind in ["term", "core"]:
			var v := absf(s.volt(hov.id))
			t = "%s\n%s" % [name_of(hov), "ГОРИТ: есть напряжение" if v > 50 else "Темно: напряжения нет"]
	elif mode == "dmm":
		t = "Поставь два щупа." if dmm.size() < 2 else _measure()
		if dmm.size() == 1: t = "Первый щуп: " + name_of(dmm[0])
	elif mode == "off":
		var u := _dev_under()
		t = "Вынуть кабель: " + name_of(hov) if hov and hov.has("cab") else ("Снять: " + work.title(u) if u else "Наведи на прибор или жилу и щёлкни. Провода сначала отключи.")
	elif mode == "put":
		var c := _rail()
		t = "На рейку поставить нечего." if c.is_empty() else "%s\nЩёлкни по свободному месту на рейке.\nКолесо: другой модуль." % Parts.item(c[posmod(put_i, c.size())]).n
	else:
		t = name_of(hov) if hov else ("Выбран: " + name_of(sel) + "\nТеперь клемма." if sel else "Выбери жилу или клемму.")
		var u := "" if hov or sel else _dev_under()
		if u and u != work.focus_host:
			var ud: Dictionary = s.devs[u]
			t = "%s: %s\nКлик: рычаг.  X: снять" % [work.title(u), "сгорел" if ud.burnt else ("включён" if ud.on else "выключен")]
		var led := s.leds(s.devs[work.focus_host])
		if led and not hov: t += "\n%s%s" % [led, "\nНа наклейке: " + Net.ROUTER if s.devs[work.focus_host].t == "router" else ""]
		var pw := s.power_text(s.devs[work.focus_host])
		if pw and not hov: t += "\n" + pw
		if hov and s.conn_of(hov.id): t += "\nПодключено" + ("" if s.conn_of(hov.id).tight else ", но СЛАБО")
	readout.text = t
	var under := work.focus_host if hov or _dev_under() == "" else _dev_under()
	var y: String = role(hov) if hov else str(Game.why.dev.get(s.devs[s.child_of(under) if s.devs[under].t in ["box68", "cbox"] and s.child_of(under) else under].t, ""))
	why_l.text = "Зачем: " + y if y else ""


## Провод под мышью: ближе 8 точек экрана к любому его месту.
func _wire_under(m: Vector2) -> Dictionary:
	for w in work.wire_paths:
		var a := Vector2.INF
		for q in w.pts:
			var b := scr(q)
			if a != Vector2.INF and Geometry2D.get_closest_point_to_segment(m, a, b).distance_to(m) < 8:
				for p in pts:
					if p.id == w.id and p.has("cab"): return p
			a = b
	return {}


func _replace() -> void:
	var p := hov if hov.has("cab") else hov_w
	if p: return work.replace(p.cab)
	for e in work.site.ends_at(work.focus_host):
		if work.site.cabs[e.cab].broken: return work.replace(e.cab)
	Game.toast.emit("Перебитых кабелей сюда не приходит", "")


## Что можно сделать с тем, на что навели.
func _what(p: Dictionary) -> String:
	if not p.has("cab"):
		if sel: return "ЛКМ: держи, пока винт не затянется"
		return "ПКМ: отключить провод" if p.kind == "term" and work.site.conn_of(p.id) else "ЛКМ: выбрать"
	if work.site.cabs[p.cab].broken: return "ПЕРЕБИТ.  R: заменить кабель   X: только вынуть"
	if p.kind == "plug": return "ПКМ: отрезать штекер" if work.site.cabs[p.cab].ends[p.end] else "ЛКМ: взять, потом порт"
	if work.site.conn_of(p.id): return "ПКМ: отключить"
	return "ЛКМ: взять, потом клемма   X: вынуть кабель"


func _measure() -> String:
	var s := work.site
	var v := absf(s.volt(dmm[0].id) - s.volt(dmm[1].id))
	if v > .5: return "%.1f В между щупами" % v
	return "0 В. Прозвонка: %s" % ("ПИЩИТ, цепь есть" if s.circ.same(dmm[0].id, dmm[1].id) else "молчит, соединения нет")


func _input(e: InputEvent) -> void:
	if e is InputEventMouse: cursor = e.position


func _unhandled_input(e: InputEvent) -> void:
	if crimp or not visible or work.focus_host == "" or _main().stack: return
	if e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_1: _jump("puv_l")
			KEY_2: _jump("puv_n")
			KEY_3: _jump("puv_pe")
			KEY_X: _take_off()
			KEY_R: _replace()
			KEY_T:
				if work.demo: work.demo.again()
			KEY_Y:
				if work.demo: work.demo.stop()
			KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				work.unfocus()
	if not e is InputEventMouseButton: return
	if mode == "put" and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: put_i += 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
	if mode == "tag" and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		tag = "К%d" % clampi(int(tag.trim_prefix("К")) + (1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1), 1, 40)
	if e.button_index == MOUSE_BUTTON_LEFT and e.pressed: click()
	elif e.button_index == MOUSE_BUTTON_LEFT and press_t >= 0: _finish(press_t > .32)
	elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
		if sel: sel = {}
		elif hov and hov.kind in ["plug", "port"]: _unplug(hov)
		elif hov: work.unwire(hov.id)
		elif hov_w: work.unwire(hov_w.id)


func click() -> void:
	if mode == "off": return _take_off()
	if mode == "put": return _put()
	if mode == "tag":
		if hov.has("cab"):
			work.tag(hov.cab, hov.end, tag)
			tag = work.site.next_tag()
		return
	if mode == "ring":
		if hov.has("cab"):
			var r := work.ring(hov.cab, hov.id)
			said = r.say
			lamps = r.get("lan", [])
		return
	if mode == "probe":
		if hov:
			work.site.checked[hov.id] = true
			Sfx.play("beep" if absf(work.site.volt(hov.id)) > 50 else "click", -6)
		return
	if mode == "dmm":
		if hov and hov.kind in ["term", "core"]:
			if dmm.size() == 2: dmm = []
			dmm.append(hov)
			work.site.checked[hov.id] = true
			Sfx.play("click")
		return
	if not hov:
		sel = {}
		var d := _dev_under()
		if d: work.press(d)
		return
	if sel and sel.id != hov.id:
		if sel.kind in ["plug", "port"] or hov.kind in ["plug", "port"]:
			var pl := sel if sel.kind == "plug" else hov
			var po := sel if sel.kind == "port" else hov
			sel = {}
			if pl.kind == "plug" and po.kind == "port": _crimp(pl, po)
			else: Game.toast.emit("Витую пару вставляют в порт", "bad")
			return
		press_to = hov
		press_t = 0
		return
	sel = {} if sel else hov
	Sfx.play("click", -10)


func _finish(tight: bool) -> void:
	press_t = -1
	var a := sel
	var b := press_to
	sel = {}
	if not a or not b: return
	var e := work.wire(a.id, b.id, tight, jumper)
	if e: Game.toast.emit(e, "bad")
	elif not tight: Game.toast.emit("Винт не дотянут. Держи дольше", "bad")


func _dev_under() -> String:
	var m := cursor
	var best := ""
	var area := 1e9
	for d in work.site.devs.values():
		if work.site.host(d.id) != work.focus_host or not work.views.has(d.id): continue
		var s := work.site.size_of(d) / 2
		var a := scr(work.views[d.id].position + Vector3(-s.x, s.y, .03))
		var b := scr(work.views[d.id].position + Vector3(s.x, -s.y, .03))
		var r := Rect2(a, b - a).abs()
		if r.has_point(m) and r.get_area() < area:
			best = d.id
			area = r.get_area()
	return best


func _unplug(p: Dictionary) -> void:
	for c in work.site.cabs.values():
		for e in ["a", "b"]:
			if c.ends[e] and ((p.kind == "plug" and p.cab == c.id and p.end == e) or (p.kind == "port" and c.ends[e].port == p.id)):
				work.site.remember_plug(c.id, e)
				c.ends[e] = {}
				Sfx.play("click")
				work.after_change()
				return


func _crimp(pl: Dictionary, po: Dictionary) -> void:
	if work.site.cabs[pl.cab].ends[pl.end]:
		Game.toast.emit("Этот конец уже обжат. ПКМ: отрезать", "bad")
		return
	var rj: bool = work.site.devs[po.dev].t == "rj"
	if not rj and work.stock("plug45") <= 0:
		Game.toast.emit("Нет коннекторов RJ-45", "bad")
		return
	crimp = CrimpUI.new()
	crimp.show_order = work.demo != null
	add_child(crimp)
	crimp.open(rj)
	crimp.done.connect(func(order: Array):
		crimp.queue_free()
		crimp = null
		if order.is_empty(): return
		if not rj: work.spend("plug45", .1)
		var e := work.site.plug_utp(pl.cab, pl.end, po.id, order)
		if e: Game.toast.emit(e, "bad")
		else:
			Sfx.play("crimp")
		work.after_change())


func _draw() -> void:
	if work.focus_host == "" or crimp: return
	var f := UI.heading_font(700)
	var u := _dev_under() if mode == "off" or (mode == "wire" and not hov and not sel) else ""
	if u and u != work.focus_host:
		var hs := work.site.size_of(work.site.devs[u]) / 2
		var fz: float = work.views[u]._face() + .012
		var pa := scr(work.views[u].position + Vector3(-hs.x, hs.y, fz))
		var pb := scr(work.views[u].position + Vector3(hs.x, -hs.y, fz))
		draw_rect(Rect2(pa, pb - pa).grow(3), UI.BAD if mode == "off" else Color("#ffd23a"), false, 3)
	for p in pts:
		var q := scr(p.pos)
		var on := not work.site.conn_of(p.id).is_empty()
		var c := UI.GOOD if on else Color(1, 1, 1, .75)
		if p.kind == "core" and not on: c = Parts.color(p.color).lightened(.2)
		draw_arc(q, 9, 0, TAU, 20, Color(UI.INK, .8), 4, true)
		draw_arc(q, 9, 0, TAU, 20, c, 2, true)
		if p.kind in ["term", "port"]:
			var t: String = p.id.get_slice(".", 1)
			var d: Dictionary = work.site.devs[p.dev]
			if not d.t.begins_with("panel") and d.t != "jbox":
				var up: bool = p.pos.y > work.views[p.dev].position.y or d.t in Parts.NET
				_text(f, q + Vector2(0, -14 if up else 24), t, 13, UI.WHITE)
	if sel:
		var a := scr(sel.pos)
		var m := scr(hov.pos) if hov else cursor
		var c := Parts.color(sel.color) if sel.kind == "core" else (Color("#9a5428") if jumper == "puv_l" else (UI.BLUE if jumper == "puv_n" else Color("#c9d93a")))
		var l := PackedVector2Array()
		for i in 13: l.append(a.bezier_interpolate(a + Vector2(0, 40), m + Vector2(0, 40), m, i / 12.0))
		draw_polyline(l, UI.INK, 9, true)
		draw_polyline(l, c, 5, true)
		draw_arc(a, 13, 0, TAU, 24, Color("#ffd23a"), 3, true)
	if hov:
		var q := scr(hov.pos)
		draw_arc(q, 13, 0, TAU, 24, UI.WHITE, 3, true)
		_tag(f, q + Vector2(18, -46), name_of(hov), _what(hov) if mode == "wire" else "")
		if press_t >= 0: draw_arc(q, 20, -PI / 2, -PI / 2 + TAU * minf(press_t / .5, 1), 32, UI.GOOD if press_t > .32 else Color("#ffd23a"), 6, true)
		if mode == "probe" and hov.kind in ["term", "core"]:
			draw_circle(q + Vector2(0, 26), 8, Color("#ff5a3a") if absf(work.site.volt(hov.id)) > 50 else Color("#22304a"))
	if lamps: _lan(f)
	if mode == "put": _slot()
	if hov_w:
		for w in work.wire_paths:
			if w.id == hov_w.id: draw_polyline(PackedVector2Array(w.pts.map(func(q): return scr(q))), Color(1, 1, 1, .8), 4, true)
		_tag(f, cursor + Vector2(18, -46), name_of(hov_w), _what(hov_w))
	if mode in ["wire", "tag", "ring"]: _marks(f)
	for i in dmm.size():
		draw_circle(scr(dmm[i].pos), 7, UI.BAD if i == 0 else Color("#222"))


## Куда встанет модуль: место на рейке видно до щелчка.
func _slot() -> void:
	var c := _rail()
	if c.is_empty(): return
	var it: String = c[posmod(put_i, c.size())]
	var q := work.site.fit(it, _wall_at())
	var s := Parts.size(Parts.item(it).t) / 2
	var z: float = work.views[work.focus_host]._face() + .04
	var r := Rect2(scr(Vector3(q.pos.x - s.x, q.pos.y + s.y, z)), Vector2.ZERO).expand(scr(Vector3(q.pos.x + s.x, q.pos.y - s.y, z)))
	var col := Color("#4dff9a") if q.ok else UI.BAD
	draw_rect(r, Color(col, .3))
	draw_rect(r, col, false, 3)


## LAN-тестер: слева огоньки ближнего конца, справа дальнего. Зажигаются по очереди.
func _lan(f: Font) -> void:
	var o := Vector2(30, size.y / 2 - 150)
	draw_style_box(UI.style(Color("#1b2338"), Color("#ffd23a"), 3, 12, 0), Rect2(o, Vector2(210, 310)))
	draw_string(f, o + Vector2(20, 32), "LAN-ТЕСТЕР", 0, -1, 20, Color("#ffd23a"))
	var now := int(_t * 2.5) % 8
	for i in 8:
		var y := o.y + 62 + i * 30
		draw_string(f, Vector2(o.x + 20, y + 6), str(i + 1), 0, -1, 18, UI.WHITE)
		draw_circle(Vector2(o.x + 60, y), 9, Color("#5dff8a") if i == now else Color("#1d4a34"))
		var to: int = lamps[i]
		var fy := o.y + 62 + maxi(to, 0) * 30
		if i == now and to >= 0: draw_line(Vector2(o.x + 72, y), Vector2(o.x + 138, fy), Color("#5dff8a") if to == i else UI.BAD, 3, true)
	for i in 8:
		var y := o.y + 62 + i * 30
		draw_circle(Vector2(o.x + 150, y), 9, (Color("#5dff8a") if lamps[now] == now else UI.BAD) if lamps[now] == i else Color("#1d4a34"))
		draw_string(f, Vector2(o.x + 172, y + 6), str(i + 1), 0, -1, 18, UI.WHITE)


func _text(f: Font, p: Vector2, t: String, s: int, c: Color) -> void:
	var w := f.get_string_size(t, 0, -1, s).x
	draw_string_outline(f, p - Vector2(w / 2, 0), t, 0, -1, s, 6, UI.INK)
	draw_string(f, p - Vector2(w / 2, 0), t, 0, -1, s, c)


## Куда подключать, показывает только препод (помощь, минус 50%). Где жилы были раньше, игрок помнит сам.
func _marks(f: Font) -> void:
	if work.demo and work.demo.poke():
		var only := work.demo.poke()
		for q in pts:
			if q.get("cab", "") == only: draw_arc(scr(q.pos), 15 + 4 * sin(_t * 5), 0, TAU, 24, Color("#ffd23a"), 4, true)
	if work.demo and work.demo.link:
		var beat := .5 + .5 * sin(_t * 5)
		var ends := []
		for id in work.demo.link:
			for q in pts:
				if q.id == id: ends.append(q)
		if ends.size() < 2: return
		var a := scr(ends[0].pos)
		var b := scr(ends[1].pos)
		var k := work.demo.at()
		var c := Parts.color(ends[0].color) if ends[0].kind == "core" else UI.BLUE
		var l := PackedVector2Array()
		for i in 17: l.append(a.bezier_interpolate(a + Vector2(0, 50), b + Vector2(0, 50), b, i / 16.0 * k))
		draw_polyline(l, UI.INK, 11, true)
		draw_polyline(l, c.lightened(beat * .4), 7, true)
		for q in [a, b]: draw_arc(q, 15 + beat * 4, 0, TAU, 24, Color("#ffd23a"), 4, true)
		_text(f, a + Vector2(0, 34), "1", 22, Color("#ffd23a"))
		_text(f, b + Vector2(0, -20), "2", 22, Color("#ffd23a"))
		var h := l[-1]                                      # рука препода
		draw_circle(h, 11, UI.INK)
		draw_circle(h, 8, Color("#ffcf9a"))


func _tag(f: Font, p: Vector2, t: String, more := "") -> void:
	var w := maxf(f.get_string_size(t, 0, -1, 16).x, f.get_string_size(more, 0, -1, 15).x)
	p.x = minf(p.x, size.x - 320 - w)
	var r := Rect2(p - Vector2(8, 18), Vector2(w + 16, 26 if more == "" else 46))
	draw_style_box(UI.style(UI.INK, UI.BLUE, 2, 6, 0), r)
	draw_string(f, p, t, 0, -1, 16, UI.WHITE)
	if more: draw_string(f, p + Vector2(0, 20), more, 0, -1, 15, Color("#ffd23a"))
