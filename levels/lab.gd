extends Level
## Подвал: рабочая стена для практики. После пар можно тренироваться на любом пройденном задании.

const LOOK := {"tex": "brick", "tint": Color("#dfe6ff"), "side": Color("#c9d0ea"), "raw": "rawbrick", "scale": .7}
var _bench_train := false
var _train_day := 0          # какой день повторяют, 0 если это не тренировка


func build(a: Dictionary) -> void:
	var day: int = a.get("train", Game.day)
	var job := Jobs.practice(day)
	var train: bool = a.has("train")
	_train_day = day if train else 0
	room(Vector2(10.5, 7), 2.7, {"up": Color("#c9d0ea"), "low": Color("#4a5a8a"), "tex": "brick", "floor": Color("#4a4f60"), "floor_tex": "grain", "skip": [0], "ceil": Color("#1a1f30")})
	if job.has("kind") or (Game.phase() != "practice" and not train):
		if not job.has("kind") or Game.phase() != "practice" or train: job = {"title": "Свободная стена", "goals": [], "pre": Jobs.panel(), "give": {}, "manual": "chase"}
		else: job = {"title": "Учебная стена", "goals": [], "pre": Jobs.panel(), "give": {}, "manual": job.manual}
	job.day = day
	var k := "free" if job.goals.is_empty() else ("train:%d" if train else "lab:%d") % day       # свободная стена это не задание, её не храним
	work_wall(job, k, 3.0, LOOK, true)
	if train and day != 11: work_open = true
	Props.table(self, Vector3(1.0, 0, 3.2), PI / 2, Vector3(2.4, .85, .7))
	block(Vector2(1.0, 3.2), Vector2(.75, 2.4))
	for i in 3: Props.crate(self, Vector3(.95, .88, 2.5 + i * .55), PI / 2, .3, ["ВАГО", "C16", "RJ-45"][i])
	Props.shelf(self, Vector3(10.2, 0, 4.6), -PI / 2, 2.2, 2.0)
	block(Vector2(10.2, 4.6), Vector2(.55, 2.3))
	for i in 8: Props.reel(self, Vector3(10.15, .18 + (i % 4) * .46, 3.9 + (i / 4) * .8), PI / 2, [Color("#dfe4ee"), Color("#2f7bff"), Color("#2a2f40"), Color("#e08a2a")][i % 4], .16)
	Props.rack(self, Vector3(9.6, 0, .55), 0)
	block(Vector2(9.6, .55), Vector2(.75, .7))
	var own: bool = train and day == 11
	add_bench(Jobs.practice(11), "train:11" if own else ("lab:11" if _bench_day() else ""), Vector3(10.05, 0, 2.35), -PI / 2)
	block(Vector2(10.05, 2.35), Vector2(.8, 1.7))
	use(Vector3(9.9, 1.0, 2.35), "Стол сборки", func():
		if own or _bench_day(): open_bench()
		else: Game.toast.emit("Корпус без крышки. Рано: сервер собирают на одиннадцатый день." if Game.day < 11 else "Потренироваться можно с компьютера у дальней стены.", "think"))
	_bench_train = own
	Props.ladder(self, Vector3(8.6, 0, 6.3), .3)
	block(Vector2(8.6, 6.3), Vector2(.7, .8))
	Props.table(self, Vector3(6.2, 0, 6.5), PI, Vector3(1.8, .78, .65))
	block(Vector2(6.2, 6.5), Vector2(1.8, .65))
	Props.computer(self, Vector3(6.0, .81, 6.5), PI)
	Props.chair(self, Vector3(6.0, 0, 5.75), 0)
	Props.skeleton(self, Vector3(.7, 0, 5.8), PI * .7)
	block(Vector2(.7, 5.8), Vector2(.6, .6))
	Kit.poster(self, "stop", Vector3(.7, 1.8, .08), .6)
	Kit.poster(self, "t568", Vector3(1.9, 1.8, .08), .9)
	Kit.poster(self, "order", Vector3(8.4, 1.8, .08), .7)
	Kit.poster(self, "iron", Vector3(10.47, 1.7, 2.6), .7, -PI / 2)
	Props.pipes(self, 2.55, .1, 10.4, 6.8)
	Kit.box(self, Vector3(4.2, .012, .1), Vector3(5.0, .006, 1.75), Color("#f1b51e"), "hazard", 0, 1)
	Props.door(self, Vector3(2.6, 0, 6.97), PI, Color("#5a4a34"), "НАВЕРХ")
	for q in [[2.6, 1.9], [5.2, 1.9], [7.8, 1.9], [3.0, 5.0], [7.4, 5.0]]: lamp(Vector3(q[0], 2.4, q[1]), 0, true, 2.9, q[1] < 3)
	entries = {"": [Vector2(2.6, 6.1), -.35], "work": [Vector2(5.0, 2.4), 0.0], "bench": [Vector2(9.0, 2.35), -PI / 2]}
	exit_point = Vector2(2.6, 6.4)
	use(Vector3(2.6, 1.2, 6.9), "Наверх, в коридор", func(): get_parent().go("corridor", "lab"))
	use(Vector3(6.0, 1.15, 6.5), _pc_text, _pc)
	look(Vector3(.7, 1.5, 5.8), "Петров", "skel")
	look(Vector3(9.6, 1.3, .9), "Стойка", "rack")
	look(Vector3(8.6, 1.2, 6.3), "Стремянка", "ladder")
	spot("work", Vector2(2.2, 1.6), .6, Vector2.INF, ["te", "t2", "t3", "t4"])
	for q in [["look", Vector2(2.4, 2.9), 2.5], ["look", Vector2(7.9, 2.9), -2.4], ["look", Vector2(5.4, 3.7), PI], ["work", Vector2(1.8, 3.4), -PI / 2], ["chat", Vector2(4.4, 5.0), PI / 2], ["chat", Vector2(5.4, 5.0), -PI / 2], ["phone", Vector2(9.3, 5.9), PI], ["clean", Vector2(7.6, 5.2), 0.0], ["sit", Vector2(6.0, 5.75), 0.0]]:
		spot(q[0], q[1], q[2])


