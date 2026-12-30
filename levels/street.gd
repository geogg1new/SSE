extends Level
## Улица: общага, шаурма, магазин, маршрутка и колледж. Зима, вечерний свет.

const ICE := Vector2(4.8, 4.0)
var _slip := 0.0
var _breath: CPUParticles3D
var _air := 0.0


## Бегом по льду нельзя: скользко.
func _process(dt: float) -> void:
	super(dt)
	_slip = maxf(_slip - dt, 0)
	if player and _breath:                         # пар изо рта, после бега чаще
		_air = fmod(_air + dt * (2.4 if player.running or player.tired else 1.0), 3.2)
		_breath.emitting = _air < .6
		_breath.global_position = player.cam.global_transform * Vector3(0, -.13, -.32)
	if player and player.running and _slip == 0 and ((Vector2(player.position.x, player.position.z) - ICE) / Vector2(1.4, .8)).length() < 1:
		_slip = 20
		player.stamina = 0.0
		player.tired = true
		player.shake = 1.6
		Sfx.play("bad")
		Game.award("ice")
		Game.toast.emit(Game.talk.slip.pick_random(), "bad")


func build(_a: Dictionary) -> void:
	size = Vector2(30, 11)
	snow_floor = true
	for x in 10:
		for z in 4:
			Kit.box(self, Vector3(3.0, .1, 3.0), Vector3(x * 3 + 1.5, -.05, z * 3 + 1.0), Color("#c9d6f2") if z < 3 else Color("#3a4358"), "snow" if z < 3 else "grain", 0, .5)
	Kit.box(self, Vector3(34, .1, 9), Vector3(15, -.07, 13.5), Color("#2a3145"), "grain", 0, .5)
	Kit.box(self, Vector3(60, .1, 30), Vector3(15, -.2, -8), Color("#8fa2cc"), "snow", 0, .3)
	var b := [["dorm", 3.8, 7.0, 9.0, "ОБЩЕЖИТИЕ", "В общагу", Color("#c98a6a"), Color("#7a4a30")], ["shop", 13.4, 6.2, 5.0, "220 С АПОЙ", "В магазин", Color("#6a9a7a"), Color("#1f6a48")], ["corridor", 23.6, 10.4, 8.0, "КОЛЛЕДЖ", "В колледж", Color("#8aa0d8"), Color("#6a1f30")]]
	for q in b:
		Props.building(self, Vector3(q[1], 0, -2.6), Vector3(q[2], q[3], 5), 0, "brick", q[6])
		Props.door(self, Vector3(q[1], 0, .0), 0, q[7])
		Kit.box(self, Vector3(3.6, .75, .14), Vector3(q[1], 2.75, .04), UI.NAVY, "", .014)
		Kit.text(self, q[4], Vector3(q[1], 2.75, .13), .4, Color("#ffd28a"))
		Kit.box(self, Vector3(1.8, .12, 1.0), Vector3(q[1], .06, .5), Color("#8794ad"), "grain", .01)
		Kit.lamp_light(self, Vector3(q[1], 2.3, 1.1), Color("#ffd28a"), 2.2, 4)
		entries[q[0]] = [Vector2(q[1], 1.4), PI]
		var to: String = q[0]
		use(Vector3(q[1], 1.3, .1), q[5], func(): _enter(to), 2.2)
	entries[""] = entries.dorm
	wall_body(Rect2(-1, -1, 32, 1.1))
	wall_body(Rect2(-1, 11, 32, 1))
	wall_body(Rect2(-1, -1, 1, 13))
	wall_body(Rect2(30, -1, 1, 13))
	for x in [-7, 33.5]: Props.building(self, Vector3(x, 0, 2), Vector3(8, 9, 6), 0, "brick", Color("#6a7090"))
	for i in 5: Props.building(self, Vector3(-4 + i * 9, 0, 21), Vector3(7.5, 7 + (i * 5) % 6, 5), PI, "blocks", Color("#5a668c"), .5)
	# шаурма
	var s := Props.node(self, Vector3(8.6, 0, 1.0))
	Kit.box(s, Vector3(2.4, 2.4, 1.6), Vector3(0, 1.2, 0), Color("#d6362f"), "stripes", .02)
	Kit.box(s, Vector3(1.9, .9, .04), Vector3(0, 1.45, .81), Color("#ffdf8a"), "", .01, 1, 1.0)
	Kit.box(s, Vector3(2.2, .07, .45), Vector3(0, .96, .95), Color("#dfe6f2"), "metal", .008)
	Kit.box(s, Vector3(2.6, .1, 1.9), Vector3(0, 2.45, .1), Color("#e6eefc"), "snow", .012)
	Kit.text(s, "ШАУРМА 24/7*", Vector3(0, 2.15, .82), .24)
	Kit.text(s, "*кроме ночи", Vector3(0, .5, .82), .1, Color("#ffd28a"))
	Kit.cyl(s, .16, .55, Vector3(.5, 1.45, .7), Color("#a5562c"), "fabric", .01, .11)
	var tim := Person.new()
	s.add_child(tim)
	tim.setup("c2")
	tim.position = Vector3(-.3, .25, .55)
	tim.pose = "work"
	Kit.lamp_light(s, Vector3(0, 1.6, 1.7), Color("#ffb84a"), 2.2, 4)
	block(Vector2(8.6, 1.0), Vector2(2.5, 1.8))
	use(Vector3(8.6, 1.4, 1.9), "Шаурма (800 тг, сытость +65)", _shaurma, 2.0)
	# остановка
	Props.van(self, Vector3(18.4, 0, 9.2), PI)
	block(Vector2(18.4, 9.4), Vector2(5.6, 2.2))
	Props.bench(self, Vector3(16.0, 0, 6.9), PI)
	Kit.cyl(self, .04, 2.4, Vector3(17.6, 1.2, 7.4), Props.STEEL, "metal", .008)
	Props.generator_sign(self, "МАРШРУТКА 13", Vector3(17.6, 2.4, 7.45), Color("#2456d8"), PI)
	use(Vector3(18.4, 1.3, 8.4), "Маршрутка: на заказ", _bus, 2.6)
	entries["client"] = [Vector2(18.4, 7.2), 0.0]
	for x in [1.2, 11.0, 19.0, 28.8]: Props.street_lamp(self, Vector3(x, 0, 2.4 if x != 19.0 else 3.0))
	for p in [Vector3(1.0, 0, 5.5), Vector3(10.6, 0, 6.4), Vector3(21.8, 0, 6.4), Vector3(28.5, 0, 6.0)]:
		Props.tree(self, p, 3.4)
		block(Vector2(p.x, p.z), Vector2(.5, .5))
	Props.bench(self, Vector3(6.2, 0, 1.2))
	for q in [["sit", Vector2(16.0, 6.75), PI], ["buy", Vector2(8.1, 2.4), PI], ["buy", Vector2(9.2, 2.4), PI], ["chat", Vector2(12, 4.4), PI / 2], ["chat", Vector2(13.1, 4.4), -PI / 2], ["phone", Vector2(20.5, 3.8), 0.4], ["look", Vector2(15.4, 5.4), 0.0], ["clean", Vector2(24, 4.2), 0.0]]:
		spot(q[0], q[1], q[2])
	env.background_color = Color("#101d44")
	env.sky = _sky("night")
	env.background_mode = Environment.BG_SKY
	env.fog_sky_affect = .0
	env.fog_light_color = Color("#1a2a5a")
	env.fog_density = .022
	env.ambient_light_energy = .5
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#8fb0ff")
	moon.light_energy = .55
	moon.rotation = Vector3(-.8, .5, 0)
	moon.shadow_blur = 1.6
	moon.shadow_enabled = not Settings.low
	moon.directional_shadow_max_distance = 26
	add_child(moon)
	var sn := Kit.dust(self, Vector3(15, 6, 4), 260, Color(.95, .97, 1, 1), .07)
	sn.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sn.emission_box_extents = Vector3(15, .5, 7)
	sn.lifetime = 7
	sn.preprocess = 7
	sn.gravity = Vector3(.1, -.05, 0)
	sn.direction = Vector3.DOWN
	sn.spread = 20
	sn.initial_velocity_min = .7
	sn.initial_velocity_max = 1.1
	mirror(Vector3(ICE.x, .012, ICE.y), Vector3(-PI / 2, 0, 0), Vector2(3.6, 2.2), true)
	if not Settings.low: Kit.steam(self, Vector3(9.1, 1.75, 1.75), .3)
	if not Settings.low:
		_breath = Kit.steam(self, Vector3.ZERO, .1, 16)
		_breath.lifetime = 1.4
	exit_point = Vector2(29, 5)


