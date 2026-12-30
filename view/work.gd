class_name WorkSite
extends Node3D
## Рабочая стена в 3D: инструменты, прокладка кабеля, монтаж приборов, работа крупным планом.
## Правила и расчёты живут в core/site.gd, здесь руки, картинка и звук.

signal tool_changed
signal focused(host: String)
signal changed

const TOOLS := [["hand", "Руки"], ["t_det", "Детектор"], ["t_laser", "Лазер"], ["t_chaser", "Штроборез"], ["t_crown", "Коронка 68"], ["t_grind", "Болгарка"],
	["t_hammer", "Лопатка"], ["cable", "Кабель"], ["mount", "Монтаж"], ["t_putty", "Шпатель"], ["chalk", "Мел"]]
const COMMON := ["wago", "puv_l", "puv_n", "puv_pe", "plug45", "mark"]      # лежит на столе в подвале всегда
const REACH := 2.6
const CLOSE_FOV := 40.0        # крупный план снимаем «телевиком»: клеммы не разъезжаются с корпусом

var site: Site
var job: Dictionary
var key := ""
var free := true             # лаборатория: материалы и инструмент казённые
var level: Level
var wall_view: WallView
var views := {}              # id прибора -> DeviceView
var cab_nodes := {}
var tool := "hand"
var item := {"cable": 0, "mount": 0}
var duct := false
var from_dev := ""           # откуда тянем кабель
var gear := false            # очки и респиратор
var vac := false
var focus_host := ""
var dust := 0.0
var aim := Vector2.INF
var hover := ""
var wire_paths := []         # провода вблизи: [{id, pts}], чтобы взять провод за любое место
var fix := ""                # кабель, который сейчас меняют: перебитый или уже новый
var demo: Demo               # препод показывает, студент повторяет
var _cord_box: Node3D        # шнуры с вилками
var _cord_key := ""
var hover_cab := ""          # кабель под прицелом, если прибора там нет
var tip := ""                # подсказка у прицела
var shocks := 0
var last_noise := -99.0
var _laser: Node3D
var chalk: Chalk             # мел и всё, к чему прилипает инструмент
var _marks := []             # [узел, точка]: метка мелом видна, пока на ней ничего не стоит
var _ghost: Node3D
var _ghost_item := ""
var _fit := {}
var _line: MeshInstance3D
var _stroke := {}
var _hold := 0.0
var _noise_t := 0.0
var _puff: CPUParticles3D
var _spark: CPUParticles3D
var _beep := 0.0
var _wires: Node3D
var _door: Node3D
var _open_t := 0.0
var _slow := 0.0
var _pre := {}               # приборы, которые висели на стене до нас
var _pre_cabs := {}          # чужие кабели: куда они идут, студент ещё не знает
var _before := {}            # что было вырезано до нас
var _spare := 0
var _look_t := 0.0
var _angry := 0
var _t := 0.0


func setup(j: Dictionary, k: String, lv: Level, look: Dictionary, is_free: bool, mat := "brick") -> WorkSite:
	job = j
	key = k
	level = lv
	free = is_free
	var was := Jobs.build(j, mat)
	_pre = was.devs
	_pre_cabs = was.cabs
	duct = j.get("surface", false)
	if Game.sites.has(k):
		site = Site.from_dict(Game.sites[k])
		site.out = j.get("out", -1.0)
		_return_issued()
		_mend()
		for d in site.devs.values(): site.adopt(d)
		site.solve()
	else:
		site = Jobs.build(j, mat)
	site.happened.connect(_on_note)
	_before = Jobs.build(j, mat).wall.touched()
	_spare = Jobs.spare(j)
	for l in site.log: _angry = maxi(_angry, ["", "waste", "wreck", "ruin"].find(l.code))
	if site.out > 0:                                   # часть стены смотрит на улицу
		look = look.duplicate()
		look.out = site.out
		Kit.text(self, "ПОМЕЩЕНИЕ", Vector3(site.out - .3, 1.95, .012), .07, UI.GOOD)
		Kit.text(self, "УЛИЦА", Vector3(site.out + .25, 1.95, .012), .07, Color("#ff9a7a"))
	wall_view = WallView.new().setup(site.wall, look)
	add_child(wall_view)
	_wires = Node3D.new()
	add_child(_wires)
	_cord_box = Node3D.new()
	add_child(_cord_box)
	for m in job.get("marks", []):
		_mark(Vector2(m[0], m[1]), m[2])
	if site.door:
		_door = Node3D.new()
		_door.position = Vector3(site.door.x - .46, 0, .02)
		add_child(_door)
		var d := Props.door(_door, Vector3(.46, 0, .02), 0, Color("#2f4c96"), "", "СЕРВЕРНАЯ")
		d.scale = Vector3(.88, .9, 1)
		Kit.text(self, "СНАРУЖИ", Vector3(.4, 1.75, .012), .09, Color("#ff9a7a"))
		Kit.text(self, "ВНУТРИ", Vector3(site.wall.w - 1.9, 1.75, .012), .09, UI.GOOD)
	_laser = Node3D.new()
	add_child(_laser)
	Kit.box(_laser, Vector3(9, .004, .004), Vector3.ZERO, Color("#ff2a1a"), "", 0, 1, 4)
	Kit.box(_laser, Vector3(.004, 6, .004), Vector3.ZERO, Color("#ff2a1a"), "", 0, 1, 4)
	var lt := Kit.text(_laser, "", Vector3(.05, .05, .01), .05, Color("#ff8a7a"))
	lt.name = "t"
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_laser.visible = false
	chalk = Chalk.new()
	add_child(chalk)
	chalk.setup(self)
	_puff = Kit.dust(self, Vector3.ZERO, 46, Color("#b8a89c"), .16)
	_puff.emitting = false
	_spark = Kit.sparks(self)
	_spark.emitting = false
	refresh()
	for c in site.cabs.values():
		if c.get("was", {}) and _left(c.id): fix = c.id
	return self


## Прибор из условия задания, которого на столе нет: снимешь, и обратно поставить нечего.
func issued(id: String) -> bool:
	if not free or not _pre.has(id): return false
	return site.devs[id].item == _pre[id].item and not site.devs[id].item in choices("mount")


## Сохранение, где такой прибор уже сняли: возвращаем на место, иначе задание не пройти.
func _return_issued() -> void:
	if not free: return
	for id in _pre:
		var d: Dictionary = _pre[id]
		if site.devs.has(id) or d.item in choices("mount"): continue
		if d.parent != "" and not site.devs.has(d.parent): continue
		site.devs[id] = d.duplicate(true)


## До версии 1.3.1 второй день молча требовал штробу, и стену сверлили зря. Один раз заделываем её и снимаем замечания.
func _mend() -> void:
	if not job.get("surface", false) or Game.flags.has("mended"): return
	Game.flags["mended"] = true
	var keep := {}
	for d in site.devs.values():
		for c in site.footprint(d): keep[c] = true
	for c in site.wall.touched():
		if keep.has(c): continue
		site.wall.set_depth(c, 0)
		site.wall.flag[site.wall.idx(c)] = 0
	site.log = site.log.filter(func(l): return not l.code in ["waste", "wreck", "ruin"])


func _mark(p: Vector2, t: String) -> void:
	var n := Node3D.new()
	add_child(n)
	_marks.append([n, p])
	for a in [-1, 1]:
		var b := Kit.box(n, Vector3(.12, .008, .002), Vector3(p.x, p.y, .003), Color("#eef3ff"), "", 0, 1, .4)
		b.rotation.z = a * .78
	Kit.text(n, t, Vector3(p.x, p.y + .11 if p.y < 2.5 else p.y - .13, .004), .055, Color("#eef3ff"))


# --- Склад ---

func stock(id: String) -> float:
	if free: return 999.0 if job.get("give", {}).has(id) or id in COMMON or Parts.item(id).get("tool", 0) else 0.0
	return Game.have(id)


func spend(id: String, n: float) -> bool:
	if free: return stock(id) > 0
	if Game.have(id) < n - .001: return false
	Game.give(id, -n)
	return true


func back(id: String, n: float) -> void:
	if not free: Game.give(id, n)


