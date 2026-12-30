extends Level
## Коридор колледжа: вахта, доска почёта, автомат с едой, двери.

func build(_a: Dictionary) -> void:
	room(Vector2(20, 4.4), 3.0, {"up": Color("#5674bc"), "low": Color("#2f4c96"), "gap": [SRV - .47, SRV + .47]})
	var d := [[3.4, "ПОДВАЛ", "lab", Color("#5a4a34")], [8.6, "101", "class101", Color("#2f6b8a")], [15.6, "РК", "", Color("#7a1f34")]]
	for q in d: Props.door(self, Vector3(q[0], 0, .03), 0, q[3], q[1], "без паники" if q[1] == "РК" else "")
	use(Vector3(3.4, 1.2, .1), "Вниз, в подвал", func(): get_parent().go("lab", "corridor"))
	use(Vector3(8.6, 1.2, .1), "Аудитория 101", func(): get_parent().go("class101", "corridor"))
	use(Vector3(15.6, 1.2, .1), "Кабинет рубежного контроля", _exam)
	Props.door(self, Vector3(.03, 0, 2.3), PI / 2, Color("#6a1f30"), "ВЫХОД")
	use(Vector3(.1, 1.2, 2.3), "На улицу", func(): get_parent().go("street", "corridor"))
	entries = {"": [Vector2(1.2, 2.3), -PI / 2], "lab": [Vector2(3.4, 1.0), PI], "class101": [Vector2(8.6, 1.0), PI], "street": [Vector2(1.0, 2.3), -PI / 2]}
	exit_point = Vector2(.6, 2.3)
	Props.vending(self, Vector3(11.4, 0, .4))
	block(Vector2(11.4, .4), Vector2(1.05, .75))
	use(Vector3(11.4, 1.2, .8), "Автомат «ЕДА*» (300 тг)", _vend)
	Props.locker(self, Vector3(6.0, 0, .27))
	block(Vector2(6.0, .27), Vector2(1.35, .5))
	Props.bench(self, Vector3(7.4, 0, 4.0), PI)
	Props.bench(self, Vector3(12.4, 0, 4.0), PI)
	for x in [7.0, 7.8, 12.0, 12.8]: spot("sit", Vector2(x, 3.95), PI, Vector2(x, 3.3))
	Kit.poster(self, "honor", Vector3(13.4, 1.7, .03), 1.3)
	Kit.poster(self, "stop", Vector3(4.6, 1.8, .03), .6)
	Kit.poster(self, "plan", Vector3(10.2, 1.75, .03), .9)
	Kit.poster(self, "t568", Vector3(12.4, 1.8, 4.37), .9, PI)
	Kit.poster(self, "ohm", Vector3(10.0, 1.8, 4.37), .9, PI)
	for x in [4.0, 15.0, 17.6]:
		Props.window(self, Vector3(x, 1.75, 4.38), PI, 1.5)
		Props.radiator(self, Vector3(x, 0, 4.36), PI)
	# вахта
	Props.table(self, Vector3(1.9, 0, 3.75), 0, Vector3(1.3, .95, .5))
	block(Vector2(1.9, 3.75), Vector2(1.3, .5))
	Props.computer(self, Vector3(1.6, .98, 3.75), 0, Color("#2fae66"))
	Kit.text(self, "ВАХТА", Vector3(1.9, .6, 3.49), .16, UI.WHITE, PI)
	spot("work", Vector2(2.9, 3.8), PI, Vector2.INF, ["gu"])
	Props.skeleton(self, Vector3(19.2, 0, .8), -.5)
	block(Vector2(19.2, .8), Vector2(.6, .6))
	Props.plant(self, Vector3(18.9, 0, 3.9), .9)
	block(Vector2(18.9, 3.9), Vector2(.4, .4))
	Props.pipes(self, 2.8, .1, 19.9, 4.2)
	for q in [["buy", Vector2(11.4, 1.3), PI], ["chat", Vector2(9.7, 2.6), PI / 2], ["chat", Vector2(10.7, 2.6), -PI / 2], ["phone", Vector2(14.4, 3.7), PI], ["look", Vector2(13.4, 1.3), PI], ["clean", Vector2(6.0, 2.4), 0.0], ["clean", Vector2(16.6, 2.6), 0.0]]:
		spot(q[0], q[1], q[2])
	for x in [2.5, 7.5, 12.5, 17.5]: lamp(Vector3(x, 2.6, 2.2), 0, false, 2.6, x in [7.5, 12.5])
	look(Vector3(13.4, 1.7, .1), "Доска почёта", "honor")
	use(Vector3(19.2, 1.3, .8), "Петров", _petrov)
	_server()
	if Game.flags.get("gate", false): _gate()
	elif Game.gate_open():
		for i in 2: Props.crate(self, Vector3(2.5, .22 + i * .42, .4), .15 * i, .42, ["ТРИПОД", "НЕ КАНТОВАТЬ"][i])
		block(Vector2(2.5, .4), Vector2(.5, .5))
		use(Vector3(2.5, .9, .4), "Коробка с турникетом", func(): Game.toast.emit("Турникет для входа. Амперыч просил помочь, он где-то в коридоре", "think"))
	look(Vector3(6.0, 1.3, .3), "Шкафчики", "lockers")
	look(Vector3(10.0, 1.8, 4.3), "Закон Ома", "ohm")


