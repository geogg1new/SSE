extends Level
## Вход в колледж после пар: Амперыч попросил помочь с турникетом. Стена рабочая, материалы его.

const KEY := "side:gate"
const PAY := 7000


func build(_a: Dictionary) -> void:
	room(Vector2(8.6, 5.4), 2.7, {"up": Color("#5674bc"), "low": Color("#2f4c96"), "skip": [0]})
	work_wall(Jobs.side("gate"), KEY, 1.8, {"tex": "grain", "tint": Color("#5674bc"), "side": Color("#5674bc"), "raw": "rawbrick"}, true)
	work_open = true
	Props.door(self, Vector3(.03, 0, 2.6), PI / 2, Color("#6a1f30"), "ВЫХОД", "турникет:\nскоро")
	look(Vector3(.1, 1.2, 2.6), "Дверь на улицу", "window")
	Props.door(self, Vector3(8.57, 0, 3.6), -PI / 2, Color("#5a4a34"), "КОРИДОР")
	use(Vector3(8.5, 1.2, 3.6), "В коридор (работа сохранится)", func(): get_parent().go("corridor", "hall"))
	Props.table(self, Vector3(2.4, 0, 4.7), 0, Vector3(1.5, .95, .55))
	block(Vector2(2.4, 4.7), Vector2(1.5, .55))
	Props.computer(self, Vector3(2.1, .98, 4.7), 0, Color("#2fae66"))
	Kit.text(self, "ВАХТА", Vector3(2.4, .6, 4.41), .16, UI.WHITE, PI)
	for i in 3: Props.crate(self, Vector3(7.7, .22 + i * .42, 1.2), .2 * i, .42, ["ТРИПОД", "НЕ КАНТОВАТЬ", "ОЙ"][i])
	block(Vector2(7.7, 1.2), Vector2(.6, .6))
	Props.plant(self, Vector3(8.0, 0, 4.9), .9)
	block(Vector2(8.0, 4.9), Vector2(.4, .4))
	Kit.poster(self, "stop", Vector3(6.0, 1.7, 5.37), .7, PI)
	Kit.poster(self, "plan", Vector3(4.4, 1.7, 5.37), .9, PI)
	Props.pipes(self, 2.55, .1, 8.5, 5.2)
	for q in [[2.4, 1.8], [6.0, 1.8], [4.2, 4.2]]: lamp(Vector3(q[0], 2.4, q[1]), 0, false, 2.8, q[1] < 3)
	entries = {"": [Vector2(6.6, 3.4), .5], "work": [Vector2(4.0, 2.3), 0.0]}
	exit_point = Vector2(8.0, 3.6)
	for q in [["look", Vector2(6.8, 2.2), -2.3], ["look", Vector2(3.6, 3.5), PI], ["work", Vector2(7.0, 1.3), PI / 2], ["phone", Vector2(5.6, 4.6), 0.0]]: spot(q[0], q[1], q[2])


func populate() -> void:
	var n := spawn("te", Vector2(5.4, 3.0))
	n.brain.greeted = true


func arrived() -> void:
	if Game.flags.has("gate_seen"): return
	Game.flags["gate_seen"] = true
	get_parent().talk("te", ["Тумба тяжёлая, я её подержу. Остальное твоё. Материалы в коробках, цели на Tab.", "Турникету нужны две пары проводов. Одна кормит тумбу, вторая держит планку. Перепутаешь, и планка либо не держит, либо не отпускает."])


func client_talk() -> void:
	var m: Main = get_parent()
	m.talk("te", ["Ну как? Крутится?"], [["Готово, принимай", func(): m.open(TaskUI.new())], ["Покажи, а я повторю", func(): work.show_me()], ["Ещё работаю", null]])


func restart_work() -> void:
	Game.sites.erase(KEY)
	work.job = {}
	get_parent().go("hall", "work")


func autosolve() -> void:
	var s := Jobs.build(work.job)
	Robot.run(s, work.job.sol)
	Checker.inspect(s)
	Game.sites[KEY] = s.to_dict()
	work.job = {}
	get_parent().go("hall", "work")


## Недоделанный турникет не сдаётся: завтра через него пойдут люди.
func hand_in() -> void:
	var m: Main = get_parent()
	var r := work.result(true)
	if not r.done:
		var bad: Array = r.goals.filter(func(g): return not g.ok)
		m.talk("te", ["Рано. %s: %s." % [bad[0].t, bad[0].why.to_lower()], "Утром тут пойдёт весь колледж. Доделывай."])
		return
	var pay := int(PAY * r.score / 10000.0) * 100
	if work.demo: work.demo.stop()
	Game.praise(r.score, work.site.log, work.site, work._pre_cabs)
	Game.sites.erase(KEY)
	work.job = {}
	work_open = false
	m.hud.set_work(null)
	Game.money += pay
	Game.flags["gate"] = true
	Game.flags["gate_new"] = true
	Game.flags.erase("show")
	Game.add_minutes(90)
	var n := m.npc_of("te")
	if n: n.brain.like(4)
	Game.award("gate")
	Game.save()
	Sfx.play("cash")
	var u := ResultUI.new()
	u.title = "Турникет стоит"
	u.score = r.score
	u.goals = r.goals
	u.log = []
	u.note = "Амперыч заплатил %d тг из своих.\n\nВ журнал не идёт: это помощь, а не практика." % pay
	m.open(u)
	u.closed.connect(func(): m.go("corridor", "hall"), CONNECT_DEFERRED)