func choices(kind: String) -> Array:
	var out := []
	var src: Array = job.get("give", {}).keys() if free else Game.inv.keys()
	for id in Parts.order:
		if id in src:
			var it := Parts.item(id)
			if (kind == "cable" and it.has("cores")) or (kind == "mount" and it.has("t")):
				out.append(id)
	return out


func chosen(kind: String) -> String:
	var c := choices(kind)
	return c[posmod(item[kind], c.size())] if c else ""


func can(t: String) -> bool:
	return Game.unlocked(t) and (t in ["hand", "cable", "mount", "chalk"] or free or Game.has_tool(t))


func pick(t: String) -> void:
	if not Game.unlocked(t):
		Game.toast.emit("%s: с %d-го дня. %s" % [TOOLS.filter(func(x): return x[0] == t)[0][1], Game.UNLOCK[t], Game.talk.locked[t]], "think")
		Sfx.play("bad", -10)
		return
	if not can(t):
		Game.toast.emit("Нет инструмента: %s. Купи или одолжи сумку у Амперыча" % Parts.item(t).n, "bad")
		return
	tool = t
	from_dev = ""
	_stroke = {}
	_hold = 0
	Sfx.play("click", -8)
	level.player.hold(t if t != "hand" else "")
	tool_changed.emit()


func scroll(n: int) -> void:
	if tool in ["cable", "mount"] or tool == "chalk" and chalk.mode == 1:
		item["cable" if tool == "cable" else "mount"] += n
		Sfx.play("click", -14)
		tool_changed.emit()


# --- Кадр ---

func _process(dt: float) -> void:
	_t += dt
	dust = maxf(dust - dt * .12, 0)
	if site.devs.values().any(func(d): return d.t == "ctrl"):
		var c := site.devs.values().filter(func(d): return d.t == "ctrl")
		if c[0].st.get("open", false) and not c[0].st.get("hold", false):
			_open_t -= dt
			if _open_t < 0:
				c[0].st.open = false
				after_change()
		var open: bool = c[0].st.get("open", false) and not Checker._locked(site)
		if _door: _door.rotation.y = lerp_angle(_door.rotation.y, -1.2 if open else 0.0, dt * 4)
	if focus_host != "" or not level.player or level.player.frozen or get_tree().paused:
		_idle()
		return
	_aim()
	hover_cab = ""
	var down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	tip = ""
	var fixed := site.level != Vector2.INF
	_laser.visible = fixed or tool == "t_laser" and aim != Vector2.INF
	if fixed: _show_level(site.level, "")
	var busy := false
	match tool:
		"hand": _hand()
		"t_det": _detect(dt)
		"t_laser":
			if aim != Vector2.INF: _level()
		"t_chaser", "t_grind": busy = _saw(dt, down)
		"t_crown": busy = _crown(dt, down)
		"t_hammer": busy = _chisel(dt, down)
		"t_putty": busy = _putty(dt, down)
		"cable": _cable()
		"mount": _mount()
		"chalk": tip = chalk.work(down)
	if tool != "chalk": chalk.idle()
	if tool != "mount": _drop_ghost()
	_puff.emitting = busy and tool != "t_putty"
	_spark.emitting = busy and tool in ["t_chaser", "t_grind"]
	if busy: _spark.position = Vector3(aim.x, aim.y, .03)
	if busy:
		_puff.position = Vector3(aim.x, aim.y, .04)
		if tool != "t_putty":
			level.player.spin(dt)
			last_noise = _t
			_noise_t -= dt
			if not vac:
				dust = minf(dust + dt * .3, 1)
				site.note("no_vac", "Резал без пылесоса: пыль на всём этаже")
			if not gear: site.note("no_goggles", "Резал без очков и респиратора")
			_look_t -= dt
			if _look_t < 0:
				_look_t = .6
				_judge()
			if _noise_t < 0:
				_noise_t = 1.6
				level.event("noise", level.player.global_position)
				if dust > .5: level.event("dust", level.player.global_position)
	else:
		_idle_sound()
	wall_view.refresh()


## Уровень: ЛКМ оставляет красный крест на стене, и к нему прилипают мел, коронка, штроборез и монтаж.
func _level() -> void:
	var keep := site.level
	site.level = Vector2.INF                           # сам к себе уровень не прилипает
	var p := chalk.snap(aim, true)
	site.level = keep
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if keep == Vector2.INF: _show_level(p, "  (%s)" % chalk.hit if chalk.hit else "")
	tip = "Уровень: от пола %d см, от угла %d см\nЛКМ  %s" % [roundi(p.y * 100), roundi(p.x * 100), "оставить на стене" if keep == Vector2.INF else "переставить сюда"] + ("" if keep == Vector2.INF else "\nПКМ  снять")
	if Input.is_action_just_pressed("fire"):
		site.level = p
		Sfx.play("beep", -10)
		Game.toast.emit("Уровень стоит. Мел, коронка, штроборез и приборы прилипают к красным линиям", "good")
	elif rmb and keep != Vector2.INF:
		site.level = Vector2.INF
		Sfx.play("click")


func _show_level(p: Vector2, more: String) -> void:
	_laser.position = Vector3(p.x, p.y, .006)
	_laser.get_node("t").text = "от пола %d см   от угла %d см%s" % [roundi(p.y * 100), roundi(p.x * 100), more]


## Хозяин стены видит лишние дыры сразу, а не на сдаче. Три ступени: замечание, скандал, стройка века.
func _judge() -> void:
	var n := site.waste(_before) - _spare
	var lvl := 0 if n <= 0 else (1 if n < 160 else (2 if n < 700 else 3))
	if lvl <= _angry: return
	_angry = lvl
	var home := level.id == "client"
	var say: Array = Game.talk.wreck_client if home else Game.talk.wreck
	site.note(["", "waste", "wreck", "ruin"][lvl], ["", "Режешь там, где задание не просит", "Разнёс стену без причины", "Стены больше нет. Есть щебень"][lvl])
	Sfx.play("bad")
	var who := level.npcs[0].who if home and level.npcs else Game.teacher()
	for q in level.npcs:
		if q.who == who:
			q.say(say[lvl - 1])
			q.mood = -1
			q.hold_t = 3
			q.brain.like(-lvl)
			return
	Game.toast.emit("%s: «%s»" % [Game.who_name(who), say[lvl - 1]], "bad")


func _idle() -> void:
	_idle_sound()
	_puff.emitting = false
	_spark.emitting = false
	_laser.visible = site.level != Vector2.INF and focus_host == ""
	chalk.idle()
	_drop_ghost()


func _idle_sound() -> void:
	for n in ["chaser", "grinder", "hammer", "drill", "plaster"]: Sfx.loop(n, false)


func busy_recently() -> bool:
	return _t - last_noise < 30 or focus_host != ""


func _aim() -> void:
	aim = Vector2.INF
	var c := level.player.cam
	var o := to_local(c.global_position)
	var d := (to_local(c.global_position - c.global_basis.z) - o).normalized()
	if d.z > -.05: return
	var k := -o.z / d.z
	var p := o + d * k
	if k < REACH and p.x > 0 and p.y > 0 and p.x < site.wall.w and p.y < site.wall.h:
		aim = Vector2(p.x, p.y)


func device_at(p: Vector2, inner := false) -> String:
	var best := ""
	var area := 99.0
	for d in site.devs.values():
		if (d.parent != "") != inner and d.parent != "": continue
		var s := site.size_of(d)
		if Rect2(d.pos - s / 2, s).grow(.015).has_point(p) and s.x * s.y < area:
			best = d.id
			area = s.x * s.y
	return best


func title(id: String) -> String:
	var d: Dictionary = site.devs[id]
	var c := site.child_of(id)
	return Parts.item(site.devs[c].item).n if d.t in ["box68", "cbox"] and c != "" else Parts.item(d.item).n


