class_name Level
extends Node3D
## Основа локации: пол, стены, предметы, места для NPC, сетка путей и события.

const STEP := .25
var id := ""
var size := Vector2(10, 7)
var player: Player
var spots := []              # [{id, kind, pos, face, stand, user, only}]
var uses := []               # [{pos, r, text, act, node}]
var npcs: Array[Npc] = []
var entries := {}            # откуда пришёл -> [Vector2, yaw]
var exit_point := Vector2.ZERO
var work: WorkSite
var work_open := false       # задание получено, стену можно трогать
var dark := false
var base_light := .8
var astar := AStarGrid2D.new()
var env: Environment
var bench: PcView             # стол со сборкой компьютера
var bench_job := {}
var bench_key := ""
var os: OsSetup
var fills := []
var lamps := []              # [узел лампы, энергия]
var snow_floor := false
var _solid := []
var _t := 0.0
var _chat := {}


func build(_args: Dictionary) -> void:
	pass


## Игрок вошёл, экран открылся.
func arrived() -> void:
	pass


func create(level_id: String, args: Dictionary) -> Level:
	id = level_id
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070d1d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7f98e0")
	env.ambient_light_energy = .8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.sky = _sky("room")                         # фон остаётся цветом, комната видна только в отблесках
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	Settings.effects(env)
	env.ssao_radius = .55
	env.ssao_intensity = 1.6
	_grade(level_id)
	env.glow_intensity = .5
	env.glow_bloom = .04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color("#0c1838")
	env.fog_density = .012
	var e := WorldEnvironment.new()
	e.environment = env
	add_child(e)
	build(args)
	if not Settings.low and id != "street":
		Kit.motes(self, Vector3(size.x / 2, 1.5, size.y / 2), Vector3(size.x / 2 - .3, 1.1, size.y / 2 - .3), int(clampf(size.x * size.y * 1.6, 30, 110)))
	for m in find_children("*", "Mirror", true, false): m.look(env)
	Bake.run(self)
	_grid()
	return self


static var _skies := {}
static func _sky(n: String) -> Sky:
	if not _skies.has(n):
		var m := PanoramaSkyMaterial.new()
		m.panorama = load("res://assets/sky/%s.hdr" % n)
		var s := Sky.new()
		s.sky_material = m
		s.radiance_size = Sky.RADIANCE_SIZE_128
		_skies[n] = s
	return _skies[n]


## Цветокоррекция: [цвет теней, цвет светов, насыщенность, контраст]. Холод на улице, тепло в подвале.
const GRADE := {"dorm": ["#0a0818", "#fff2de", 1.12, 1.06], "kitchen": ["#0a0c14", "#fff0d8", 1.1, 1.05], "street": ["#040a22", "#f2f4ff", 1.1, 1.07], "corridor": ["#040818", "#f4f6ff", 1.08, 1.05],
	"class101": ["#050a18", "#f8f8ff", 1.08, 1.05], "hall": ["#040818", "#f4f6ff", 1.08, 1.05], "lab": ["#0c0812", "#fff0dc", 1.1, 1.07], "shop": ["#060c12", "#fff4e0", 1.14, 1.05], "client": ["#0a0814", "#fff4e6", 1.1, 1.05]}
func _grade(k: String) -> void:
	var g: Array = GRADE.get(k, GRADE.dorm)
	var gr := Gradient.new()
	gr.set_color(0, Color(g[0]))
	gr.set_color(1, Color(g[1]))
	var t := GradientTexture1D.new()
	t.gradient = gr
	env.adjustment_enabled = true
	env.adjustment_saturation = g[2]
	env.adjustment_contrast = g[3]
	env.adjustment_color_correction = t


func mirror(pos: Vector3, rot: Vector3, s: Vector2, ice := false) -> Mirror:
	var m := Mirror.new()
	add_child(m)
	m.position = pos
	m.rotation = rot
	return m.setup(s, ice)


