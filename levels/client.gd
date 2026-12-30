extends Level
## Заказ у клиента. Комната зависит от клиента, стена и задание от заказа.

const DECOR := {
	"village_bg": {"tex": "logs", "tint": Color("#d09a62"), "floor": Color("#8a5a34"), "ft": "planks", "warm": true},
	"glam_bg": {"tex": "grain", "tint": Color("#d97fb0"), "floor": Color("#a08cae"), "ft": "tiles", "warm": true},
	"gym_bg": {"tex": "blocks", "tint": Color("#a8b0c4"), "floor": Color("#2a2f3c"), "ft": "grain", "warm": false},
	"office_bg": {"tex": "grain", "tint": Color("#93a3c6"), "floor": Color("#5a6480"), "ft": "fabric", "warm": false},
	"zhk_bg": {"tex": "grain", "tint": Color("#7ab0a0"), "floor": Color("#5a6470"), "ft": "tiles", "warm": false},
	"shop_bg": {"tex": "tiles", "tint": Color("#c9b283"), "floor": Color("#7a5a48"), "ft": "tiles", "warm": true},
	"flat_bg": {"tex": "stripes", "tint": Color("#8a9ad0"), "floor": Color("#7a5236"), "ft": "planks", "warm": true},
}
var order := {}
var c := {}


func build(a: Dictionary) -> void:
	order = a.order
	c = Game.client(order.client)
	var d: Dictionary = DECOR[c.bg]
	var job: Dictionary = Jobs.orders()[order.job]
	var pc: bool = job.has("kind")
	job.need = Jobs.needs(order)
	job.sym = order.sym
	job.title = order.title
	var wood: bool = d.tex == "logs"
	if job.get("yard", false):
		_yard()
		work_wall(job, PhoneUI.key_of(order), 1.8, {"tex": "brick", "tint": Color("#c98a6a"), "side": Color("#c98a6a"), "raw": "rawbrick"}, false)
		work_open = true
		_ways()
		return
	room(Vector2(8.4, 5.6), 2.7, {"up": d.tint, "low": d.tint.darkened(.35), "tex": d.tex, "low_tex": "planks" if wood else "panel", "panel": not wood, "floor": d.floor, "floor_tex": d.ft, "skip": [0]})
	work_wall(job, PhoneUI.key_of(order), 1.8, {"tex": d.tex, "tint": d.tint, "side": d.tint, "raw": "rawbrick" if not wood else "wood"}, false, "logs" if wood else "brick")
	work_open = not pc
	if pc:
		add_bench(job, PhoneUI.key_of(order), Vector3(4.2, 0, .62))
		block(Vector2(4.2, .62), Vector2(1.7, .8))
		use(Vector3(4.2, 1.0, .7), "Компьютер клиента", open_bench)
	_decor(c.bg)
	Props.door(self, Vector3(1.0, 0, 5.57), PI, Color("#5a3a2a"), "ВЫХОД")
	_ways()
	for q in [[2.2, 1.7], [4.6, 1.7], [4.2, 4.2]]: lamp(Vector3(q[0], 2.4, q[1]), 0, d.warm, 2.8, q[1] < 3)
	Kit.box(self, Vector3(4.0, .012, .9), Vector3(3.8, .006, .55), Color("#59637a"), "fabric", 0)


func _ways() -> void:
	use(Vector3(1.0, 1.2, 5.5), "Уехать (работа сохранится)", _leave)
	entries = {"": [Vector2(1.6, 4.4), -.5], "work": [Vector2(3.8, 2.3), 0.0]}
	exit_point = Vector2(1.0, 4.9)
	for q in [["look", Vector2(6.6, 2.4), -2.3], ["look", Vector2(4.2, 3.4), PI], ["look", Vector2(1.0, 2.6), 2.3], ["phone", Vector2(6.4, 3.7), -1.0], ["work", Vector2(7.2, 2.9), PI / 2]]: spot(q[0], q[1], q[2])