const SRV := 17.7            # дверь серверной
const GX := 1.9              # турникет
var _told := 0.0
var _hub: Node3D
var _bar: StaticBody3D       # планка для игрока: NPC спрашивают сами
var _led: MeshInstance3D
var _side := ""              # где игрок: out улица, in колледж
var _pass_t := 0.0           # сколько ещё открыт проход
var _tries := 0
var _seen := {}              # кто уже приложил карту и идёт
var _was := {}
var _leaf: Node3D
var _leaf_body: StaticBody3D
var _open := false
var _hold := false
var _open_t := 0.0


# --- Серверная: дверь открывают и закрывают картами ---

func _server() -> void:
	var c := Color("#8d98ad")
	for x in [-1, 1]: Kit.box(self, Vector3(.1, 2.2, .3), Vector3(SRV + x * .52, 1.1, -.08), c, "metal", .01)
	Kit.box(self, Vector3(1.14, .1, .3), Vector3(SRV, 2.2, -.08), c, "metal", .01)
	Kit.box(self, Vector3(1.5, .24, .04), Vector3(SRV, 2.45, .03), Color("#10203f"), "", .008)
	Kit.text(self, "СЕРВЕРНАЯ", Vector3(SRV, 2.45, .055), .15)
	_leaf = Node3D.new()
	_leaf.set_meta("moves", true)
	_leaf.position = Vector3(SRV - .46, 0, -.02)
	add_child(_leaf)
	Kit.box(_leaf, Vector3(.92, 2.12, .05), Vector3(.46, 1.07, 0), Color("#2f4c96"), "metal", .008)
	Kit.box(_leaf, Vector3(.8, .3, .06), Vector3(.46, .25, 0), Color("#24396f"), "metal", .004)
	Kit.box(_leaf, Vector3(.3, .5, .056), Vector3(.46, 1.6, 0), Color("#a9c8f0"), "", .006, 1, .3)
	for z in [-1, 1]: Kit.tube(_leaf, [Vector3(.84, 1.2, z * .03), Vector3(.84, 1.2, z * .08), Vector3(.84, .95, z * .08), Vector3(.84, .95, z * .03)], .011, Color("#dfe6f2"), .003, 8, "metal")
	_leaf_body = _body(Vector3(1.0, 2.2, .1), Vector3(SRV, 1.1, -.05))
	# сама комната: узкая, тёплая и гудит
	var z0 := -2.5
	Kit.box(self, Vector3(2.6, .1, 2.4), Vector3(SRV, -.05, -1.35), Color("#33415f"), "tiles", 0, .6)
	Kit.box(self, Vector3(2.6, .1, 2.4), Vector3(SRV, 2.65, -1.35), Color("#18213c"), "grain", 0)
	Kit.box(self, Vector3(2.8, 2.7, .1), Vector3(SRV, 1.3, z0 - .05), Color("#3a4a78"), "grain", 0)
	for x in [-1, 1]: Kit.box(self, Vector3(.1, 2.7, 2.4), Vector3(SRV + x * 1.35, 1.3, -1.35), Color("#3a4a78"), "grain", 0)
	for r in [Rect2(SRV - 1.6, z0 - .4, 3.2, .4), Rect2(SRV - 1.7, z0, .4, 2.3), Rect2(SRV + 1.3, z0, .4, 2.3)]: wall_body(r)
	for x in [-.75, .75]: Props.rack(self, Vector3(SRV + x, 0, z0 + .45), 0)
	wall_body(Rect2(SRV - 1.3, z0, 2.6, .85), 2)
	Kit.lamp_light(self, Vector3(SRV, 2.3, -1.1), Color("#a9c8ff"), 1.6, 3.2)
	Kit.poster(self, "order", Vector3(SRV + 1.29, 1.6, -1.1), .6, -PI / 2)
	look(Vector3(SRV - .7, 1.3, z0 + .8), "Стойка", "rack")
	use(Vector3(SRV + .7, 1.3, z0 + .8), "Стойка с видеосервером", func(): Game.toast.emit("Наш видеосервер. Камеры пишут, лампочки мигают, диск деканата цел" if Game.day > 11 else "Пустое место под видеосервер. Его соберёт кто-то с одиннадцатого дня", "think"))
	# считыватель снаружи, кнопка внутри
	Kit.box(self, Vector3(.09, .14, .03), Vector3(SRV + .78, 1.2, .02), Color("#1b2338"), "", .005)
	_srv_led = Kit.box(self, Vector3(.04, .01, .01), Vector3(SRV + .78, 1.25, .037), Color("#ff5a4a"), "", 0, 1, 2.0)
	_srv_led.set_meta("moves", true)
	use(Vector3(SRV + .78, 1.2, .05), func(): return "Считыватель серверной: приложить карту «%s»   K: другая" % _card().n, _swipe_srv, 1.6)
	Kit.box(self, Vector3(.09, .09, .03), Vector3(SRV - .75, 1.15, -.22), UI.WHITE, "", .004)
	Kit.cyl(self, .025, .02, Vector3(SRV - .75, 1.15, -.245), Color("#2fae66"), "", .003).rotation.x = PI / 2
	use(Vector3(SRV - .75, 1.15, -.3), "Кнопка «Выход»", func():
		Sfx.play("click")
		_door(true), 1.6)