# --- Строительство ---

func room(s: Vector2, h: float, look: Dictionary) -> void:
	size = s
	var up: Color = look.get("up", Color("#5674bc"))
	var low: Color = look.get("low", Color("#2f4c96"))
	var t: String = look.get("tex", "grain")
	var skip: Array = look.get("skip", [])          # стены, которые построит кто-то другой
	for x in int(ceil(s.x / 3)):                    # пол и потолок кусками: на кусок действует не больше 8 ламп
		for z in int(ceil(s.y / 3)):
			var w := Vector2(minf(3, s.x - x * 3), minf(3, s.y - z * 3))
			var p := Vector3(x * 3 + w.x / 2, 0, z * 3 + w.y / 2)
			Kit.box(self, Vector3(w.x, .1, w.y), p - Vector3(0, .05, 0), look.get("floor", Color("#33415f")), look.get("floor_tex", "tiles"), 0, .6)
			Kit.box(self, Vector3(w.x, .1, w.y), p + Vector3(0, h + .05, 0), look.get("ceil", Color("#18213c")), "grain", 0, .5)
	var gap: Array = look.get("gap", [])            # проём в северной стене: [от, до], над ним перемычка
	if gap: Kit.box(self, Vector3(gap[1] - gap[0], h - 2.2, .2), Vector3((gap[0] + gap[1]) / 2, (h + 2.2) / 2, -.1), up, t, 0, look.get("uv", .8))
	for side in 4:
		if side in skip: continue
		var ln := s.x if side < 2 else s.y
		var runs := [[0.0, ln]] if side or not gap else [[0.0, gap[0]], [gap[1], ln]]
		var bits := []
		for r in runs:
			var n := int(ceil((r[1] - r[0]) / 3))
			for i in n: bits.append([(r[1] - r[0]) / n, r[0] + (i + .5) * (r[1] - r[0]) / n])
		for b in bits:
			var w: float = b[0]
			var q: float = b[1]
			var pos: Vector3 = [Vector3(q, 0, -.1), Vector3(q, 0, s.y + .1), Vector3(-.1, 0, q), Vector3(s.x + .1, 0, q)][side]
			var sz := func(hh: float, th: float) -> Vector3: return Vector3(w, hh, th) if side < 2 else Vector3(th, hh, w)
			Kit.box(self, sz.call(h, .2), pos + Vector3(0, h / 2, 0), up, t, 0, look.get("uv", .8))
			if look.get("panel", true):
				Kit.box(self, sz.call(1.1, .24), pos + Vector3(0, .55, 0), low, look.get("low_tex", "panel"), .006, 1.0)
				Kit.box(self, sz.call(.06, .27), pos + Vector3(0, 1.12, 0), low.lightened(.12), "grain", .007)
			Kit.box(self, sz.call(.12, .28), pos + Vector3(0, .06, 0), low.darkened(.4), "wood", .006)
	if gap:
		wall_body(Rect2(-1, -.2, gap[0] + 1, .2))
		wall_body(Rect2(gap[1], -.2, s.x + 1 - gap[1], .2))
	else: wall_body(Rect2(-1, -1, s.x + 2, 1))
	wall_body(Rect2(-1, s.y, s.x + 2, 1))
	wall_body(Rect2(-1, -1, 1, s.y + 2))
	wall_body(Rect2(s.x, -1, 1, s.y + 2))


## Рабочая стена стоит у z = 0, слева и справа обычная стена.
func work_wall(j: Dictionary, k: String, x: float, look: Dictionary, free: bool, mat := "brick") -> void:
	var w := WorkSite.new()
	work = w
	add_child(w)
	w.position = Vector3(x, 0, 0)
	w.setup(j, k, self, look, free, mat)
	var ww: float = w.site.wall.w
	for r in [[0.0, x], [x + ww, size.x]]:
		if r[1] - r[0] < .02: continue
		var f := Kit.box(self, Vector3(r[1] - r[0], 2.7, .3), Vector3((r[0] + r[1]) / 2, 1.35, -.1), look.get("side", Color("#4a66ac")), look.get("tex", "grain"), 0, .8)
		f.name = "side"
	for q in [.25, .75]: fill(Vector3(x + ww * q, 1.75, 2.1), Color("#ffe2bc"), 1.15, 3.6)
	Kit.box(self, Vector3(ww, 2.7, .05), Vector3(x + ww / 2, 1.35, -.2), Color("#201a18"), "rawbrick", 0)