func _hand() -> void:
	hover = device_at(aim) if aim != Vector2.INF else ""
	if hover:
		tip = "E  %s\nX  снять" % title(hover)
		var s := lever(hover)
		if s == "": return
		var d: Dictionary = site.devs[s]
		var n := 1 if aim.x < d.pos.x else 2
		tip = "ЛКМ  %s\n%s" % ["выключить" if is_on(d, n) else "включить", tip]
		if Input.is_action_just_pressed("fire"): press(s, n)
	elif aim != Vector2.INF:
		hover_cab = cable_at(aim)
		if hover_cab:
			var c: Dictionary = site.cabs[hover_cab]
			if c.broken:
				fix = hover_cab
				tip = "%s: ПЕРЕБИТ\nR  заменить на новый по тому же пути\nX  только вынуть" % Parts.item(c.item).n
			else: tip = "%s\nX  вынуть кабель" % Parts.item(c.item).n


## Кабель, который видно в этой точке. Замурованный выдаёт только место обрыва, остальное ищут детектором.
func cable_at(p: Vector2) -> String:
	var best := ""
	var near := .05
	for c in site.cabs.values():
		if c.broken and site.wall.center(c.path[c.path.size() / 2]).distance_to(p) < .09: return c.id
		if site.buried(c.id): continue
		for q in c.path:
			var d := site.wall.center(q).distance_to(p)
			if d < near:
				near = d
				best = c.id
	return best


## Вынуть кабель целиком. Перебитый уходит вместе с концами, целый сначала отключают.
func pull(id: String) -> void:
	var c: Dictionary = site.cabs[id]
	var n: String = Parts.item(c.item).n
	var ends := site.wired(id)
	var utp: bool = Parts.item(c.item).get("utp", 0)
	if not c.broken and ends:
		Game.toast.emit("Кабель целый и подключён. Если он лишний, сначала отключи концы: E, потом ПКМ по жиле", "bad")
		return
	if not c.broken and site.buried(id):
		Game.toast.emit("Кабель целый и замурован. Вскрой штробу или оставь его в покое", "bad")
		return
	if ends and not utp and touch(ends): return
	if free and not c.item in choices("cable"):
		if not c.broken: Game.toast.emit(Game.talk.issued.pick_random(), "bad")
		else:
			c.broken = false
			Game.toast.emit("%s: перебитый кабель заменил Амперыч. Второй раз он заменит тебя" % n, "")
			after_change()
		return
	var stuck := site.buried(id)
	var was: bool = c.broken
	_take(id)
	Sfx.play("paper", 0, .8)
	Game.toast.emit("%s: %s" % [n, ("отключён с двух концов и остался в стене на вечное хранение. Новый веди рядом" if stuck else "вынут и отправлен в мусор. Веди новый") if was else "снят и смотан в сумку"], "good")
	after_change()


## Рычаг или клавиша, до которых дотянешься рукой со стены. В подрозетнике сам прибор лежит внутри.
func lever(id: String) -> String:
	var c := site.child_of(id) if site.devs[id].t == "box68" else id
	return c if c != "" and (site.devs[c].t in Site.SWITCHES or site.devs[c].t == "feed") else ""


func is_on(d: Dictionary, n := 1) -> bool:
	return d.st.get("k%d" % n, d.on) if d.t == "sw2" else d.on


func _detect(dt: float) -> void:
	if aim == Vector2.INF: return
	var d := minf(site.wall.hidden_distance(aim), 9)
	for c in site.cabs.values():
		if c.mode == "groove" and site.wall.at(site.wall.cell(aim)) == 0:
			for q in c.path:
				d = minf(d, site.wall.center(q).distance_to(aim))
	var near := clampf(1 - d / .22, 0, 1)
	tip = "Детектор: " + ("ПРОВОД ТУТ" if near > .8 else ("близко" if near > 0 else "чисто"))
	_beep -= dt
	if near > 0 and _beep < 0:
		Sfx.play("beep", -6, .8 + near * .7)
		_beep = lerpf(.7, .07, near)
	if level.player.hand.has_node("led"):
		level.player.hand.get_node("led").material_override = Kit.mat(Color("#ff3a2a") if near > .5 else Color("#2fae66"), "", 0, .002, .6 + near * 3)


func _cutable() -> String:
	if site.wall.mat == "logs": return "Брёвна не штробят: возьми кабель-канал (M в режиме кабеля)"
	return ""


## Штроборез и болгарка: рез идёт строго по горизонтали или вертикали, с Shift как рука пойдёт.
func _saw(dt: float, down: bool) -> bool:
	var grind := tool == "t_grind"
	tip = ("Болгарка: контур ниши" if grind else "Штроборез") + "\nЛКМ вести, Shift наискосок"
	if not down or aim == Vector2.INF:
		_stroke = {}
		return false
	var no := _cutable()
	if no:
		tip = no
		return false
	var start := false
	if not _stroke:
		var p0 := aim if grind else chalk.snap(aim)
		_stroke = {"p": p0, "o": p0, "axis": -1}
		if grind: _on_rail()
		start = true
	var to := aim
	var free_hand := Input.is_physical_key_pressed(KEY_SHIFT)
	if not free_hand:
		if _stroke.axis < 0 and aim.distance_to(_stroke.o) > .03:
			_stroke.axis = 0 if absf(aim.x - _stroke.o.x) > absf(aim.y - _stroke.o.y) else 1
		if _stroke.axis == 0: to.y = _stroke.o.y
		elif _stroke.axis == 1: to.x = _stroke.o.x
		else: to = _stroke.o
	if _stroke.has("rail"): to = _along(to)
	var p: Vector2 = _stroke.p.move_toward(to, dt * (.5 if grind else .7))
	Sfx.loop("grinder" if grind else "chaser", true, -10, .92 if p != _stroke.p else 1.06)
	if p == _stroke.p and not start: return true
	var cells := site.wall.line_cells(site.wall.cell(_stroke.p), site.wall.cell(p))
	if free_hand and absf(p.x - _stroke.o.x) > .15 and absf(p.y - _stroke.o.y) > .15:
		site.note("diag", "Штроба наискосок: следующий сверлит и попадает в кабель")
	_stroke.p = p
	for c in cells:
		if _blocked(c):
			tip = "Тут прибор, диск не пройдёт"
			return true
		if not _strike(c): return false
		if grind:
			if site.wall.at(c) < WallGrid.NICHE: site.wall.set_depth(c, WallGrid.NICHE)
			site.wall.flag[site.wall.idx(c)] = 2
		else:
			if site.wall.at(c) < WallGrid.GROOVE: site.wall.set_depth(c, WallGrid.GROOVE)
			site.wall.flag[site.wall.idx(c)] = 0
	return true


## Контур ниши обведён мелом: диск встаёт на линию и дальше неё не уходит.
func _on_rail() -> void:
	var r := chalk.rail(aim)
	if r.size == Vector2.ZERO: return
	var in_: Vector2 = aim.clamp(r.position, r.end)
	var best := .07
	for q in [Vector2(r.position.x, in_.y), Vector2(r.end.x, in_.y), Vector2(in_.x, r.position.y), Vector2(in_.x, r.end.y)]:
		if q.distance_to(aim) < best:
			best = q.distance_to(aim)
			_stroke = {"p": q, "o": q, "axis": 1 if q.x in [r.position.x, r.end.x] and q.y != r.position.y and q.y != r.end.y else 0, "rail": r}


## Куда вести диск по контуру. На углу он сам сворачивает за рукой, отпускать кнопку не надо.
func _along(to: Vector2) -> Vector2:
	var r: Rect2 = _stroke.rail
	var p: Vector2 = _stroke.p
	var ax: int = maxi(_stroke.axis, 0)
	var corner := (is_equal_approx(p.x, r.position.x) or is_equal_approx(p.x, r.end.x)) and (is_equal_approx(p.y, r.position.y) or is_equal_approx(p.y, r.end.y))
	if corner:
		var hand := aim.clamp(r.position, r.end) - p
		ax = 0 if absf(hand.x) > absf(hand.y) else 1
		_stroke.axis = ax
		_stroke.o = p
	to = p
	to[ax] = clampf(aim[ax], r.position[ax], r.end[ax])
	return to


func _blocked(c: Vector2i) -> bool:
	var p := site.wall.center(c)
	for d in site.devs.values():
		if d.parent == "" and Parts.T[d.t].mount != "ceil":
			var s := site.size_of(d)
			if Rect2(d.pos - s / 2, s).has_point(p): return true
	return false