func arrived() -> void:
	var o := Game.orders.filter(func(x): return x.state == "accepted")
	if o and Game.phase() == "free": Game.toast.emit("Заказ ждёт. Маршрутка 13 справа у остановки", "")


func _enter(to: String) -> void:
	if to == "shop" and Game.minute > 1320:
		Game.toast.emit("Апа закрылась. До утра", "bad")
		return
	if to == "corridor" and Game.minute > 1260:
		Game.toast.emit("Ильич уже запер. Стучать бесполезно, он слышит, но не откроет", "bad")
		return
	get_parent().go(to, "street")


func _shaurma() -> void:
	if Game.money < 800:
		Game.toast.emit("Тимур: в долг не даю, даю запах", "bad")
		return
	Game.money -= 800
	Game.food = minf(Game.food + 65, 100)
	Game.add_minutes(10)
	Sfx.play("cash")
	Game.toast.emit("Шаурма внутри. Состав лучше не читать", "good")


func _bus() -> void:
	var m: Main = get_parent()
	if Game.phase() != "free":
		m.card("Рано", "Сначала учёба. %s." % Game.goal_text(), [["Иду", null]], "van")
		return
	var l := Game.orders.filter(func(o): return o.state == "accepted")
	if l.is_empty():
		m.card("Ехать некуда", "Принятых заказов нет. Открой LOX (клавиша L), выложи объявление и договорись с клиентом.", [["Понял", null]], "van")
		return
	var b := []
	for o in l:
		b.append(["%s, %s" % [o.title, Game.client(o.client).name], func(): _ride(o)])
	b.append(["Не сейчас", null])
	var miss := ShopUI.missing()
	var t := "Проезд 100 тг и двадцать минут."
	if miss: t += "\n\nНе хватает деталей: " + ", ".join(miss.keys().map(func(i): return "%s (%s)" % [Parts.item(i).n, ShopUI.num(miss[i])])) + ".\nМожно докупить на месте с доставкой, но вдвое дороже."
	if not Game.has_tool("t_driver"): t += "\n\nИнструмента с собой нет. Сумку одалживает Амперыч."
	m.card("Маршрутка 13", t, b, "van")


func _ride(o: Dictionary) -> void:
	var m: Main = get_parent()
	Game.money = maxi(Game.money - 100, 0)
	Game.add_minutes(20)
	Sfx.play("door")
	if randf() < .6:
		var e: Dictionary = Game.lox.bus.pick_random()
		m.talk(e.who, [e.text], e.opts.map(func(x): return [x[0], func():
			Game.money += int(x[1])
			Game.food = clampf(Game.food + x[2], 0, 100)
			Game.rep = clampf(Game.rep + x[3], 0, 100)
			m.card("В маршрутке", x[4], [["Приехали", func(): m.go("client", "", {"order": o})]], "van")]))
	else:
		m.go("client", "", {"order": o})