func wall_body(r: Rect2, h := 3.0) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(r.size.x, h, r.size.y)
	c.shape = s
	b.add_child(c)
	b.position = Vector3(r.get_center().x, h / 2, r.get_center().y)
	add_child(b)


## Предмет занимает место: сквозь него не ходят ни игрок, ни NPC.
func block(center: Vector2, s: Vector2) -> void:
	var r := Rect2(center - s / 2, s)
	_solid.append(r)
	wall_body(r, 1.4)


func lamp(pos: Vector3, rot := 0.0, warm := false, e := 2.6, shadow := true) -> void:
	lamps.append([Props.tube_lamp(self, pos, rot, warm, e, shadow and Settings.q > (1 if lamps.any(func(q): return q[2]) else 0)), e, shadow])
	if shadow: fill(pos - Vector3(0, .5, 0), Color("#ffcf94") if warm else Color("#b8ceff"), .7, 4.5)


## Мягкий свет без теней, чтобы верх стен не проваливался в черноту.
func fill(pos: Vector3, c: Color, e: float, r: float) -> void:
	var l := Kit.lamp_light(self, pos, c, e, r)
	l.light_cull_mask = 0xFFFFF & ~Mirror.HAND                          # руку игрока не слепит: она бывает в ладони от этой лампы
	fills.append([l, e])


func use(pos: Vector3, text, act: Callable, r := 1.9, node: Node3D = null) -> Dictionary:
	var u := {"pos": pos, "text": text, "act": act, "r": r, "node": node}
	uses.append(u)
	return u


## Предмет, который комментирует студент.
func look(pos: Vector3, name: String, key: String) -> void:
	use(pos, name, func(): Game.toast.emit(Game.talk.props[key].pick_random(), "think"))


func spot(kind: String, pos: Vector2, face := 0.0, stand := Vector2.INF, only := []) -> void:
	var s := {"id": spots.size(), "kind": kind, "pos": pos, "face": face, "user": null}
	if stand != Vector2.INF: s.stand = stand
	if only: s.only = only
	spots.append(s)


func _grid() -> void:
	astar.region = Rect2i(0, 0, int(size.x / STEP), int(size.y / STEP))
	astar.cell_size = Vector2(STEP, STEP)
	astar.offset = Vector2(STEP, STEP) / 2
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for r in _solid:
		var g: Rect2 = r.grow(.16)
		for x in range(int(g.position.x / STEP), int(g.end.x / STEP) + 1):
			for y in range(int(g.position.y / STEP), int(g.end.y / STEP) + 1):
				if astar.is_in_boundsv(Vector2i(x, y)):
					astar.set_point_solid(Vector2i(x, y))


func cell(p: Vector2) -> Vector2i:
	var c := Vector2i(int(p.x / STEP), int(p.y / STEP)).clamp(Vector2i.ZERO, astar.region.size - Vector2i.ONE)
	if not astar.is_point_solid(c): return c
	for r in range(1, 12):
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var k := c + Vector2i(x, y)
				if astar.is_in_boundsv(k) and not astar.is_point_solid(k) and Vector2(x, y).length() < bd:
					best = k
					bd = Vector2(x, y).length()
		if best.x >= 0: return best
	return c


func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var p := astar.get_point_path(cell(a), cell(b))
	if p.size() > 1: p.remove_at(0)
	return p


# --- NPC ---