## Двор: фасад, снег, навес над щитом. Работа та же, только пальцы мёрзнут.
func _yard() -> void:
	size = Vector2(8.4, 5.6)
	snow_floor = true
	base_light = .55
	for x in 3:
		for z in 2: Kit.box(self, Vector3(2.8, .1, 2.8), Vector3(1.4 + x * 2.8, -.05, 1.4 + z * 2.8), Color("#c9d6f2"), "snow", 0, .5)
	Kit.box(self, Vector3(60, .1, 40), Vector3(4, -.12, 8), Color("#8fa2cc"), "snow", 0, .3)
	Kit.box(self, Vector3(8.4, 2.3, .3), Vector3(4.2, 3.85, -.1), Color("#c98a6a"), "brick", 0, .8)
	Kit.box(self, Vector3(8.7, .12, .7), Vector3(4.2, 5.05, .1), Color("#e6eefc"), "snow", .012)
	Kit.box(self, Vector3(1.75, .05, .5), Vector3(2.7, 2.66, .25), Color("#5a6a8a"), "metal", .008)      # навес над щитом
	Kit.box(self, Vector3(1.8, .05, .54), Vector3(2.7, 2.7, .25), Color("#e6eefc"), "snow", .008)
	for r in [Rect2(-1, -1, 10.4, 1), Rect2(-1, 5.6, 10.4, 1), Rect2(-1, -1, 1, 7.6), Rect2(8.4, -1, 1, 7.6)]: wall_body(r)
	for i in 12:                                                                                            # забор
		Kit.box(self, Vector3(.6, 1.5, .05), Vector3(.35 + i * .7, .75, 5.75), Color("#5a4030"), "planks", .008)
		if i < 8:
			for x in [-.15, 8.55]: Kit.box(self, Vector3(.05, 1.5, .6), Vector3(x, .75, .4 + i * .7), Color("#5a4030"), "planks", .008)
	for i in 3: Props.building(self, Vector3(-6 + i * 10, 0, 17), Vector3(7.5, 8 + i * 2, 5), PI, "blocks", Color("#5a668c"), .5)
	Props.van(self, Vector3(4.6, 0, 8.6), PI)
	Props.tree(self, Vector3(7.7, 0, 4.7), 3.2)
	block(Vector2(7.7, 4.7), Vector2(.5, .5))
	Props.street_lamp(self, Vector3(.7, 0, 3.4))
	fill(Vector3(4.0, 2.6, 2.6), Color("#ffd28a"), 1.5, 5.5)
	Props.generator_sign(self, "ВЫХОД", Vector3(1.0, 1.7, 5.7), Color("#2456d8"), PI)
	env.background_color = Color("#101d44")
	env.sky = _sky("night")
	env.background_mode = Environment.BG_SKY
	env.fog_sky_affect = .0
	env.fog_light_color = Color("#1a2a5a")
	env.ambient_light_energy = base_light
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#8fb0ff")
	moon.light_energy = .5
	moon.rotation = Vector3(-.8, .5, 0)
	moon.shadow_enabled = not Settings.low
	moon.directional_shadow_max_distance = 16
	add_child(moon)
	var sn := Kit.dust(self, Vector3(4.2, 5, 4.4), 90, Color(.95, .97, 1, 1), .06)
	sn.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sn.emission_box_extents = Vector3(6, .5, 3.6)
	sn.lifetime = 6
	sn.preprocess = 6
	sn.gravity = Vector3(.1, -.05, 0)
	sn.direction = Vector3.DOWN
	sn.spread = 20
	sn.initial_velocity_min = .7
	sn.initial_velocity_max = 1.0


func populate() -> void:
	var n := spawn(c.face, Vector2(3.4, 3.4))
	n.brain.greeted = true


func arrived() -> void:
	if not order.get("met", false):
		order.met = true
		get_parent().talk(c.face, [c.say.start, order.sym])


func client_talk() -> void:
	get_parent().talk(c.face, [order.sym], [["Работаю, скоро", null]] + ([["Готово, принимайте", func(): get_parent().open(TaskUI.new())]] if work_open else []) + [["Почему так долго? Потому что по правилам", func(): get_parent().talk(c.face, [Game.lox.nod.pick_random()])]])