## Диск вошёл в клетку. Если там чужой кабель, последствия наступают сразу.
func _strike(c: Vector2i) -> bool:
	var i := site.wall.hidden_at(c)
	if i >= 0 and not site.wall.hidden[i].cut:
		site.wall.hidden[i].cut = true
		site.note("cut_live", "Перерезан живой кабель в стене. Детектор лежал рядом")
		shock("Диск нашёл кабель раньше детектора", 1)
		_stroke = {}
		return false
	if site.wall.at(c) == 0:
		for cb in site.cabs.values():
			if cb.mode == "groove" and not cb.broken and c in cb.path:
				cb.broken = true
				var live := false
				for k in Parts.item(cb.item).cores.size():
					live = live or absf(site.volt("@%s.a.%d" % [cb.id, k])) > 50
				site.note("cut_live" if live else "cut_dead", "Перерезан свой же кабель под штукатуркой")
				if live: shock("Кабель под штукатуркой был живой", 1)
				after_change()
				return false
	return true


func _crown(dt: float, down: bool) -> bool:
	tip = "Коронка 68: держи ЛКМ, пока не пройдёт"
	if aim != Vector2.INF and not down:
		var q := chalk.snap(aim, true)
		tip += "\nВысота %d см%s" % [roundi(q.y * 100), ", " + chalk.hit if chalk.hit else ""]
	if not down or aim == Vector2.INF:
		_hold = 0
		_stroke = {}
		return false
	if not _stroke: _stroke = {"p": chalk.snap(aim, true)}
	if aim.distance_to(_stroke.p) > .1:
		tip = "Коронку увело. Отпусти и начни снова"
		return false
	var p: Vector2 = _stroke.p
	if _hold >= 1.3: return false
	if site.wall.circle_cells(p, .04).any(_blocked):
		tip = "Тут уже что-то стоит"
		return false
	_hold += dt
	Sfx.loop("drill", true, -8, 1.0 - _hold * .15)
	if _hold >= 1.3:
		for c in site.wall.circle_cells(p, .034):
			if not _strike(c): return false
		Robot.drill(site, p)
		Sfx.play("breaker", -6, .7)
	return true


func _chisel(dt: float, down: bool) -> bool:
	tip = "Лопатка: сначала контур болгаркой, потом середину"
	if not down or aim == Vector2.INF: return false
	if _cutable():
		tip = _cutable()
		return false
	Sfx.loop("hammer", true, -6)
	for c in site.wall.chisel_cells(aim, .075):
		if _blocked(c): continue
		if site.wall.at(c) < WallGrid.NICHE:
			if not _strike(c): return false
			site.wall.set_depth(c, minf(site.wall.at(c) + dt * .22, WallGrid.NICHE))
			site.wall.flag[site.wall.idx(c)] = 0
	return true


func _putty(dt: float, down: bool) -> bool:
	tip = "Шпатель: заделать штробу. Гипса: %s" % ("вдоволь" if free else "%.1f кг" % Game.have("plaster"))
	if not down or aim == Vector2.INF: return false
	var allow := {}
	for d in site.devs.values():
		if d.parent == "":
			for c in site.footprint(d): allow[c] = true
	var done := 0
	for c in site.wall.circle_cells(aim, .07):
		var d := site.wall.at(c)
		if d > 0 and not allow.has(c):
			if not spend("plaster", d * .7):
				tip = "Гипс закончился"
				return false
			site.wall.set_depth(c, 0)
			site.wall.flag[site.wall.idx(c)] = 1
			done += 1
	site.wall.holes = site.wall.holes.filter(func(h): return site.wall.at(site.wall.cell(h)) > 0)
	Sfx.loop("plaster", done > 0 or fmod(_t, .5) < .25, -10)
	return true


func _cable() -> void:
	var id := chosen("cable")
	if id == "":
		tip = "Кабеля с собой нет"
		return
	hover = device_at(aim) if aim != Vector2.INF else ""
	var n := stock(id)
	tip = "%s%s\n%s\nM  %s, колесо: другой кабель" % [Parts.item(id).n, "" if free else "  (%.1f м)" % n,
		("ЛКМ  конец: " + title(hover) if hover else "Наведи на второй прибор") if from_dev else ("ЛКМ  начать от: " + title(hover) if hover else "Наведи на прибор, откуда вести"),
		"в кабель-канале, штроба не нужна" if duct else "в штробе"]
	if from_dev == "": tip += "\n" + Game.wrap(Game.why.cable.get(id, ""), 46)
	if Input.is_action_just_pressed("fire") and hover:
		if from_dev == "" or from_dev == hover:
			from_dev = hover
			Sfx.play("click")
			return
		var r := lay(id, from_dev, hover)
		from_dev = ""
		Game.toast.emit(r if r else "Кабель уложен. Осталось подключить концы", "bad" if r else "good")


func lay(id: String, a: String, b: String) -> String:
	var r := site.lay(id, a, b, "duct" if duct else "groove")
	if not r.ok: return r.why + (". Или нажми M: кабель пойдёт поверх стены в канале" if not duct and stock("duct") > 0 else "")
	var c: Dictionary = r.cab
	if stock(id) < c.len or (duct and stock("duct") < c.len - .3):
		site.cabs.erase(c.id)
		return "Не хватает: нужно %.1f м кабеля%s" % [c.len, " и %.1f м канала" % (c.len - .3) if duct else ""]
	spend(id, c.len)
	if duct: spend("duct", c.len - .3)
	Sfx.play("paper")
	if c.get("was", {}): fix = c.id
	refresh()
	return ""


func _mount() -> void:
	var id := chosen("mount")
	if id == "":
		tip = "Ставить нечего"
		_drop_ghost()
		return
	if aim == Vector2.INF:
		tip = Parts.item(id).n + "\nПодойди к стене"
		_drop_ghost()
		return
	var deep: bool = Parts.item(id).t.begins_with("panel") and Parts.item(id).a.embed == 1
	var at := chalk.snap(aim, true)
	var how := chalk.hit
	if deep:                                           # щиток сам находит свою нишу
		var m := chalk.niche(aim)
		at = m.p if m else _niche_near(aim, at)
	_fit = site.fit(id, at)
	if deep and not _fit.ok:
		_outline(id, at)
		return
	if _ghost_item != id:
		_drop_ghost()
		_ghost_item = id
		_ghost = Node3D.new()
		add_child(_ghost)
	Kit.clear(_ghost)
	var s := Parts.size(Parts.item(id).t)
	Kit.box(_ghost, Vector3(s.x, s.y, .03), Vector3(0, 0, .03), Color("#4dff9a") if _fit.ok else Color("#ff5a4a"), "", .004, 1, .8)
	_ghost.position = Vector3(_fit.pos.x, _fit.pos.y, 0)
	tip = "%s%s\n%s\nВысота %d см, колесо: другой прибор" % [Parts.item(id).n, "" if free else "  x%d" % int(stock(id)), "ЛКМ  поставить" + ("  (%s)" % how if how else "") if _fit.ok else _fit.why, roundi(_fit.pos.y * 100)]
	if Input.is_action_just_pressed("fire"):
		if _fit.ok: place(id, _fit.pos)
		else: Sfx.play("bad", -8)


## Ниши ещё нет: щелчок обводит её мелом, дальше болгарка идёт по линии сама.
func _outline(id: String, p: Vector2) -> void:
	var m := chalk.niche(aim)
	var o := chalk.outline(id, p)
	_drop_ghost()
	_ghost = Node3D.new()
	_ghost_item = id
	add_child(_ghost)
	chalk._draw(_ghost, m if m else o, 1.2)
	tip = "%s\n%s" % [Parts.item(id).n, _fit.why if m else "ЛКМ  обвести нишу мелом"]
	if m: tip += "\nБолгаркой (6) по контуру, потом лопаткой (7) середину"
	else: tip += "\nСередина на высоте %d см" % roundi(o.p.y * 100)
	if Input.is_action_just_pressed("fire"):
		if m: Sfx.play("bad", -8)
		else: chalk.add(o)


