class_name DeviceView
extends Node3D
## Как выглядит прибор на стене. Состояние (горит, включён, сгорел) берётся из core/site.gd.

const WHITE := Color("#eef1f7")
const DARK := Color("#1b2338")
var d: Dictionary
var site: Site
var cover: Node3D            # лицевая крышка: снимается, когда подключаешь провода
var lever: Node3D
var levers := []
var leds := []               # [узел, цвет]
var glow: MeshInstance3D
var light: Light3D
var smoke: CPUParticles3D
var plaque: Node3D
var screws := {}            # клемма -> где она
var screen: Label3D
var hub: Node3D             # планки турникета


func setup(dev: Dictionary, s: Site) -> DeviceView:
	d = dev
	site = s
	var z := 0.0
	if d.parent != "":
		z = .002 if site.devs[d.parent].t == "box68" else .052 if site.devs[d.parent].t == "cbox" else (-.05 if Parts.item(site.devs[d.parent].item).a.embed == 1 else .045)
	position = Vector3(d.pos.x, d.pos.y, z)
	cover = Node3D.new()
	add_child(cover)
	_shape()
	for t in Parts.terms(d.t):
		var p: Vector2 = Parts.terms(d.t)[t]
		if d.t in Parts.NET:
			Kit.box(self, Vector3(.0215, .0185, .008), Vector3(p.x, p.y, _face() - .001), Color("#c9cfdb"), "metal", .002)
			var hole := Kit.box(self, Vector3(.0165, .0125, .012), Vector3(p.x, p.y, _face() - .0025), Color("#0a0d15"), "", 0)
			Kit.box(self, Vector3(.0075, .004, .012), Vector3(p.x, p.y - .0075, _face() - .0025), Color("#0a0d15"), "", 0)
			for k in 8: Kit.box(self, Vector3(.0009, .004, .0006), Vector3(p.x - .0061 + k * .00174, p.y + .003, _face() + .0038), Color("#e8b84a"), "metal", 0)
			screws[t] = hole.position
			continue
		var r := .0042 if site.size_of(d).x < .3 or d.t.begins_with("panel") else .006
		if Parts.T[d.t].mount == "rail": r = .0045
		var c := _screw(self, Vector3(p.x, p.y, _face() + .002), r, Color("#d9a43a"))
		screws[t] = c.position
	for q in leds: q[0].set_meta("live", true)
	for q in levers + ([glow] if glow else []): q.set_meta("live", true)
	var own := "%s/%s" % [d.item, d.t]
	if lever: Bake.fuse(lever, own + "/lever%s" % d.burnt)
	Bake.fuse(self, own)
	Bake.fuse(cover, own + "/cover")
	sync()
	return self


## Винт с крестовым шлицем, чуть повёрнутым у каждого по-своему.
static func _screw(p: Node3D, pos: Vector3, r: float, c: Color) -> MeshInstance3D:
	var m := Kit.cyl(p, r, .004, pos, c, "metal", .0012)
	m.rotation.x = PI / 2
	var a := fmod(absf(pos.x * 913 + pos.y * 477), 1.5)
	for k in 2: Kit.box(p, Vector3(r * 1.35, r * .3, .0008), pos + Vector3(0, 0, .0021), Kit.INK, "", 0).rotation.z = a + k * PI / 2
	return m


## Кабельный ввод: гайка и резиновая шейка.
static func _gland(p: Node3D, pos: Vector3, r := .014) -> void:
	Kit.cyl(p, r, .012, pos, Color("#3a4254"), "", .002)
	Kit.cyl(p, r * .72, .02, pos + Vector3(0, -.012, 0), Color("#22293c"), "", .002, r * .8)


## Прорези вентиляции.
static func _vents(p: Node3D, c: Vector3, w: float, n: int, step := .008) -> void:
	for i in n: Kit.box(p, Vector3(w, .0028, .001), c + Vector3(0, i * step, 0), Color("#0d1220"), "", 0)


## Плоскость, на которой лежат клеммы.
func _face() -> float:
	if d.t.begins_with("panel"): return -.058 if Parts.item(d.item).a.embed == 1 else .04
	if Parts.T[d.t].mount == "rail": return .034
	return {"feed": .062, "bat12": .105, "socket": .004, "sw1": .004, "sw2": .004, "swpass": .004, "rj": .006, "jbox": .022, "lampw": .022, "lampc": .02, "chand": .02,
		"lamp12": .032, "strip12": .016, "psu12": .046, "ppsu": .03, "swpoe": .052, "swit": .052, "router": .042, "ont": .042, "nvr": .072, "pc": .042, "cam": .032,
		"ctrl": .032, "reader": .012, "lockm": .042, "locke": .042, "exitb": .012, "emerg": .022, "firem": .032, "turn": .012, "reed": .022}.get(d.t, .03)