func _decor(bg: String) -> void:
	Props.window(self, Vector3(5.6, 1.6, 5.58), PI, 1.6)
	match bg:
		"village_bg":
			Props.table(self, Vector3(7.6, 0, 1.4), PI / 2)
			Props.bench(self, Vector3(6.6, 0, 5.1), PI)
			Props.rug(self, Vector3(4.2, 0, 3.4), Vector2(2.4, 1.6), Color("#a52a3a"))
			Kit.poster(self, "rug", Vector3(8.38, 1.6, 3.4), 1.7, -PI / 2)
			Kit.cyl(self, .16, .34, Vector3(7.6, .98, 1.4), Color("#d8a03a"), "metal", .008, .11)
			block(Vector2(7.6, 1.4), Vector2(.7, 1.4))
		"glam_bg":
			Props.sofa(self, Vector3(7.8, 0, 3.0), -PI / 2)
			Props.plant(self, Vector3(7.8, 0, .7), 1.1)
			Props.rug(self, Vector3(4.6, 0, 3.4), Vector2(2.2, 1.6), Color("#e07ab0"))
			var r := TorusMesh.new()
			r.inner_radius = .22
			r.outer_radius = .27
			Kit.add(self, r, Kit.mat(Color("#fff2f8"), "", 0, 0, 2.5), Vector3(6.9, 1.6, 4.9), Vector3(PI / 2, .3, 0))
			Kit.cyl(self, .02, 1.4, Vector3(6.9, .7, 4.9), Color("#c9cfdb"), "metal", .005)
			block(Vector2(7.8, 3.0), Vector2(.9, 1.9))
		"gym_bg":
			Props.barbell(self, Vector3(7.3, 0, 1.6), -PI / 2)
			Props.barbell(self, Vector3(6.8, 0, 4.3), PI)
			Kit.text(self, "БОЛЬ ЭТО ДАННЫЕ", Vector3(8.38, 1.9, 3.0), .3, UI.BAD, -PI / 2)
			block(Vector2(7.3, 1.6), Vector2(1.4, 2.0))
		"office_bg":
			for z in [1.5, 3.3]:
				Props.desk(self, Vector3(7.6, 0, z), PI / 2)
				Props.computer(self, Vector3(7.6, .75, z), -PI / 2)
				Props.chair(self, Vector3(6.95, 0, z), PI / 2)
				block(Vector2(7.6, z), Vector2(.6, 1.2))
			Props.vending(self, Vector3(7.7, 0, 4.9), PI)
			Kit.poster(self, "plan", Vector3(8.38, 1.8, 2.4), 1.0, -PI / 2)
		"zhk_bg":
			Props.locker(self, Vector3(8.1, 0, 1.6), -PI / 2)
			Props.plant(self, Vector3(7.9, 0, 3.0), .9)
			Kit.poster(self, "limit", Vector3(8.38, 1.8, 3.0), .8, -PI / 2)
			Kit.poster(self, "stop", Vector3(8.38, 1.8, 4.0), .6, -PI / 2)
			block(Vector2(8.1, 1.6), Vector2(.5, 1.4))
		"shop_bg":
			Props.table(self, Vector3(7.6, 0, 2.2), PI / 2, Vector3(2.4, .95, .7), Color("#c9d3e6"))
			Props.fridge(self, Vector3(7.9, 0, 4.7), -PI / 2)
			Kit.cyl(self, .17, .6, Vector3(7.6, 1.3, 1.6), Color("#a5562c"), "fabric", .01, .11)
			Kit.text(self, "САНЭПИДЕМ БЫЛА. ВЕРНЁТСЯ", Vector3(8.38, 1.9, 2.6), .16, Color("#a5282a"), -PI / 2)
			block(Vector2(7.6, 2.2), Vector2(.7, 2.4))
		_:
			Props.sofa(self, Vector3(7.8, 0, 2.4), -PI / 2, Color("#4a6a9a"))
			Props.shelf(self, Vector3(8.0, 0, 4.4), -PI / 2, 1.4, 1.9, 4)
			Props.rug(self, Vector3(4.6, 0, 3.4), Vector2(2.2, 1.6), Color("#3a5a8a"))
			Kit.poster(self, "city", Vector3(8.38, 1.75, 2.4), 1.2, -PI / 2)
			block(Vector2(7.8, 2.4), Vector2(.9, 1.9))


func _leave() -> void:
	var m: Main = get_parent()
	m.card("Уехать?", "Стена останется как есть, вернёшься позже. Терпения у клиента на %d ноч." % (int(order.nights) + 1), [["Остаюсь", null], ["Уехать", func():
		Game.add_minutes(20)
		m.go("street", "client")]])


func restart_work() -> void:
	get_parent().card("Стена не школьная", "У клиента заново не начнёшь. Снимай, заделывай, переделывай.")


func autosolve() -> void:
	if not work_open:
		bench.build.solve()
		bench.sync()
		os.solve()
		bench_done()
		return
	var j := work.job
	var s := Jobs.build(j, work.site.wall.mat)
	Robot.run(s, j.sol)
	Checker.inspect(s)
	Game.sites[work.key] = s.to_dict()
	work.job = {}
	get_parent().go("client", "work", {"order": order})


func hand_in() -> void:
	var r := work.result(true)
	Game.praise(r.score, work.site.log, work.site, work._pre_cabs)
	_settle(r.score, r.goals, work.site.log, r.done, work.repair_bill())


func bench_result(score: float, goals: Array, log: Array) -> void:
	_settle(score, goals, log, true)


func _settle(score: float, goals: Array, log: Array, all_done: bool, bill := 0) -> void:
	var m: Main = get_parent()
	work.job = {}
	work_open = false
	m.hud.set_work(null)
	Game.add_minutes(60)
	var s := Game.settle(order, score, all_done)
	var u := ResultUI.new()
	u.title = c.name
	u.score = score
	u.goals = goals
	u.log = log
	u.note = "%s\n+%d тг\nрепутация %+d\n\n«%s»" % ["★".repeat(s.stars) + "☆".repeat(5 - s.stars), s.pay, s.rep, s.review]
	if bill:
		bill = mini(bill, 6000)
		Game.money -= bill
		u.note += "\n\nРемонт стены за твой счёт: -%d тг." % bill
	if work.site.cabs.keys().any(func(k): return not work._pre_cabs.has(k)) and work.site.cabs.keys().all(func(k): return work._pre_cabs.has(k) or work.site.tagged(k)):
		Game.money += 300
		u.note += "\n\nКабели подписаны. Клиент впечатлён: +300 тг."
	if s.back: u.note += "\n\nЛишние детали из сметы: вернул клиенту %d тг. Сами детали твои." % s.back
	Sfx.play("cash" if s.stars >= 3 else "bad")
	m.open(u)
	u.closed.connect(func(): m.go("street", "client"), CONNECT_DEFERRED)