## Середина уже выбитой ниши под прицелом, если её долбили без контура.
func _niche_near(p: Vector2, other: Vector2) -> Vector2:
	var a := Vector2(9, 9)
	var b := Vector2(-9, -9)
	for c in site.wall.rect_cells(p, Vector2(.7, .8)):
		if site.wall.at(c) < .09: continue
		var q := site.wall.center(c)
		a = Vector2(minf(a.x, q.x), minf(a.y, q.y))
		b = Vector2(maxf(b.x, q.x), maxf(b.y, q.y))
	return (a + b) / 2 + Vector2(.0125, .0125) if b.x > a.x and Rect2(a, b - a).grow(.03).has_point(p) else other


func _drop_ghost() -> void:
	if _ghost: _ghost.queue_free()
	_ghost = null
	_ghost_item = ""


func place(id: String, p: Vector2) -> String:
	var f := site.fit(id, p)
	if not f.ok: return f.why
	if not spend(id, 1): return "Такой детали с собой нет"
	var d := site.add(id, f.pos, "", f.parent, f.slot)
	if d.t.begins_with("panel") and Parts.item(id).a.embed == 1:
		var own := {}
		for c in site.footprint(d): own[c] = true
		for i in site.wall.depth.size():
			var c := Vector2i(i % site.wall.nx, i / site.wall.nx)
			if site.wall.depth[i] > .04 and not own.has(c) and site.wall.center(c).distance_to(d.pos) < .5: site.wall.ragged += 1
	if site.level != Vector2.INF and f.parent == "" and (absf(f.pos.x - site.level.x) < .02 or absf(f.pos.y - site.level.y) < .02): Game.award("ruler")
	Sfx.play("screw")
	after_change()
	for l in site.loose_ends():
		if f.parent == "" and l.pos.distance_to(d.pos) < .8: Game.toast.emit("Старый кабель сюда не дотянулся. Сними (X) и поставь на прежнее место", "bad")
	return ""


## Снять прибор со стены и положить в сумку.
func remove(id: String) -> void:
	var tgt := id
	var ch := site.child_of(id)
	if site.devs[id].t in ["box68", "cbox"] and ch: tgt = ch
	var d: Dictionary = site.devs[tgt]
	if d.t == "feed":
		Game.toast.emit("Ввод трогать нельзя. Он тут главный", "bad")
		return
	if issued(tgt):
		var h := site.held(tgt)
		if not d.burnt:
			Game.toast.emit(Game.talk.issued.pick_random(), "bad")
			Game.award("issued")
		elif h: Game.toast.emit(h, "bad")
		else:
			d.burnt = false
			Sfx.play("screw", 0, .8)
			Game.toast.emit("%s: сгоревшее заменил Амперыч. Молча, и это страшнее всего" % Parts.item(d.item).n, "")
			after_change()
		return
	if d.t.begins_with("panel") and site.child_of(tgt) != "":
		Game.toast.emit("В щитке стоят модули. Открой его крупно (E), наведись на модуль и сними (X)", "bad")
		return
	var e := site.remove(tgt)
	if e:
		Game.toast.emit(e, "bad")
		return
	if not d.burnt: back(d.item, 1)
	Sfx.play("screw", 0, .8)
	after_change()


func _take(id: String) -> void:
	var c: Dictionary = site.cabs[id]
	if not c.broken: back(c.item, c.len)
	if c.mode == "duct": back("duct", c.len - .3)
	site.pull(id)


## Заменить перебитый кабель одним действием: старый вынуть, такой же положить тем же путём. Концы подключает игрок.
func replace(id: String) -> void:
	var c: Dictionary = site.cabs[id].duplicate()
	var n: String = Parts.item(c.item).n
	if not c.broken:
		Game.toast.emit("Этот кабель целый, менять нечего. Снять его можно клавишей X", "")
		return
	if free and not c.item in choices("cable"):
		pull(id)
		return
	for e in ["a", "b"]:
		if not site.devs.has(c[e]):
			Game.toast.emit("Сначала поставь прибор, к которому шёл кабель, потом меняй кабель", "bad")
			return
	var on_wall: bool = c.mode == "duct" or site.buried(id)       # в замазанную штробу второй раз не положишь
	var m: float = c.len if c.mode == "groove" and not on_wall else site.elbow(site.devs[c.a].pos, site.devs[c.b].pos).size() * WallGrid.CELL + .3
	var ch: float = (m - .3 - (c.len - .3 if c.mode == "duct" else 0.0)) if on_wall else 0.0
	if stock(c.item) < m or stock("duct") < ch - .001:
		Game.toast.emit("Не хватает: %s %.1f м%s. Купи, потом меняй" % [n, m, " и кабель-канал %.1f м" % ch if stock("duct") < ch - .001 else ""], "bad")
		return
	var ends := site.wired(id)
	if ends and not Parts.item(c.item).get("utp", 0) and touch(ends): return
	_take(id)
	var keep := duct
	duct = on_wall
	var e := lay(c.item, c.a, c.b)
	duct = keep
	Game.toast.emit(e if e else "Новый %s лежит. Подключи концы так, как было" % n, "bad" if e else "good")
	after_change()


## Жилы нового кабеля, которые ещё не вернулись на места: ключи "a.0" или "a".
func _left(id: String) -> Array:
	return site.cabs[id].get("was", {}).keys().filter(func(k): return site.was_at(id, k) != "") if site.cabs.has(id) else []


## Шаги замены провода для карточки на экране: [[текст, готово]]. Пусто: ничего не меняют.
func guide() -> Array:
	if fix == "" or demo: return []
	if not site.cabs.has(fix):
		return [["Обрыв вынут", true], ["Проложи новый: клавиша 8, щёлкни по двум приборам", false]] if site.memo else []
	var c: Dictionary = site.cabs[fix]
	var utp: bool = Parts.item(c.item).get("utp", 0)
	var out := []
	if not utp:
		out.append(["Выключи ввод", not feed().get("on", false)])
		if feed().get("t", "") == "feed": out.append(["Проверь указателем: E, «Указатель напряжения»", not site.checked.is_empty()])
	out.append(["Наведись на чёрный обрыв, R: заменить", not c.broken])
	var todo := _left(fix)
	for e in ["a", "b"]:
		var all: Array = c.get("was", {}).keys().filter(func(k): return k[0] == e)
		var n := todo.filter(func(k): return k[0] == e).size()
		var t: String = title(c[e]) if site.devs.has(c[e]) else "прибор"
		if c.broken: out.append(["Подключи конец: " + t, false])
		elif all: out.append(["Подключи конец: %s, %d из %d" % [t, all.size() - n, all.size()], n == 0])
	if not utp: out.append(["Включи ввод", not c.broken and todo.is_empty() and feed().get("on", false)])
	if not c.broken and out.slice(0 if utp else 2).all(func(x): return x[1]):
		fix = ""
		Game.toast.emit("Провод заменён", "good")
		return []
	return out


# --- Шнуры с вилками ---

## Прибор с вилкой питается от розетки рядом. Шнур виден, поэтому понятно, откуда ток.
func _cords() -> void:
	var k := ""
	var used := {}
	var list := site.devs.values().filter(func(d): return Parts.T[d.t].get("plug", false))
	for d in list: k += "%s%s%s " % [d.id, d.pos, site.plug_of(d)]
	if k == _cord_key: return
	_cord_key = k
	Kit.clear(_cord_box)
	for d in list:
		var s := site.size_of(d)
		var a := Vector3(d.pos.x + s.x * .42, d.pos.y - s.y / 2 + .004, .02)
		var p := site.plug_of(d)
		var dark := Color("#1b2338")
		if p == "":                                    # не дотянулся: вилка болтается
			var q := a + Vector3(.05, -.3, .03)
			Kit.tube(_cord_box, Kit.bezier(a, q, Vector3(0, -.1, .02), Vector3(-.02, .1, 0)), .004, dark, .0012)
			_plug(q, false)
			continue
		var n: int = used.get(p, 0)
		used[p] = n + 1
		var sp: Vector2 = site.devs[p].pos
		var q := Vector3(sp.x + [0.0, -.045, .045, 0.0][mini(n, 3)], sp.y + (.0 if n < 3 else .04), .05 if n == 0 else .062)
		if n == 1: Kit.box(_cord_box, Vector3(.14, .05, .03), Vector3(sp.x, sp.y, .045), Color("#e8ebf2"), "", .003)      # тройник
		var sag := .06 + a.distance_to(q) * .25
		var out := .03 + .012 * n
		Kit.tube(_cord_box, Kit.bezier(a, q + Vector3(0, -.01, .02), Vector3(0, -sag, out), Vector3(0, -sag, out)), .004, dark, .0012)
		_plug(q, true)