func _shape() -> void:
	var s := site.size_of(d)
	var it := Parts.item(d.item)
	match d.t:
		"feed":
			Kit.box(self, Vector3(s.x, s.y, .06), Vector3(0, 0, .03), Color("#8d95a3"), "metal", .005)
			Kit.box(self, Vector3(s.x - .025, s.y - .025, .006), Vector3(0, 0, .0605), Color("#a2aab8"), "metal", .002)
			for x in [-1, 1]:
				for y in [-1, 1]: _screw(self, Vector3(x * (s.x / 2 - .022), y * (s.y / 2 - .022), .065), .0055, Color("#c9cfdb"))
				Kit.cyl(self, .007, .05, Vector3(-s.x / 2 - .003, x * .09, .05), Color("#6a7386"), "metal", .002)
			Kit.box(self, Vector3(.13, .145, .008), Vector3(0, .045, .064), Color("#f1b51e"), "grain", .003)
			Kit.box(self, Vector3(.108, .12, .008), Vector3(0, .045, .066), Color("#1b2338"), "", .002)
			Kit.cyl(self, .03, .012, Vector3(0, .045, .072), Color("#c9cfdb"), "metal", .002).rotation.x = PI / 2
			lever = Node3D.new()
			lever.position = Vector3(0, .05, .068)
			add_child(lever)
			Kit.box(lever, Vector3(.024, .05, .02), Vector3(0, .008, .014), Color("#b02a24"), "", .003)
			Kit.cyl(lever, .013, .062, Vector3(0, .03, .03), Color("#d6362f"), "", .003).rotation.z = PI / 2
			for i in 3: Kit.cyl(lever, .0138, .004, Vector3(-.018 + i * .018, .03, .03), Color("#9a201b"), "", .001).rotation.z = PI / 2
			Kit.text(self, "ВВОД 230 В", Vector3(0, .13, .0645), .02, Color("#141c30"))
			Kit.text(self, "I", Vector3(-.041, .085, .0715), .018, UI.GOOD)
			Kit.text(self, "0", Vector3(-.041, .005, .0715), .018, UI.BAD)
			var tr := Kit.cyl(self, .017, .002, Vector3(.095, .115, .0645), Color("#ffd23a"), "", .0015)
			tr.mesh.radial_segments = 3
			tr.rotation = Vector3(PI / 2, 0, 0)
			Kit.text(self, "!", Vector3(.095, .112, .0665), .02, Kit.INK)
			Kit.box(self, Vector3(.2, .05, .003), Vector3(0, -.1, .063), Color("#6a7386"), "", .0015)
			for i in 3: Kit.text(self, "LN⏚"[i] if i < 2 else "PE", Vector3((i - 1) * .07, -.074, .066), .012, WHITE)
			for x in [-1, 0, 1]: _gland(self, Vector3(x * .07, -s.y / 2 - .004, .03))
			plaque = Node3D.new()
			add_child(plaque)
			Kit.poster(plaque, "t_sign", Vector3(0, .03, .115), .24)
		"bat12":
			Kit.box(self, Vector3(s.x, s.y, .1), Vector3(0, 0, .05), Color("#2f6be0"), "", .005)
			Kit.box(self, Vector3(s.x, .03, .102), Vector3(0, .065, .05), DARK, "", .004)
			Kit.box(self, Vector3(.13, .07, .003), Vector3(0, -.015, .101), Color("#eef1f7"), "", .002)
			Kit.box(self, Vector3(.13, .014, .004), Vector3(0, -.045, .1015), Color("#ffb03a"), "", 0)
			for x in [-1, 1]: Kit.cyl(self, .011, .018, Vector3(x * .05, .088, .05), Color("#c9cfdb"), "metal", .002)
			for i in 6: Kit.cyl(self, .008, .004, Vector3(-.075 + i * .03, .081, .075), Color("#2f3c5e"), "", .0015)
			Kit.text(self, "12 В  7 А·ч", Vector3(0, -.008, .104), .026, Kit.INK)
			Kit.text(self, "не лизать", Vector3(0, -.046, .105), .011, Kit.INK)
			Kit.text(self, "+", Vector3(-.08, .06, .104), .03, UI.BAD)
			Kit.text(self, "-", Vector3(.08, .06, .104), .03, UI.BLUE)
		"box68":
			Kit.cyl(self, .035, .045, Vector3(0, 0, -.026), Color("#e08a2a"), "", 0, .033).rotation.x = PI / 2
			Kit.cyl(self, .031, .046, Vector3(0, 0, -.0252), Color("#4a3018"), "", 0).rotation.x = PI / 2
			for i in 12:                                     # ребристый бортик и ушки под винты
				var a := i * TAU / 12
				Kit.box(self, Vector3(.005, .004, .004), Vector3(cos(a) * .0345, sin(a) * .0345, -.002), Color("#f0a04a"), "", .0008).rotation.z = a
			for x in [-1, 1]:
				Kit.box(self, Vector3(.007, .012, .02), Vector3(x * .029, 0, -.012), Color("#e08a2a"), "", .001)
				_screw(self, Vector3(x * .029, 0, -.0015), .0026, Color("#c9cfdb"))
		"socket", "sw1", "sw2", "swpass", "rj":
			# суппорт: стальная рамка с ушами, керамика, клеммы
			Kit.box(self, Vector3(.07, .07, .003), Vector3(0, 0, 0), Color("#a2aab8"), "metal", .0016)
			for q in [Vector2(-.03, 0), Vector2(.03, 0), Vector2(0, .031), Vector2(0, -.031)]: _screw(self, Vector3(q.x, q.y, .0025) if absf(q.x) > 0 else Vector3(.024, q.y, .0025), .0028, Color("#c9cfdb"))
			Kit.box(self, Vector3(.05, .058, .006), Vector3(0, 0, .001), Color("#e9e4d8") if d.t == "socket" else Color("#3a4254"), "", .0015)
			if d.t == "socket":                      # механизм без лицевой панели: гнёзда, пружина заземления, лапки
				Kit.cyl(self, .021, .004, Vector3(0, .003, .004), Color("#cfc8b8"), "", .0012).rotation.x = PI / 2
				for x in [-1, 1]:
					Kit.cyl(self, .0055, .004, Vector3(x * .0095, .003, .0055), Color("#d9a43a"), "metal", .001).rotation.x = PI / 2
					Kit.cyl(self, .0032, .004, Vector3(x * .0095, .003, .0062), Kit.INK, "", 0).rotation.x = PI / 2
					Kit.box(self, Vector3(.007, .009, .004), Vector3(0, .003 + x * .0185, .0062), Color("#c9cfdb"), "metal", .001)
				Kit.box(self, Vector3(.004, .034, .002), Vector3(0, .003, .0058), Color("#c9cfdb"), "metal", .0006)
			elif d.t.begins_with("sw"):              # клавишный механизм
				Kit.box(self, Vector3(.026, .03, .005), Vector3(0, .002, .004), Color("#c9cfdb"), "", .0012)
				Kit.box(self, Vector3(.018, .006, .003), Vector3(0, .002, .0075), Color("#d9a43a"), "metal", .0008)
			for t in Parts.terms(d.t):
				var q: Vector2 = Parts.terms(d.t)[t]
				if d.t != "rj": Kit.box(self, Vector3(.015, .013, .004), Vector3(q.x, q.y, .0025), Color("#b98a30"), "metal", .001)
			# рамка со скруглением и вставка
			Kit.loft(cover, [[0, s.x / 2, s.y / 2, s.y / 2], [.015, s.x / 2, s.y / 2, s.y / 2], [.0195, s.x / 2 - .004, s.y / 2 - .004, s.y / 2 - .004]], WHITE, "", .0025, 24, Vector3(0, 0, .002), .35).rotation.x = PI / 2
			Kit.box(cover, Vector3(.063, .063, .003), Vector3(0, 0, .0215), WHITE.darkened(.13), "", .0012)
			if d.t == "socket":
				Kit.box(cover, Vector3(.06, .06, .004), Vector3(0, 0, .022), Color("#f6f8fc"), "", .0012)
				Kit.cyl(cover, .0235, .0024, Vector3(0, 0, .0238), Color("#aeb6c6"), "", .0014).rotation.x = PI / 2
				Kit.cyl(cover, .0212, .0026, Vector3(0, 0, .0239), Color("#d5dae4"), "", .0006).rotation.x = PI / 2
				_screw(cover, Vector3(0, 0, .025), .0032, Color("#c9cfdb"))
				for x in [-1, 1]:
					Kit.cyl(cover, .0036, .003, Vector3(x * .0095, 0, .0245), Kit.INK, "", .0008).rotation.x = PI / 2
					Kit.box(cover, Vector3(.007, .0055, .004), Vector3(0, x * .0198, .0255), Color("#d9a43a"), "metal", .001)
				if d.item == "sockwet":
					var lid := Node3D.new()
					lid.position = Vector3(0, .04, .024)
					lid.rotation.x = -1.0
					cover.add_child(lid)
					Kit.box(lid, Vector3(s.x - .006, .07, .005), Vector3(0, -.035, 0), Color("#b9cfe8"), "", .002)
					Kit.cyl(cover, .004, s.x - .02, Vector3(0, .04, .024), WHITE.darkened(.2), "", .001).rotation.z = PI / 2
			elif d.t == "rj":
				Kit.box(cover, Vector3(.06, .06, .004), Vector3(0, 0, .022), Color("#f6f8fc"), "", .0012)
				Kit.box(cover, Vector3(.024, .021, .003), Vector3(0, -.004, .0245), Color("#c9cfdb"), "", .001)
				Kit.box(cover, Vector3(.016, .012, .003), Vector3(0, -.004, .0255), Kit.INK, "", 0)
				Kit.box(cover, Vector3(.007, .004, .003), Vector3(0, -.0115, .0255), Kit.INK, "", 0)
				for i in 8: Kit.box(cover, Vector3(.0009, .005, .001), Vector3(-.006 + i * .0017, .0, .0272), Color("#e8b84a"), "metal", 0)
				Kit.text(cover, "LAN", Vector3(0, .019, .0245), .011, UI.BLUE)
				leds.append([Kit.box(cover, Vector3(.006, .004, .003), Vector3(.018, .016, .0245), Color("#22304a"), "", .0005), "link"])
			else:
				var n := 2 if d.t == "sw2" else 1
				for i in n:
					var pivot := Node3D.new()
					pivot.position = Vector3((i - (n - 1) / 2.0) * .0305, 0, .0235)
					cover.add_child(pivot)
					Kit.box(pivot, Vector3(.06 / n - .0014, .06, .007), Vector3.ZERO, Color("#f8fafd"), "", .0014)
					Kit.box(pivot, Vector3(.012, .0016, .001), Vector3(0, .022, .0036), Color("#ff9a3a"), "", 0, 1, .5)
					if d.t == "swpass": Kit.text(pivot, "⇅", Vector3(0, -.016, .0038), .012, Color("#8d95a3"))
					Bake.fuse(pivot)
					levers.append(pivot)
		"jbox":
			Kit.box(self, Vector3(s.x, s.y, .012), Vector3(0, 0, .006), WHITE.darkened(.08), "", .004)
			for e in [[Vector3(s.x, .005, .024), Vector3(0, s.y / 2 - .0025, .012)], [Vector3(s.x, .005, .024), Vector3(0, -s.y / 2 + .0025, .012)], [Vector3(.005, s.y, .024), Vector3(s.x / 2 - .0025, 0, .012)], [Vector3(.005, s.y, .024), Vector3(-s.x / 2 + .0025, 0, .012)]]:
				Kit.box(self, e[0], e[1], WHITE, "", .0016)
			for q in [-.045, 0, .045]:
				for z in 4:
					var n := Kit.cyl(self, .012, .006, Vector3(q, s.y / 2 + .002, .013) if z == 0 else (Vector3(q, -s.y / 2 - .002, .013) if z == 1 else Vector3((s.x / 2 + .002) * (1 if z == 2 else -1), q, .013)), Color("#5a6478"), "", .0016)
					if z > 1: n.rotation.z = PI / 2
			for x in [-1, 1]:
				for y in [-1, 1]: _screw(self, Vector3(x * .07, y * .07, .014), .0035, Color("#c9cfdb"))
			for x in [-1, 1]:
				for y in [0, 1]:
					Kit.box(self, Vector3(.066, .052, .004), Vector3(x * .035, .033 - y * .07, .02), Color("#f08a24"), "", .0015)
					Kit.text(self, "ABCD"[y * 2 + (x + 1) / 2], Vector3(x * .015 if x > 0 else -.02, .02 - y * .07, .0235), .018, Kit.INK)
			Kit.loft(cover, [[0, s.x / 2 + .003, s.y / 2 + .003, s.y / 2 + .003], [.016, s.x / 2 + .003, s.y / 2 + .003, s.y / 2 + .003], [.021, s.x / 2 - .004, s.y / 2 - .004, s.y / 2 - .004]], WHITE, "", .003, 28, Vector3(0, 0, .025), .3).rotation.x = PI / 2
			for x in [-1, 1]:
				for y in [-1, 1]: _screw(cover, Vector3(x * .066, y * .066, .047), .005, Color("#c9cfdb"))
			Kit.poster(cover, "f_wire", Vector3(0, 0, .047), .1)
		"lampw":
			Kit.box(self, Vector3(.13, .16, .02), Vector3(0, -.02, .01), DARK, "metal", .004)
			for y in [-.085, .045]: _screw(self, Vector3(.052, y, .021), .004, Color("#d9b04a"))
			Kit.tube(cover, Kit.bezier(Vector3(0, -.02, .02), Vector3(0, .11, .1), Vector3(0, .0, .05), Vector3(0, .05, 0), 10), .007, Color("#d9b04a"), .002, 8, "metal")
			Kit.loft(cover, [[.0, .088, .088, .088], [.004, .09, .09, .09], [.03, .076, .076, .076], [.07, .05, .05, .05], [.098, .034, .034, .034], [.106, .02, .02, .02]], Color("#e0a030"), "", .004, 26, Vector3(0, .012, .1))
			Kit.cyl(cover, .018, .024, Vector3(0, .05, .1), WHITE, "", .002)
			glow = Kit.ball(cover, .042, Vector3(0, .0, .1), Color("#fff2cf"), "", .003)
			light = Kit.lamp_light(self, Vector3(0, -.02, .25), Color("#ffd28a"), 0, 5, true)
		"lampc", "chand":
			Kit.box(self, Vector3(s.x, .06, .02), Vector3(0, 0, .01), WHITE, "", .004)
			Kit.tube(self, [Vector3(0, .02, .02), Vector3(0, .02, .7)], .012, WHITE, .003)
			Kit.tube(self, [Vector3(0, .02, .7), Vector3(0, -.22, .7)], .006, DARK, .002)
			var n := 1 if d.t == "lampc" else 4
			for i in n:
				var a := TAU * i / n + .4
				var p := Vector3(0, -.3, .7) + (Vector3(cos(a), 0, sin(a)) * .2 if n > 1 else Vector3.ZERO)
				if n > 1: Kit.tube(self, [Vector3(0, -.22, .7), p + Vector3(0, .06, 0)], .008, Color("#d9a43a"), .003)
				Kit.cyl(self, .1 if n == 1 else .05, .09, p + Vector3(0, .03, 0), Color("#e0a030"), "", .005, .03)
				var g := Kit.ball(self, .05 if n == 1 else .035, p + Vector3(0, -.03, 0), Color("#fff2cf"), "", .003)
				levers.append(g)
			light = Kit.lamp_light(self, Vector3(0, -.45, .7), Color("#ffd28a"), 0, 6, true)
		"lamp12":
			Kit.box(self, Vector3(.12, .07, .03), Vector3(0, -.045, .015), WHITE, "", .004)
			Kit.cyl(self, .02, .03, Vector3(0, 0, .03), Color("#8d95a3"), "metal", .003)
			glow = Kit.ball(self, .04, Vector3(0, .05, .03), Color("#fff2cf"), "", .004)
			light = Kit.lamp_light(self, Vector3(0, .05, .2), Color("#ffd28a"), 0, 4, true)
		"strip12":
			Kit.box(self, Vector3(s.x, .03, .01), Vector3(0, 0, .006), WHITE, "", .003)
			for i in 12:
				levers.append(Kit.box(self, Vector3(.014, .014, .005), Vector3(-.2 + i * .048, 0, .013), Color("#fff2cf"), "", .001))
			light = Kit.lamp_light(self, Vector3(0, 0, .2), Color("#9fd0ff"), 0, 4)
		"psu12", "ppsu":
			Kit.box(self, Vector3(s.x, s.y, .045 if d.t == "psu12" else .028), Vector3(0, 0, .022 if d.t == "psu12" else .014), Color("#22293c") if d.t == "psu12" else Color("#c9cfdb"), "metal", .004)
			if d.t == "psu12":                               # кожух с перфорацией, радиатор, клеммник
				for i in 14:
					for k in 3: Kit.cyl(self, .0032, .001, Vector3(-.082 + i * .0126, .034 - k * .0085 + .006, .0452), Color("#0a0d15"), "", 0).rotation.x = PI / 2
				for i in 9: Kit.box(self, Vector3(.003, .006, .04), Vector3(-.08 + i * .02, s.y / 2 + .002, .022), Color("#3a4254"), "metal", .001)
				for q in [-.065, .065]: Kit.box(self, Vector3(.058, .024, .006), Vector3(q, -.02, .0438), Color("#0f1422"), "", .0015)
				Kit.box(self, Vector3(.05, .022, .001), Vector3(0, -.02, .0453), Color("#eef1f7"), "", 0)
				Kit.text(self, "60 Вт  5 А", Vector3(0, -.02, .0462), .0085, Kit.INK)
			else:
				Kit.box(self, Vector3(.11, .08, .004), Vector3(-.045, .035, .03), Color("#1f7a50"), "", .0015)
				for i in 4: Kit.cyl(self, .008, .018, Vector3(-.085 + i * .02, .05, .04), Color("#22293c"), "", .0014).rotation.x = PI / 2
				Kit.box(self, Vector3(.03, .03, .022), Vector3(-.03, .02, .04), Color("#d9b04a"), "", .0015)
				Kit.box(self, Vector3(.06, .1, .03), Vector3(.075, .02, .04), Color("#2f3c5e"), "", .002)
				Kit.text(self, "АКБ", Vector3(.075, .04, .056), .018, WHITE)
				for x in [-1, 1]: _screw(cover, Vector3(x * .115, -.08, .0665), .005, Color("#6a7386"))
				_vents(cover, Vector3(0, -.03, .0655), .12, 4)
			if d.t == "ppsu":
				Kit.box(cover, Vector3(s.x + .005, s.y + .005, .06), Vector3(0, 0, .035), Color("#c9cfdb"), "metal", .004)
				Kit.text(cover, "ИБП 12 В", Vector3(0, .02, .066), .035, Kit.INK)
			Kit.text(self, "230   12 В" if d.t == "psu12" else "~230        =12", Vector3(0, .022 if d.t == "psu12" else -.03, .0465 if d.t == "psu12" else .03), .022, UI.WHITE if d.t == "psu12" else Kit.INK)
			leds.append([Kit.ball(self if d.t == "psu12" else cover, .005, Vector3(s.x * .42, s.y * .35, .047 if d.t == "psu12" else .066), Color("#22304a"), "", .001), "run"])
		"panel12", "panel24":
			var emb: bool = it.a.embed == 1
			var z := -.09 if emb else .004
			var zb := z if emb else .0175                   # задняя стенка закрывает короба, которые заходят под щиток
			Kit.box(self, Vector3(s.x, s.y, .008), Vector3(0, 0, zb), Color("#24365e"), "metal", 0)
			for x in [-1, 1]:
				for y in [-1, 1]: _screw(self, Vector3(x * (s.x / 2 - .035), y * (s.y / 2 - .03), zb + .006), .005, Color("#c9cfdb"))
			for i in 8:                                      # выбивные отверстия под кабели
				Kit.cyl(self, .0105, .002, Vector3(-.105 + i * .03, s.y / 2 - .0125, z + .045), Color("#6a7386"), "metal", .001)
			for e in [[Vector3(s.x, .012, .09), Vector3(0, s.y / 2 - .006, z + .045)], [Vector3(s.x, .012, .09), Vector3(0, -s.y / 2 + .006, z + .045)],
					[Vector3(.012, s.y, .09), Vector3(s.x / 2 - .006, 0, z + .045)], [Vector3(.012, s.y, .09), Vector3(-s.x / 2 + .006, 0, z + .045)]]:
				Kit.box(self, e[0], e[1], Color("#aab4c8"), "metal", .002)
			for r in Parts.T[d.t].rows:
				var y: float = site.slot_pos(d, r * 12, 1).y - d.pos.y
				Kit.box(self, Vector3(.24, .02, .003), Vector3(0, y, z + .0335), Color("#b4bcc9"), "metal", .0014)
				for q in [-1, 1]: Kit.box(self, Vector3(.24, .006, .0065), Vector3(0, y + q * .0145, z + .037), Color("#dfe4ee"), "metal", .0014)
				for i in 12: Kit.box(self, Vector3(.011, .0045, .001), Vector3(-.11 + i * .02, y, z + .0352), Color("#3a4254"), "", 0)
				for q in [-1, 1]: Kit.box(self, Vector3(.008, .02, .03), Vector3(q * .105, y, z + .017), Color("#8d95a3"), "metal", .001)
			var by := -s.y / 2 + .035
			for q in [[-.0775, Color("#2f7bff")], [.0775, Color("#b9cf3a")]]:      # латунная шина на цветных изоляторах
				Kit.box(self, Vector3(.13, .0125, .009), Vector3(q[0], by, _face() - .0045), Color("#d9a43a"), "metal", .0014)
				for x in [-1, 1]:
					Kit.box(self, Vector3(.013, .02, .024), Vector3(q[0] + x * .067, by, _face() - .012), q[1], "", .0016)
					_screw(self, Vector3(q[0] + x * .067, by, _face() + .001), .0032, Color("#c9cfdb"))
				Kit.box(self, Vector3(.13, .004, .01), Vector3(q[0], by - .0085, _face() - .005), q[1], "", .001)
			Kit.text(self, "N", Vector3(-.0775, by - .016, _face() + .004), .014, WHITE)
			Kit.text(self, "PE", Vector3(.0775, by - .016, _face() + .004), .014, WHITE)
			if emb:
				for e in [[Vector3(s.x + .04, .02, .008), Vector3(0, s.y / 2 + .008, .004)], [Vector3(s.x + .04, .02, .008), Vector3(0, -s.y / 2 - .008, .004)],
						[Vector3(.02, s.y + .03, .008), Vector3(s.x / 2 + .008, 0, .004)], [Vector3(.02, s.y + .03, .008), Vector3(-s.x / 2 - .008, 0, .004)]]:
					Kit.box(self, e[0], e[1], Color("#dfe4ee"), "metal", .003)
			var door := Kit.box(cover, Vector3(s.x + .01, s.y + .01, .01), Vector3(0, 0, .014 if emb else .1), Color("#aab4c8"), "metal", .004)
			Kit.poster(cover, "stop", Vector3(0, .02, door.position.z + .008), .1)
			var dz: float = door.position.z + .0055
			for e in [[Vector3(s.x - .03, .003, .002), Vector3(0, s.y / 2 - .018, dz)], [Vector3(s.x - .03, .003, .002), Vector3(0, -s.y / 2 + .018, dz)], [Vector3(.003, s.y - .036, .002), Vector3(s.x / 2 - .015, 0, dz)], [Vector3(.003, s.y - .036, .002), Vector3(-s.x / 2 + .015, 0, dz)]]:
				Kit.box(cover, e[0], e[1], Color("#7c869a"), "metal", 0)
			for y in [-1, 1]: Kit.cyl(cover, .006, .035, Vector3(-s.x / 2 - .004, y * s.y * .32, dz), Color("#6a7386"), "metal", .0016)
			Kit.cyl(cover, .009, .006, Vector3(s.x / 2 - .025, .045, dz + .002), Color("#c9cfdb"), "metal", .0016).rotation.x = PI / 2
			Kit.box(cover, Vector3(.002, .008, .002), Vector3(s.x / 2 - .025, .045, dz + .0055), Kit.INK, "", 0)
			_vents(cover, Vector3(0, -s.y / 2 + .03, dz), .09, 3)
			Kit.text(cover, "ЩО", Vector3(0, -.09, door.position.z + .008), .03, Kit.INK)
			Kit.box(cover, Vector3(.012, .05, .014), Vector3(s.x / 2 - .025, 0, door.position.z + .01), DARK, "", .002)
		"cbox":
			Kit.box(self, Vector3(s.x, s.y, .046), Vector3(0, 0, .023), WHITE, "", .005)
			Kit.box(self, Vector3(s.x - .016, s.y - .016, .006), Vector3(0, 0, .048), WHITE.darkened(.1), "", .002)
			for x in [-1, 1]:
				for y in [-1, 1]: _screw(self, Vector3(x * .055, y * .055, .051), .0045, Color("#8d95a3"))
			_gland(self, Vector3(0, -s.y / 2, .023))
			Kit.text(self, "IP66", Vector3(0, -.052, .0525), .012, Kit.INK)
		"cam":
			Kit.box(self, Vector3(.09, .09, .02), Vector3(0, 0, .01), WHITE, "", .004)
			Kit.cyl(cover, .012, .07, Vector3(0, .01, .05), WHITE, "", .003).rotation.x = PI / 2
			var b := Node3D.new()
			b.position = Vector3(0, .0, .09)
			b.rotation.x = .45
			cover.add_child(b)
			for x in [-1, 1]:
				for y in [-1, 1]: _screw(self, Vector3(x * .036, y * .036, .021), .004, Color("#8d95a3"))
			Kit.ball(cover, .021, Vector3(0, .01, .085), Color("#c9cfdb"), "", .002)
			Kit.box(b, Vector3(.092, .005, .19), Vector3(0, .046, .072), WHITE.darkened(.06), "", .0025)          # козырёк
			for x in [-1, 1]: Kit.box(b, Vector3(.004, .018, .16), Vector3(x * .045, .038, .075), WHITE.darkened(.06), "", .0018)
			for i in 12:
				var a := i * TAU / 12
				if absf(a - .8) > .2: Kit.ball(b, .0042, Vector3(cos(a) * .034, sin(a) * .034, .1655), Color("#5a1a22"), "", .0007)
			Kit.cyl(b, .02, .012, Vector3(0, 0, .166), Color("#0a0d15"), "", .0015).rotation.x = PI / 2
			for q in [-.01, .03]: Kit.cyl(b, .0428, .002, Vector3(0, 0, q), Color("#aeb6c6"), "", 0).rotation.x = PI / 2
			Kit.cyl(b, .042, .17, Vector3(0, 0, .06), WHITE, "", .005).rotation.x = PI / 2
			Kit.cyl(b, .044, .03, Vector3(0, 0, .15), DARK, "", .004).rotation.x = PI / 2
			Kit.ball(b, .0165, Vector3(0, 0, .169), Color("#2f5ad0"), "", .001, Vector3(1, 1, .6))
			Kit.ball(b, .004, Vector3(.006, .006, .177), Color.WHITE, "", 0, Vector3.ONE, .6)
			leds.append([Kit.ball(b, .008, Vector3(.028, .028, .165), Color("#22304a"), "", 0), "power"])
		"signcam":
			Kit.box(self, Vector3(s.x, s.y, .01), Vector3(0, 0, .006), Color("#f1c232"), "", .004)
			Kit.poster(self, "dev_cam", Vector3(0, .015, .013), .12)
			Kit.text(self, "ВЕДЁТСЯ СЪЁМКА", Vector3(0, -.05, .013), .017, Kit.INK)
		"swpoe", "swit":
			Kit.box(self, Vector3(s.x, s.y, .05), Vector3(0, 0, .025), Color("#2f6be0") if d.t == "swpoe" else Color("#5a6478"), "metal", .004)
			Kit.box(self, Vector3(s.x - .012, .042, .002), Vector3(0, -.012, .0502), Color("#1b2338"), "", .001)
			for x in [-1, 1]:
				Kit.box(self, Vector3(.016, .06, .004), Vector3(x * (s.x / 2 + .007), 0, .004), Color("#8d95a3"), "metal", .0016)
				_screw(self, Vector3(x * (s.x / 2 + .008), .015, .008), .0035, Color("#c9cfdb"))
			for i in 12: Kit.box(self, Vector3(.0022, .001, .034), Vector3(-.12 + i * .008, s.y / 2 + .0003, .026), Color("#0a0d15"), "", 0)
			for i in 5: Kit.text(self, ["1", "2", "3", "4", "UP"][i], Vector3([-.11, -.06, -.01, .04, .1][i], -.028, .0515), .0085, WHITE)
			Kit.text(self, "PoE" if d.t == "swpoe" else "LAN", Vector3(.1, .028, .052), .018, WHITE)
			leds.append([Kit.ball(self, .005, Vector3(.13, .028, .052), Color("#22304a"), "", 0), "power"])
			for i in 5:
				leds.append([Kit.box(self, Vector3(.008, .005, .003), Vector3([-.11, -.06, -.01, .04, .1][i], .012, .051), Color("#22304a"), "", 0), "p:" + ["P1", "P2", "P3", "P4", "UP"][i]])
		"router", "ont":
			Kit.loft(self, [[0, s.x / 2, s.y / 2, s.y / 2], [.032, s.x / 2, s.y / 2, s.y / 2], [.04, s.x / 2 - .006, s.y / 2 - .006, s.y / 2 - .006]], WHITE, "", .004, 28, Vector3.ZERO, .3).rotation.x = PI / 2
			_vents(self, Vector3(.0, .034, .0405), s.x * .5, 2, .006)
			if d.t == "router":
				for x in [-1, 1]:
					Kit.cyl(self, .0085, .02, Vector3(x * .1, .053, .015), DARK, "", .002).rotation.z = -x * .2
					Kit.loft(self, [[0, .0075, .005, .005], [.05, .007, .0045, .0045], [.15, .0055, .0035, .0035], [.155, .003, .002, .002]], DARK, "", .0025, 10, Vector3(x * .101, .055, .015)).rotation.z = -x * .2
				Kit.text(self, "WAN     LAN", Vector3(-.03, .02, .041), .022, UI.BLUE)
			else:
				Kit.text(self, "ОПТ. ТЕРМИНАЛ", Vector3(0, .025, .041), .018, UI.BLUE)
				Kit.tube(self, Kit.bezier(Vector3(-.08, -.05, .02), Vector3(-.3, -.6, .01), Vector3(0, -.2, 0), Vector3(0, .2, 0)), .004, Color("#f1c232"), .002)
			leds.append([Kit.ball(self, .005, Vector3(s.x * .42, .03, .042), Color("#22304a"), "", 0), "power"])
			for t in Parts.terms(d.t):
				leds.append([Kit.box(self, Vector3(.007, .005, .003), Vector3(Parts.terms(d.t)[t].x, 0, .041), Color("#22304a"), "", 0), "p:" + t])
		"nvr":
			Kit.box(self, Vector3(s.x, s.y, .07), Vector3(0, 0, .035), DARK, "metal", .004)
			Kit.text(self, "REC", Vector3(-.1, .015, .072), .03, WHITE)
			Kit.box(self, Vector3(s.x - .01, .03, .003), Vector3(0, .028, .0705), Color("#2a3658"), "", .001)
			for i in 6: Kit.box(self, Vector3(.0025, .03, .001), Vector3(.06 + i * .008, .012, .0712), Color("#0a0d15"), "", 0)
			Kit.cyl(self, .009, .004, Vector3(-.135, -.022, .0715), Color("#d6362f"), "", .0012).rotation.x = PI / 2
			for x in [-1, 1]: Kit.box(self, Vector3(.03, .008, .05), Vector3(x * .12, -s.y / 2 - .003, .035), Color("#0a0d15"), "", .0015)
			leds.append([Kit.ball(self, .006, Vector3(.0, .015, .072), Color("#22304a"), "", 0), "power"])
			leds.append([Kit.ball(self, .006, Vector3(.03, .015, .072), Color("#22304a"), "", 0), "hdd"])
		"pc":
			Kit.box(self, Vector3(s.x, .26, .03), Vector3(0, .02, .025), DARK, "", .005)
			glow = Kit.box(self, Vector3(s.x - .04, .21, .006), Vector3(0, .035, .042), Color("#10203f"), "", .002)
			screen = Kit.text(self, "", Vector3(0, .035, .047), .026, WHITE)
			Kit.box(self, Vector3(s.x, .05, .04), Vector3(0, -.125, .02), DARK, "", .003)
			Kit.box(self, Vector3(s.x - .02, .235, .003), Vector3(0, .03, .0405), Color("#0a0d15"), "", .001)
			for r in 3:
				for i in 12: Kit.box(self, Vector3(.017, .009, .004), Vector3(-.165 + i * .0215 + r * .004, -.112 - r * .0125, .0415), Color("#3a4a70"), "", .0006)
			Kit.ball(self, .003, Vector3(s.x / 2 - .02, -.09, .042), UI.GOOD, "", 0, Vector3.ONE, 1.5)
		"ctrl":
			Kit.box(self, Vector3(s.x, s.y, .03), Vector3(0, 0, .015), Color("#1f7a50"), "", .003)
			for i in 4:
				Kit.box(self, Vector3(.022, .022, .004), Vector3(-.05 + i * .035, 0, .032), DARK, "", .0008)
				for k in 5:
					for q in [-1, 1]: Kit.box(self, Vector3(.0016, .004, .001), Vector3(-.058 + i * .035 + k * .004, q * .013, .0306), Color("#c9cfdb"), "metal", 0)
				Kit.text(self, ["CPU", "RAM", "485", "RTC"][i], Vector3(-.05 + i * .035, 0, .0345), .006, WHITE)
			for y in [-1, 1]: Kit.box(self, Vector3(.215, .02, .006), Vector3(0, y * .064, .0275), Color("#2f6be0"), "", .0014)
			for i in 9: Kit.box(self, Vector3(.0015, .045, .0004), Vector3(-.085 + i * .021, .028 * (1 if i % 2 else -1), .0303), Color("#57c98a"), "", 0)
			for x in [-1, 1]:
				for y in [-1, 1]: _screw(self, Vector3(x * .108, y * .08, .031), .0035, Color("#d9b04a"))
			Kit.box(cover, Vector3(s.x + .008, s.y + .008, .05), Vector3(0, 0, .035), WHITE, "", .004)
			Kit.text(cover, "КОНТРОЛЛЕР", Vector3(0, .03, .062), .025, UI.BLUE)
			leds.append([Kit.ball(cover, .006, Vector3(.09, -.06, .062), Color("#22304a"), "", 0), "live"])
		"reader":
			Kit.box(self, Vector3(s.x, s.y, .01), Vector3(0, 0, .005), Color("#3a4254"), "", .003)
			Kit.box(cover, Vector3(s.x, s.y, .022), Vector3(0, 0, .02), DARK, "", .004)
			for i in 3:
				Kit.tube(cover, range(7).map(func(k): return Vector3(-.012 + cos(-.9 + k * .3) * (.01 + i * .007), sin(-.9 + k * .3) * (.01 + i * .007), .0318)), .0013, Color("#6affb0"), 0, 5)
			Kit.text(cover, "ПРИЛОЖИ КАРТУ", Vector3(0, -.045, .0315), .0068, WHITE)
			leds.append([Kit.box(cover, Vector3(.03, .006, .003), Vector3(0, .045, .032), Color("#22304a"), "", 0), "dc"])
		"lockm", "locke":
			Kit.box(self, Vector3(s.x, s.y, .04), Vector3(0, 0, .02), Color("#c9cfdb"), "metal", .004)
			Kit.text(self, "НО" if d.t == "lockm" else "НЗ", Vector3(0, 0, .042), .03, Kit.INK)
			for x in [-1, 1]: _screw(self, Vector3(x * s.x * .3, -s.y * .3, .041), .004, Color("#6a7386"))
			leds.append([Kit.ball(self, .006, Vector3(s.x * .3, s.y * .3, .042), Color("#22304a"), "", 0), "dc"])
		"turn":
			Kit.box(self, Vector3(s.x, s.y, .01), Vector3(0, 0, .005), Color("#5a6785"), "metal", .003)
			Kit.box(self, Vector3(s.x - .03, .06, .004), Vector3(0, .03, .011), Color("#2f6be0"), "", .0015)
			Kit.text(self, "ТУМБА", Vector3(-.075, -.01, .0125), .017, WHITE)
			Kit.text(self, "ПЛАНКА", Vector3(.075, -.01, .0125), .017, WHITE)
			Kit.text(self, "+12    GND        +       -", Vector3(0, .055, .0125), .014, WHITE)
			var body := Props.turnstile(cover, Vector3(0, -d.pos.y, .0))
			hub = body.get_node("hub")
			leds.append([Kit.box(cover, Vector3(.16, .03, .006), Vector3(0, .93 - d.pos.y, .314), Color("#22304a"), "", 0), "gate"])
		"exitb":
			Kit.box(self, Vector3(s.x, s.y, .01), Vector3(0, 0, .005), Color("#c9cfdb"), "", .002)
			Kit.box(cover, Vector3(s.x, s.y, .02), Vector3(0, 0, .02), WHITE, "", .004)
			Kit.cyl(cover, .024, .014, Vector3(0, .008, .035), Color("#2fae66"), "", .003).rotation.x = PI / 2
			Kit.text(cover, "ВЫХОД", Vector3(0, -.03, .031), .013, Kit.INK)
		"emerg", "firem":
			var c := Color("#2fae66") if d.t == "emerg" else Color("#d6362f")
			Kit.box(self, Vector3(s.x, s.y, .02 if d.t == "emerg" else .03), Vector3(0, 0, .01 if d.t == "emerg" else .015), c.darkened(.3), "", .003)
			Kit.box(cover, Vector3(s.x, s.y, .03), Vector3(0, 0, .035), c, "", .004)
			Kit.text(cover, "АВАРИЯ" if d.t == "emerg" else "ПОЖАР", Vector3(0, 0, .052), .022, WHITE)
		"reed":
			Kit.box(self, Vector3(s.x, s.y, .02), Vector3(0, 0, .01), WHITE, "", .003)
		_:
			_module(it)