func _bench_day() -> bool:
	return Game.day == 11 and Game.phase() == "practice"


func bench_result(score: float, goals: Array, log: Array) -> void:
	if _bench_day() and not _bench_train: graded(score, goals, log)
	else: get_parent().open(_card(score, goals, log, "Тренировка, в журнал не идёт."))


func arrived() -> void:
	if Game.phase() == "practice" and not work_open:
		if Game.sites.has("lab:%d" % Game.day): open_work()
		else: Game.toast.emit(Game.talk.first_task, "think")


func open_work() -> void:
	if Jobs.practice(Game.day).has("kind") and Game.phase() == "practice":
		Game.toast.emit("Компьютер у дальней стены включён" if Game.day == 13 else "Корпус и детали на столе справа, у стеллажа", "")
		return
	work_open = true
	get_parent().attach_work()


func _pc_text() -> String:
	if Game.day == 13 and Game.phase() == "practice": return "База СКУД: раздать права"
	return "Компьютер: тренировка на пройденных работах"


func _pc() -> void:
	var m: Main = get_parent()
	if Game.day == 13 and Game.phase() == "practice":
		m.open(AccessUI.new())
		return
	if Game.phase() == "practice":
		Game.toast.emit("Сначала практика, потом развлечения", "think")
		return
	m.open(TrainUI.new())


func restart_work() -> void:
	if Game.helped(work.key): Game.forget_help()
	Game.sites.erase(work.key)
	var m: Main = get_parent()
	work.job = {}
	m.go("lab", "work", {"train": _train()} if _train() else {})
	if not _train():
		await get_tree().create_timer(.1).timeout


func _train() -> int:
	return _train_day


func autosolve() -> void:
	if not work_open:
		bench.build.solve()
		bench.sync()
		os.solve()
		bench_done()
		return
	var s := Jobs.build(work.job)
	Robot.run(s, work.job.get("sol", []))
	Checker.inspect(s)
	Game.sites[work.key] = s.to_dict()
	var t := _train()
	work.job = {}
	get_parent().go("lab", "work", {"train": t} if t else {})


func hand_in() -> void:
	var r := work.result(true)
	if _train() or work.job.goals.is_empty():
		get_parent().open(_card(r.score, r.goals, work.site.log, "Тренировка, в журнал не идёт."))
		return
	graded(r.score, r.goals, work.site.log)


func graded(score: float, goals: Array, log: Array) -> void:
	var m: Main = get_parent()
	var full := score
	if Game.helped(): score *= .5
	var g := Game.grade_practice(score)
	var note := "Работа на %d, помощь препода -50%%.\n" % full if Game.helped() else ""
	if not Game.helped() and not Jobs.practice(Game.day).has("kind"): Game.praise(score, log, work.site, work._pre_cabs)
	Game.forget_help()
	if score >= 70: event("good", Vector3(5, 0, 2))
	Game.sites.erase(work.key)
	work.job = {}
	work_open = false
	m.hud.set_work(null)
	Game.add_minutes(120)
	Game.finish_stage()
	Sfx.play("good" if score >= 55 else "bad")
	var c: Screen = _card(score, goals, log, note + "Практика %d, тест %d. За день: %d из 100." % [score, Game.test_score(), g])
	m.open(c)
	c.closed.connect(func(): m.talk(Game.teacher(), [People.after_practice(score), Game.talk.to_exam if Game.phase() == "exam" else Game.talk.go_home.pick_random()]), CONNECT_DEFERRED)


func _card(score: float, goals: Array, log: Array, note: String) -> Screen:
	var c := ResultUI.new()
	c.score = score
	c.goals = goals
	c.log = log
	c.note = note
	return c