func _plug(p: Vector3, inside: bool) -> void:
	var c := Kit.cyl(_cord_box, .019, .03, p, Color("#2a3350"), "", .0025, .015)
	c.rotation.x = PI / 2
	if not inside:
		for x in [-1, 1]: Kit.cyl(_cord_box, .0024, .02, p + Vector3(x * .009, 0, -.024), Color("#c9cfdb"), "metal", .0008).rotation.x = PI / 2


# --- Расчёт и последствия ---

func after_change() -> void:
	var hit := site.solve()
	for h in hit:
		var d: Dictionary = site.devs[h.id]
		var n: String = Parts.item(d.item).n
		match h.why:
			"short":
				site.note("short", "Короткое замыкание, %s отключил линию" % n)
				Game.toast.emit("БАХ! Короткое. %s сработал" % n, "bad")
				Sfx.play("spark")
			"over": Game.toast.emit("%s выбило: %d А это много" % [n, int(h.i)], "bad")
			"leak": Game.toast.emit("УЗО сработало: ток ушёл не туда, утечка %d мА" % int(h.i * 1000), "bad")
			"main":
				site.note("main_trip", "Выбило ввод: короткое мимо автоматов")
				Game.toast.emit("Выбило ВВОД. Соседи передают привет", "bad")
				Sfx.play("zap", -4)
			"burnt":
				site.note("burnt", "Сгорело: " + n)
				Game.toast.emit("Сгорело: " + n, "bad")
				Sfx.play("spark")
		Sfx.play("breaker")
	if hit and level.player:
		level.player.shake = 1.2
	refresh()
	changed.emit()


## Удар током. Первый раз экран трясёт, второй раз больница.
func shock(why: String, n := 1) -> void:
	shocks += n
	site.note("shock", "Удар током: " + why, true)
	DB.add_violation(Game.player_id, Game.day, why, shocks > 1)
	Sfx.play("zap")
	if level.player: level.player.shake = 2.5
	level.get_parent().zap()
	level.event("shock", level.player.global_position)
	if shocks >= 2: level.get_parent().hospital(why)


func _on_note(code: String, text: String, _crit: bool) -> void:
	var aw: String = {"shock": "shock", "short": "short", "main_trip": "main", "ruin": "ruin", "cut_live": "cut", "no_vac": "dust"}.get(code, "")
	if aw: Game.award(aw)
	if code in ["loose", "shock", "short", "burnt", "main_trip"]: return
	Game.toast.emit("%s  (-%d)" % [text, Site.PENALTY.get(code, 5)], "bad")


func refresh() -> void:
	if not wall_view: return
	wall_view.refresh()
	for id in views.keys():
		if not site.devs.has(id) or views[id].d != site.devs[id] or views[id].position.distance_to(views[id].position) > 0:
			views[id].queue_free()
			views.erase(id)
	for d in site.devs.values():
		if not views.has(d.id):
			var v := DeviceView.new()
			add_child(v)
			views[d.id] = v.setup(d, site)
		views[d.id].sync()
	for q in _marks:
		q[0].visible = not site.devs.values().any(func(d): return d.parent == "" and d.pos.distance_to(q[1]) < .2)
	_cables()
	_cords()
	if focus_host: _draw_wires()
	var f := feed()
	if f and f.t == "feed": level.set_dark(not f.on and not job.get("lit", false))


func _cables() -> void:
	for id in cab_nodes.keys():
		if not site.cabs.has(id) or cab_nodes[id].get_meta("broken") != site.cabs[id].broken:
			cab_nodes[id].queue_free()
			cab_nodes.erase(id)
	for c in site.cabs.values():
		if cab_nodes.has(c.id): continue
		var n := Node3D.new()
		n.set_meta("broken", c.broken)
		add_child(n)
		cab_nodes[c.id] = n
		var it := Parts.item(c.item)
		var col := Color("#1c2230") if c.item == "utpout" else Color("#2f7bff") if it.get("utp", 0) else (Color("#e8ebf2") if it.get("lv", 0) else Color("#c3cad8"))
		if c.mode == "groove":
			var pts := []
			for i in c.path.size():
				if i % 3 == 0 or i == c.path.size() - 1:
					var p := site.wall.center(c.path[i])
					pts.append(Vector3(p.x, p.y, -.017))
			if pts.size() > 1: Kit.tube(n, pts, .006, col, .002, 6)
		else:
			var corner: Vector2i = c.path[0]
			for i in range(1, c.path.size()):
				var last: bool = i == c.path.size() - 1
				if last or (c.path[i + 1] - c.path[i]) != (c.path[i] - c.path[i - 1]):
					var a := site.wall.center(corner)
					var b := site.wall.center(c.path[i])
					Kit.box(n, Vector3(absf(b.x - a.x) + .025, absf(b.y - a.y) + .025, .016), Vector3((a.x + b.x) / 2, (a.y + b.y) / 2, .008), Color("#dfe4ee"), "", .003)
					corner = c.path[i]
		if c.broken:
			var p := site.wall.center(c.path[c.path.size() / 2])
			for i in 5:
				var a := i * 1.3
				Kit.tube(n, [Vector3(p.x, p.y, .01), Vector3(p.x + cos(a) * .04, p.y + sin(a) * .04, .035)], .003, Color("#e08a2a"), .001)
			Kit.box(n, Vector3(.05, .05, .012), Vector3(p.x, p.y, .012), Color("#17130f"), "", .002)


func feed() -> Dictionary:
	for d in site.devs.values():
		if d.t in ["feed", "bat12"]: return d
	return {}


func feed_pos() -> Vector3:
	var f := feed()
	return to_global(Vector3(f.pos.x, 0, 0)) if f else global_position


func has_plaque() -> bool:
	return feed().get("st", {}).get("plaque", false)


## NPC включил рубильник, потому что плаката не было.
func npc_flip(n: Npc) -> void:
	var f := feed()
	if f.on: return
	f.on = true
	Sfx.play("breaker")
	site.note("no_sign", "Без плаката рубильник включил %s" % Game.people.get(n.who, {"name": "хозяин"}).name)
	if focus_host and level.player:
		var hot := false
		for p in points():
			if p.kind in ["term", "core"] and absf(site.volt(p.id)) > 50: hot = true
		after_change()
		if hot: shock("Питание вернули, пока ты держал провод. Плаката не было")
	else:
		after_change()


# --- Крупный план: подключение руками ---

func focus(id: String) -> void:
	focus_host = site.host(id)
	_cord_box.visible = false
	level.player.frozen = true
	level.player.hold("")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for v in views.values():
		if site.host(v.d.id) == focus_host: v.cover.visible = false
	var d: Dictionary = site.devs[focus_host]
	var s := site.size_of(d)
	var c := Vector3(d.pos.x, d.pos.y, 0)
	var h := maxf(s.y + .2, (s.x + .12) * .72)
	if d.t.begins_with("panel"): h = s.y + .1
	else: c.y -= .035
	if Parts.T[d.t].mount == "ceil": c.y -= .02
	var dist := h / (2 * tan(deg_to_rad(CLOSE_FOV / 2))) + .06
	var cam := level.player.cam
	var tr_ := Transform3D(Basis(), c + Vector3(h * (0.0 if demo or fix else .2), 0, dist))        # слева карточка шагов, справа кнопки
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(cam, "global_transform", global_transform * tr_, .35)
	t.parallel().tween_property(cam, "fov", CLOSE_FOV, .35)
	Sfx.play("door", -12, 1.5)
	_draw_wires()
	focused.emit(focus_host)