## Модуль на DIN-рейку. Силуэт настоящий: ступенька, карманы клемм, защёлка снизу, надписи и схема на лице.
func _module(it: Dictionary) -> void:
	var w: float = Parts.T[d.t].w * Parts.MOD - .0008
	var psu: bool = d.t == "psudin"
	var body := WHITE if not psu else Color("#22293c")
	var ink := Kit.INK if not psu else WHITE
	var n: int = Parts.T[d.t].w
	# корпус: низ, полки клемм, нос
	Kit.box(self, Vector3(w, .085, .022), Vector3(0, 0, .013), body.darkened(.06), "", .0014)
	Kit.box(self, Vector3(w, .072, .012), Vector3(0, 0, .027), body, "", .0012)
	Kit.box(self, Vector3(w, .046, .012), Vector3(0, 0, .0365), body, "", .0014)
	Kit.box(self, Vector3(w - .003, .04, .0012), Vector3(0, 0, .0428), body.lightened(.4), "", 0)
	Kit.box(self, Vector3(.009, .008, .006), Vector3(0, -.0445, .007), Color("#f1b51e") if psu else Color("#3a4254"), "", .001)          # защёлка на рейке
	for i in range(1, n if d.t not in ["rcd", "dif", "vrel", "meter", "psudin", "dinsock"] else 1):
		Kit.box(self, Vector3(.0009, .084, .0006), Vector3((i - n / 2.0) * Parts.MOD, 0, .0432), body.darkened(.4), "", 0)
	for t in Parts.terms(d.t):                               # тёмный карман, в нём латунный зажим
		var q: Vector2 = Parts.terms(d.t)[t]
		Kit.cyl(self, .0062, .003, Vector3(q.x, q.y, .0327), Color("#0d1220"), "", 0).rotation.x = PI / 2
		Kit.box(self, Vector3(.0088, .0062, .004), Vector3(q.x, signf(q.y) * .0412, .0205), Color("#0d1220"), "", .0008)
	for y in [-1, 1]:
		for k in 3: Kit.box(self, Vector3(.0008, .008, .0005), Vector3(-w / 2 + .0022 + k * .0016, y * .017, .0437), body.darkened(.3), "", 0)
	if d.t in ["breaker1", "breaker2", "rcd", "dif", "vrel"]:
		var rc: bool = d.t in ["rcd", "dif"]
		var x := -w * .24 if rc else 0.0
		var lw := minf(w * .58, .021) if d.t != "breaker1" else .0092
		Kit.box(self, Vector3(lw + .003, .0215, .0015), Vector3(x, -.004, .0432), Color("#1b2338"), "", .0007)
		lever = Node3D.new()
		lever.position = Vector3(x, -.004, .044)
		add_child(lever)
		var lc := Color("#2f6be0") if d.t not in ["rcd", "dif"] else Color("#1f9a5a")
		if d.burnt: lc = Color("#2a2622")
		Kit.box(lever, Vector3(lw, .008, .007), Vector3(0, .004, .002), lc.darkened(.2), "", .0008)
		Kit.box(lever, Vector3(lw, .0045, .01), Vector3(0, .0065, .0055), lc, "", .0009)
		Kit.box(lever, Vector3(lw * .7, .0008, .0005), Vector3(0, .009, .0085), Color.WHITE, "", 0)
		if rc:
			Kit.box(self, Vector3(.0092, .0092, .003), Vector3(w * .25, -.004, .0437), Color("#f1b51e"), "", .0009)
			Kit.text(self, "Т", Vector3(w * .25, -.004, .0454), .007, Kit.INK)
			Kit.text(self, "проверка\nраз в месяц", Vector3(w * .25, -.0145, .0436), .0024, ink)
	var a: Dictionary = it.get("a", {})
	var name := ""
	var small := ""
	match d.t:
		"breaker1", "breaker2":
			name = "%s%d" % [a.cur, a.In] if a.In < 900 else "0-I"
			small = "230/400 В~\n6000" if a.In < 900 else "разъединитель"
		"rcd":
			name = "УЗО %d мА" % a.leak
			small = "40 А  230 В~  тип А"
		"dif":
			name = "C%d  %d мА" % [a.In, a.leak]
			small = "диф. автомат  6000"
		"vrel":
			name = "230 V"
			small = "реле напряжения"
		"meter":
			name = "00417 кВт·ч"
			small = "не крутить. он сам"
		"psudin":
			name = "12 В"
			small = "=  блок питания"
		"dinsock": name = "~230"
	if d.t in ["vrel", "meter"]: Kit.box(self, Vector3(w * .82, .011, .001), Vector3(0, .0155, .0436), Color("#0f2a22"), "", .0008)
	Kit.text(self, name, Vector3(0, .0158, .0446), .0078 if d.t != "breaker1" else .0074, ink if d.t not in ["vrel", "meter"] else Color("#6affb0"))
	Kit.text(self, small, Vector3(0, .0102 if d.t != "vrel" else .0085, .0438), .0025, ink)
	if d.t == "dinsock":
		Kit.cyl(self, .0195, .002, Vector3(0, -.006, .044), Color("#c9cfdb"), "", .001).rotation.x = PI / 2
		for x in [-1, 1]: Kit.cyl(self, .0026, .003, Vector3(x * .0095, -.006, .0448), Kit.INK, "", 0).rotation.x = PI / 2
	if d.t in ["breaker1", "breaker2"]:                       # условное обозначение: контакт, тепловой и магнитный расцепители
		var o := Vector3(0, -.0195, .0438)
		for q in [[Vector3(-.005, 0, 0), .003, 0.0], [Vector3(-.0008, .0012, 0), .0045, .5], [Vector3(.0042, 0, 0), .003, 0.0]]:
			Kit.box(self, Vector3(q[1], .0005, .0003), o + q[0], ink, "", 0).rotation.z = q[2]
		Kit.box(self, Vector3(.0016, .0016, .0003), o + Vector3(.0042, 0, 0), ink, "", 0)


