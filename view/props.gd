class_name Props
## Мебель и предметы. Каждая функция возвращает узел, стоящий на полу в точке (0, 0, 0), лицом к +Z.

const WOOD := Color("#a5683a")
const STEEL := Color("#8794ad")
const NAVY := Color("#1a2748")


static func node(parent: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	parent.add_child(n)
	return n


## Скруглённая плита: столешницы, подушки, корпуса техники. r это скос по краю.
static func slab(p: Node3D, s: Vector3, pos: Vector3, c: Color, t := "wood", w := .007, r := .012, sq := .22) -> MeshInstance3D:
	return Kit.loft(p, [[-s.y / 2, s.x / 2 - r, s.z / 2 - r, s.z / 2 - r], [-s.y / 2 + r, s.x / 2, s.z / 2, s.z / 2], [s.y / 2 - r, s.x / 2, s.z / 2, s.z / 2], [s.y / 2, s.x / 2 - r, s.z / 2 - r, s.z / 2 - r]], c, t, w, 28, pos, sq)


static func bolt(p: Node3D, pos: Vector3, r := .008, side := false) -> void:
	var m := Kit.cyl(p, r, .006, pos, Color("#c9cfdb"), "metal", .0015)
	if side: m.rotation.z = PI / 2
	else: m.rotation.x = PI / 2


static func foot(p: Node3D, pos: Vector3, r := .026) -> void:
	Kit.cyl(p, r, .025, pos + Vector3(0, .0125, 0), Color("#14161f"), "", .003, r * .8)


static func table(p: Node3D, pos: Vector3, rot := 0.0, s := Vector3(1.4, .78, .65), c := WOOD) -> Node3D:
	var n := node(p, pos, rot)
	slab(n, Vector3(s.x, .045, s.z), Vector3(0, s.y + .0075, 0), c, "wood", .008, .008, .12)
	Kit.box(n, Vector3(s.x - .02, .008, s.z - .02), Vector3(0, s.y - .018, 0), c.darkened(.45), "", 0)
	for z in [-1, 1]:
		Kit.box(n, Vector3(s.x - .16, .07, .025), Vector3(0, s.y - .06, z * (s.z / 2 - .07)), STEEL.darkened(.1), "metal", .005)
		for x in [-1, 1]:
			var q := Vector3(x * (s.x / 2 - .07), 0, z * (s.z / 2 - .07))
			Kit.box(n, Vector3(.045, s.y - .05, .045), q + Vector3(0, s.y / 2, 0), STEEL, "metal", .006)
			Kit.box(n, Vector3(.075, .07, .075), q + Vector3(0, s.y - .06, 0), STEEL.darkened(.15), "metal", .004)
			foot(n, q, .034)
			for k in [-1, 1]: bolt(n, q + Vector3(k * .02, s.y - .06, z * .039))
	for x in [-1, 1]: Kit.box(n, Vector3(.025, .05, s.z - .18), Vector3(x * (s.x / 2 - .07), s.y - .06, 0), STEEL.darkened(.1), "metal", .004)
	slab(n, Vector3(s.x - .15, .03, s.z - .15), Vector3(0, .18, 0), c.darkened(.2), "wood", .006, .006, .12)
	# следы жизни: царапины и кружок от кружки
	for i in 3: Kit.box(n, Vector3(.09 + i * .03, .001, .003), Vector3(-s.x * .2 + i * s.x * .17, s.y + .0305, s.z * (.1 * i - .15)), c.darkened(.4), "", 0).rotation.y = .4 - i * .7
	Kit.tube(n, range(13).map(func(i): return Vector3(s.x * .3 + cos(i * TAU / 12) * .035, s.y + .0305, s.z * .22 + sin(i * TAU / 12) * .035)), .0018, c.darkened(.4), 0, 4)
	return n


static func desk(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	slab(n, Vector3(1.2, .035, .55), Vector3(0, .7275, 0), WOOD, "wood", .008, .007, .12)
	Kit.box(n, Vector3(1.2, .014, .012), Vector3(0, .7275, -.274), Color("#5b3a26"), "", .002)
	Kit.box(n, Vector3(1.06, .3, .018), Vector3(0, .54, .2), WOOD.darkened(.2), "wood", .006)
	Kit.box(n, Vector3(1.02, .014, .3), Vector3(0, .58, .03), WOOD.darkened(.3), "wood", .004)          # полка под столешницей
	for x in [-1, 1]:
		var q := Vector3(x * .52, 0, 0)
		Kit.tube(n, [q + Vector3(0, .02, -.24), q + Vector3(0, .02, .24)], .019, STEEL, .006, 8, "metal")
		Kit.tube(n, [q + Vector3(0, .02, .12), q + Vector3(0, .4, .1), q + Vector3(0, .7, .12)], .019, STEEL, .006, 8, "metal")
		Kit.tube(n, [q + Vector3(0, .02, -.1), q + Vector3(0, .4, -.08), q + Vector3(0, .7, -.17)], .019, STEEL, .006, 8, "metal")
		Kit.tube(n, [q + Vector3(0, .69, -.23), q + Vector3(0, .69, .23)], .016, STEEL, .005, 8, "metal")
		for z in [-.24, .24]: foot(n, q + Vector3(0, -.004, z), .025)
		Kit.tube(n, [Vector3(x * .6, .66, -.1), Vector3(x * .635, .655, -.1), Vector3(x * .64, .675, -.1)], .005, STEEL, .002, 6, "metal")     # крючок для сумки
		bolt(n, Vector3(x * .46, .6, .212))
	Kit.text(n, ["ТОЭ", "2+2=~", "R", "СОПРО\nТИВЛЯЮСЬ"][int(absf(pos.x * 3 + pos.z * 5)) % 4], Vector3(.38, .7465, .12), .035, Color("#5b3a26")).rotation = Vector3(-PI / 2, .3, 0)
	return n


static func chair(p: Node3D, pos: Vector3, rot := 0.0, c := WOOD) -> Node3D:
	var n := node(p, pos, rot)
	# гнутая фанера: сиденье с загибом вперёд, спинка дугой
	Kit.loft(n, [[-.012, .19, .19, .18], [-.004, .21, .215, .2], [.006, .21, .215, .2], [.014, .195, .2, .185]], c, "wood", .007, 28, Vector3(0, .462, 0), .35)
	Kit.box(n, Vector3(.36, .02, .03), Vector3(0, .452, .205), c.darkened(.15), "wood", .004)
	var back := Kit.loft(n, [[-.15, .18, .012, .012], [-.135, .205, .014, .014], [.12, .205, .014, .014], [.15, .17, .011, .011]], c, "wood", .007, 26, Vector3(0, .82, -.215), .5)
	back.rotation.x = -.12
	for x in [-1, 1]:
		Kit.tube(n, [Vector3(x * .2, .015, .21), Vector3(x * .185, .43, .17), Vector3(x * .185, .44, .12), Vector3(x * .185, .44, -.12), Vector3(x * .185, .47, -.18), Vector3(x * .185, .95, -.24)], .0135, STEEL, .005, 8, "metal")
		Kit.tube(n, [Vector3(x * .185, .44, -.1), Vector3(x * .2, .015, -.23)], .0135, STEEL, .005, 8, "metal")
		Kit.tube(n, [Vector3(x * .193, .2, .19), Vector3(x * .193, .2, -.167)], .009, STEEL, .004, 6, "metal")
		for z in [.21, -.23]: foot(n, Vector3(x * .2, 0, z), .019)
		for y in [.75, .88]: bolt(n, Vector3(x * .15, y, -.195 - (y - .82) * .12), .009)
	Kit.tube(n, [Vector3(-.193, .24, -.165), Vector3(.193, .24, -.165)], .009, STEEL, .004, 6, "metal")
	return n


static func door(p: Node3D, pos: Vector3, rot: float, c: Color, sign := "", note := "") -> Node3D:
	var n := node(p, pos, rot)
	var frame := STEEL.lightened(.08)
	for x in [-1, 1]:
		Kit.box(n, Vector3(.1, 2.2, .14), Vector3(x * .53, 1.1, 0), frame, "metal", .01)
		Kit.box(n, Vector3(.035, 2.2, .03), Vector3(x * .585, 1.1, .07), frame.darkened(.18), "metal", .005)
		Kit.box(n, Vector3(.012, 2.12, .02), Vector3(x * .472, 1.08, .045), Color("#14161f"), "", 0)          # уплотнитель
	Kit.box(n, Vector3(1.16, .12, .14), Vector3(0, 2.24, 0), frame, "metal", .01)
	Kit.box(n, Vector3(1.21, .035, .03), Vector3(0, 2.3, .07), frame.darkened(.18), "metal", .005)
	Kit.box(n, Vector3(.94, .02, .16), Vector3(0, .01, .01), Color("#6a7386"), "metal", .004)
	Kit.box(n, Vector3(.92, 2.16, .06), Vector3(0, 1.09, .0), c, "wood", .008)
	# две филёнки с багетом
	for q in [[1.6, .62, .5], [.62, .66, .76]]:
		var y: float = q[0]
		for e in [[Vector3(q[1], .025, .02), Vector3(0, q[2] / 2, 0)], [Vector3(q[1], .025, .02), Vector3(0, -q[2] / 2, 0)], [Vector3(.025, q[2] + .025, .02), Vector3(q[1] / 2, 0, 0)], [Vector3(.025, q[2] + .025, .02), Vector3(-q[1] / 2, 0, 0)]]:
			Kit.box(n, e[0], Vector3(0, y, .036) + e[1], c.lightened(.12), "wood", .004)
	Kit.box(n, Vector3(.42, .5, .02), Vector3(0, 1.6, .035), NAVY, "", .006)
	Kit.box(n, Vector3(.34, .42, .02), Vector3(0, 1.6, .042), Color("#a9c8f0"), "", .003, 1, .35)
	for i in 2: Kit.box(n, Vector3(.012, .34 - i * .1, .002), Vector3(-.06 + i * .04, 1.6, .0535), Color.WHITE, "", 0, 1, .6).rotation.z = -.5
	Kit.box(n, Vector3(.54, .6, .012), Vector3(0, .62, .032), c.darkened(.12), "wood", .004)
	Kit.box(n, Vector3(.92, .13, .012), Vector3(0, .09, .035), STEEL, "metal", .005)
	for x in [-.42, 0, .42]: bolt(n, Vector3(x, .09, .043), .007)
	for y in [.35, 1.1, 1.85]:
		Kit.cyl(n, .014, .11, Vector3(-.468, y, .046), Color("#6a7386"), "metal", .003)
		Kit.ball(n, .014, Vector3(-.468, y + .06, .046), Color("#6a7386"), "metal", .002)
	# ручка: накладка, нажимная скоба, личинка замка
	slab(n, Vector3(.05, .2, .014), Vector3(.385, 1.05, .036), Color("#aab4c8"), "metal", .004, .004, .5)
	Kit.tube(n, [Vector3(.385, 1.09, .04), Vector3(.385, 1.09, .085), Vector3(.37, 1.09, .092), Vector3(.27, 1.085, .092), Vector3(.258, 1.083, .08)], .0095, Color("#dfe6f2"), .004, 9, "metal")
	Kit.cyl(n, .012, .008, Vector3(.385, 1.0, .044), Color("#d9b04a"), "metal", .002).rotation.x = PI / 2
	Kit.box(n, Vector3(.003, .013, .003), Vector3(.385, .998, .0485), Color("#14161f"), "", 0)
	# доводчик
	Kit.box(n, Vector3(.2, .05, .045), Vector3(-.24, 2.1, .055), Color("#8794ad"), "metal", .005)
	Kit.tube(n, [Vector3(-.2, 2.13, .06), Vector3(.02, 2.15, .15), Vector3(-.12, 2.22, .075)], .008, Color("#6a7386"), .003, 6, "metal")
	if sign:
		var w := .2 + sign.length() * .095
		slab(n, Vector3(w, .26, .04), Vector3(0, 2.5, .05), NAVY, "", .009, .006, .15)
		Kit.box(n, Vector3(w - .05, .21, .004), Vector3(0, 2.5, .07), NAVY.lightened(.12), "", .002)
		for x in [-1, 1]: bolt(n, Vector3(x * (w / 2 - .025), 2.5, .073), .007)
		Kit.text(n, sign, Vector3(0, 2.5, .08), .15)
	if note:
		Kit.box(n, Vector3(.42, .26, .004), Vector3(-.02, .82, .05), Color("#f5dc7a"), "", .004)
		for x in [-1, 1]: Kit.box(n, Vector3(.07, .03, .002), Vector3(-.02 + x * .19, .94, .054), Color("#e8eef8"), "", .001).rotation.z = x * -.7
		Kit.text(n, note, Vector3(-.02, .82, .056), .06, Color("#a5282a"), 0, true, .4)
	return n


## Турникет-трипод. Тумба у стены, планка перегораживает проход вдоль z. Узел hub крутится: треть оборота на человека.
static func turnstile(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var b := Node3D.new()                              # тумба отдельно от планок: её можно склеить
	n.add_child(b)
	slab(b, Vector3(.34, .96, .3), Vector3(0, .5, .16), Color("#8d98ad"), "metal", .008, .02, .2)
	slab(b, Vector3(.38, .05, .34), Vector3(0, 1.0, .16), NAVY, "metal", .007, .012, .3)
	Kit.box(b, Vector3(.36, .06, .32), Vector3(0, .03, .16), STEEL, "metal", .006)
	for y in [.2, .62]: Kit.box(b, Vector3(.24, .012, .004), Vector3(0, y, .312), STEEL, "", 0)
	Kit.text(b, "ПО ОДНОМУ", Vector3(0, .42, .314), .045, NAVY)
	Kit.cyl(b, .075, .06, Vector3(0, .84, .315), STEEL, "metal", .005).rotation.x = PI / 4
	var hub := Node3D.new()
	hub.name = "hub"
	hub.set_meta("moves", true)
	hub.position = Vector3(0, .82, .345)
	n.add_child(hub)
	var a := AXIS
	Kit.ball(hub, .06, Vector3.ZERO, Color("#e08a2a"), "metal", .005)
	for i in 3:
		var d := Vector3(0, 0, 1).rotated(a, i * TAU / 3)
		Kit.tube(hub, [d * .03, d * .56], .019, Color("#dfe6f2"), .005, 9, "metal")
		Kit.ball(hub, .021, d * .56, Color("#1b2338"), "", .004)
	return n


const AXIS := Vector3(0, -.70711, .70711)              # ось планок: одна всегда лежит горизонтально, две свисают
static func tube_lamp(p: Node3D, pos: Vector3, rot := 0.0, warm := false, energy := 2.6, shadow := true) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#ffc47a") if warm else Color("#cfe0ff")
	Kit.box(n, Vector3(1.15, .05, .26), Vector3(0, 0, 0), STEEL, "metal", .008)
	Kit.box(n, Vector3(1.0, .03, .14), Vector3(0, -.035, 0), c, "", .003, 1, 2.6)
	for x in [-.4, .4]:
		Kit.cyl(n, .008, .5, Vector3(x, .27, 0), STEEL, "metal", .003)
	var l := Kit.lamp_light(n, Vector3(0, -.08, 0), c, energy, 5.5, shadow, true)
	l.name = "light"
	var b := Kit.beam(n, Vector3(0, -1.05, 0), 2.0, 1.25, c, .055)
	b.name = "beam"
	return n


static func window(p: Node3D, pos: Vector3, rot := 0.0, w := 1.6) -> Node3D:
	var n := node(p, pos, rot)
	Kit.poster(n, "window", Vector3(0, 0, .02), w, 0, .55)
	slab(n, Vector3(w + .14, .045, .24), Vector3(0, -w * .46, .1), Color("#dfe6f2"), "grain", .008, .012, .12)
	for x in [-1, 1]: Kit.box(n, Vector3(.03, .07, .14), Vector3(x * w * .4, -w * .46 - .055, .06), STEEL, "metal", .005)
	Kit.tube(n, [Vector3(.0, .0, .03), Vector3(.0, .0, .06), Vector3(.0, -.1, .06)], .008, Color("#eef1f7"), .003, 7)
	return n


static func board(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	Kit.box(n, Vector3(3.3, 1.3, .03), Vector3(0, 0, .02), Color("#1d6a52"), "grain", .004)
	for y in [-1, 1]: slab(n, Vector3(3.42, .07, .05), Vector3(0, y * .67, .03), WOOD, "wood", .009, .01, .2)
	for x in [-1, 1]:
		slab(n, Vector3(.07, 1.3, .05), Vector3(x * 1.675, 0, .03), WOOD, "wood", .009, .01, .2)
		for y in [-1, 1]:
			Kit.box(n, Vector3(.11, .11, .058), Vector3(x * 1.672, y * .665, .03), Color("#d9b04a"), "metal", .005)
			bolt(n, Vector3(x * 1.672, y * .665, .061), .011)
	for x in [-.55, .55]: Kit.box(n, Vector3(.006, 1.27, .002), Vector3(x, 0, .036), Color("#12402f"), "", 0)
	# разводы от тряпки
	for i in 5: Kit.tube(n, Kit.bezier(Vector3(-1.4 + i * .55, -.5 + (i % 2) * .15, .0362), Vector3(-.9 + i * .55, -.42 + (i % 3) * .1, .0362), Vector3(.1, .25, 0), Vector3(-.1, -.2, 0), 8), .012, Color("#2c7a60"), 0, 4)
	# лоток, мелки, губка
	slab(n, Vector3(3.2, .03, .13), Vector3(0, -.735, .1), WOOD.lightened(.1), "wood", .006, .006, .15)
	Kit.box(n, Vector3(3.2, .035, .012), Vector3(0, -.72, .16), WOOD.lightened(.1), "wood", .004)
	for i in 5:
		var m := Kit.cyl(n, .009, [.09, .05, .07, .03, .08][i], Vector3(-1.1 + i * .13, -.711, .1 + (i % 2) * .02), [Color.WHITE, Color("#ffd84a"), Color.WHITE, Color("#7ab8ff"), Color.WHITE][i], "", .002)
		m.rotation = Vector3(0, i * .5, PI / 2)
	Kit.box(n, Vector3(.16, .025, .07), Vector3(.5, -.708, .1), WOOD.darkened(.1), "wood", .004)
	slab(n, Vector3(.16, .035, .07), Vector3(.5, -.68, .1), Color("#c9d3e6"), "fabric", .004, .008, .3)
	return n


static func locker(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#4d6490")
	Kit.box(n, Vector3(1.29, .08, .42), Vector3(0, .04, -.01), Color("#1b2338"), "metal", .006)
	Kit.box(n, Vector3(1.31, .03, .47), Vector3(0, 1.865, 0), c.darkened(.2), "metal", .008)
	for i in 3:
		var x := (i - 1) * .43
		Kit.box(n, Vector3(.42, 1.77, .42), Vector3(x, .965, -.012), c.darkened(.18), "metal", .008)
		slab(n, Vector3(.395, 1.73, .025), Vector3(x, .965, .21), c, "metal", .006, .005, .08)
		for k in 5:
			for y in [1.5, .28]: Kit.box(n, Vector3(.2, .012, .012), Vector3(x, y + k * .035, .222), Kit.INK, "", 0)
			for y in [1.5, .28]: Kit.box(n, Vector3(.21, .006, .016), Vector3(x, y + .011 + k * .035, .226), c.lightened(.15), "metal", 0)
		slab(n, Vector3(.045, .15, .012), Vector3(x + .14, .98, .226), STEEL.darkened(.2), "metal", .004, .003, .3)
		Kit.box(n, Vector3(.018, .07, .022), Vector3(x + .14, .995, .238), Color("#dfe6f2"), "metal", .003)
		for y in [.3, .95, 1.6]: Kit.cyl(n, .009, .07, Vector3(x - .2, y, .222), STEEL, "metal", .002)
		Kit.box(n, Vector3(.11, .05, .004), Vector3(x, 1.4, .224), Color("#f5f1e4"), "", .002)
		Kit.text(n, "%d" % (i + 11), Vector3(x, 1.4, .228), .038, Kit.INK)
		if i == 1:                                   # навесной замок
			Kit.box(n, Vector3(.04, .036, .018), Vector3(x + .14, .905, .25), Color("#d9b04a"), "metal", .003)
			Kit.tube(n, Kit.bezier(Vector3(x + .127, .92, .25), Vector3(x + .153, .92, .25), Vector3(0, .04, 0), Vector3(0, .04, 0), 8), .004, Color("#c9cfdb"), .0015, 6, "metal")
	Kit.poster(n, "stop", Vector3(-.43, 1.15, .226), .13)
	slab(n, Vector3(.4, .22, .3), Vector3(.3, 1.99, 0), Color("#a87c48"), "grain", .007, .006, .1)
	return n


static func rack(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#18213a")
	Kit.box(n, Vector3(.7, 1.94, .55), Vector3(0, 1.0, -.03), c, "metal", .01)
	for x in [-1, 1]:
		Kit.box(n, Vector3(.045, 1.9, .05), Vector3(x * .325, 1.0, .27), c.lightened(.1), "metal", .006)
		for i in 24: Kit.box(n, Vector3(.009, .009, .003), Vector3(x * .325, .16 + i * .073, .296), Color("#6a7386"), "", 0)
		for z in [-.24, .2]:
			Kit.cyl(n, .03, .03, Vector3(x * .29, .018, z), Color("#14161f"), "", .004).rotation.z = PI / 2
	Kit.box(n, Vector3(.7, .05, .6), Vector3(0, 1.98, 0), c.lightened(.06), "metal", .008)
	for i in 3:
		Kit.tube(n, range(13).map(func(k): return Vector3(-.2 + i * .2 + cos(k * TAU / 12) * .07, 2.008, sin(k * TAU / 12) * .07)), .005, Color("#6a7386"), .0015, 5, "metal")
		for k in 4: Kit.box(n, Vector3(.12, .004, .014), Vector3(-.2 + i * .2, 2.006, 0), Color("#0a0d15"), "", 0).rotation.y = k * PI / 4
	var kinds := [0, 0, 1, 0, 2, 0, 1, 0, 0]
	for i in 9:
		var k: int = kinds[i]
		var y := .25 + i * .19
		var col: Color = [Color("#2a3658"), Color("#c9cfdb"), Color("#2f6be0")][k]
		Kit.box(n, Vector3(.6, .165, .02), Vector3(0, y, .285), col, "metal", .004)
		for x in [-1, 1]:
			bolt(n, Vector3(x * .288, y + .055, .297), .006)
			bolt(n, Vector3(x * .288, y - .055, .297), .006)
			Kit.tube(n, [Vector3(x * .26, y - .045, .295), Vector3(x * .26, y - .04, .33), Vector3(x * .26, y + .04, .33), Vector3(x * .26, y + .045, .295)], .006, STEEL, .002, 6, "metal")
		match k:
			0:                                       # сервер: корзины дисков и решётка
				for d in 6:
					Kit.box(n, Vector3(.058, .1, .012), Vector3(-.205 + d * .063, y - .02, .298), col.darkened(.35), "metal", .003)
					Kit.box(n, Vector3(.034, .012, .006), Vector3(-.205 + d * .063, y - .055, .306), Color("#c9cfdb"), "metal", .001)
				for d in 7: Kit.box(n, Vector3(.007, .09, .004), Vector3(.185 + (d % 4) * .013, y - .02, .297), Color("#0a0d15"), "", 0)
			1:                                       # коммутатор: два ряда портов
				for d in 24: Kit.box(n, Vector3(.022, .024, .006), Vector3(-.2 + (d % 12) * .035, y - .045 + int(d / 12) * .036, .296), Color("#0a0d15"), "", .0012)
			2:                                       # бесперебойник: экран
				Kit.box(n, Vector3(.16, .07, .008), Vector3(-.12, y - .01, .297), Color("#0a0d15"), "", .003)
				Kit.box(n, Vector3(.14, .05, .004), Vector3(-.12, y - .01, .302), Color("#59d0ff"), "", 0, 1, .9)
				for d in 6: Kit.box(n, Vector3(.13, .006, .004), Vector3(.12, y - .05 + d * .018, .297), col.darkened(.5), "", 0)
		for d in 7: Kit.ball(n, .0065, Vector3(-.23 + d * .04, y + .057, .298), [UI.GOOD, Color("#ffb03a"), UI.BLUE][(i * 3 + d) % 3], "", 0, Vector3.ONE, 2.5)
	for i in 9:
		var x := -.2 + i * .045
		var a := Vector3(x, .585 + (i % 2) * .036, .3)
		var b := Vector3(x + .04, 1.345 + (i % 2) * .036, .3)
		Kit.tube(n, Kit.bezier(a, b, Vector3(.02 * (i % 3), .05, .13 + i * .004), Vector3(0, -.05, .13), 10), .006, [UI.BLUE, Color("#f1a81e"), Color.WHITE][i % 3], .0025)
		for q in [a, b]: Kit.box(n, Vector3(.013, .012, .026), q + Vector3(0, 0, .008), Color("#dfe6f2"), "", .0012)
	return n


static func vending(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#2456d8")
	slab(n, Vector3(1.0, 1.9, .68), Vector3(0, 1.0, -.01), c, "metal", .012, .02, .1)
	for x in [-1, 1]:
		for z in [-1, 1]: Kit.cyl(n, .03, .06, Vector3(x * .42, .03, z * .26), Color("#14161f"), "", .004)
	Kit.box(n, Vector3(.72, 1.09, .012), Vector3(-.08, 1.2, .334), Color("#aab4c8"), "metal", .006)
	Kit.box(n, Vector3(.66, 1.03, .008), Vector3(-.08, 1.2, .342), Color("#0c1226"), "", .003)
	Kit.box(n, Vector3(.94, .2, .012), Vector3(-.0, 1.83, .334), Color("#f1a81e"), "", .005, 1, .5)
	Kit.text(n, "ЕДА*", Vector3(-.05, 1.83, .346), .14, Kit.INK)
	Kit.text(n, "*не точно", Vector3(0, .115, .336), .05, UI.MUTED)
	for y in 4:
		Kit.box(n, Vector3(.66, .012, .05), Vector3(-.08, .755 + y * .25, .36), Color("#a9c8f0"), "", 0, 1, .8)
		for x in 5:
			var q := Vector3(-.34 + x * .13, .76 + y * .25, .38)
			Kit.tube(n, range(17).map(func(k): return q + Vector3(cos(k * .8) * .032, .032 + sin(k * .8) * .03, .02 - k * .0028)), .0022, Color("#c9cfdb"), 0, 4, "metal")
			Kit.box(n, Vector3(.035, .018, .003), q + Vector3(0, -.006, .007), Color("#f5f1e4"), "", .001)
			if (x * 7 + y * 3) % 5 == 0: continue
			var col: Color = [UI.BAD, UI.GOOD, Color("#f1a81e"), Color("#8436c8"), Color.WHITE][(x + y * 2) % 5]
			match (x + y) % 3:
				0:                                   # пакет чипсов
					Kit.loft(n, [[0, .036, .004, .004], [.012, .036, .009, .009], [.07, .037, .021, .021], [.125, .036, .009, .009], [.137, .036, .004, .004]], col, "", .003, 14, q + Vector3(0, .008, -.002), .5)
					Kit.ball(n, .019, q + Vector3(0, .078, .017), Color("#ffe9a8"), "", .001, Vector3(1, .8, .3))
				1:                                   # банка
					Kit.loft(n, [[0, .024, .024, .024], [.008, .029, .029, .029], [.095, .029, .029, .029], [.107, .023, .023, .023]], col, "metal", .003, 14, q + Vector3(0, .008, 0))
					Kit.cyl(n, .0295, .02, q + Vector3(0, .06, 0), Color.WHITE, "", 0)
				2:                                   # бутылка
					Kit.loft(n, [[0, .024, .024, .024], [.06, .026, .026, .026], [.09, .02, .02, .02], [.11, .01, .01, .01], [.125, .01, .01, .01]], col, "", .003, 14, q + Vector3(0, .008, 0))
					Kit.cyl(n, .012, .012, q + Vector3(0, .137, 0), Color.WHITE, "", .0015)
	# оплата: экран, кнопки, щель, возврат
	Kit.box(n, Vector3(.15, .62, .012), Vector3(.375, 1.25, .334), NAVY, "", .005)
	Kit.box(n, Vector3(.11, .06, .006), Vector3(.375, 1.49, .343), Color("#6affb0"), "", .002, 1, .7)
	for i in 12: Kit.box(n, Vector3(.026, .022, .01), Vector3(.34 + (i % 3) * .035, 1.4 - int(i / 3) * .033, .343), Color("#dfe6f2"), "", .0015)
	Kit.box(n, Vector3(.07, .008, .006), Vector3(.375, 1.22, .342), Kit.INK, "", .001)
	Kit.box(n, Vector3(.1, .07, .012), Vector3(.375, 1.12, .343), Color("#14161f"), "", .003)
	Kit.box(n, Vector3(.07, .06, .02), Vector3(.375, 1.0, .336), Color("#aab4c8"), "metal", .003)
	Kit.box(n, Vector3(.66, .26, .012), Vector3(-.08, .4, .334), Color("#aab4c8"), "metal", .005)
	Kit.box(n, Vector3(.6, .2, .012), Vector3(-.08, .4, .341), Kit.INK, "", .003)
	Kit.box(n, Vector3(.56, .1, .008), Vector3(-.08, .44, .35), Color("#2a3658"), "", .003).rotation.x = .2
	Kit.text(n, "ТОЛКАЙ", Vector3(-.08, .44, .358), .045, UI.MUTED)
	Kit.box(n, Vector3(.2, .11, .002), Vector3(.0, .66, .334), Color("#f5dc7a"), "", .002).rotation.z = .06
	Kit.text(n, "не пинать\n(помогает)", Vector3(.0, .66, .338), .032, Color("#a5282a"))
	var l := Kit.lamp_light(n, Vector3(0, 1.3, .9), Color("#5a9cff"), .9, 2.5)
	l.name = "light"
	return n


static func bench(p: Node3D, pos: Vector3, rot := 0.0, w := 1.6) -> Node3D:
	var n := node(p, pos, rot)
	for i in 4: slab(n, Vector3(w, .032, .085), Vector3(0, .464, -.145 + i * .098), WOOD.darkened(.05 * (i % 2)), "wood", .006, .008, .15)
	for i in 2: slab(n, Vector3(w, .085, .03), Vector3(0, .72 + i * .11, -.225 - i * .02), WOOD.darkened(.05 * (i % 2)), "wood", .006, .008, .15)
	for x in [-1, 1]:
		var q: float = x * (w / 2 - .14)
		Kit.tube(n, [Vector3(q, .02, .17), Vector3(q, .42, .15), Vector3(q, .44, .1), Vector3(q, .44, -.17), Vector3(q, .5, -.21), Vector3(q, .9, -.26)], .02, Color("#2a3658"), .006, 9, "metal")
		Kit.tube(n, [Vector3(q, .44, -.12), Vector3(q, .02, -.22)], .02, Color("#2a3658"), .006, 9, "metal")
		Kit.tube(n, Kit.bezier(Vector3(q, .43, .13), Vector3(q, .2, -.17), Vector3(0, -.15, 0), Vector3(0, 0, .15), 8), .01, Color("#2a3658"), .004, 6, "metal")
		for z in [.17, -.22]: foot(n, Vector3(q, 0, z), .032)
		for i in 4: bolt(n, Vector3(q, .482, -.145 + i * .098), .009)
		for i in 2: bolt(n, Vector3(q, .72 + i * .11, -.207 - i * .02), .009)
	return n


static func skeleton(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#eae3cf")
	var d := c.darkened(.15)
	Kit.cyl(n, .28, .035, Vector3(0, .02, 0), NAVY, "", .008, .26)
	Kit.cyl(n, .012, 1.4, Vector3(0, .74, -.12), STEEL, "metal", .004)
	Kit.tube(n, [Vector3(0, 1.43, -.12), Vector3(0, 1.46, -.05)], .01, STEEL, .003, 6, "metal")
	for i in 15:                                     # позвоночник с отростками
		var y := .92 + i * .038
		var z := -.035 - .02 * sin(i * .42)
		Kit.cyl(n, .021 - i * .0005, .025, Vector3(0, y, z), c, "", .003)
		Kit.box(n, Vector3(.06, .01, .012), Vector3(0, y, z - .012), d, "", .002)
	for i in 9:                                      # рёбра дугой к грудине
		var y := 1.4 - i * .038
		var w := .095 + .055 * sin((i + 1.5) * .3)
		var front := y - .05 - i * .004
		for s in [-1, 1]: Kit.tube(n, Kit.bezier(Vector3(0, y, -.05), Vector3(s * (.02 if i < 7 else .07), front, .085 - maxf(0, i - 6) * .01), Vector3(s * w * 1.35, .02, -.05), Vector3(s * w * 1.25, .0, .02), 9), .0075, c, .0035, 6)
	Kit.loft(n, [[0, .012, .007, .007], [.05, .02, .008, .008], [.17, .018, .008, .008], [.2, .03, .009, .009]], c, "", .003, 12, Vector3(0, 1.15, .088))
	Kit.loft(n, [[-.05, .035, .025, .03], [0, .085, .03, .045], [.05, .125, .02, .05], [.07, .12, .012, .04]], c, "", .005, 20, Vector3(0, .87, -.02))
	for s in [-1, 1]:
		Kit.ball(n, .032, Vector3(s * .055, .89, .022), d, "", .001, Vector3(1.1, .8, .3))
		Kit.tube(n, Kit.bezier(Vector3(s * .02, 1.4, .07), Vector3(s * .175, 1.42, -.01), Vector3(s * .05, .03, .01), Vector3(s * -.05, .0, .02), 8), .009, c, .003, 6)          # ключица
		Kit.loft(n, [[-.075, .008, .004, .004], [.0, .04, .006, .006], [.045, .05, .007, .007]], c, "", .003, 12, Vector3(s * .105, 1.34, -.085))
		for limb in [[Vector3(s * .185, 1.41, -.02), Vector3(s * .235, 1.13, -.01), .0135], [Vector3(s * .235, 1.11, -.01), Vector3(s * .262, .87, .04), .009], [Vector3(s * .25, 1.11, -.022), Vector3(s * .28, .87, .03), .008], [Vector3(s * .09, .85, -.01), Vector3(s * .085, .48, .015), .018], [Vector3(s * .083, .45, .01), Vector3(s * .083, .1, -.01), .015], [Vector3(s * .105, .44, .0), Vector3(s * .1, .1, -.02), .007]]:
			Kit.tube(n, [limb[0], limb[0].lerp(limb[1], .5), limb[1]], limb[2], c, .004, 8)
			for q in [limb[0], limb[1]]: Kit.ball(n, limb[2] * 1.65, q, c, "", .0035, Vector3(1.1, .85, 1))
		Kit.ball(n, .02, Vector3(s * .086, .475, .04), d, "", .002, Vector3(1, 1.1, .5))
		for i in 5:                                  # пальцы рук и ног
			Kit.tube(n, [Vector3(s * .272, .855, .04), Vector3(s * (.255 + i * .012), .8, .05 + i * .003), Vector3(s * (.252 + i * .014), .745 + absi(i - 2) * .007, .062)], .0045, c, .002, 5)
			Kit.tube(n, [Vector3(s * .09, .075, .01), Vector3(s * (.066 + i * .013), .05, .09), Vector3(s * (.063 + i * .015), .044, .145 - i * .007)], .0055, c, .002, 5)
		Kit.ball(n, .024, Vector3(s * .088, .062, -.035), c, "", .003)
		# глазницы и скулы
		Kit.ball(n, .036, Vector3(s * .05, 1.655, .098), Kit.INK, "", 0, Vector3(1, .95, .5))
		Kit.tube(n, Kit.bezier(Vector3(s * .035, 1.615, .125), Vector3(s * .115, 1.635, .03), Vector3(s * .04, -.01, .01), Vector3(0, 0, .05), 6), .012, c, .003, 6)
	Kit.loft(n, [[-.075, .06, .1, .05], [-.03, .085, .12, .1], [.03, .115, .118, .13], [.09, .118, .115, .13], [.14, .08, .08, .095], [.155, .03, .03, .04]], c, "", .007, 26, Vector3(0, 1.64, 0))
	Kit.ball(n, .014, Vector3(0, 1.605, .115), Kit.INK, "", 0, Vector3(.8, 1.4, .5))
	Kit.loft(n, [[-.03, .04, .045, .02], [-.015, .055, .06, .03], [.0, .06, .062, .03]], c, "", .005, 20, Vector3(0, 1.535, .055))
	for i in 8:
		var a := (i - 3.5) * .3
		for y in [1.548, 1.566]: Kit.box(n, Vector3(.012, .016, .008), Vector3(sin(a) * .058, y, .06 + cos(a) * .058), Color("#fffdf2"), "", .0015).rotation.y = a
	# каска
	Kit.loft(n, [[0, .15, .15, .16], [.05, .148, .148, .158], [.1, .115, .115, .12], [.13, .05, .05, .05]], Color("#f1a81e"), "", .008, 26, Vector3(0, 1.735, -.005))
	Kit.loft(n, [[0, .165, .2, .172], [.01, .165, .2, .172]], Color("#f1a81e"), "", .006, 26, Vector3(0, 1.73, 0))
	for x in [-.04, 0, .04]: Kit.tube(n, Kit.bezier(Vector3(x, 1.79, .14), Vector3(x, 1.79, -.155), Vector3(0, .1, -.05), Vector3(0, .1, .05), 8), .008, Color("#d8901a"), .003, 6)
	Kit.tube(n, [Vector3(.06, 1.36, .1), Vector3(.18, 1.09, .11)], .003, UI.BLUE, .001, 5)
	Kit.box(n, Vector3(.3, .16, .008), Vector3(.18, 1.0, .11), Color.WHITE, "", .005)
	Kit.text(n, "Петров\n2-й курс", Vector3(.18, 1.0, .118), .045, Kit.INK)
	return n


static func bed(p: Node3D, pos: Vector3, rot := 0.0, c := Color("#2456d8")) -> Node3D:
	var n := node(p, pos, rot)
	for z in [-1, 1]:
		Kit.box(n, Vector3(1.94, .1, .03), Vector3(0, .32, z * .455), WOOD, "wood", .008)
	for i in 6: Kit.box(n, Vector3(.08, .02, .9), Vector3(-.8 + i * .32, .35, 0), WOOD.lightened(.1), "wood", .004)
	for x in [-1, 1]:
		var h := .8 if x < 0 else .56
		for z in [-1, 1]:
			Kit.box(n, Vector3(.06, h, .06), Vector3(x * .98, h / 2, z * .455), WOOD.darkened(.15), "wood", .008)
			Kit.ball(n, .036, Vector3(x * .98, h + .02, z * .455), WOOD.darkened(.05), "wood", .006, Vector3(1, .9, 1))
		slab(n, Vector3(.035, h - .32, .88), Vector3(x * .98, h / 2 + .1, 0), WOOD.darkened(.1), "wood", .007, .008, .15)
	slab(n, Vector3(1.9, .16, .88), Vector3(0, .44, 0), Color("#d9dfec"), "fabric", .009, .03, .16)
	for z in [-1, 1]: Kit.tube(n, [Vector3(-.9, .5, z * .44), Vector3(.9, .5, z * .44)], .006, Color("#aab8d6"), 0, 5)
	# одеяло со складками и отворотом, край свисает
	Kit.loft(n, [[-.09, .635, .485, .485], [-.02, .635, .475, .475], [.03, .61, .45, .45], [.055, .54, .38, .38]], c, "fabric", .01, 36, Vector3(.31, .54, 0), .2)
	Kit.loft(n, [[-.075, .09, .49, .49], [-.01, .09, .482, .482], [.05, .08, .455, .455], [.07, .05, .4, .4]], c.lightened(.45), "fabric", .007, 30, Vector3(-.28, .542, 0), .25)
	for i in 5:
		var x := -.08 + i * .19
		Kit.tube(n, Kit.bezier(Vector3(x, .598 - .01 * (i % 2), -.3 + .05 * i), Vector3(x + .1 - .05 * (i % 3), .598, .1 + .05 * i), Vector3(.08, .006, .1), Vector3(-.06, .004, -.08), 8), .009, c.darkened(.16), 0, 5, "fabric", .3)
	# подушка продавлена посередине
	var pil := Kit.loft(n, [[-.05, .14, .24, .24], [-.02, .205, .315, .315], [.02, .21, .32, .32], [.055, .16, .26, .26], [.05, .06, .1, .1]], Color("#f6f8fc"), "fabric", .009, 30, Vector3(-.69, .575, 0), .45)
	pil.rotation.z = .08
	return n


static func fridge(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#dfe6f2")
	slab(n, Vector3(.62, 1.66, .54), Vector3(0, .87, -.03), c.darkened(.06), "metal", .011, .02, .1)
	slab(n, Vector3(.61, .45, .06), Vector3(0, 1.46, .27), c, "metal", .008, .014, .12)
	slab(n, Vector3(.61, 1.13, .06), Vector3(0, .66, .27), c, "metal", .008, .014, .12)
	for x in [-1, 1]: foot(n, Vector3(x * .25, 0, .2), .03)
	for i in 6: Kit.box(n, Vector3(.45, .005, .01), Vector3(0, .055 + i * .007, .245), Kit.INK, "", 0)
	for q in [[1.3, 1.52], [.82, 1.12]]:
		Kit.tube(n, [Vector3(-.25, q[0], .3), Vector3(-.25, q[0] + .015, .34), Vector3(-.25, q[1] - .015, .34), Vector3(-.25, q[1], .3)], .012, STEEL, .004, 8, "metal")
	Kit.text(n, "САРЫ-АРКА-73", Vector3(.12, 1.63, .302), .028, UI.BLUE)
	Kit.box(n, Vector3(.26, .17, .003), Vector3(.1, 1.45, .302), Color("#f5f1e4"), "", .003).rotation.z = .04
	Kit.text(n, "ПУСТО", Vector3(.1, 1.45, .306), .06, UI.BAD).rotation.z = .04
	for i in 6:                                      # магнитики
		var q := Vector3([.02, .2, .22, -.1, .16, .06][i], [1.54, 1.53, 1.0, 1.05, .9, 1.08][i], .305)
		if i % 2: Kit.box(n, Vector3(.045, .035, .008), q, [UI.BAD, UI.GOOD, UI.BLUE][i % 3], "", .003).rotation.z = i * .2 - .5
		else: Kit.cyl(n, .02, .008, q, [Color("#f1a81e"), Color("#8436c8"), UI.GOOD][int(i / 2)], "", .003).rotation.x = PI / 2
	for i in 2: Kit.box(n, Vector3(.012, .5 - i * .15, .001), Vector3(.24 - i * .025, .5, .3015), Color.WHITE, "", 0, 1, .15)
	slab(n, Vector3(.4, .12, .3), Vector3(.02, 1.76, -.02), Color("#a87c48"), "grain", .006, .006, .1)
	return n


static func computer(p: Node3D, pos: Vector3, rot := 0.0, glow := Color("#2f7bff")) -> Node3D:
	var n := node(p, pos, rot)
	var d := Color("#1b2338")
	slab(n, Vector3(.6, .37, .028), Vector3(0, .345, .006), d, "", .007, .008, .1)
	slab(n, Vector3(.38, .24, .04), Vector3(0, .335, -.02), d.lightened(.05), "", .005, .012, .2)
	for i in 6: Kit.box(n, Vector3(.2, .005, .004), Vector3(0, .39 - i * .013, -.041), Color("#0a0d15"), "", 0)
	Kit.box(n, Vector3(.56, .315, .006), Vector3(0, .355, .0205), glow.darkened(.55), "", .002, 1, .7)
	# рабочий стол: шапка окна, боковая панель, строки, график
	Kit.box(n, Vector3(.54, .02, .001), Vector3(0, .495, .0245), glow.lightened(.1), "", 0, 1, 1)
	for i in 3: Kit.ball(n, .004, Vector3(.225 + i * .015, .495, .0255), [UI.GOOD, Color("#ffb03a"), UI.BAD][i], "", 0, Vector3(1, 1, .2), 1.5)
	Kit.box(n, Vector3(.1, .27, .001), Vector3(-.22, .345, .0245), glow.darkened(.25), "", 0, 1, .8)
	for i in 5: Kit.box(n, Vector3(.07, .012, .001), Vector3(-.22, .455 - i * .035, .0255), Color("#dfeaff"), "", 0, 1, .8)
	for i in 6: Kit.box(n, Vector3([.24, .3, .16, .27, .2, .1][i], .009, .001), Vector3(-.15 + [.24, .3, .16, .27, .2, .1][i] / 2, .465 - i * .022, .0245), [Color.WHITE, Color("#ffcf6a"), Color.WHITE, Color("#6affb0"), Color.WHITE, Color("#6affb0")][i], "", 0, 1, 1)
	Kit.tube(n, range(9).map(func(i): return Vector3(-.14 + i * .045, .25 + [.0, .03, .015, .05, .035, .07, .045, .08, .075][i], .026)), .0025, Color("#ffb03a"), 0, 4)
	Kit.box(n, Vector3(.38, .002, .001), Vector3(.05, .235, .0255), Color("#dfeaff"), "", 0, 1, .8)
	Kit.ball(n, .003, Vector3(.27, .175, .021), UI.GOOD, "", 0, Vector3.ONE, 3)
	# нога, подставка, клавиатура, мышь
	Kit.loft(n, [[0, .04, .02, .02], [.12, .028, .014, .014], [.2, .04, .016, .016]], d, "", .005, 14, Vector3(0, .02, -.03), .5)
	Kit.loft(n, [[0, .13, .09, .08], [.01, .13, .09, .08], [.016, .11, .075, .065]], d, "", .005, 26, Vector3(0, .0, -.02), .7)
	slab(n, Vector3(.45, .018, .15), Vector3(0, .012, .22), Color("#2a3658"), "", .005, .005, .15)
	for r in 4:
		for k in 13: Kit.box(n, Vector3(.026, .008, .024), Vector3(-.195 + k * .0325, .024, .168 + r * .0305), Color("#dfe6f2") if (k + r * 5) % 9 else Color("#f1a81e"), "", .001)
	Kit.box(n, Vector3(.17, .008, .02), Vector3(-.01, .024, .286), Color("#dfe6f2"), "", .001)
	Kit.loft(n, [[0, .027, .045, .045], [.012, .028, .046, .046], [.026, .018, .03, .032], [.03, .006, .012, .012]], d.lightened(.08), "", .004, 18, Vector3(.3, .002, .22), .85)
	Kit.box(n, Vector3(.005, .006, .014), Vector3(.3, .031, .2), Color("#6affb0"), "", 0, 1, 1)
	Kit.tube(n, Kit.bezier(Vector3(.3, .01, .175), Vector3(.13, .008, -.09), Vector3(0, 0, -.12), Vector3(.12, 0, 0), 9), .0025, Color("#14161f"), .0015, 5)
	Kit.lamp_light(n, Vector3(0, .35, .4), glow, .7, 1.8)
	return n


static func radiator(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#c3cde2")
	for i in 9:
		var x := -.4 + i * .1
		Kit.loft(n, [[0, .03, .035, .035], [.03, .044, .055, .05], [.09, .036, .045, .045], [.46, .036, .045, .045], [.52, .044, .055, .05], [.55, .03, .035, .035]], c, "grain", .005, 16, Vector3(x, .18, .06), .6)
		Kit.box(n, Vector3(.012, .36, .012), Vector3(x, .455, .103), c.darkened(.22), "", 0)
	for y in [.23, .68]: Kit.cyl(n, .024, .98, Vector3(0, y, .06), c.darkened(.1), "grain", .004).rotation.z = PI / 2
	Kit.tube(n, [Vector3(-.48, .68, .06), Vector3(-.58, .68, .06), Vector3(-.6, .66, .05), Vector3(-.6, .0, .05)], .017, c.darkened(.1), .005, 9, "grain")
	Kit.tube(n, [Vector3(-.48, .23, .06), Vector3(-.53, .23, .06), Vector3(-.545, .21, .05), Vector3(-.545, .0, .05)], .017, c.darkened(.1), .005, 9, "grain")
	Kit.cyl(n, .025, .05, Vector3(-.55, .68, .095), Color("#d6362f"), "", .004).rotation.x = PI / 2
	Kit.cyl(n, .013, .03, Vector3(.5, .68, .06), Color("#d9b04a"), "metal", .003).rotation.z = PI / 2
	return n


static func shelf(p: Node3D, pos: Vector3, rot := 0.0, w := 2.0, h := 2.1, levels := 5) -> Node3D:
	var n := node(p, pos, rot)
	for x in [-1, 1]:
		for z in [-1, 1]:
			var q := Vector3(x * (w / 2 - .025), h / 2, z * .205)
			Kit.box(n, Vector3(.045, h, .006), q + Vector3(0, 0, z * .018), STEEL, "metal", .006)          # уголок с перфорацией
			Kit.box(n, Vector3(.006, h, .042), q + Vector3(x * .02, 0, 0), STEEL, "metal", .004)
			if z > 0:
				for i in int(h / .1): Kit.box(n, Vector3(.01, .028, .002), q + Vector3(0, -h / 2 + .06 + i * .1, .022), Color("#2a3658"), "", 0)
			foot(n, Vector3(q.x, -.002, q.z), .034)
		for i in 2: Kit.box(n, Vector3(.005, .02, .56), Vector3(x * (w / 2 - .01), h * (.3 + i * .4), 0), STEEL.darkened(.15), "metal", .003).rotation.x = .8 - i * 1.6
	for i in levels:
		var y := .15 + i * (h - .25) / (levels - 1)
		Kit.box(n, Vector3(w, .012, .45), Vector3(0, y + .0115, 0), Color("#5a6d96"), "metal", .005)
		for z in [-1, 1]: Kit.box(n, Vector3(w, .04, .01), Vector3(0, y - .003, z * .222), Color("#5a6d96").darkened(.15), "metal", .005)
		for x in [-1, 1]:
			for k in [-1, 1]: bolt(n, Vector3(x * (w / 2 - .025) + k * .012, y - .003, .23), .007)
	return n


static func crate(p: Node3D, pos: Vector3, rot := 0.0, s := .4, label := "") -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#a87c48")
	var h := s * .75
	var z := s * .4
	Kit.box(n, Vector3(s, h, s * .8), Vector3(0, h / 2, 0), c, "grain", .008)
	for k in [-1, 1]:                                 # клапаны крышки чуть разошлись
		Kit.box(n, Vector3(s * .985, .004, z * .97), Vector3(0, h + .004, k * z * .505), c.lightened(.08), "grain", .003).rotation.x = k * .03
	Kit.box(n, Vector3(s * .16, .002, s * .81), Vector3(0, h + .0085, 0), Color("#dcb87c"), "", 0)
	for k in [-1, 1]:
		Kit.box(n, Vector3(s * .16, h * .3, .002), Vector3(0, h * .86, k * (z + .0015)), Color("#dcb87c"), "", 0)
		Kit.box(n, Vector3(.003, h * .13, s * .22), Vector3(k * s * .5, h * .7, 0), Color("#3a2a18"), "", 0)          # ручка-прорезь
	Kit.box(n, Vector3(s * .3, h * .26, .002), Vector3(-s * .28, h * .2, z + .0015), Color("#f5f1e4"), "", .0015)
	for i in 7: Kit.box(n, Vector3(s * (.012 if i % 3 else .022), h * .14, .001), Vector3(-s * .385 + i * s * .035, h * .22, z + .003), Kit.INK, "", 0)
	for i in 2:
		var q := Vector3(s * (.27 + i * .12), h * .2, z + .002)
		Kit.tube(n, [q + Vector3(0, -h * .09, 0), q + Vector3(0, h * .09, 0)], s * .008, Kit.INK, 0, 4)
		Kit.tube(n, [q + Vector3(-s * .03, h * .04, 0), q + Vector3(0, h * .1, 0), q + Vector3(s * .03, h * .04, 0)], s * .008, Kit.INK, 0, 4)
	if label: Kit.text(n, label, Vector3(0, s * .4, s * .41), s * .16, Kit.INK)
	return n


static func reel(p: Node3D, pos: Vector3, rot: float, c: Color, r := .28) -> Node3D:
	var n := node(p, pos, rot)
	for z in [-1, 1]:
		Kit.cyl(n, r, .022, Vector3(0, r, z * .1), WOOD, "wood", .008).rotation.x = PI / 2
		Kit.tube(n, range(25).map(func(k): return Vector3(cos(k * TAU / 24) * r * .97, r + sin(k * TAU / 24) * r * .97, z * .114)), .006, WOOD.darkened(.25), 0, 5)
		for i in 4: Kit.box(n, Vector3(r * 1.85, .004, .003), Vector3(0, r, z * .112), WOOD.darkened(.35), "", 0).rotation.z = i * PI / 4          # стыки досок
		Kit.cyl(n, r * .3, .008, Vector3(0, r, z * .114), STEEL, "metal", .004).rotation.x = PI / 2
		Kit.cyl(n, r * .16, .01, Vector3(0, r, z * .116), Color("#0a0d15"), "", .002).rotation.x = PI / 2
		for i in 6: bolt(n, Vector3(cos(i * TAU / 6) * r * .24, r + sin(i * TAU / 6) * r * .24, z * .12), .008)
	Kit.cyl(n, r * .74, .18, Vector3(0, r, 0), c.darkened(.35), "", 0).rotation.x = PI / 2
	for i in 9:                                      # витки кабеля
		var rr := r * (.79 + .025 * (i % 2))
		Kit.tube(n, range(25).map(func(k): return Vector3(cos(k * TAU / 24) * rr, r + sin(k * TAU / 24) * rr, -.08 + i * .02)), .0125, c.darkened(.07 * (i % 2)), .003, 7)
	Kit.tube(n, Kit.bezier(Vector3(r * .8, r, .06), Vector3(r * 1.25, .012, .16), Vector3(0, -r * .6, 0), Vector3(-.08, 0, 0), 9), .0125, c, .003, 7)
	for i in 3: Kit.tube(n, [Vector3(r * 1.25, .012, .16), Vector3(r * 1.25 + .05, .014, .15 + i * .012)], .004, [Color("#8a4a24"), Color("#2f7bff"), Color("#b9cf3a")][i], .001, 5)
	return n


static func ladder(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var y := Color("#f1b51e")
	for z in [-1, 1]:
		var side := node(n, Vector3(0, 0, 0))
		side.position = Vector3(0, 1.8, 0)
		side.rotation.x = z * -.22
		for x in [-1, 1]:
			Kit.box(side, Vector3(.012, 1.85, .055), Vector3(x * .235, -.92, 0), y, "metal", .006)          # швеллер
			for k in [-1, 1]: Kit.box(side, Vector3(.026, 1.85, .008), Vector3(x * .225, -.92, k * .026), y.darkened(.12), "metal", .003)
			Kit.box(side, Vector3(.05, .05, .075), Vector3(x * .23, -1.83, 0), Color("#14161f"), "", .005)
		for i in 6:
			Kit.box(side, Vector3(.44, .022, .07 if z > 0 else .03), Vector3(0, -.22 - i * .28, 0), STEEL, "metal", .005)
			if z > 0:
				for k in 3: Kit.box(side, Vector3(.42, .004, .006), Vector3(0, -.207 - i * .28, -.022 + k * .022), STEEL.darkened(.35), "", 0)
			for x in [-1, 1]: bolt(side, Vector3(x * .243, -.22 - i * .28, 0), .009, true)
	slab(n, Vector3(.44, .035, .2), Vector3(0, 1.8, 0), Color("#d6362f"), "", .006, .008, .2)
	for x in [-1, 1]: Kit.tube(n, [Vector3(x * .21, .95, .19), Vector3(x * .21, .92, 0), Vector3(x * .21, .95, -.19)], .007, STEEL, .003, 6, "metal")
	Kit.box(n, Vector3(.1, .06, .002), Vector3(.0, 1.735, .062), Color("#f5f1e4"), "", .002)
	Kit.text(n, "не выше\nпредпоследней", Vector3(0, 1.735, .066), .016, UI.BAD)
	return n


static func pipes(p: Node3D, y: float, x0: float, x1: float, z: float, along_x := true) -> void:
	for i in 3:
		var c: Color = [Color("#a5562c"), Color("#5a76b4"), Color("#8794ad")][i]
		var r: float = [.06, .045, .03][i]
		var m := Kit.cyl(p, r, absf(x1 - x0), Vector3((x0 + x1) / 2, y - i * .15, z) if along_x else Vector3(z, y - i * .15, (x0 + x1) / 2), c, "metal", .008)
		m.rotation = Vector3(0, 0, PI / 2) if along_x else Vector3(PI / 2, 0, 0)
		var n := int(absf(x1 - x0) / 2.2)
		for k in n:
			var q := x0 + (k + .5) * (x1 - x0) / n
			var f := Kit.cyl(p, r * 1.35, .08, Vector3(q, y - i * .15, z) if along_x else Vector3(z, y - i * .15, q), c.darkened(.15), "metal", .007)
			f.rotation = m.rotation


static func tree(p: Node3D, pos: Vector3, h := 3.0) -> Node3D:
	var n := node(p, pos)
	n.rotation.y = pos.x * 1.7 + pos.z
	Kit.loft(n, [[0, .15, .13, .14], [.12, .1, .1, .1], [h * .5, .06, .06, .06], [h * .95, .015, .015, .015]], Color("#5b3a26"), "wood", .012, 10)
	for i in 7:                                      # ярусы лап: звезда с опущенными концами и снегом
		var y := h * (.2 + i * .115)
		var r := h * (.31 - i * .04)
		var k := 9
		var rings := []
		var pts := []
		for a in k * 2 + 1:
			var ang := (a + i * .7) * PI / k
			var q := r * (1.0 if a % 2 == 0 else .62)
			pts.append(Vector3(cos(ang) * q, (-.1 if a % 2 == 0 else -.03) * h * .6 * r, sin(ang) * q))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [1, -1]:
			for a in k * 2:
				var tri := [Vector3(0, h * .17, 0), pts[a], pts[a + 1]] if side > 0 else [Vector3(0, h * .02, 0), pts[a + 1], pts[a]]
				for e in tri:
					st.set_uv(Vector2(e.x, e.z) * .8)
					st.add_vertex(e)
		st.generate_normals()
		Kit.add(n, st.commit(), Kit.mat(Color("#1a5a42").lightened(.02 * i), "fabric", 2, .014), Vector3(0, y, 0))
		for a in k:
			var ang := (a * 2 + i * .7) * PI / k
			if (a * 3 + i) % 4: Kit.ball(n, r * .17, Vector3(cos(ang) * r * .72, y - .02 * h * r + h * .035, sin(ang) * r * .72), Color("#e6eefc"), "snow", .005, Vector3(1.3, .5, 1.3))
	Kit.ball(n, .07, Vector3(0, h * 1.055, 0), Color("#e6eefc"), "snow", .006, Vector3(1, .7, 1))
	Kit.ball(n, .42, Vector3(0, -.02, 0), Color("#e6eefc"), "snow", .008, Vector3(1.2, .28, 1.1))
	return n


static func street_lamp(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#2a3658")
	Kit.loft(n, [[0, .13, .13, .13], [.05, .13, .13, .13], [.08, .09, .09, .09], [.7, .085, .085, .085], [.76, .06, .06, .06], [4.35, .042, .042, .042]], c, "metal", .013, 14)
	for i in 4: Kit.cyl(n, .014, .03, Vector3(cos(i * PI / 2 + .7) * .105, .06, sin(i * PI / 2 + .7) * .105), STEEL, "metal", .003)
	Kit.box(n, Vector3(.1, .28, .012), Vector3(0, .42, .084), c.lightened(.12), "metal", .005)
	Kit.poster(n, "stop", Vector3(0, .45, .093), .06)
	Kit.tube(n, Kit.bezier(Vector3(0, 4.3, 0), Vector3(0, 4.6, .9), Vector3(0, .4, .1), Vector3(0, 0, -.3), 10), .035, c, .012, 9, "metal")
	Kit.tube(n, [Vector3(0, 3.9, .03), Vector3(0, 4.25, .22), Vector3(0, 4.52, .42)], .014, c, .006, 6, "metal")
	Kit.loft(n, [[0, .11, .3, .24], [.03, .115, .31, .25], [.08, .07, .2, .22], [.11, .03, .06, .14]], STEEL, "metal", .011, 22, Vector3(0, 4.555, 1.1), .7)
	Kit.loft(n, [[-.035, .05, .16, .14], [-.01, .09, .24, .19], [0, .095, .25, .2]], Color("#ffe2a8"), "", 0, 20, Vector3(0, 4.555, 1.1), .7).material_override = Kit.mat(Color("#ffe2a8"), "", 0, 0, 3)
	Kit.ball(n, .1, Vector3(0, 4.655, 1.08), Color("#e6eefc"), "snow", .006, Vector3(.7, .3, 1.8))
	Kit.lamp_light(n, Vector3(0, 4.45, 1.1), Color("#ffd28a"), 4.5, 9, false, true)
	Kit.beam(n, Vector3(0, 2.3, 1.1), 4.4, 2.2, Color("#ffd28a"), .06)
	return n


static func building(p: Node3D, pos: Vector3, s: Vector3, rot := 0.0, tex := "brick", c := Color.WHITE, lit := .7) -> Node3D:
	var n := node(p, pos, rot)
	Kit.box(n, s, Vector3(0, s.y / 2, 0), c, tex, .03, .5)
	Kit.box(n, Vector3(s.x + .3, .22, s.z + .3), Vector3(0, s.y + .08, 0), Color("#e6eefc"), "snow", .025)
	var nx := int(s.x / 1.5)
	for y in range(1, int(s.y / 2.4)):
		for x in nx:
			var on := fmod(absf(sin(x * 12.7 + y * 78.2 + pos.x) * 437.5), 1.0) < lit
			var q := Vector3((x - (nx - 1) / 2.0) * 1.5, y * 2.4 + 1.2, s.z / 2 + .02)
			Kit.box(n, Vector3(.95, 1.25, .06), q, Color("#c9d3e6"), "", .016)
			Kit.box(n, Vector3(.76, 1.05, .04), q + Vector3(0, 0, .025), Color("#ffdf8a") if on else Color("#18264c"), "", .006, 1, 1.1 if on else 0.0)
			Kit.box(n, Vector3(.05, 1.05, .05), q + Vector3(0, 0, .035), Color("#c9d3e6"), "", 0)
	return n


static func van(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	var c := Color("#dfe6f2")
	# кузов: сечение вытянуто по X, нос со скосом
	slab(n, Vector3(4.5, 1.5, 1.8), Vector3(-.02, 1.2, 0), c, "metal", .022, .09, .12)
	Kit.loft(n, [[0, .55, .84, .84], [.12, .58, .88, .88], [.55, .56, .86, .86], [.72, .4, .8, .8]], c, "metal", .02, 28, Vector3(2.45, .42, 0), .3)
	Kit.box(n, Vector3(4.56, .16, 1.83), Vector3(-.02, .98, 0), Color("#2456d8"), "", .004)
	Kit.box(n, Vector3(4.56, .03, 1.84), Vector3(-.02, .86, 0), Color("#f1a81e"), "", .002)
	Kit.box(n, Vector3(4.6, .12, 1.72), Vector3(.1, .4, 0), Color("#14161f"), "", .01)
	Kit.ball(n, 1.0, Vector3(-.1, 1.95, 0), Color("#e6eefc"), "snow", .012, Vector3(2.15, .1, .82))
	for s in [-1, 1]:
		for i in 4:
			var q := Vector3(-1.75 + i * .82, 1.5, s * .903)
			slab(n, Vector3(.74, .56, .02), q, Color("#14161f"), "", .007, .008, .25)
			slab(n, Vector3(.67, .49, .02), q + Vector3(0, 0, s * .006), Color("#ffdf8a"), "", .002, .006, .25).material_override = Kit.mat(Color("#ffdf8a"), "", 0, .002, .7)
			Kit.box(n, Vector3(.67, .012, .008), q + Vector3(0, .08, s * .018), Color("#14161f"), "", 0)
			if i % 2 == (0 if s > 0 else 1):         # пассажиры силуэтами
				Kit.ball(n, .1, q + Vector3(.05, -.02, s * .012), Color("#3a2a3a"), "", 0, Vector3(1, 1.15, .05))
				Kit.ball(n, .18, q + Vector3(.05, -.2, s * .012), Color("#3a2a3a"), "", 0, Vector3(1.1, .4, .03))
		for x in [-1.4, 1.9]:
			Kit.cyl(n, .44, .06, Vector3(x, .42, s * .885), Color("#1b2338"), "", .008).rotation.x = PI / 2
			var m := Kit.loft(n, [[-.12, .3, .3, .3], [-.09, .36, .36, .36], [.09, .36, .36, .36], [.12, .31, .31, .31]], Color("#14161f"), "", .012, 26, Vector3(x, .36, s * .82))
			m.rotation.x = PI / 2
			Kit.cyl(n, .19, .25, Vector3(x, .36, s * .825), STEEL, "metal", .006).rotation.x = PI / 2
			Kit.cyl(n, .07, .27, Vector3(x, .36, s * .825), Color("#c9cfdb"), "metal", .004).rotation.x = PI / 2
			for i in 6: Kit.cyl(n, .02, .26, Vector3(x + cos(i * TAU / 6) * .13, .36 + sin(i * TAU / 6) * .13, s * .825), Color("#0a0d15"), "", 0).rotation.x = PI / 2
		# фара, поворотник, зеркало, ручка, шов двери
		Kit.ball(n, .115, Vector3(2.98, .82, s * .6), Color("#aab4c8"), "metal", .008, Vector3(.4, 1, 1))
		Kit.ball(n, .09, Vector3(3.0, .82, s * .6), Color("#fff2cf"), "", .003, Vector3(.45, 1, 1), 3)
		Kit.box(n, Vector3(.03, .06, .1), Vector3(2.99, .82, s * .76), Color("#ff9a2a"), "", .004, 1, .8)
		Kit.box(n, Vector3(.03, .22, .12), Vector3(-2.28, .85, s * .72), Color("#d6362f"), "", .005, 1, .8)
		Kit.tube(n, [Vector3(2.2, 1.45, s * .9), Vector3(2.35, 1.5, s * 1.08)], .014, Color("#14161f"), .004, 6)
		slab(n, Vector3(.06, .26, .16), Vector3(2.37, 1.5, s * 1.12), Color("#14161f"), "", .006, .01, .4)
		Kit.box(n, Vector3(.014, 1.2, .006), Vector3(1.5, 1.2, s * .9), Color("#8794ad"), "", 0)
		Kit.box(n, Vector3(.12, .03, .025), Vector3(1.35, 1.1, s * .91), Color("#14161f"), "", .003)
	var glass := slab(n, Vector3(.03, .68, 1.58), Vector3(2.235, 1.52, 0), Color("#a9c8f0"), "", .009, .01, .2)
	glass.rotation.z = .05
	for z in [-.35, .3]: Kit.tube(n, [Vector3(2.27, 1.2, z), Vector3(2.265, 1.6, z + .28)], .009, Color("#14161f"), 0, 5)
	for i in 5: Kit.box(n, Vector3(.02, .018, .8), Vector3(3.015, .72 + i * .04, 0), Color("#14161f"), "", 0)
	slab(n, Vector3(.14, .17, 1.8), Vector3(3.0, .47, 0), Color("#2a3658"), "", .01, .03, .25)
	slab(n, Vector3(.1, .15, 1.8), Vector3(-2.3, .47, 0), Color("#2a3658"), "", .01, .03, .25)
	Kit.box(n, Vector3(.012, .1, .46), Vector3(3.075, .48, 0), Color.WHITE, "", .004)
	Kit.text(n, "013 АМП", Vector3(3.083, .48, 0), .07, Kit.INK, PI / 2)
	Kit.box(n, Vector3(.5, .28, .03), Vector3(1.9, 1.65, .92), NAVY, "", .008)
	Kit.text(n, "13", Vector3(1.9, 1.65, .94), .2, Color("#ffb03a"))
	Kit.lamp_light(n, Vector3(3.4, .9, 0), Color("#ffe2a8"), 2, 5)
	return n


static func sofa(p: Node3D, pos: Vector3, rot := 0.0, c := Color("#ef9ac8")) -> Node3D:
	var n := node(p, pos, rot)
	slab(n, Vector3(1.86, .24, .8), Vector3(0, .2, 0), c.darkened(.18), "fabric", .01, .02, .15)
	slab(n, Vector3(1.86, .62, .2), Vector3(0, .58, -.33), c.darkened(.05), "fabric", .012, .05, .25)
	for x in [-1, 1]:
		for z in [-1, 1]: Kit.cyl(n, .025, .09, Vector3(x * .85, .045, z * .33), Color("#5b3a26"), "wood", .004, .035)
		slab(n, Vector3(.2, .46, .84), Vector3(x * .92, .4, 0), c.darkened(.1), "fabric", .012, .05, .3)
		Kit.cyl(n, .115, .86, Vector3(x * .92, .63, 0), c.darkened(.08), "fabric", .01).rotation.x = PI / 2
		for z in [-1, 1]: Kit.cyl(n, .035, .01, Vector3(x * .92, .63, z * .432), c.darkened(.3), "", .003).rotation.x = PI / 2
		slab(n, Vector3(.79, .17, .66), Vector3(x * .405, .4, .08), c, "fabric", .01, .055, .25)          # сиденья
		var b := slab(n, Vector3(.79, .42, .17), Vector3(x * .405, .69, -.2), c, "fabric", .01, .06, .3)
		b.rotation.x = -.12
		for i in 2: Kit.ball(n, .014, Vector3(x * .405 + (i - .5) * .3, .7, -.112), c.darkened(.25), "", .003, Vector3(1, 1, .5))
		Kit.tube(n, [Vector3(x * .405 - .37, .35, .412), Vector3(x * .405 + .37, .35, .412)], .007, c.darkened(.25), 0, 5)
	var q := Kit.loft(n, [[-.05, .1, .1, .1], [-.02, .19, .18, .18], [.02, .19, .18, .18], [.05, .1, .1, .1]], Color.WHITE, "fabric", .008, 26, Vector3(-.58, .66, -.03), .45)
	q.rotation = Vector3(1.25, 0, .25)
	return n


static func barbell(p: Node3D, pos: Vector3, rot := 0.0) -> Node3D:
	var n := node(p, pos, rot)
	slab(n, Vector3(.32, .09, 1.25), Vector3(0, .46, .2), Color("#d6362f"), "fabric", .009, .03, .3)
	Kit.tube(n, [Vector3(-.13, .505, -.4), Vector3(.13, .505, -.4)], .003, Color("#7a1a18"), 0, 4)
	Kit.box(n, Vector3(.07, .05, 1.2), Vector3(0, .39, .2), NAVY, "metal", .006)
	for z in [-.3, .7]:
		Kit.box(n, Vector3(.06, .38, .06), Vector3(0, .2, z), NAVY, "metal", .006)
		Kit.box(n, Vector3(.5, .05, .06), Vector3(0, .025, z), NAVY, "metal", .006)
	for x in [-1, 1]:
		Kit.box(n, Vector3(.06, 1.05, .06), Vector3(x * .5, .53, -.3), NAVY, "metal", .008)
		Kit.box(n, Vector3(.07, .05, .5), Vector3(x * .5, .025, -.25), NAVY, "metal", .006)
		Kit.tube(n, [Vector3(x * .5, 1.0, -.27), Vector3(x * .5, 1.01, -.22), Vector3(x * .5, 1.08, -.215)], .013, STEEL, .004, 7, "metal")
		for i in 5: Kit.box(n, Vector3(.012, .02, .002), Vector3(x * .5, .55 + i * .08, -.269), Color("#0a0d15"), "", 0)
		for i in 3:
			var r := .22 - i * .04
			var m := Kit.loft(n, [[-.022, r - .02, r - .02, r - .02], [-.012, r, r, r], [.012, r, r, r], [.022, r - .02, r - .02, r - .02]], [Color("#14161f"), Color("#2456d8"), Color("#14161f")][i], "", .007, 26, Vector3(x * (.72 + i * .055), 1.05, -.3))
			m.rotation.z = PI / 2
		Kit.cyl(n, .035, .05, Vector3(x * .885, 1.05, -.3), Color("#c9cfdb"), "metal", .004).rotation.z = PI / 2
		Kit.cyl(n, .025, .36, Vector3(x * .82, 1.05, -.3), STEEL, "metal", .004).rotation.z = PI / 2
		Kit.text(n, "20", Vector3(x * .945, 1.17, -.3), .06, Color.WHITE, x * PI / 2)
	Kit.cyl(n, .014, 1.5, Vector3(0, 1.05, -.3), Color("#c9cfdb"), "metal", .004).rotation.z = PI / 2
	Kit.box(n, Vector3(.26, .012, .5), Vector3(.02, .511, .5), Color("#eef1f7"), "fabric", .004)
	return n


static func plant(p: Node3D, pos: Vector3, h := .8) -> Node3D:
	var n := node(p, pos)
	Kit.loft(n, [[0, .1, .1, .1], [.02, .12, .12, .12], [.2, .155, .155, .155], [.205, .175, .175, .175], [.26, .18, .18, .18]], Color("#c9683a"), "grain", .008, 22)
	Kit.cyl(n, .165, .01, Vector3(0, .258, 0), Color("#3a2418"), "grain", .002)
	Kit.cyl(n, .17, .015, Vector3(0, .008, 0), Color("#d9dfec"), "", .005, .19)
	for i in 11:                                     # стебель и лист с жилкой
		var a := i * 2.4
		var top := h * (.5 + .5 * fmod(i * .37, 1))
		var e := Vector3(cos(a) * .2, top, sin(a) * .2)
		Kit.tube(n, Kit.bezier(Vector3(cos(a) * .04, .25, sin(a) * .04), e, Vector3(0, h * .3, 0), Vector3(-cos(a) * .06, -.06, -sin(a) * .06), 6), .007, Color("#2c7a45"), .003, 6)
		var leaf := node(n, e, -a + PI / 2)
		leaf.rotation.x = .7 + .4 * (i % 3)
		var g := Color("#1f8f5a").darkened(.1 * (i % 3))
		Kit.loft(leaf, [[-.02, .006, .004, .004], [.03, .045, .006, .006], [.09, .058, .007, .007], [.17, .036, .005, .005], [.23, .004, .002, .002]], g, "", .004, 12)
		Kit.tube(leaf, [Vector3(0, -.01, .006), Vector3(0, .09, .009), Vector3(0, .2, .005)], .002, g.lightened(.25), 0, 4)
	return n


static func rug(p: Node3D, pos: Vector3, s: Vector2, c: Color) -> void:
	Kit.box(p, Vector3(s.x, .015, s.y), pos + Vector3(0, .008, 0), c, "fabric", .006)
	Kit.box(p, Vector3(s.x - .16, .016, s.y - .16), pos + Vector3(0, .0085, 0), c.lightened(.3), "fabric", 0)
	Kit.box(p, Vector3(s.x - .22, .017, s.y - .22), pos + Vector3(0, .009, 0), c.lightened(.08), "fabric", 0)
	for i in 3: Kit.box(p, Vector3(s.y * .22, .0185, s.y * .22), pos + Vector3((i - 1) * s.x * .28, .0095, 0), c.lightened(.35 if i == 1 else .22), "fabric", 0).rotation.y = PI / 4
	for k in [-1, 1]:                                 # бахрома
		for i in int(s.y / .06): Kit.box(p, Vector3(.05, .006, .014), pos + Vector3(k * (s.x / 2 + .025), .004, -s.y / 2 + .03 + i * .06), Color("#efe6d2"), "", 0).rotation.y = .2 * ((i * 7) % 3 - 1)


static func generator_sign(p: Node3D, s: String, pos: Vector3, c: Color, rot := 0.0) -> void:
	var n := node(p, pos, rot)
	Kit.box(n, Vector3(.24 + s.length() * .1, .24, .05), Vector3.ZERO, c, "", .009)
	Kit.text(n, s, Vector3(0, 0, .03), .13)