func unfocus() -> void:
	for v in views.values(): v.cover.visible = true
	_cord_box.visible = true
	focus_host = ""
	Kit.clear(_wires)
	level.player.cam.fov = Player.FOV
	level.player.frozen = false
	level.player.hold(tool if tool != "hand" else "")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	focused.emit("")


## Где висит конец жилы в этом приборе (координаты стены).
func core_pos(cab: String, end: String, i: int) -> Vector3:
	var host_id: String = site.cabs[cab][end]
	var d: Dictionary = site.devs[host_id]
	var s := site.size_of(d)
	var x := 0.0
	var gap := .011
	var list := site.ends_at(host_id)
	var total := 0.0
	var at := 0.0
	for e in list:
		var n: int = 1 if Parts.item(site.cabs[e.cab].item).get("utp", 0) else Parts.item(site.cabs[e.cab].item).cores.size()
		if e.cab == cab and e.end == end: at = total + i * gap
		total += n * gap + .016
	x = at - (total - .016 - gap) / 2
	if d.t.begins_with("panel"):
		return Vector3(d.pos.x + x, d.pos.y + s.y / 2 - .026, -.045 if Parts.item(d.item).a.embed == 1 else .05)
	return Vector3(d.pos.x + x, d.pos.y - s.y / 2 - .035, .03)


func term_pos(id: String) -> Vector3:
	var v: DeviceView = views[id.get_slice(".", 0)]
	return v.position + v.screws[id.get_slice(".", 1)]


func pos_of(id: String) -> Vector3:
	if id.begins_with("@"):
		var a := id.substr(1).split(".")
		return core_pos(a[0], a[1], int(a[2]))
	return term_pos(id)


## Всё, на что можно нажать крупным планом: клеммы, жилы, порты, сами приборы.
func points() -> Array:
	var out := []
	for d in site.devs.values():
		if site.host(d.id) != focus_host: continue
		if d.t != "box68" and views.has(d.id):
			for t in Parts.terms(d.t):
				var id: String = d.id + "." + t
				out.append({"id": id, "kind": "port" if d.t in Parts.NET else "term", "pos": term_pos(id), "dev": d.id})
	for e in site.ends_at(focus_host):
		var it := Parts.item(site.cabs[e.cab].item)
		if it.get("utp", 0):
			out.append({"id": "@%s.%s.0" % [e.cab, e.end], "kind": "plug", "pos": core_pos(e.cab, e.end, 0), "cab": e.cab, "end": e.end})
		else:
			for i in it.cores.size():
				out.append({"id": "@%s.%s.%d" % [e.cab, e.end, i], "kind": "core", "pos": core_pos(e.cab, e.end, i), "cab": e.cab, "end": e.end, "color": it.cores[i]})
	return out


func _draw_wires() -> void:
	Kit.clear(_wires)
	wire_paths = []
	for p in points():
		if p.kind == "core":
			var burnt: bool = site.cabs[p.cab].broken          # перебитый кабель обгорел, это видно и вблизи
			var c := Parts.color(p.color) if not burnt else Parts.color(p.color).lerp(Color("#15110f"), .72)
			var up: float = 1.0 if site.devs[focus_host].t.begins_with("panel") else -1.0
			Kit.tube(_wires, [p.pos + Vector3(0, up * .03, -.012), p.pos], .0034, c, .0009)
			if p.color == "ж/з": Kit.tube(_wires, [p.pos + Vector3(.0022, up * .026, -.0085), p.pos + Vector3(.0022, 0, .0025)], .0016, Color("#2fae66"), 0)
			if not site.conn_of(p.id): Kit.tube(_wires, [p.pos, p.pos + Vector3(0, -up * .008, .004)], .0018, Color("#e08a4a"), .0006)
		elif p.kind == "plug":
			var on: Dictionary = site.cabs[p.cab].ends[p.end]
			Kit.tube(_wires, [p.pos + Vector3(0, -.04, -.01), p.pos], .0045, Color("#2f7bff"), .0012)
			if on: Kit.tube(_wires, Kit.bezier(p.pos, term_pos(on.port) + Vector3(0, 0, .012), Vector3(0, .03, .05), Vector3(0, 0, .06)), .0045, Color("#2f7bff"), .0012)
			Kit.box(_wires, Vector3(.012, .02, .01), (term_pos(on.port) + Vector3(0, 0, .012)) if on else p.pos + Vector3(0, .01, 0), Color("#cfe4ff"), "", .001)
	for e in site.ends_at(focus_host):                 # флажки маркировки
		var t: String = site.cabs[e.cab].get("tag", {}).get(e.end, "")
		if t == "": continue
		var up: float = 1.0 if site.devs[focus_host].t.begins_with("panel") else -1.0
		var n: int = 1 if Parts.item(site.cabs[e.cab].item).get("utp", 0) else Parts.item(site.cabs[e.cab].item).cores.size()
		var q := (core_pos(e.cab, e.end, 0) + core_pos(e.cab, e.end, n - 1)) / 2 + Vector3(0, up * .026, .004)
		Kit.box(_wires, Vector3(maxf(.022, n * .011), .011, .006), q, Color("#ffd23a"), "", .0008)
		Kit.text(_wires, t, q + Vector3(0, 0, .004), .0085, Kit.INK)
	var seen := {}
	for c in site.conns:
		var a: String = c.a
		var b: String = c.b
		if not _here(a) or not _here(b): continue
		var pa := pos_of(a)
		var pb := pos_of(b)
		var col := Color.WHITE
		if a.begins_with("@"): col = Parts.color(Parts.item(site.cabs[a.substr(1).get_slice(".", 0)].item).cores[int(a.get_slice(".", 2))])
		elif b.begins_with("@"): col = Parts.color(Parts.item(site.cabs[b.substr(1).get_slice(".", 0)].item).cores[int(b.get_slice(".", 2))])
		else: col = Parts.color(Parts.item(c.wire).wire if Parts._items.has(c.wire) and Parts.item(c.wire).has("wire") else "кор")
		for e in [a, b]:
			if e.begins_with("@") and site.cabs[e.substr(1).get_slice(".", 0)].broken: col = col.lerp(Color("#15110f"), .72)
		var bulge := .018 + pa.distance_to(pb) * .22 + .004 * (seen.size() % 4)
		seen[a + b] = true
		var both := a.begins_with("@") and b.begins_with("@")
		var mid := Vector3(0, -.03 if both else 0.0, bulge)
		wire_paths.append({"id": a if a.begins_with("@") else b, "pts": Kit.bezier(pa, pb, mid, mid, 10)})
		Kit.tube(_wires, Kit.bezier(pa, pb, mid, mid), .0034, col, .0009)
		if both: Kit.box(_wires, Vector3(.016, .012, .012), (pa + pb) / 2 + mid * .75, Color("#f08a24"), "", .001)
		if not c.tight:
			var q := pb if not b.begins_with("@") else pa
			Kit.ball(_wires, .003, q + Vector3(0, 0, .006), Color("#ff5a4a"), "", 0, Vector3.ONE, 3)


func _here(id: String) -> bool:
	if id.begins_with("@"):
		var a := id.substr(1).split(".")
		return site.cabs.has(a[0]) and site.cabs[a[0]][a[1]] == focus_host
	return site.host(id.get_slice(".", 0)) == focus_host


## Рука коснулась металла. true, если ударило.
func touch(ids: Array) -> bool:
	for id in ids:
		if absf(site.volt(id)) > 50:
			site.note("live_work", "Полез в клеммы под напряжением")
			shock("Клемма была под напряжением %d В" % int(absf(site.volt(id))))
			return true
	if not site.checked and feed().get("t", "") == "feed":
		site.note("no_check", "Не проверил указателем, что напряжения нет")
		site.checked["-"] = true
	return false