## Обновить то, что меняется: рычаги, лампы, светодиоды, копоть.
func sync() -> void:
	if lever:
		lever.rotation.x = (-.5 if d.on else .5)
		if d.t == "feed": lever.position.y = .06 if d.on else .025
		else: lever.position.y = .003 if d.on else -.008
	if plaque: plaque.visible = d.st.get("plaque", false)
	if d.t in ["sw1", "sw2", "swpass"]:
		for i in levers.size():
			levers[i].rotation.x = .1 if d.st.get("k%d" % (i + 1), d.on) else -.1
	var l := site.lit(d)
	if light:
		light.light_energy = l * l * (3.2 if d.t != "strip12" else 2.0)
	for g in ([glow] if glow and d.t != "pc" else []) + (levers if d.t in ["lampc", "chand", "strip12"] else []):
		var on := l
		if d.t == "chand":
			var i := levers.find(g)
			on = clampf(absf(site.volt(d.id + (".L1" if i % 2 == 0 else ".L2")) - site.volt(d.id + ".N")) / 230, 0, 1)
		var c := Color("#4a4438").lerp(Color("#fff0c0"), .25 + .75 * on)
		if d.t == "strip12": c = Color("#5a6478").lerp(Color("#d6ecff"), on)
		if d.burnt: c = Color("#15131a")
		g.material_override = Kit.mat(c, "", 2 if d.t != "strip12" else 0, .003, on * 2.2)
	for e in leds:
		var c := Color("#22304a")
		var k: String = e[1]
		var on := false
		if k == "run": on = d.st.get("run", false)
		elif k == "power": on = site.powered(d)
		elif k == "live": on = site.dc(d) > 10
		elif k == "dc": on = absf(site.dc(d)) > 9
		elif k == "hdd": on = d.st.get("hdd", false) and site.powered(d)
		elif k == "link": on = site.link(d.id + ".P") != ""
		elif k.begins_with("p:"): on = site.powered(d) and site.link(d.id + "." + k.substr(2)) != ""
		if on: c = Color("#4dff9a") if k != "hdd" else Color("#ffb03a")
		if k == "gate" and site.dc(d) > 9:
			on = true
			c = Color("#ff5a4a") if Checker._locked(site) else Color("#4dff9a")
		if d.t == "reader" and on: c = Color("#4dff9a") if site.devs.values().any(func(x): return x.t == "ctrl" and x.st.get("open", false)) else Color("#ff5a4a")
		e[0].material_override = Kit.mat(c, "", 2, 0, 2.5 if on else 0.0)
	if d.t == "pc":
		var on := site.powered(d)
		var net: bool = on and Net.ping(site, d.id, "net").ok
		glow.material_override = Kit.mat(Color("#2f7bff") if net else (Color("#8a2f3a") if on else Color("#10182c")), "", 0, .002, 1.0 if on else 0.0)
		screen.text = "ИНТЕРНЕТ ЕСТЬ\nping 14 мс" if net else ("НЕТ СЕТИ\nв офисе тишина" if on else "")
	if smoke: smoke.emitting = hot()
	if d.burnt and not has_node("soot"): _scorch()


