class_name PcView
extends Node3D
## Стол со сборкой компьютера: открытый корпус, детали вокруг. Правила в core/pc_build.gd, здесь только вид и места.
## Начало координат: середина столешницы. x вправо, z к студенту.

const H := .16               # высота корпуса
const FLOOR := .035          # дно корпуса с платой
const ZONE := {              # место -> прямоугольник (x, z, ширина, глубина)
	"plug": Rect2(.5, -.33, .18, .14), "cpu": Rect2(-.19, -.19, .12, .12), "ssd": Rect2(-.2, .05, .13, .05), "bpower": Rect2(.095, -.16, .035, .13), "psu": Rect2(.14, .06, .16, .17),
	"ram0": Rect2(-.045, -.2, .025, .2), "ram1": Rect2(-.017, -.2, .025, .2), "ram2": Rect2(.011, -.2, .025, .2), "ram3": Rect2(.039, -.2, .025, .2),
	"hdd0": Rect2(.145, -.235, .15, .085), "hdd1": Rect2(.145, -.145, .15, .085), "hdd2": Rect2(.145, -.055, .15, .085)}
const HOME := {              # где деталь лежит на столе
	"strap": Vector2(-.73, -.24), "driver": Vector2(-.55, -.25), "cpu": Vector2(-.73, -.09), "paste": Vector2(-.6, -.09), "cooler": Vector2(-.46, -.06),
	"ssd": Vector2(-.72, .05), "ram1": Vector2(-.6, .06), "ram2": Vector2(-.55, .06), "power": Vector2(-.7, .2), "sata": Vector2(-.52, .22), "hdd1": Vector2(.46, .0), "hdd2": Vector2(.46, .16)}
const SIZE := {"strap": Vector2(.12, .1), "driver": Vector2(.05, .16), "cpu": Vector2(.09, .09), "paste": Vector2(.05, .13), "cooler": Vector2(.13, .13), "ssd": Vector2(.12, .05),
	"ram1": Vector2(.035, .19), "ram2": Vector2(.035, .19), "power": Vector2(.14, .12), "sata": Vector2(.12, .1), "hdd1": Vector2(.15, .1), "hdd2": Vector2(.15, .1)}
const STEEL := Color("#8d9ab5")
const DARK := Color("#1b2338")
const GOLD := Color("#d8b04a")

var build: PcBuild
var parts := {}              # деталь -> узел
var hand := ""
var fan: Node3D
var led: MeshInstance3D
var _plug: Node3D
var _paste: Node3D
var _cables: Node3D
var _glow: OmniLight3D
var _t := 0.0
var _note := ""              # наклейка на втором диске


func setup(b: PcBuild, note := "АРХИВ") -> PcView:
	build = b
	_note = note
	process_mode = PROCESS_MODE_ALWAYS
	_case()
	for id in HOME:
		var n := Node3D.new()
		add_child(n)
		parts[id] = n
		_part(id, n)
	_cables = Node3D.new()
	add_child(_cables)
	sync(true)
	return self