func populate() -> void:
	for n in ["te", "t2", "t3", "t4", "gu", "ro", "di", "ai", "sa", "se"]:
		if whereabouts(n) == id:
			spawn(n)


## Где человек сейчас. Пока турникет не стоит, Амперыч после пар возится с ним у входа.
static func whereabouts(who: String) -> String:
	if who == "te" and Game.gate_open() and Game.phase() == "free" and Game.minute < 1260: return "corridor"
	return Brain.place(who, Game.day, Game.phase(), int(Game.minute))


func spawn(who: String, at := Vector2.INF) -> Npc:
	var n := Npc.new()
	add_child(n)
	n.start(who, self)
	npcs.append(n)
	if at == Vector2.INF:
		var free := spots.filter(func(s): return s.user == null and who in s.get("only", [who]) and s.kind != "sleep")
		if free:
			var s: Dictionary = free[(npcs.size() * 7 + who.hash()) % free.size()]
			at = s.get("stand", s.pos)
		else:
			at = size / 2
	var c := astar.get_point_position(cell(at))
	n.position = Vector3(c.x, 0, c.y)
	n.rotation.y = randf() * TAU
	return n


func gone(n: Npc) -> void:
	n.save_memory()
	n._free()
	npcs.erase(n)
	n.queue_free()


func event(ev: String, pos: Vector3) -> void:
	for n in npcs.duplicate():
		n.event(ev, pos)


## Двое пришли в одну точку для разговора: завязывается беседа.
func chat_arrived(n: Npc) -> void:
	for m in npcs:
		if m != n and m.spot and m.spot.kind == "chat" and m.spot.pos.distance_to(n.spot.pos) < 2.2 and not _chat:
			_chat = {"a": m, "b": n, "lines": Brain.CHAT.pick_random(), "i": 0, "t": 3.0}
			return


func _process(dt: float) -> void:
	_t += dt
	if _chat:
		if not is_instance_valid(_chat.a) or not is_instance_valid(_chat.b):
			_chat = {}
		else:
			var a: Npc = _chat.a
			var b: Npc = _chat.b
			if a.spot and b.spot and a.path.is_empty() and b.path.is_empty() and a.hold_t <= 0 and b.hold_t <= 0:
				a.look_at_pos = b.global_position + Vector3(0, 1.5, 0)
				b.look_at_pos = a.global_position + Vector3(0, 1.5, 0)
				_chat.t -= dt
				if _chat.t < 0:
					if _chat.i >= _chat.lines.size():
						_chat = {}
					else:
						(a if _chat.i % 2 == 0 else b).say(_chat.lines[_chat.i])
						_chat.i += 1
						_chat.t = 3.4
			elif not a.spot or not b.spot:
				_chat = {}
	if _t > 40:                    # каждые полчаса игры люди расходятся по расписанию
		_t = 0
		var here := {}
		for n in npcs.duplicate():
			here[n.who] = true
			if not n.fixed and n.errand == "" and not n.talking and whereabouts(n.who) != id and not id in ["client", "hall"]:
				n._free()
				n.errand = "leave"
				n.go(exit_point)
		if not id in ["client", "hall"]:
			for w in ["te", "t2", "t3", "t4", "gu", "ro", "di", "ai", "sa", "se"]:
				if not here.has(w) and whereabouts(w) == id:
					spawn(w, exit_point)
					break


# --- Свет ---

func set_dark(on: bool) -> void:
	if on == dark: return
	dark = on
	for l in lamps:
		var n: Node3D = l[0]
		n.get_node("light").light_energy = l[1] * (.0 if on else 1.0)
		if n.has_node("beam"): n.get_node("beam").visible = not on
		n.get_child(1).visible = not on
	for l in fills: l[0].light_energy = 0.0 if on else l[1]
	env.ambient_light_energy = .16 if on else base_light
	if player: player.torch.light_energy = 3.0 if on else 0.0
	if on and work: event("dark", player.global_position if player else Vector3.ZERO)