var _srv_led: MeshInstance3D


func _body(s: Vector3, pos: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = s
	c.shape = x
	b.add_child(c)
	b.position = pos
	add_child(b)
	return b


func _card() -> Dictionary:
	return Cards.LIST[Game.flags.get("card", "stud")]


func _swipe_srv() -> void:
	var id: String = Game.flags.get("card", "stud")
	var q := Cards.check(id, 2, int(Game.minute))
	if id == "petrov": Game.award("petrov")
	if not q.ok:
		Sfx.play("bad", -6)
		Game.toast.emit("«%s»: отказ, %s" % [_card().n, q.why], "bad")
		return
	if _open and (not _hold or q.hold):
		_hold = false
		_door(false)
		Game.toast.emit("«%s»: закрыто" % _card().n, "good")
		return
	_hold = _hold or q.hold
	_door(true)
	Game.toast.emit("«%s»: открыто%s" % [_card().n, ", пока карту не приложат снова" if _hold else " на 4 секунды"], "good")


func _door(on: bool) -> void:
	if on: _open_t = 4
	if on == _open: return
	_open = on
	_leaf_body.get_child(0).disabled = on
	Sfx.play("good" if on else "door", -6)
	_srv_led.material_override = Kit.mat(Color("#4dff9a") if on else Color("#ff5a4a"), "", 0, 0, 2.0)


func _petrov() -> void:
	if not "petrov" in Game.cards():
		Game.give_card("petrov")
		Game.toast.emit("На скелете висит карта Петрова. Отчислен, но пропуск не сдал. Клавиша K: выбрать карту", "good")
	else: Game.toast.emit(Game.talk.props.petrov.pick_random(), "think")


# --- Турникет, который поставил студент ---

func _gate() -> void:
	var t := Props.turnstile(self, Vector3(GX, 0, 0))
	_hub = t.get_node("hub")
	_led = Kit.box(self, Vector3(.16, .03, .006), Vector3(GX, .93, .318), Color("#ff5a4a"), "", 0, 1, 2.0)
	_led.set_meta("moves", true)
	block(Vector2(GX, .16), Vector2(.36, .32))
	for r in [[1.16, 3.5], [4.0, 4.4]]:                                   # поручни до вахты и до стены
		var ln: float = r[1] - r[0]
		for y in [.45, .98]: Kit.box(self, Vector3(.04, .04, ln), Vector3(GX, y, (r[0] + r[1]) / 2), Color("#c9d3e6"), "metal", .006)
		for k in int(ln / .8) + 2: Kit.cyl(self, .025, 1.0, Vector3(GX, .5, lerpf(r[0] + .02, r[1] - .02, float(k) / (int(ln / .8) + 1))), Color("#8d98ad"), "metal", .005)
		block(Vector2(GX, (r[0] + r[1]) / 2), Vector2(.06, ln))
	Kit.box(self, Vector3(.09, .14, .03), Vector3(GX - .65, 1.1, .035), Color("#1b2338"), "", .005)
	Kit.text(self, "КАРТУ СЮДА", Vector3(GX - .65, 1.22, .04), .04)
	Kit.box(self, Vector3(.24, .18, .06), Vector3(GX + .55, 2.35, .05), UI.WHITE, "", .005)
	Kit.box(self, Vector3(1.2, .03, .03), Vector3(GX, 2.2, .04), Color("#dfe4ee"), "", .003)
	for x in [-.6, 0.0]: Kit.box(self, Vector3(.03, 1.1, .03), Vector3(GX + x, 1.65, .04), Color("#dfe4ee"), "", .003)
	_bar = _body(Vector3(.06, 1.4, .9), Vector3(GX, .7, .75))
	use(Vector3(GX - .3, 1.0, .35), func(): return "Турникет: приложить карту «%s»   K: другая" % _card().n, _swipe_gate, 1.7)
	entries[""] = [Vector2(3.2, 2.5), -PI / 2]
	entries["hall"] = [Vector2(4.2, 2.6), 1.1]


func arrived() -> void:
	if not _hub: return
	_side = "out" if player.position.x < GX else "in"
	for n in npcs: _seen[n] = true                     # кто уже внутри, тот уже прошёл
	if not Game.flags.has("gate_new"): return
	Game.flags.erase("gate_new")
	for w in ["di", "ai", "sa"]:                       # первые пассажиры
		if npcs.any(func(n): return n.who == w): continue
		var n := spawn(w, Vector2(.7, 1.6 + .5 * ["di", "ai", "sa"].find(w)))
		n.hold_t = 1.0 + 1.6 * ["di", "ai", "sa"].find(w)
	get_parent().talk("te", ["Смотри. Идут. Сами. По одному. Двадцать лет мечтал."])


func _swipe_gate() -> void:
	if _side == "in":
		Game.toast.emit("На выход карта не нужна: толкай планку и иди", "think")
		return
	var id: String = Game.flags.get("card", "stud")
	var q := Cards.check(id, 0, int(Game.minute))
	if q.ok:
		_tries = 0
		_let(4)
		return
	if id == "petrov": Game.award("petrov")
	_tries += 1
	Sfx.play("bad", -6)
	Game.toast.emit("«%s»: отказ, %s" % [_card().n, q.why], "bad")
	if id != "stud" and _tries < 2: return
	await get_tree().create_timer(1.2).timeout         # вечером или со второй попытки пускает вахтёр: запереть себя снаружи нельзя
	if not is_inside_tree(): return
	for n in npcs: if n.who == "gu": n.say(["Опять ты. Проходи, пока я добрый.", "Система не пускает, а я пускаю. Я главнее."].pick_random())
	_tries = 0
	_let(6)


func _let(sec: float) -> void:
	_pass_t = maxf(_pass_t, sec)
	Sfx.play("good", -8, 1.3)
	_led.material_override = Kit.mat(Color("#4dff9a"), "", 0, 0, 2.0)


## Планка для игрока и для людей. Люди на входе останавливаются и прикладывают карту, на выход идут свободно.
func _gate_tick(dt: float) -> void:
	if _pass_t > 0:
		_pass_t -= dt
		if _pass_t <= 0: _led.material_override = Kit.mat(Color("#ff5a4a"), "", 0, 0, 2.0)
	var x := player.position.x
	if x < GX - .5: _side = "out"
	elif x > GX + .4: _side = "in"
	_bar.get_child(0).disabled = _side == "in" or _pass_t > 0
	_cross(player, x)
	for n in npcs:
		var p := n.position.x
		_cross(n, p)
		if p > GX + .4: _seen[n] = true
		elif p < GX - 1.0: _seen.erase(n)
		if _seen.has(n) or p < GX - .75 or n.path.is_empty() or n.path[-1].x < GX: continue
		if n.hold_t > 0: continue
		if _pass_t > 3.2:                                 # перед ним ещё проходят
			n.hold_t = .6
			continue
		if n.who in ["di", "sa"] and randf() < .25 and not n.has_meta("oops"):
			n.set_meta("oops", true)
			n.pose = "work"
			n.hold_t = 1.8
			n.say(["Это проездной. Сейчас, другой карман.", "Не пускает! Меня! Старосту... ну почти."].pick_random())
			Sfx.play("bad", -14)
			continue
		_seen[n] = true
		n.pose = "work"
		n.hold_t = .8
		_let(4)


func _cross(who: Node3D, x: float) -> void:
	var s := x > GX
	if _was.has(who) and _was[who] != s and absf(x - GX) < .6:
		DeviceView.spin(_hub, not s)
		Sfx.play("breaker", -14, 1.4)
		if who == player:
			_pass_t = minf(_pass_t, .4)
			Game.flags["passed"] = int(Game.flags.get("passed", 0)) + 1
	_was[who] = s


## Вахтёр не любит бегунов.
func _process(dt: float) -> void:
	super(dt)
	if _hub and player: _gate_tick(dt)
	if _leaf:
		if _open and not _hold and player:
			_open_t -= dt
			if _open_t < 0 and player.position.distance_to(Vector3(SRV, 0, -.05)) > .8: _door(false)      # не прищемит
		_leaf.rotation.y = lerp_angle(_leaf.rotation.y, 1.6 if _open else 0.0, minf(dt * 5, 1))
		if player and player.position.z < -.6: Game.award("server")
	_told = maxf(_told - dt, 0)
	if _told > 0 or not player or not player.running: return
	for n in npcs:
		if n.who in ["gu", "te", "t2", "t3", "t4"] and not n.talking and n.position.distance_to(player.position) < 6:
			_told = 25
			n.say(Game.talk.run.pick_random())
			return


func _exam() -> void:
	var m: Main = get_parent()
	if Game.phase() != "exam":
		Game.toast.emit("Заперто. РК будет после практики восьмого и пятнадцатого дня", "think")
		return
	var u := LessonUI.new()
	u.rk = 1 if Game.day == 8 else 2
	m.open(u)


func _vend() -> void:
	if Game.money < 300:
		Game.toast.emit("Не хватает денег. Автомат не спорит, он просто молчит", "bad")
		return
	Game.money -= 300
	Sfx.play("cash")
	if randf() < .2:
		Game.toast.emit("Автомат съел деньги и сказал «ням»", "bad")
		Sfx.play("bad")
		return
	Game.food = minf(Game.food + 18, 100)
	Game.toast.emit("Выпало что-то. Съедобно процентов на семьдесят. Сытость +18", "good")