func _case() -> void:
	Kit.box(self, Vector3(1.62, .008, .66), Vector3(0, .004, 0), Color("#2c4d8a"), "fabric", .003)
	var c := Color("#5b6b8c")
	Kit.box(self, Vector3(.66, .02, .54), Vector3(0, .02, 0), c, "metal", .006)
	for x in [-1, 1]: Kit.box(self, Vector3(.016, H, .54), Vector3(x * .325, H / 2 + .01, 0), c, "metal", .006)
	for z in [-1, 1]: Kit.box(self, Vector3(.66, H, .016), Vector3(0, H / 2 + .01, z * .265), c.lightened(.08) if z > 0 else c, "metal", .006)
	Kit.box(self, Vector3(.42, .008, .46), Vector3(-.085, FLOOR, -.005), Color("#1f6a4c"), "", .003)     # плата
	for i in 7: Kit.box(self, Vector3(.05 + i % 3 * .05, .003, .004), Vector3(-.2 + i % 2 * .05, FLOOR + .005, .12 + i * .013), Color("#3f9a72"), "", 0)
	Kit.box(self, Vector3(.1, .012, .1), Vector3(-.13, FLOOR + .008, -.13), Color("#d5dbe8"), "", .003)     # сокет
	Kit.box(self, Vector3(.074, .004, .074), Vector3(-.13, FLOOR + .015, -.13), DARK, "", .001)
	_corner(self, Vector3(-.158, FLOOR + .019, -.158))
	for i in 4: Kit.box(self, Vector3(.013, .014, .18), Vector3(-.0325 + i * .028, FLOOR + .01, -.1), Color("#2f7bff") if i % 2 == 0 else Color("#23262f"), "", .002)
	Kit.box(self, Vector3(.115, .008, .034), Vector3(-.135, FLOOR + .008, .075), DARK, "", .002)
	Kit.box(self, Vector3(.022, .016, .09), Vector3(.112, FLOOR + .01, -.095), Color("#e8edf7"), "", .002)
	for i in 3: Kit.cyl(self, .008, .02, Vector3(-.24, FLOOR + .014, -.2 + i * .03), Color("#4f95ff"), "metal", .002)
	for i in 3:                                                                                           # корзина дисков
		var z := -.1925 + i * .09
		Kit.box(self, Vector3(.15, .004, .08), Vector3(.22, FLOOR + .01, z), STEEL, "metal", .002)
		for q in [-1, 1]: Kit.box(self, Vector3(.15, .05, .004), Vector3(.22, FLOOR + .03, z + q * .042), STEEL, "metal", .002)
	Kit.box(self, Vector3(.155, .1, .165), Vector3(.22, .085, .145), DARK, "metal", .005)                 # блок питания
	Kit.cyl(self, .055, .004, Vector3(.2, .137, .145), Color("#39445f"), "metal", .002)
	var s := Kit.text(self, "НЕ ВСКРЫВАТЬ", Vector3(.22, .138, .212), .02, Color("#ffd23a"))
	s.rotation.x = -PI / 2
	Kit.box(self, Vector3(.24, .035, .07), Vector3(.59, .022, -.27), Color("#e8edf7"), "", .004)          # колодка с розетками
	for i in 3: Kit.cyl(self, .022, .004, Vector3(.52 + i * .07, .041, -.27), DARK, "", .001)
	led = Kit.ball(self, .008, Vector3(-.29, .1, .276), Color("#22304a"), "", .002)
	_plug = Node3D.new()
	add_child(_plug)
	Kit.cyl(_plug, .022, .05, Vector3(0, .03, 0), DARK, "", .004, .014)
	_paste = Kit.ball(self, .013, Vector3(-.13, FLOOR + .03, -.13), Color("#c9cfdb"), "", .001, Vector3(1, .3, 1))
	_glow = Kit.lamp_light(self, Vector3(0, .3, 0), Color("#4f95ff"), 0, 1.2)


static func _corner(p: Node3D, at: Vector3) -> void:
	var t := Kit.cyl(p, .009, .002, at, GOLD, "", 0)
	(t.mesh as CylinderMesh).radial_segments = 3


func _part(id: String, n: Node3D) -> void:
	match id:
		"strap":
			var r := TorusMesh.new()
			r.inner_radius = .03
			r.outer_radius = .042
			r.rings = 20
			r.ring_segments = 8
			Kit.add(n, r, Kit.mat(Color("#2f7bff"), "fabric", 2, .003), Vector3(0, .012, 0))
			Kit.tube(n, Kit.bezier(Vector3(.04, .01, 0), Vector3(.08, .006, .07), Vector3(.05, 0, -.03), Vector3(-.05, 0, 0)), .004, Color("#23262f"), .002)
		"driver":
			Kit.cyl(n, .013, .07, Vector3(0, .014, .04), Color("#e2413a"), "", .004).rotation.x = PI / 2
			Kit.cyl(n, .004, .08, Vector3(0, .014, -.035), STEEL, "metal", .002).rotation.x = PI / 2
		"cpu":
			Kit.box(n, Vector3(.074, .006, .074), Vector3(0, .004, 0), Color("#2f8a5c"), "", .002)
			Kit.box(n, Vector3(.052, .006, .052), Vector3(0, .009, 0), Color("#c9cfdb"), "metal", .001)
			_corner(n, Vector3(-.028, .009, -.028))
		"paste":
			Kit.cyl(n, .009, .08, Vector3(0, .012, .01), Color("#c9cfdb"), "", .003).rotation.x = PI / 2
			Kit.cyl(n, .013, .006, Vector3(0, .012, .055), DARK, "", .002).rotation.x = PI / 2
			Kit.cyl(n, .003, .02, Vector3(0, .012, -.04), DARK, "", .001).rotation.x = PI / 2
		"cooler":
			for i in 6: Kit.box(n, Vector3(.1, .004, .1), Vector3(0, .008 + i * .008, 0), Color("#c9cfdb"), "metal", .001)
			Kit.box(n, Vector3(.11, .022, .11), Vector3(0, .064, 0), DARK, "", .004)
			Kit.cyl(n, .048, .002, Vector3(0, .076, 0), Color("#39445f"), "", 0)
			fan = Node3D.new()
			fan.position.y = .08
			n.add_child(fan)
			for i in 5:
				var b := Kit.box(fan, Vector3(.038, .003, .016), Vector3(.026, 0, 0).rotated(Vector3.UP, i * TAU / 5), Color("#6fa4ff"), "", .001)
				b.rotation = Vector3(.35, i * TAU / 5, 0)
			Kit.cyl(fan, .013, .006, Vector3.ZERO, Color("#e8edf7"), "", .001)
		"ssd":
			Kit.box(n, Vector3(.105, .005, .028), Vector3(0, .004, 0), Color("#1d2536"), "", .002)
			for i in 3: Kit.box(n, Vector3(.022, .004, .018), Vector3(-.03 + i * .03, .008, 0), Color("#4a5674"), "", .001)
			Kit.box(n, Vector3(.006, .005, .024), Vector3(-.052, .004, 0), GOLD, "metal", 0)
		"ram1", "ram2":
			Kit.box(n, Vector3(.006, .036, .172), Vector3(0, .02, 0), Color("#2f8a5c"), "", .002)
			for i in 5: Kit.box(n, Vector3(.011, .02, .022), Vector3(0, .024, -.064 + i * .032), DARK, "", .001)
			Kit.box(n, Vector3(.007, .006, .165), Vector3(0, .003, 0), GOLD, "metal", 0)
		"hdd1", "hdd2":
			Kit.box(n, Vector3(.135, .03, .078), Vector3(0, .017, 0), Color("#aab4c8"), "metal", .003)
			Kit.box(n, Vector3(.07, .002, .05), Vector3(-.02, .034, 0), Color("#f5f1e4"), "", .001)
			var t := Kit.text(n, "8 ТБ" if id == "hdd1" else _note, Vector3(-.02, .036, 0), .022, Kit.INK)
			t.rotation.x = -PI / 2
		"power":
			Kit.tube(n, Kit.bezier(Vector3(-.05, .012, -.03), Vector3(.05, .012, .03), Vector3(.1, 0, 0), Vector3(-.1, 0, 0)), .011, Color("#2b3040"), .003)
			Kit.box(n, Vector3(.022, .02, .05), Vector3(-.055, .012, -.03), Color("#e8edf7"), "", .002)
		"sata":
			Kit.tube(n, Kit.bezier(Vector3(-.045, .008, -.02), Vector3(.045, .008, .02), Vector3(.09, 0, 0), Vector3(-.09, 0, 0)), .006, Color("#e0483a"), .002)
			for x in [-1, 1]: Kit.box(n, Vector3(.014, .012, .018), Vector3(x * .05, .008, x * .02), DARK, "", .002)