## Где стоит рубильник (перед вводом на рабочей стене).
func switch_spot() -> Vector2:
	if work:
		var p := work.feed_pos()
		return Vector2(p.x, p.z + .7)
	return size / 2


func npc_at_switch(n: Npc) -> void:
	if not work: return
	var r := n.brain.at_switch(work.has_plaque())
	n.say(r.say)
	n.pose = "work"
	n.hold_t = 1.5
	if r.flip: work.npc_flip(n)
	n.brain.once("dark")


# --- Что умеют отдельные локации ---

func start_lesson() -> void: pass
func open_work() -> void: pass
func hand_in() -> void: pass
func autosolve() -> void: pass
func restart_work() -> void: pass
func client_talk() -> void: pass
func graded(_score: float, _goals: Array, _log: Array) -> void: pass


func bench_result(_score: float, _goals: Array, _log: Array) -> void: pass


# --- Стол с компьютером ---

func add_bench(job: Dictionary, k: String, pos: Vector3, rot := 0.0) -> void:
	bench_job = job
	bench_key = k
	Props.table(self, pos, rot, Vector3(1.7, .78, .75))
	var b := PcBuild.new()
	os = OsSetup.new(job.get("home", false), job.get("virus", false))
	var s: Dictionary = Game.flags.get("bench", {})
	if k != "" and s.get("key", "") == k:
		b.from_dict(s.build)
		os.from_dict(s.os)
	elif not "build" in job.get("stages", ["build"]): b.solve()
	bench = PcView.new()
	add_child(bench)
	bench.position = pos + Vector3(0, .811, 0)
	bench.rotation.y = rot
	bench.setup(b, "ФОТО" if job.get("home", false) else "АРХИВ")


## Недоделанная сборка ждёт, даже если выйти из комнаты.
func save_bench() -> void:
	if bench_key == "": return
	Game.flags["bench"] = {"key": bench_key, "build": bench.build.to_dict(), "os": os.to_dict()}
	Game.save()


func open_bench() -> void:
	var m: Main = get_parent()
	if not bench.build.done:
		var u := BenchUI.new()
		u.view = bench
		m.open(u)
	elif "os" in bench_job.stages and not os.done:
		var o := OsUI.new()
		o.os = os
		m.open(o)
	else: bench_done()


## Всё снять со стола и собрать с нуля. Вместе с работой уходит и штраф за помощь.
func restart_bench() -> void:
	Game.flags.erase("bench")
	if Game.helped(bench_key): Game.forget_help()
	bench_key = ""
	var m: Main = get_parent()
	m.close_all()
	m.go("lab", "bench", {"train": 11} if get("_bench_train") else {})


func bench_done() -> void:
	var goals := []
	var log := []
	var sum := 0.0
	if "build" in bench_job.stages:
		sum += bench.build.score()
		log += bench.build.log
		goals += [{"t": "Компьютер включается, диски видны", "ok": true}, {"t": "Собрано без ударов и статики", "ok": not log.any(func(l): return l.p >= 15 and not l.text.begins_with("Кулер")), "why": "Кабель из розетки, браслет на руку, потом детали"}]
	if "os" in bench_job.stages:
		sum += os.score()
		log += os.log
		goals += [{"t": "Система установлена и обновлена", "ok": true}, {"t": "Чужие данные целы", "ok": not os.log.any(func(l): return l.text.begins_with("Стёр")), "why": "Стёрт диск с наклейкой"},
			{"t": "Пароль, драйвер и обновления без дыр", "ok": not os.log.any(func(l): return l.text.begins_with("Пароль") or l.text.begins_with("Скачал") or l.text.begins_with("Отключил")), "why": "Дыру видно в замечаниях"}]
	Game.flags.erase("bench")
	bench_key = ""
	bench_result(sum / bench_job.stages.size(), goals, log)


func leaving() -> void:
	for n in npcs: n.save_memory()
	if work: work.store()