func wire(a: String, b: String, tight: bool, jumper: String) -> String:
	if touch([a, b]): return ""
	var plain := not a.begins_with("@") and not b.begins_with("@")
	if plain and stock(jumper) < .3: return "Нет провода для перемычек: " + Parts.item(jumper).n
	var both := a.begins_with("@") and b.begins_with("@")
	if both and stock("wago") < 1: return "Жилу с жилой соединяют клеммой, а её с собой нет"
	var e := site.connect_wire(a, b, tight, jumper if plain else ("wago" if both else ""))
	if e: return e
	if plain: spend(jumper, .3)
	if both: spend("wago", .1)
	Sfx.play("screw")
	after_change()
	return ""


func unwire(id: String) -> void:
	if not site.conn_of(id) or touch([id]): return
	site.remember(id)
	site.disconnect_wire(id)
	Sfx.play("click")
	after_change()


## Наклеить метку на этот конец кабеля. Щелчок той же меткой её снимает.
func tag(cab: String, end: String, t: String) -> void:
	var c: Dictionary = site.cabs[cab]
	if c.get("tag", {}).get(end, "") == t:
		c.tag.erase(end)
		Sfx.play("click")
	else:
		if not spend("mark", .1):
			Game.toast.emit("Маркеров с собой нет. В магазине, раздел «Расходники»", "bad")
			return
		if not c.has("tag"): c.tag = {}
		c.tag[end] = t
		Sfx.play("paper", -4, 1.3)
	after_change()


## Прозвонка с этого конца. Для витой пары LAN-тестер, для остального генератор и щуп.
func ring(cab: String, core: String) -> Dictionary:
	if Parts.item(site.cabs[cab].item).get("utp", 0):
		if not can("t_lan"): return {"say": "Витую пару проверяют LAN-тестером, а его с собой нет", "ok": false}
		var l := site.lan(cab)
		if l.is_empty(): return {"say": "Тестеру нечего слушать: обожми и вставь оба конца", "ok": false}
		var good: bool = site.cabs[cab].tested
		Sfx.play("good" if good else "bad", -6)
		if not good and -1 != l[0]: Game.award("mess")
		changed.emit()
		return {"say": "Восемь лампочек по порядку. Линия целая" if good else ("Тестер молчит: в кабеле обрыв" if not -1 != l[0] else "Лампочки мигают вразнобой: жилы в вилках стоят по-разному"), "ok": good, "lan": l}
	if not can("t_dmm"): return {"say": "Для прозвонки нужен мультиметр, а его с собой нет", "ok": false}
	var r := site.ring(core)
	if r.get("hot", false):
		site.note("dmm", "Прозвонка под напряжением: предохранитель мультиметра сгорел")
		Sfx.play("spark")
		Game.award("ohm")
		if not free and Game.have("t_dmm") <= 0 and Game.flags.get("bag", false): Game.flags["broke_dmm"] = true
	elif r.get("beep", false): Sfx.play("beep")
	elif r.get("cut", false): Game.award("ring")
	else: Sfx.play("click")
	changed.emit()
	return r


## Нажали на сам прибор: рычаг, кнопка, карта, диск, аккумулятор.
func press(id: String, key_n := 0) -> void:
	var d: Dictionary = site.devs[id]
	match d.t:
		"feed", "breaker1", "breaker2", "rcd", "dif", "vrel", "sw1", "swpass":
			if d.t == "feed" and d.st.get("plaque", false):
				Game.toast.emit("На рубильнике плакат. Сначала сними его", "bad")
				return
			if d.burnt:
				Game.toast.emit("Рычаг болтается: сгорел", "bad")
				return
			d.on = not d.on
			if d.on and d.t == "feed": site.checked.clear()
			Sfx.play("breaker" if not d.t.begins_with("sw") else "click")
		"sw2":
			var n := key_n if key_n else 1 if get_viewport().get_mouse_position().x < _screen(views[id].position).x else 2
			d.st["k%d" % n] = not d.st.get("k%d" % n, false)
			Sfx.play("click")
		"nvr": _insert(d, "hdd", "hdd", "Диск на месте")
		"ppsu": _insert(d, "akb", "akb7", "Аккумулятор подключён")
		"reader":
			var u := CardPickUI.new()
			u.ids = Cards.LIST.keys()
			u.title = "Пробные карты. %s, %s" % [Cards.ZONE[site.zone], Game.clock()]
			u.note = "Права как в приказе. Открытую дверь та же карта закрывает. Карта охраны держит открытой, пока её не приложат снова."
			u.pick = swipe
			level.get_parent().open(u)
			return
		"exitb":
			d.st.press = true
			site.solve()
			for c in site.devs.values():
				if c.t == "ctrl" and site.dc(c) > 10 and absf(site.volt(c.id + ".EXIT") - site.volt(c.id + ".EG")) < .5 and site.circ.root(c.id + ".EXIT") in site.circ.volts:
					c.st.open = true
					_open_t = 4
			d.st.press = false
			Sfx.play("click")
		"firem", "emerg":
			d.st.trip = not d.st.get("trip", false)
			Game.toast.emit("Тревога! Цепь замка разорвана" if d.st.trip else "Тревога снята", "bad" if d.st.trip else "good")
			Sfx.play("beep")
		_: return
	after_change()


## Приложить карту к своему считывателю.
func swipe(card: String) -> void:
	var r := site.swipe(card, int(Game.minute))
	Sfx.play("bad" if not r.ok else ("good" if r.open else "door"), -4)
	Game.toast.emit(r.say, "good" if r.ok else "bad")
	if card == "petrov" and not r.dead: Game.award("petrov")
	if r.open: _open_t = 4
	after_change()
	if r.ok and r.open and not Checker._locked(site):
		for v in views.values(): v.turn()


func _insert(d: Dictionary, field: String, it: String, msg: String) -> void:
	if d.st.get(field, false):
		d.st[field] = false
		back(it, 1)
		Sfx.play("click")
		return
	if not spend(it, 1):
		Game.toast.emit("Нужно: " + Parts.item(it).n, "bad")
		return
	d.st[field] = true
	Sfx.play("crimp")
	Game.toast.emit(msg, "good")


## Перезагрузка лечит зависшее, а сброс калечит здоровое.
func reboot(id: String) -> void:
	var d: Dictionary = site.devs[id]
	if not site.has_power(d):
		Game.toast.emit("Оно и так выключено: питания нет", "think")
		return
	var was: bool = d.st.get("hung", false)
	d.st.hung = false
	Sfx.play("breaker")
	Game.toast.emit("Десять секунд тишины... Замигал! Половина ремонтов в мире выглядит так." if was else "Перезагрузил здоровое железо. Оно не поняло, но послушалось.", "good" if was else "think")
	Game.add_minutes(2)
	after_change()


func factory(id: String) -> void:
	if not site.has_power(site.devs[id]): return
	site.devs[id].st.hung = false
	Sfx.play("breaker")
	Game.add_minutes(30)
	site.note("reset", "Сбросил роутер до заводских: пароль и имя сети восстанавливал полчаса")
	after_change()


func hang_sign() -> void:
	var f := feed()
	if f.get("t", "") != "feed":
		return
	if f.on:
		Game.toast.emit("Сначала выключи рубильник, потом вешай плакат", "bad")
		return
	f.st.plaque = not f.st.get("plaque", false)
	Sfx.play("paper")
	after_change()


func _screen(p: Vector3) -> Vector2:
	return level.player.cam.unproject_position(to_global(p))


## Препод берёт и показывает. Помнится до сдачи, поэтому показ переживает выход из комнаты.
func show_me() -> void:
	if demo or not job.get("sol", []) or not free: return
	Game.help(key)
	demo = Demo.new()
	add_child(demo)
	demo.start(self)


func store() -> void:
	if job.is_empty() or key == "free": return
	Game.sites[key] = site.to_dict()
	Game.save()


## final: работу сдают, значит, штроб «на потом» уже не бывает.
func result(final := false) -> Dictionary:
	if final and _angry == 0:
		var n := site.waste(_before)
		if n > 40: site.note("waste", "Лишних дыр и штроб на %d см: никуда не ведут" % int(n * WallGrid.CELL * 100))
	return Jobs.check(site, job)


## Сколько клиент вычтет за ремонт стены.
func repair_bill() -> int:
	return int(site.waste(_before) * 12 / 100.0) * 100 if _angry > 1 else 0