## Прошёл человек: планки провернулись на треть.
func turn(back := false) -> void:
	if hub: spin(hub, back)


static func spin(h: Node3D, back := false) -> void:
	if h.has_meta("spin"): return
	h.set_meta("spin", true)
	var from := h.basis
	var t := h.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_method(func(k: float): h.basis = Basis(Props.AXIS, k * TAU / 3 * (1 if back else -1)) * from, 0.0, 1.0, .5)
	t.tween_callback(func(): h.remove_meta("spin"))


## Копоть лежит пятнами на самом корпусе, а не дощечкой поверх. Дым и тление только под напряжением.
func _scorch() -> void:
	var s := site.size_of(d)
	var rail: bool = Parts.T[d.t].mount == "rail"
	var top := .0452 if rail else (_face() + (.0225 if Parts.T[d.t].mount == "box" else .003))
	var soot := Node3D.new()
	soot.name = "soot"
	add_child(soot)
	for i in 5:
		var q := Vector2([0, -.2, .22, .1, -.12][i] * s.x, [.1, -.18, -.05, .32, .3][i] * s.y)
		var k: float = [1.15, .8, .75, .7, .6][i] * minf(s.x, s.y) * (1.5 if rail else 1.0)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = Kit.pic("light")
		m.albedo_color = Color(.03, .025, .02, .82)
		m.render_priority = 1
		var quad := QuadMesh.new()
		quad.size = Vector2(k, k * (1.3 + .3 * (i % 2)))
		Kit.add(soot, quad, m, Vector3(q.x, q.y, top + i * .0003))
	for i in 3:                                               # трещины по пластику
		var a := i * 2.1 + .4
		Kit.tube(soot, [Vector3(0, .008, top + .001), Vector3(cos(a) * s.x * .2, .008 + sin(a) * s.y * .12, top + .001), Vector3(cos(a + .5) * s.x * .36, .008 + sin(a + .5) * s.y * .26, top + .001)], .0006 if rail else .0012, Kit.INK, 0, 4)
	smoke = Kit.dust(self, Vector3(0, .03, top + .01), 10, Color("#4a4640"), .05 if rail else .07)
	smoke.gravity = Vector3(0, .5, 0)
	smoke.initial_velocity_max = .1
	smoke.emitting = hot()


## Есть ли на приборе напряжение. Обесточенный больше не дымит, остаётся только копоть.
func hot() -> bool:
	for t in Parts.terms(d.t):
		if absf(site.volt(d.id + "." + t)) > 50: return true
	return false