## Куда встаёт деталь, когда она на месте.
func seat(zone: String) -> Vector3:
	if zone == "cooler": return Vector3(-.13, FLOOR + .024, -.13)
	var c: Vector2 = (ZONE[zone] as Rect2).get_center()
	var y: float = {"cpu": .017, "ssd": .012, "bpower": .016}.get(zone, .013)
	return Vector3(c.x, FLOOR + y, c.y)


func sync(now := false) -> void:
	_plug.position = Vector3(.59, .042, -.27) if build.plugged else Vector3(.68, .008, -.12)
	for id in parts:
		var n: Node3D = parts[id]
		var zone := ""
		for z in build.on: if build.on[z] == id: zone = z
		n.visible = not (id in ["power", "sata"] and zone) and not (id == "strap" and build.strap)
		if id == hand: continue
		var to := seat(zone) if zone in ZONE or zone == "cooler" else Vector3(HOME[id].x, .009, HOME[id].y)
		if id == "cpu": n.rotation.y = -build.cpu_rot * PI / 2
		if now: n.position = to
		else: create_tween().tween_property(n, "position", to, .14)
	_paste.visible = build.paste and not build.on.has("cooler")
	Kit.clear(_cables)
	Kit.tube(_cables, Kit.bezier(_plug.position + Vector3(0, .05, 0), Vector3(.33, .08, .15), Vector3(0, .07, .05), Vector3(.15, -.04, 0)), .008, Color("#15181f"), .003)
	if build.on.has("bpower"): Kit.tube(_cables, Kit.bezier(Vector3(.112, FLOOR + .03, -.095), Vector3(.17, .1, .07), Vector3(.0, .12, .06), Vector3(-.02, .07, -.07)), .012, Color("#2b3040"), .003)
	if build.on.has("sata"):
		for z in ["hdd0", "hdd1", "hdd2"]:
			if build.on.has(z): Kit.tube(_cables, Kit.bezier(seat(z) + Vector3(-.07, .015, 0), Vector3(-.0, FLOOR + .01, .13), Vector3(-.06, .06, .02), Vector3(.05, .05, 0)), .006, Color("#e0483a"), .002)
	led.material_override = Kit.mat(Color("#4dff9a") if build.done else Color("#22304a"), "", 2, .002, 2.5 if build.done else 0.0)
	_glow.light_energy = 1.4 if build.done else 0.0


func _process(dt: float) -> void:
	_t += dt
	if build and build.done and fan: fan.rotate_y(dt * 22)


## Место под точкой столешницы (x, z).
func zone_at(p: Vector2) -> String:
	for z in ZONE: if (ZONE[z] as Rect2).grow(.004).has_point(p): return z
	return ""


## Деталь, которая лежит на столе под этой точкой.
func part_at(p: Vector2) -> String:
	for id in HOME:
		if id != hand and not build.used(id) and Rect2(HOME[id] - SIZE[id] / 2, SIZE[id]).grow(.01).has_point(p): return id
	return ""
