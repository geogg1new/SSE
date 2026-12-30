class_name Robot
## Собирает схему по короткому списку команд. Нужен в трёх местах:
## подготовить стену к заданию, показать решение в чит-панели и прогнать автотесты.
##   dev id item x y        поставить прибор (отверстие и ниша вырезаются сами)
##   mod id item panel slot  поставить модуль на рейку
##   cab id item a b [duct]  проложить кабель (штроба вырезается и заделывается)
##   end cab a|b T1 T2 -     подключить жилы по порядку, "-" пропустить
##   utp cab a|b port [перепутать]
##   con T1 T2 [провод]      перемычка
##   set id поле значение    состояние: on, burnt, akb, hdd
##   ip id адрес маска шлюз  настройки компьютера
##   tag cab метка           подписать кабель с двух концов
##   ring cab                прозвонить или проверить LAN-тестером
##   card id                 приложить карту к считывателю
##   break cab               перебить кабель


static func run(s: Site, ops: Array) -> String:
	for op in ops:
		var err := step(s, op)
		if err != "":
			return op + ": " + err
	s.solve()
	return ""


static func step(s: Site, op: String) -> String:
	var a := op.split(" ", false)
	match a[0]:
		"dev":
			var it := Parts.item(a[2])
			var p := Vector2(float(a[3]), float(a[4]))
			var mount: String = Parts.T[it.t].mount
			if mount == "hole":
				drill(s, p)
			elif mount == "box":
				drill(s, p)
				if not s.devs.values().any(func(d): return d.t == "box68" and d.pos.distance_to(p) < .02):
					s.add("box68", p, a[1] + "x")
			elif mount == "niche" and it.a.embed == 1:
				p = s.wall.center(s.wall.cell(p)) - Vector2(.0125, .0125)
				for c in s.wall.rect_cells(p, Parts.size(it.t)):
					s.wall.set_depth(c, WallGrid.NICHE)
			var f := s.fit(a[2], p)
			if not f.ok:
				return f.why
			s.add(a[2], f.pos, a[1], f.parent)
		"mod":
			var d := Parts.item(a[2])
			var slot := int(a[4])
			s.add(a[2], s.slot_pos(s.devs[a[3]], slot, Parts.T[d.t].w), a[1], a[3], slot)
		"cab":
			var mode := "duct" if a.size() > 5 and a[5] == "duct" else "groove"
			if mode == "groove":
				groove(s, s.devs[s.host(a[3])].pos, s.devs[s.host(a[4])].pos)
			var r := s.lay(a[2], a[3], a[4], mode, a[1])
			if not r.ok:
				return r.why
			plaster(s)
		"end":
			for i in a.size() - 3:
				if a[i + 3] != "-":
					var e := s.connect_wire("@%s.%s.%d" % [a[1], a[2], i], a[i + 3])
					if e != "":
						return e
		"utp":
			var order := [0, 1, 2, 3, 4, 5, 6, 7]
			if a.size() > 4:
				order = [0, 1, 3, 2, 4, 5, 6, 7]
			return s.plug_utp(a[1], a[2], a[3], order)
		"con":
			return s.connect_wire(a[1], a[2], true, a[3] if a.size() > 3 else "puv_l")
		"set":
			var v: bool = a[3] == "1"
			if a[2] in ["on", "burnt"]:
				s.devs[a[1]][a[2]] = v
			else:
				s.devs[a[1]].st[a[2]] = v
		"ip":
			s.devs[a[1]].st.merge({"ip": a[2], "mask": a[3], "gw": a[4]}, true)
		"tag":
			s.cabs[a[1]].tag = {"a": a[2], "b": a[2]}
		"ring":
			s.cabs[a[1]].tested = true
		"card":
			s.solve()
			var r := s.swipe(a[1], 600)
			for c in s.devs.values():
				if c.t == "ctrl":
					c.st.erase("open")
					c.st.erase("hold")
			if r.dead: return r.say
		"break":
			s.cabs[a[1]].broken = true
		"cut":
			s.disconnect_wire(a[1])
		"swap":
			var c := s.conn_of(a[1])
			var d := s.conn_of(a[2])
			var x: String = c.b
			c.b = d.b
			d.b = x
		"unplug":
			s.cabs[a[1]].ends[a[2]] = {}
		"rem":
			return s.remove(a[1])
		"off":
			s.cut_cable(a[1])
		_:
			return "неизвестная команда"
	return ""


static func drill(s: Site, p: Vector2) -> void:
	if not s.wall.holes.any(func(h): return h.distance_to(p) < .02):
		s.wall.holes.append(p)
	for c in s.wall.circle_cells(p, .034):
		s.wall.set_depth(c, WallGrid.HOLE)


static func groove(s: Site, a: Vector2, b: Vector2) -> void:
	for c in s.elbow(a, b):
		if s.wall.at(c) < WallGrid.GROOVE:
			s.wall.set_depth(c, WallGrid.GROOVE)


## Заделать всё, что не занято приборами.
static func plaster(s: Site) -> void:
	var allow := {}
	for d in s.devs.values():
		if d.parent == "":
			for c in s.footprint(d):
				allow[c] = true
	for i in s.wall.depth.size():
		var c := Vector2i(i % s.wall.nx, i / s.wall.nx)
		if s.wall.depth[i] > 0 and not allow.has(c):
			s.wall.set_depth(c, 0)
			s.wall.flag[i] = 1
