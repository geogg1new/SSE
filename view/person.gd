class_name Person
extends Node3D
## Внешность и анимация персонажа. Решения принимает core/brain.gd, тут только тело:
## ходит, сидит, говорит, смотрит на собеседника, моргает, закрывает уши от шума.

## wear: одежда, face: черты лица (nose, jaw, old, lip), hair и ex: причёска и предметы.
const LOOK := {
	"te": {"skin": "#d9a88a", "wear": "coat", "top": "#dfe3ea", "in": "#8fa6cc", "tie": "#c23a34", "pants": "#4a3a34", "shoe": "#5b3a26", "hair": ["wild", "#c3c8d2"], "ex": ["goggles", "beard"], "nose": 1.25, "old": 2},
	"t2": {"skin": "#e6b89a", "wear": "blazer", "top": "#65759c", "in": "#eef1f7", "pants": "#2c3a5a", "shoe": "#1c2438", "hair": ["bun", "#cfd4de"], "ex": ["glasses", "pencil", "badge"], "f": 1, "old": 1},
	"t3": {"skin": "#cf9d7c", "wear": "coat", "top": "#4d5b45", "in": "#22293c", "tie": "#2c3a5a", "pants": "#3a4034", "shoe": "#3b2a20", "hair": ["bald", "#4a4038"], "ex": ["monocle", "stache"], "nose": 1.3, "jaw": 1.08, "old": 1},
	"t4": {"skin": "#d8a283", "wear": "blazer", "top": "#1f8f74", "in": "#2a2230", "pants": "#3a3040", "shoe": "#3a2418", "hair": ["puff", "#8c2f48"], "ex": ["chain"], "f": 1, "old": 1},
	"me": {"skin": "#dba585", "wear": "hoodie", "top": "#2f6be0", "in": "#eef1f7", "pants": "#2c3344", "shoe": "#f0f2f7", "hair": ["short", "#3a2a20"], "ex": []},
	"di": {"skin": "#dba585", "wear": "hoodie", "top": "#8436c8", "in": "#f1b51e", "pants": "#2f3c5e", "shoe": "#f0f2f7", "hair": ["short", "#2a2230"], "ex": ["helmet"], "nose": 1.1},
	"ai": {"skin": "#d9a88a", "wear": "sweater", "top": "#d63a2f", "in": "#eef1f7", "pants": "#22325a", "shoe": "#1c2438", "hair": ["braid", "#17141f"], "ex": [], "f": 1, "nose": .85},
	"sa": {"skin": "#dba585", "wear": "tee", "top": "#b9d42a", "in": "#22293c", "pants": "#2c3a5a", "shoe": "#f0f2f7", "hair": ["short", "#d8b04a"], "ex": ["phones"], "nose": .95},
	"gu": {"skin": "#c98f6e", "wear": "uniform", "top": "#2c3a5a", "in": "#8fa6cc", "tie": "#141c30", "pants": "#22293c", "shoe": "#1c1a22", "hair": ["short", "#8d95a3"], "ex": ["cap", "stache"], "nose": 1.3, "jaw": 1.06, "old": 2},
	"ro": {"skin": "#d9a88a", "wear": "apron", "top": "#d64a86", "in": "#7fa8d8", "pants": "#4a3058", "shoe": "#d6362f", "hair": ["curl", "#c8452f"], "ex": [], "f": 1, "big": .6, "old": 1},
	"se": {"skin": "#d9a88a", "wear": "vest", "top": "#1f8f74", "in": "#e8dcc4", "pants": "#3a4034", "shoe": "#5b3a26", "hair": ["scarf", "#2f7bff"], "ex": [], "f": 1},
	"c3": {"skin": "#d9a88a", "wear": "apron", "top": "#6a3a9a", "in": "#e8dcc4", "pants": "#2f4a3a", "shoe": "#5b3a26", "hair": ["scarf", "#d6362f"], "ex": [], "f": 1, "big": .5, "nose": 1.25, "old": 2},
	"c4": {"skin": "#eec3a4", "wear": "sweater", "top": "#ef5fa8", "in": "#f0f2f7", "pants": "#f0f2f7", "shoe": "#f0f2f7", "hair": ["long", "#ecc95a"], "ex": ["shades"], "f": 1, "nose": .75, "lip": 1.35},
	"c5": {"skin": "#c98050", "wear": "tank", "top": "#d6362f", "in": "#d6362f", "pants": "#22293c", "shoe": "#f0f2f7", "hair": ["short", "#2a1a14"], "ex": ["band"], "big": 1, "jaw": 1.16},
	"c6": {"skin": "#b87a55", "wear": "vest", "top": "#4d6b34", "in": "#d9cdb0", "pants": "#4a3a2c", "shoe": "#3b2a20", "hair": ["short", "#d9dde6"], "ex": ["kalpak", "stache", "goat"], "old": 2},
	"c7": {"skin": "#d9a88a", "wear": "blazer", "top": "#22325a", "in": "#eef1f7", "pants": "#22325a", "shoe": "#1c1a22", "hair": ["bun", "#4a2238"], "ex": ["glasses", "badge"], "f": 1},
	"c8": {"skin": "#c98f6e", "wear": "coat", "top": "#7a6248", "in": "#c9cfdb", "tie": "#7a2a2a", "pants": "#3a3a3a", "shoe": "#2a221c", "hair": ["short", "#4a4038"], "ex": ["hat", "stache"], "big": .5, "nose": 1.2, "old": 1},
	"c2": {"skin": "#dba585", "wear": "apron", "top": "#1f9a5a", "in": "#eef1f7", "pants": "#2c3344", "shoe": "#5b3a26", "hair": ["bald", "#3a2a20"], "ex": ["stache"], "big": .4, "nose": 1.2},
	"c9": {"skin": "#dba585", "wear": "hoodie", "top": "#5a7a2c", "in": "#22293c", "pants": "#4a4a52", "shoe": "#5b3a26", "hair": ["short", "#4a4038"], "ex": ["foil"], "nose": 1.15, "jaw": .93},
	"c10": {"skin": "#dba585", "wear": "blazer", "top": "#1c2234", "in": "#1f9a5a", "pants": "#2c4a7a", "shoe": "#f0f2f7", "hair": ["short", "#2a1a14"], "ex": ["greencap"]},
	"c1": {"skin": "#d9a88a", "wear": "blazer", "top": "#d64a86", "in": "#eef1f7", "pants": "#4a3058", "shoe": "#d6362f", "hair": ["curl", "#a8402c"], "ex": ["glasses"], "f": 1, "old": 1},
}
const HIP := .9              # высота таза стоя
const NECK := .7             # где голова на теле
const HEAD_K := 1.24         # голова чуть крупнее жизни: иначе это уже не комикс

var who := "di"
var mood := 0.0              # -1 злится, 1 доволен: брови и рот
var pose := "stand"          # stand, walk, sit, talk, ears, work, sleep, phone, panic
var speed := 0.0
var look_at_pos = null       # Vector3 или null
var body: Node3D
var head: Node3D
var arms := []
var legs := []
var lids := []
var brows := []
var mouth: Node3D
var talk_t := 0.0
var _t := randf() * 10
var _blink := 2.0


func setup(id: String) -> Person:
	who = id
	var k: Dictionary = LOOK.get(id, LOOK.di)
	var skin := Color(k.skin)
	var top := Color(k.top)
	var inn := Color(k.in)
	var pants := Color(k.pants)
	var fat: float = k.get("big", 0.0)
	var f: bool = k.has("f")
	var bare: bool = k.wear == "tank"
	body = _bone(self, Vector3(0, HIP, 0))
	_torso(k, skin, top, inn, fat, f)
	var sh := (.18 if f else .204) + fat * .03          # полуширина плеч
	for i in 2:
		var s := -1 if i == 0 else 1
		var arm := _bone(body, Vector3(s * sh, .402, 0))
		var fore := _bone(arm, Vector3(0, -.27, 0))
		_arm(arm, fore, s, k, skin, top, inn, fat, bare)
		Bake.fuse(arm, id + "/arm%d" % s)
		Bake.fuse(fore, id + "/fore%d" % s)
		arms.append([arm, fore])
		var leg := _bone(body, Vector3(s * .088, 0, 0))
		var shin := _bone(leg, Vector3(0, -.42, 0))
		_leg(leg, shin, s, k, pants, top, fat)
		Bake.fuse(leg, id + "/leg%d" % s)
		Bake.fuse(shin, id + "/shin%d" % s)
		legs.append([leg, shin])
	Bake.fuse(body, id + "/body")
	head = _bone(body, Vector3(0, NECK, .012))
	head.scale = Vector3.ONE * HEAD_K
	_face(k, skin)
	_hair(k, skin)
	_extras(k)
	Bake.fuse(head, id + "/head")
	return self


static func _bone(p: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	return n


## Гладкая трубка: по трём-пяти опорным точкам проводится плавная кривая.
static func _tube(p: Node3D, pts: Array, r: float, c: Color, w := .0012, sides := 7, t := "", tip := 1.0) -> MeshInstance3D:
	if pts.size() > 2 and pts.size() < 7:
		var out := []
		for i in pts.size() - 1:
			for k in 4: out.append(pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], k / 4.0))
		out.append(pts[-1])
		pts = out
	return Kit.tube(p, pts, r, c, w, sides, t, tip)


## Складка или шов: тёмная линия без контура.
static func _fold(p: Node3D, pts: Array, c: Color, r := .0022) -> void:
	_tube(p, pts, r, c, 0, 5)


func _torso(k: Dictionary, skin: Color, top: Color, inn: Color, fat: float, f: bool) -> void:
	var w := (.92 if f else 1.0) + fat * .16
	var belly := fat * (.05 if k.wear != "tank" else -.01)
	var shell: Color = inn if k.wear in ["coat", "blazer", "vest", "apron"] else top
	# сечения: таз, талия, рёбра, грудь, плечи, ворот
	var r := [[-.075, .150 * w, .098, .105], [-.02, .162 * w, .108 + belly, .112], [.07, (.140 if f else .152) * w + belly * .5, .104 + belly, .1], [.17, (.146 if f else .163) * w + belly * .3, .112 + belly * .8, .1],
		[.27, .172 * w, .127 if f else .12 + fat * .02, .108], [.34, .188 * w, .12, .112], [.395, .197 * w, .104, .106], [.43, .18 * w, .086, .092], [.46, .125 * w, .07, .078], [.483, .078, .06, .064], [.497, .058, .052, .054]]
	Kit.loft(body, r, shell, "fabric", .006, 22)
	Kit.loft(body, [[.44, .054, .05, .052], [.52, .047, .044, .05], [.62, .049, .046, .054, .004]], skin.darkened(.06), "skin", .005, 14)
	Kit.loft(body, [[-.13, .1 * w, .07, .08], [-.105, .14 * w, .09, .105], [-.06, .163 * w, .106, .118], [-.02, .165 * w, .11 + belly * .8, .117]], Color(k.pants), "fabric", .005, 22)
	# пояс с пряжкой
	if k.wear != "apron": Kit.loft(body, [[-.045, .168 * w, .115 + belly, .121], [-.012, .169 * w, .116 + belly, .121]], Color("#3a2a22"), "", .003, 22)
	if k.wear != "apron": Kit.box(body, Vector3(.04, .03, .008), Vector3(0, -.028, .118 + belly), Color("#d9b04a"), "metal", .003)
	var d := top.darkened(.35)
	var z := func(y: float) -> float:                    # перёд груди на высоте y
		for i in r.size() - 1:
			if y <= r[i + 1][0]: return lerpf(r[i][2], r[i + 1][2], clampf(inverse_lerp(r[i][0], r[i + 1][0], y), 0, 1))
		return .06
	match k.wear:
		"coat", "blazer", "vest":
			# распахнутая верхняя одежда: две полы, лацканы, пуговицы, карманы
			var len := -.075 if k.wear != "vest" else -.03
			for s in [-1, 1]:
				var rows := []
				for q in r.slice(0, 9):
					if q[0] < len: continue
					rows.append(q)
				_flap(rows, s, top, .17 if k.wear == "vest" else .13)
				var x0 := .035
				var lap := [Vector3(s * .058, .485, .058), Vector3(s * .072, .42, z.call(.42) + .016), Vector3(s * .062, .33, z.call(.33) + .02), Vector3(s * x0, .2, z.call(.2) + .018)]
				_tube(body, lap, .017, top.lightened(.07) if k.wear != "blazer" else top.darkened(.14), .004, 8, "fabric", .35)
				if k.wear != "vest": Kit.box(body, Vector3(.075, .012, .012), Vector3(s * .105, .06, z.call(.06) + .012), d, "", .002).rotation.y = s * .55
				_fold(body, [Vector3(s * .12, .3, z.call(.3) + .004), Vector3(s * .1, .22, z.call(.22) + .012), Vector3(s * .11, .13, z.call(.13) + .008)], d)
			for i in 3: Kit.ball(body, .008, Vector3(.045, .17 - i * .07, z.call(.17 - i * .07) + .017), d, "", .002, Vector3(1, 1, .5))
			if k.wear == "coat":
				Kit.box(body, Vector3(.062, .058, .008), Vector3(-.105, .3, z.call(.3) + .002), top.darkened(.08), "fabric", .003).rotation.y = -.4
				for i in 3: Kit.cyl(body, .0045, .06, Vector3(-.122 + i * .014, .33, z.call(.3) + .003 + i * .004), [Color("#2f7bff"), Color("#d6362f"), Color("#1b2338")][i], "", .0015)
		"apron":
			Kit.loft(body, [[-.24, .15 * w, .125 + belly, .0], [-.05, .15 * w, .125 + belly, .0], [.07, .125 * w, .117 + belly, .0], [.2, .1, .128 + belly * .8, .0], [.33, .085, .13, .0]], top, "fabric", .005, 22)
			for s in [-1, 1]: _tube(body, [Vector3(s * .08, .32, .125), Vector3(s * .085, .42, .1), Vector3(s * .07, .48, .02), Vector3(s * .045, .47, -.07)], .01, top.darkened(.15), .003, 6, "fabric")
			Kit.box(body, Vector3(.13, .075, .01), Vector3(0, .02, .128 + belly), top.darkened(.16), "fabric", .003)
		"hoodie":
			Kit.loft(body, [[.40, .125, .085, .11, -.02], [.45, .13, .095, .13, -.022], [.50, .1, .07, .12, -.03], [.52, .08, .05, .1, -.03]], top.darkened(.12), "fabric", .005, 18)
			Kit.box(body, Vector3(.19, .1, .016), Vector3(0, .07, .108 + belly), top.darkened(.1), "fabric", .004)
			for s in [-1, 1]:
				_tube(body, [Vector3(s * .035, .44, .09), Vector3(s * .04, .37, .119), Vector3(s * .037, .29, .127)], .0045, Color("#f0f2f7"), .0018, 6)
				_fold(body, [Vector3(s * .13, .3, .09), Vector3(s * .11, .2, .1), Vector3(s * .12, .12, .092)], d)
			Kit.loft(body, [[-.09, .166 * w, .112 + belly, .12], [-.055, .178 * w, .124 + belly, .129], [-.02, .172 * w, .12 + belly, .124], [.01, .163 * w, .109 + belly, .114]], top.darkened(.22), "fabric", .004, 22)
		"sweater":
			Kit.loft(body, [[.445, .085, .072, .078], [.475, .078, .068, .07], [.5, .068, .06, .064]], top.darkened(.18), "fabric", .004, 18)
			Kit.loft(body, [[-.09, .166 * w, .112 + belly, .12], [-.055, .177 * w, .124 + belly, .129], [-.02, .172 * w, .12 + belly, .124], [.01, .163 * w, .109 + belly, .114]], top.darkened(.18), "fabric", .004, 22)
			Kit.loft(body, [[.2, (.158 if f else .17) * w, .123, .107], [.255, .172 * w, .131, .111]], inn, "fabric", .002, 22)
			for s in [-1, 1]: _fold(body, [Vector3(s * .12, .17, .09), Vector3(s * .1, .1, .1), Vector3(s * .12, .04, .09)], d)
		"tee", "tank":
			Kit.loft(body, [[.462, .072, .06, .064], [.492, .062, .054, .056]], top.darkened(.25) if k.wear == "tee" else skin, "fabric", .003, 18)
			if k.wear == "tee":
				Kit.ball(body, .05, Vector3(0, .27, .1), inn, "", .002, Vector3(1, 1, .5))
				Kit.cyl(body, .02, .012, Vector3(.004, .27, .126), Color("#f0f2f7"), "", .002, .001).rotation = Vector3(PI / 2, 0, 0)
			else:                                         # майка: плечи и ключицы голые
				for s in [-1, 1]:
					Kit.ball(body, .085, Vector3(s * .15, .405, .0), skin, "skin", .005, Vector3(1.05, .78, 1.0))
					_fold(body, [Vector3(s * .02, .45, .07), Vector3(s * .12, .455, .055)], skin.darkened(.3))
					_fold(body, [Vector3(s * .02, .27, .124), Vector3(s * .09, .255, .122), Vector3(s * .14, .285, .098)], d, .003)
				Kit.text(body, "ЖМУ 140", Vector3(0, .325, .132), .035, Color.WHITE)
			for s in [-1, 1]: _fold(body, [Vector3(s * .13, .22, .085), Vector3(s * .11, .14, .1), Vector3(s * .12, .06, .095)], d)
		"uniform":
			for s in [-1, 1]:
				Kit.box(body, Vector3(.085, .012, .05), Vector3(s * .145, .447, 0), Color("#d9b04a"), "fabric", .003).rotation.z = -s * .35
				Kit.box(body, Vector3(.075, .065, .012), Vector3(s * .085, .29, .117), top.darkened(.14), "fabric", .003).rotation.y = s * .3
				_tube(body, [Vector3(s * .02, .475, .065), Vector3(s * .06, .455, .07), Vector3(s * .055, .42, .09)], .012, inn, .003, 7, "fabric", .5)
			for i in 5: Kit.ball(body, .008, Vector3(0, .38 - i * .08, z.call(.38 - i * .08) + .004), Color("#d9b04a"), "metal", .002)
			Kit.text(body, "ОХРАНА", Vector3(-.085, .345, .125), .02, Color("#ffd23a"), -.25)
	if k.has("tie"):
		Kit.box(body, Vector3(.034, .028, .02), Vector3(0, .462, .073), Color(k.tie), "fabric", .003)
		_tube(body, [Vector3(0, .45, .08), Vector3(0, .34, .125), Vector3(0, .2, .118)], .021, Color(k.tie), .003, 7, "fabric", 1.35)
	if k.wear in ["coat", "blazer"]:
		for s in [-1, 1]: _tube(body, [Vector3(s * .008, .478, .066), Vector3(s * .046, .487, .05), Vector3(s * .052, .497, .0)], .014, inn, .003, 7, "fabric", .8)
	if k.ex.has("chain"):
		_tube(body, range(9).map(func(i): return Vector3(sin((i - 4) * .3) * .09, .46 - cos((i - 4) * .3) * .09, .075 + cos((i - 4) * .3) * .055)), .006, Color("#ecc95a"), .002, 7, "metal")
	if k.ex.has("badge"):
		Kit.box(body, Vector3(.05, .065, .006), Vector3(.1, .26, z.call(.26) + .012), Color("#f0f2f7"), "", .003).rotation.y = .35
		Kit.box(body, Vector3(.02, .024, .006), Vector3(.1, .265, z.call(.26) + .017), Color("#6a86d8"), "", .001).rotation.y = .35


## Половина распахнутой куртки: оболочка вокруг торса с разрезом спереди.
func _flap(rows: Array, s: int, c: Color, gap: float) -> void:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var n := 12
	for j in rows.size():
		var q: Array = rows[j]
		var open := gap * (1.0 + .5 * j / rows.size())
		for i in n + 1:
			var a := lerpf(PI / 2 - open * 2.2, -PI / 2, float(i) / n)
			var up := sin(a) > 0
			v.append(Vector3(s * cos(a) * (q[1] + .013), q[0], sin(a) * ((q[2] if up else q[3]) + .014)))
			if i > 0 and j > 0:
				var p := j * (n + 1) + i
				var t := [p - 1, p, p - n - 2, p, p - n - 1, p - n - 2]
				if s < 0: t.reverse()
				ix.append_array(t)
	var nn := PackedVector3Array()
	nn.resize(v.size())
	for i in range(0, ix.size(), 3):
		var f := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])
		for e in 3: nn[ix[i + e]] += f
	var uv := PackedVector2Array()
	for i in v.size():
		nn[i] = nn[i].normalized()
		uv.append(Vector2(v[i].x + v[i].z, -v[i].y) * .8)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	Kit.add(body, m, Kit.mat(c, "fabric", 2, .006), Vector3.ZERO)


func _arm(arm: Node3D, fore: Node3D, s: int, k: Dictionary, skin: Color, top: Color, inn: Color, fat: float, bare: bool) -> void:
	var g := (.85 if k.has("f") else 1.0) + fat * (.3 if not bare else .55)
	var short: bool = k.wear == "tee"
	var sleeve: Color = skin if bare else (inn if k.wear in ["vest", "apron"] else top)
	var t := "grain" if bare else "fabric"
	Kit.loft(arm, [[-.285, .037 * g, .037 * g, .037 * g], [-.2, .044 * g, .044 * g, .042 * g], [-.1, .051 * g, .052 * g, .05 * g], [-.035, .055 * g, .058 * g, .058 * g], [.005, .049 * g, .054 * g, .054 * g], [.028, .035 * g, .042 * g, .042 * g], [.04, .014 * g, .02 * g, .02 * g]],
		skin if short else sleeve, "skin" if short else t, .006, 14)
	if short: Kit.loft(arm, [[-.15, .062, .064, .062], [-.05, .06, .063, .063], [.005, .052, .057, .057], [.03, .036, .043, .043], [.043, .014, .02, .02]], top, "fabric", .006, 14)
	var c := sleeve.darkened(.35)
	if not bare and not short:
		for i in 2: _fold(arm, [Vector3(-s * .03 * g, -.235 - i * .02, .034 * g), Vector3(s * .012, -.225 - i * .022, .043 * g), Vector3(s * .036 * g, -.24 - i * .02, .022)], c)
	if bare: _fold(arm, [Vector3(s * .02, -.05, .06 * g), Vector3(s * .035, -.13, .048 * g), Vector3(s * .02, -.2, .044 * g)], skin.darkened(.28))
	var fs: Color = skin if short or bare else sleeve
	Kit.loft(fore, [[-.235, .025 * g, .028 * g, .027 * g], [-.15, .033 * g, .036 * g, .034 * g], [-.06, .041 * g, .042 * g, .04 * g], [.0, .038 * g, .038 * g, .038 * g], [.02, .03 * g, .03 * g, .03 * g]], fs, "grain" if short or bare else "fabric", .006, 14)
	if not short and not bare: Kit.loft(fore, [[-.245, .032 * g, .035 * g, .034 * g], [-.21, .034 * g, .037 * g, .036 * g]], sleeve.darkened(.18) if k.wear != "coat" and k.wear != "blazer" else inn, "fabric", .004, 14)
	# кисть: ладонь, четыре согнутых пальца, большой
	Kit.loft(fore, [[-.325, .012, .032, .03, .004], [-.3, .0155, .038, .034, .004], [-.265, .016, .034, .03], [-.235, .018, .024, .022]], skin, "skin", .004, 12)
	for i in 4:
		var z := .032 - i * .019
		var l: float = [.055, .064, .06, .046][i]
		_tube(fore, [Vector3(0, -.315, z), Vector3(-s * .004, -.315 - l * .5, z + .002), Vector3(-s * .018, -.315 - l * .85, z + .002), Vector3(-s * .032, -.315 - l * .92, z)], .0092, skin, .003, 8, "skin", .75)
	_tube(fore, [Vector3(-s * .004, -.26, .03), Vector3(-s * .014, -.288, .052), Vector3(-s * .022, -.32, .054)], .0105, skin, .003, 8, "skin", .75)
	if k.ex.has("glasses") or who in ["te", "sa", "c10"]:
		if s < 0:
			Kit.loft(fore, [[-.232, .029, .033, .031], [-.215, .029, .033, .031]], Color("#1c1a22"), "", .002, 14)
			Kit.cyl(fore, .017, .008, Vector3(s * .033, -.224, 0), Color("#d9b04a"), "metal", .002).rotation.z = PI / 2


func _leg(leg: Node3D, shin: Node3D, s: int, k: Dictionary, pants: Color, top: Color, fat: float) -> void:
	var g := (.96 if k.has("f") else 1.0) + fat * .15
	Kit.loft(leg, [[-.44, .054 * g, .056 * g, .056 * g], [-.36, .06 * g, .062 * g, .062 * g], [-.2, .071 * g, .076 * g, .076 * g], [-.09, .076 * g, .084 * g, .09 * g], [-.03, .07 * g, .082 * g, .09 * g], [.02, .05 * g, .06 * g, .07 * g]], pants, "fabric", .006, 16)
	var d := pants.darkened(.4)
	for i in 2: _fold(leg, [Vector3(-.045, -.385 - i * .022, .04), Vector3(0, -.375 - i * .024, .064 * g), Vector3(.045, -.39 - i * .02, .04)], d)
	_fold(leg, [Vector3(-s * .05, -.04, .074), Vector3(-s * .01, -.07, .09), Vector3(s * .035, -.075, .085)], d)
	if k.wear == "coat":                                   # полы халата живут на бёдрах, поэтому сидя не проваливаются
		Kit.loft(leg, [[-.3, .098 * g, .1, .108], [-.15, .094 * g, .104, .108], [.0, .09 * g, .106, .112], [.05, .07, .09, .1]], top, "fabric", .006, 16)
		_fold(leg, [Vector3(s * .02, -.28, .102), Vector3(s * .03, -.15, .106), Vector3(s * .02, -.05, .106)], top.darkened(.3))
	Kit.loft(shin, [[-.40, .046 * g, .05 * g, .052 * g], [-.33, .043 * g, .046 * g, .05 * g], [-.2, .048 * g, .05 * g, .06 * g], [-.08, .053 * g, .054 * g, .06 * g], [.0, .054 * g, .056 * g, .056 * g], [.03, .042 * g, .044 * g, .044 * g]], pants, "fabric", .006, 14)
	for i in 2: _fold(shin, [Vector3(-.036, -.345 - i * .024, .034), Vector3(.005, -.352 - i * .024, .05 * g), Vector3(.04, -.34 - i * .024, .03)], d)
	var shoe := Color(k.shoe)
	var sole := Color("#f0f2f7") if shoe.v < .9 and k.wear in ["hoodie", "tee", "sweater", "tank"] else (shoe.darkened(.5) if shoe.v < .9 else Color("#5a76b4"))
	Kit.loft(shin, [[-.478, .044, .165, .066], [-.455, .047, .17, .07], [-.45, .046, .166, .068]], sole, "", .005, 20)
	Kit.loft(shin, [[-.455, .043, .158, .064], [-.425, .045, .15, .066], [-.40, .041, .098, .062], [-.375, .038, .055, .056], [-.355, .034, .044, .048]], shoe, "grain", .005, 20)
	for i in 3: _tube(shin, [Vector3(-.026, -.408 + i * .013, .106 - i * .022), Vector3(0, -.395 + i * .013, .108 - i * .022), Vector3(.026, -.408 + i * .013, .106 - i * .022)], .0035, Color("#f0f2f7") if shoe.v < .9 else Color("#d6362f"), .001, 5)


const SKULL := [[-.128, .024, .03, .02, .042], [-.114, .046, .042, .044, .03], [-.088, .061, .056, .064, .015], [-.052, .070, .069, .080, .004], [-.012, .077, .075, .092, 0], [.02, .0785, .0725, .098, 0], [.055, .080, .077, .1, -.002],
	[.092, .073, .069, .094, -.004], [.118, .055, .051, .074, -.008], [.133, .030, .028, .042, -.010]]


func _face(k: Dictionary, skin: Color) -> void:
	var jaw: float = k.get("jaw", .93 if k.has("f") else 1.0)
	var old: int = k.get("old", 0)
	var big: float = k.get("big", 0.0)
	var r := []
	for q in SKULL:
		var w: float = lerpf(jaw + big * .12, 1.0, clampf((q[0] + .1) / .12, 0, 1))
		r.append([q[0], q[1] * w * 1.06, q[2], q[3], q[4]])
	Kit.loft(head, r, skin, "skin", .006, 24)
	var dark := skin.darkened(.3)
	var hc := Color(k.hair[1])
	for s in [-1, 1]:
		# ухо с раковиной
		Kit.ball(head, .026, Vector3(s * .081, -.004, -.012), skin.darkened(.03), "skin", .004, Vector3(.42, 1.15, .75))
		Kit.ball(head, .015, Vector3(s * .089, .0, -.008), skin.darkened(.25), "", 0, Vector3(.35, 1.1, .7))
		# глазница, глаз, радужка, зрачок, блик
		Kit.ball(head, .024, Vector3(s * .0315, .018, .057), skin.darkened(.14), "skin", 0, Vector3(1.15, .86, .8))
		Kit.ball(head, .0172, Vector3(s * .0315, .017, .0632), Color("#f7f5ee"), "", .0025, Vector3(1.12, .92, .9))
		Kit.ball(head, .0102, Vector3(s * .031, .0162, .0742), [Color("#4a7ab8"), Color("#5a3a22"), Color("#3f7a4a")][who.hash() % 3], "", .0012, Vector3(1, 1, .5))
		Kit.ball(head, .0056, Vector3(s * .031, .0162, .0776), Kit.INK, "", 0, Vector3(1, 1, .5))
		Kit.ball(head, .0021, Vector3(s * .031 + .003, .0205, .0798), Color.WHITE, "", 0, Vector3.ONE, 1.0)
		# верхнее веко с линией ресниц, нижнее веко
		Kit.ball(head, .0197, Vector3(s * .0315, .0245, .0625), skin.darkened(.05), "skin", 0, Vector3(1.12, .62, .92))
		_tube(head, [Vector3(s * .012, .019, .0755), Vector3(s * .023, .0255, .0795), Vector3(s * .037, .0258, .079), Vector3(s * .0525, .018, .069)], .0026 if k.has("f") else .0019, Kit.INK, 0, 5, "", .7)
		if k.has("f"): _tube(head, [Vector3(s * .05, .019, .070), Vector3(s * .059, .027, .066)], .0018, Kit.INK, 0, 5, "", .3)
		_fold(head, [Vector3(s * .016, .0055, .0755), Vector3(s * .031, .002, .077), Vector3(s * .046, .0065, .071)], dark, .0013)
		var lid := Kit.ball(head, .0198, Vector3(s * .0315, .016, .0628), skin.darkened(.08), "skin", 0, Vector3(1.14, .98, .96))
		lid.set_meta("live", true)
		lid.visible = false
		lids.append(lid)
		var brow := _bone(head, Vector3(s * .032, .046, .072))
		_tube(brow, [Vector3(-s * .02, -.003, .0055), Vector3(-s * .004, .005, .006), Vector3(s * .012, .004, .0015), Vector3(s * .025, -.004, -.008)], .0052 if not k.has("f") else .0032, hc.darkened(.35), .0012, 6, "fabric", .45)
		brows.append(brow)
		if old > 0: _fold(head, [Vector3(s * .017, -.03, .087), Vector3(s * .031, -.046, .078), Vector3(s * .036, -.066, .070)], dark, .0014)
		if old > 1:
			_fold(head, [Vector3(s * .056, .022, .064), Vector3(s * .066, .029, .054)], dark, .0012)
			_fold(head, [Vector3(s * .056, .012, .064), Vector3(s * .066, .009, .054)], dark, .0012)
	if old > 1:
		for i in 2: _fold(head, [Vector3(-.03, .066 + i * .013, .073 - i * .002), Vector3(0, .069 + i * .013, .078 - i * .003), Vector3(.03, .066 + i * .013, .073 - i * .002)], dark, .0013)
	# нос: спинка, кончик, крылья, ноздри
	var n: float = k.get("nose", 1.0)
	Kit.loft(head, [[-.036, .009 * n, .009 * n, .02, .079], [-.029, .0125 * n, .0185 * n, .02, .079], [-.018, .0115 * n, .0195 * n, .02, .078], [.0, .008 * n, .012 * n, .02, .076], [.02, .0065, .006, .02, .074], [.034, .005, .002, .02, .073]], skin.darkened(.03).lerp(Color("#e07a5a"), .16), "skin", .003, 14)
	for s in [-1, 1]:
		Kit.ball(head, .0078 * n, Vector3(s * .0115 * n, -.029, .082), skin.darkened(.07).lerp(Color("#e07a5a"), .16), "skin", .0015, Vector3(.9, .85, 1.1))
		Kit.ball(head, .003 * n, Vector3(s * .006 * n, -.0365, .0885), Kit.INK, "", 0)
	# рот: губы на подвижном узле, при разговоре он раскрывается
	mouth = _bone(head, Vector3(0, -.066, .0705))
	var lip: float = k.get("lip", 1.0) * (1.1 if k.has("f") else .8)
	var lc := Color("#c8425e") if k.has("f") else skin.darkened(.2).lerp(Color("#b8504a"), .4)
	Kit.ball(mouth, .02, Vector3(0, 0, -.004), Color("#3a1420"), "", 0, Vector3(1.05, .16, .35))
	_tube(mouth, [Vector3(-.026, .001, -.007), Vector3(-.009, .0045, .003), Vector3(0, .003, .0045), Vector3(.009, .0045, .003), Vector3(.026, .001, -.007)], .0038 * lip, lc, .0012, 6)
	_tube(mouth, [Vector3(-.024, -.0005, -.006), Vector3(-.009, -.0055, .002), Vector3(.009, -.0055, .002), Vector3(.024, -.0005, -.006)], .0046 * lip, lc.lightened(.06), .0012, 6)
	Bake.fuse(mouth, who + "/mouth")
	for i in 2: Bake.fuse(brows[i], who + "/brow%d" % i)
	_fold(head, [Vector3(-.013, -.086, .0735), Vector3(0, -.0885, .0765), Vector3(.013, -.086, .0735)], dark, .0013)


## Прядь: сужается к концу.
func _lock(a: Vector3, b: Vector3, bend: Vector3, r: float, c: Color) -> void:
	_tube(head, [a, a.lerp(b, .35) + bend * .8, a.lerp(b, .7) + bend, b], r, c, .0032, 7, "fabric", .12)


## Шапка волос: повторяет череп, сдвинута назад, поэтому лоб открыт.
func _cap(c: Color, grow := .008, back := .02, low := -.05) -> void:
	var r := []
	for q in SKULL:
		if q[0] >= low: r.append([q[0] + (.006 if q[0] > .1 else 0.0), q[1] * 1.06 + grow * .8, q[2] + grow - back * .5, q[3] + grow, q[4] - back * .5])
	Kit.loft(head, r, c, "fabric", .005, 24)


func _hair(k: Dictionary, skin: Color) -> void:
	var c := Color(k.hair[1])
	var alt := c.darkened(.16)
	var covered: bool = k.ex.any(func(x): return x in ["helmet", "cap", "greencap", "kalpak", "hat", "foil"])
	match k.hair[0]:
		"wild":
			_cap(c, .006, .036)
			for i in 64:                                       # одуванчик, который однажды проверил фазу языком
				var a := i * 2.4
				var h := .02 + .1 * (i % 5) / 4.0
				var rad := sqrt(maxf(.0, 1 - pow(h / .15, 2))) * .085
				var o := Vector3(cos(a) * rad, h, sin(a) * rad - .014)
				if o.z > .03 and h < .08: continue
				var d := Vector3(cos(a), .55 + h * 5, sin(a) - .25).normalized()
				_lock(o, o + d * (.05 + .026 * (i % 3)) + Vector3(0, .012, 0), Vector3(-d.z, .5, d.x) * (.016 if i % 2 else -.014), .0135, [alt, c, c.lightened(.12)][i % 3])
		"short":
			_cap(c, .007, .03 if not covered else .04)
			for i in (16 if not covered else 0):
				var a := -1.25 + (i % 8) * .357
				var o := Vector3(sin(a) * .066, .104 + .012 * (i / 8), .036 - absf(a) * .024 - .034 * (i / 8))
				_lock(o, o + Vector3(sin(a) * .024 + .012, .026, .038), Vector3(0, .012, .004), .014, c if i % 2 else alt)
			for s in [-1, 1]: _tube(head, [Vector3(s * .078, .03, .026), Vector3(s * .078, -.012, .024)], .008, c, .002, 7, "fabric", .4)
		"bald":
			for s in [-1, 1]:
				Kit.ball(head, .036, Vector3(s * .07, .022, -.036), c, "fabric", .004, Vector3(.55, 1.05, 1.35))
				for i in 4: _lock(Vector3(s * .08, .035 - i * .012, -.01 - i * .012), Vector3(s * .088, .02 - i * .016, -.052 - i * .01), Vector3(s * .006, 0, 0), .008, alt)
			Kit.ball(head, .045, Vector3(0, -.01, -.07), c, "fabric", .004, Vector3(1.4, 1, .7))
			for i in 3: _tube(head, [Vector3(-.07, .078, -.02 + i * .012), Vector3(0, .152, -.022 + i * .014), Vector3(.066, .09, -.02 + i * .012)], .0028, c, .001, 5)      # три волоска, и все на посту
		"bun":
			_cap(c, .008, .024)
			Kit.ball(head, .046, Vector3(0, .125, -.075), c, "fabric", .005)
			_tube(head, range(13).map(func(i): return Vector3(0, .125, -.075) + Vector3(cos(i * .75) * (.03 + i * .001), -.02 + i * .0045, sin(i * .75) * .044)), .008, alt, .002, 6, "fabric")
			for s in [-1, 1]:
				_lock(Vector3(s * .03, .112, .054), Vector3(s * .082, .012, .012), Vector3(s * .024, .01, .02), .015, c)
				_lock(Vector3(s * .005, .122, .048), Vector3(s * .078, .06, .016), Vector3(s * .018, .018, .02), .014, alt)
		"puff":
			_cap(c, .02, .03, -.04)
			for i in 26:
				var a := i * 2.4
				var h := .015 + .115 * (i % 6) / 5.0
				var rad := sqrt(maxf(.05, 1 - pow(h / .165, 2))) * .1
				var o := Vector3(cos(a) * rad, h, sin(a) * rad - .022)
				if o.z > .035 and h < .085: continue
				Kit.ball(head, .034, o, c if i % 3 else alt, "fabric", .0035, Vector3(1, .85, 1))
		"curl":
			_cap(c, .01, .02, -.04)
			for i in 40:
				var a := i * 2.4
				var h := -.04 + .165 * (i % 8) / 7.0
				var rad := sqrt(maxf(.06, 1 - pow(h / .155, 2))) * .092
				var o := Vector3(cos(a) * rad, h, sin(a) * rad - .016)
				if o.z > .03 and h < .075: continue
				Kit.ball(head, .0235, o, c if i % 3 else alt, "fabric", .003)
		"braid":
			_cap(c, .008, .022)
			for s in [-1, 1]: _lock(Vector3(-.004, .124, .046), Vector3(s * .083, .0, .012), Vector3(s * .028, .03, .024), .018, c)
			_fold(head, [Vector3(0, .13, .046), Vector3(0, .146, -.01), Vector3(0, .13, -.07)], skin.darkened(.1), .002)
			for i in 8:
				Kit.ball(head, .024 - i * .0014, Vector3(.052 + (.009 if i % 2 else -.009), -.045 - i * .028, -.082 + i * .004), c if i % 2 else alt, "fabric", .003, Vector3(1, .82, 1))
			Kit.ball(head, .015, Vector3(.052, -.268, -.05), Color("#d6362f"), "", .003)
			_lock(Vector3(.052, -.268, -.05), Vector3(.052, -.33, -.045), Vector3(.004, 0, 0), .016, c)
		"long":
			_cap(c, .01, .022)
			for i in 15:
				var a := -2.05 + i * .293
				var o := Vector3(sin(a) * .078, .075, -cos(a) * .088 - .008)
				_lock(o, Vector3(sin(a) * .105, -.17 - .02 * (i % 3), -cos(a) * .09 - .012), Vector3(sin(a) * .016, 0, -cos(a) * .014), .023, c if i % 2 else alt)
			for s in [-1, 1]: _lock(Vector3(s * .01, .124, .046), Vector3(s * .088, -.03, .02), Vector3(s * .034, .03, .03), .02, c)
		"scarf":
			_cap(c, .015, .0, .06)
			_cap(c, .013, .05, -.09)
			_tube(head, range(11).map(func(i): return Vector3(sin(-1.5 + i * .3) * .088, .072 + cos(-1.5 + i * .3) * .022, cos(-1.5 + i * .3) * .075)), .012, c.darkened(.14), .003, 7, "fabric")
			for i in 14:
				var a := i * 2.4
				var h := -.03 + .13 * (i % 5) / 4.0
				var rad := sqrt(1 - pow(h / .16, 2))
				if sin(a) < .3: Kit.ball(head, .0075, Vector3(cos(a) * .094 * rad, h, sin(a) * .114 * rad - .012), Color("#ecc95a"), "", .001)
			for s in [-1, 1]: _tube(head, [Vector3(s * .079, -.03, .02), Vector3(s * .06, -.1, .038), Vector3(0, -.137, .052)], .013, c, .003, 7, "fabric", .8)
			for s in [-1, 1]: _lock(Vector3(0, -.137, .055), Vector3(s * .04, -.2, .066), Vector3(0, 0, .01), .017, c.darkened(.1))


func _extras(k: Dictionary) -> void:
	var x: Array = k.ex
	var hc := Color(k.hair[1])
	if x.has("goggles"):
		for s in [-1, 1]:
			var g := _bone(head, Vector3(s * .036, .088, .076))
			g.rotation.x = 1.12
			Kit.cyl(g, .031, .026, Vector3.ZERO, Color("#6a4a30"), "grain", .004)
			Kit.cyl(g, .027, .03, Vector3(0, .002, 0), Color("#c9cfdb"), "metal", .003)
			Kit.cyl(g, .022, .033, Vector3(0, .003, 0), Color("#5ab0d8"), "", .002)
			Kit.box(g, Vector3(.012, .002, .004), Vector3(-.006, .021, -.006), Color.WHITE, "", 0, 1, .6).rotation.y = .7
			Bake.fuse(g, who + "/goggle")
		Kit.loft(head, [[.066, .087, .066, .104, -.004], [.09, .083, .064, .102, -.006]], Color("#3a2a22"), "", .003, 24)
	if x.has("beard"):
		Kit.loft(head, [[-.165, .02, .02, .014, .045], [-.14, .045, .04, .036, .034], [-.105, .066, .054, .05, .024], [-.075, .074, .058, .05, .016], [-.045, .079, .03, .04, .012], [-.02, .08, .012, .02, .006]], hc, "fabric", .004, 22)
		for i in 15:
			var a := -1.25 + i * .178
			_lock(Vector3(sin(a) * .066, -.082 - .02 * cos(a), .028 + cos(a) * .048), Vector3(sin(a) * .052, -.155 - .05 * cos(a), .034 + cos(a) * .046), Vector3(sin(a) * .01, 0, .012 * cos(a)), .0145, hc if i % 2 else hc.darkened(.12))
		mouth.position.z += .012
	if x.has("goat"):
		for i in 5: _lock(Vector3(-.016 + i * .008, -.1, .072), Vector3(-.008 + i * .004, -.19 - .012 * (2 - absi(i - 2)), .084), Vector3(0, 0, .012), .011, Color("#e8ebf2"))
	if x.has("stache") or x.has("beard"):
		var mc := hc.darkened(.12)
		for s in [-1, 1]:
			for i in 3: _lock(Vector3(s * .004, -.044 - i * .003, .092), Vector3(s * (.046 - i * .005), -.058 - i * .008 + (.012 if who in ["t3", "c2"] else 0.0), .07), Vector3(0, .003 - i * .003, .009), .0092, mc if i != 1 else hc)
	if x.has("glasses"):
		for s in [-1, 1]:
			var f := MeshInstance3D.new()
			f.mesh = _frame()
			f.material_override = Kit.mat(Color("#a83a5a"), "", 2, .0015)
			f.position = Vector3(s * .034, .016, .089)
			f.scale = Vector3(.52, .45, .52)
			head.add_child(f)
			_tube(head, [Vector3(s * .062, .02, .088), Vector3(s * .083, .022, .05), Vector3(s * .088, .012, -.02)], .0028, Color("#a83a5a"), .001, 6)
		_tube(head, [Vector3(-.01, .02, .09), Vector3(0, .024, .092), Vector3(.01, .02, .09)], .0028, Color("#a83a5a"), .001, 6)
	if x.has("shades"):
		for s in [-1, 1]:
			Kit.ball(head, .028, Vector3(s * .034, .096, .064), Color("#1c1a22"), "", .003, Vector3(1.15, .85, .4)).rotation.x = -.7
			_tube(head, [Vector3(s * .062, .096, .058), Vector3(s * .09, .07, .02), Vector3(s * .092, .04, -.03)], .003, Color("#d9b04a"), .001, 6)
		_tube(head, [Vector3(-.01, .1, .07), Vector3(.01, .1, .07)], .003, Color("#d9b04a"), .001, 6)
	if x.has("monocle"):
		var c := Kit.add(head, _frame(), Kit.mat(Color("#d9b04a"), "metal", 2, .0015), Vector3(.0335, .016, .088))
		c.scale = Vector3(.54, .54, .6)
		var g := Kit.cyl(head, .024, .014, Vector3(.0315, .017, .086), Color(.55, .8, .95, .28), "", 0)
		g.rotation.x = PI / 2
		var m: StandardMaterial3D = Kit.mat(Color("#9adcff"), "", 0, 0, .15).duplicate()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = .25
		g.material_override = m
		_tube(head, [Vector3(.058, .01, .084), Vector3(.076, -.05, .06), Vector3(.07, -.13, .06)], .0016, Color("#d9b04a"), .0008, 5)
	if x.has("pencil"):
		var c := Kit.cyl(head, .0058, .15, Vector3(0, .13, -.075), Color("#f1c232"), "", .002)
		c.rotation.z = 1.1
		Kit.cyl(head, .006, .016, Vector3(-.073, .094, -.075), Color("#e8a0a8"), "", .002).rotation.z = 1.1
	if x.has("helmet"):
		var y := Color("#f1a81e")
		Kit.loft(head, [[.052, .096, .098, .112, -.004], [.075, .096, .096, .114, -.004], [.11, .087, .085, .102, -.006], [.142, .064, .062, .078, -.008], [.16, .034, .034, .044, -.01]], y, "", .006, 26)
		Kit.loft(head, [[.046, .104, .135, .118, -.002], [.056, .104, .136, .119, -.002]], y.darkened(.08), "", .004, 26)
		for z in [-1, 0, 1]: _tube(head, range(8).map(func(i): return Vector3(z * .026, .078 + sin(.35 + i * .35) * (.092 - absf(z) * .006), .096 - i * .0285)), .0065, y.lightened(.12), .002, 6)
		Kit.box(head, Vector3(.034, .026, .006), Vector3(0, .083, .094), Color("#2f7bff"), "", .002)
		for s in [-1, 1]: _tube(head, [Vector3(s * .088, .05, .01), Vector3(s * .078, -.05, .024), Vector3(s * .04, -.122, .046), Vector3(0, -.135, .05)], .0035, Color("#1c1a22"), .001, 6)
	if x.has("phones"):
		for s in [-1, 1]:
			Kit.cyl(head, .036, .024, Vector3(s * .093, .0, -.01), Color("#8436c8"), "", .004, .03).rotation.z = -s * PI / 2
			Kit.cyl(head, .03, .016, Vector3(s * .083, .0, -.01), Color("#1c1a22"), "fabric", .003).rotation.z = PI / 2
			Kit.cyl(head, .016, .004, Vector3(s * .106, .0, -.01), Color("#ffd23a"), "metal", .001).rotation.z = PI / 2
		_tube(head, range(13).map(func(i): return Vector3(cos(PI * i / 12.0) * .098, .012 + sin(PI * i / 12.0) * .15, -.012)), .0085, Color("#e8ebf2"), .003, 8)
		_tube(head, [Vector3(-.095, -.02, .0), Vector3(-.085, -.07, .05), Vector3(-.045, -.082, .085)], .003, Color("#1c1a22"), .001, 6)
		Kit.ball(head, .007, Vector3(-.043, -.082, .087), Color("#1c1a22"), "", .001)
	if x.has("cap"):
		Kit.loft(head, [[.062, .088, .088, .108, -.004], [.095, .09, .09, .11, -.004], [.125, .108, .11, .122, 0], [.142, .1, .1, .112, -.004], [.15, .05, .05, .06, -.008]], Color("#1f2c4a"), "fabric", .005, 26)
		Kit.loft(head, [[.06, .0905, .09, .11, -.004], [.084, .0915, .091, .111, -.004]], Color("#141c30"), "", .002, 26)
		Kit.loft(head, [[.052, .07, .145, .0, .0], [.06, .078, .13, .0, .0]], Color("#0f1422"), "", .004, 22)
		Kit.ball(head, .016, Vector3(0, .108, .096), Color("#d9b04a"), "metal", .003, Vector3(1, 1.2, .5))
	if x.has("greencap"):
		var g := Color("#1f9a5a")
		Kit.loft(head, [[.05, .088, .088, .106, -.004], [.09, .087, .085, .105, -.004], [.125, .072, .07, .086, -.006], [.15, .036, .036, .046, -.01]], g, "fabric", .005, 26)
		Kit.loft(head, [[.05, .066, .165, .0, .0], [.058, .072, .15, .0, .0]], g.darkened(.2), "fabric", .004, 22)
		for s in [-1, 0, 1]: _fold(head, [Vector3(s * .06, .055, .066 + (1 - absi(s)) * .02), Vector3(s * .044, .115, .05 + (1 - absi(s)) * .022), Vector3(0, .152, -.01)], g.darkened(.35), .0016)
		Kit.text(head, "+1000%", Vector3(0, .088, .087), .02, Color.WHITE)
	if x.has("band"):
		Kit.loft(head, [[.06, .0835, .08, .104, -.003], [.088, .078, .075, .1, -.004]], Color("#d6362f"), "fabric", .004, 24)
	if x.has("hat"):
		Kit.loft(head, [[.06, .087, .085, .106, -.004], [.11, .086, .084, .104, -.004], [.158, .078, .074, .092, -.006], [.165, .06, .058, .074, -.008]], Color("#3a3a42"), "fabric", .005, 26)
		Kit.loft(head, [[.058, .138, .142, .156, -.004], [.066, .142, .146, .16, -.004]], Color("#33333b"), "fabric", .004, 28)
		Kit.loft(head, [[.067, .0885, .087, .108, -.004], [.09, .088, .086, .107, -.004]], Color("#7a2a2a"), "fabric", .002, 26)
	if x.has("kalpak"):
		Kit.loft(head, [[.075, .09, .089, .11, -.004], [.14, .08, .078, .096, -.006], [.21, .052, .05, .062, -.008], [.262, .018, .018, .022, -.008]], Color("#f0f2f7"), "fabric", .005, 26)
		Kit.loft(head, [[.052, .096, .098, .118, -.004], [.092, .106, .11, .13, -.004], [.098, .1, .102, .12, -.004]], Color("#22293c"), "fabric", .004, 26)
		for i in 8:
			var a := i * TAU / 8
			_tube(head, [Vector3(cos(a) * .086, .11, sin(a) * .09 - .006), Vector3(cos(a) * .066, .165, sin(a) * .066 - .008), Vector3(cos(a) * .068, .18, sin(a) * .07 - .008)], .004, Color("#22293c"), 0, 5)
		_lock(Vector3(0, .262, -.008), Vector3(.03, .2, -.05), Vector3(.02, .01, -.01), .008, Color("#22293c"))
	if x.has("foil"):
		for i in 5:
			var y := .062 + i * .042
			var w := .092 - i * .0185
			Kit.loft(head, [[y, w, w, w * 1.16, -.004], [y + .03, w * .78, w * .9, w * .98, -.004 + (.006 if i % 2 else -.006)], [y + .046, w * .62, w * .6, w * .72, -.006]], Color("#c8d0dc").darkened(.06 * (i % 2)), "metal", .004, 9)
		Kit.loft(head, [[.052, .105, .108, .125, -.004], [.066, .09, .09, .108, -.004]], Color("#b4bcc9"), "metal", .004, 9)


static var _ring: Mesh
static func _frame() -> Mesh:
	if _ring: return _ring
	var t := TorusMesh.new()
	t.inner_radius = .046
	t.outer_radius = .058
	t.rings = 18
	t.ring_segments = 6
	var a := t.get_mesh_arrays()
	for i in a[Mesh.ARRAY_VERTEX].size():
		var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
		a[Mesh.ARRAY_VERTEX][i] = Vector3(p.x, p.z, p.y)
		p = a[Mesh.ARRAY_NORMAL][i]
		a[Mesh.ARRAY_NORMAL][i] = Vector3(p.x, p.z, p.y)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	ix.reverse()
	a[Mesh.ARRAY_INDEX] = ix
	_ring = ArrayMesh.new()
	_ring.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _ring


func say_for(sec: float) -> void:
	talk_t = sec


func _process(dt: float) -> void:
	_t += dt
	talk_t -= dt
	var walk := speed > .1
	var p := "walk" if walk else pose
	var c := sin(_t * 9)
	var up := [0.0, 0.0]         # руки вперёд, рад (отрицательно вперёд)
	var bend := [-.15, -.15]
	var side := [.08, .08]
	var leg := [0.0, 0.0]
	var knee := [0.0, 0.0]
	var y := HIP + sin(_t * 2.2) * .004
	var tilt := 0.0
	match p:
		"walk":
			up = [c * .7, -c * .7]
			leg = [-c * .6, c * .6]
			knee = [maxf(0, c) * .8, maxf(0, -c) * .8]
			y = HIP - .025 + absf(cos(_t * 9)) * .025
		"sit":
			leg = [-1.5, -1.5]
			knee = [1.45, 1.45]
			up = [-.72, -.72]
			bend = [-.98, -.98]
			y = .5
		"sleep":
			leg = [-1.5, -1.5]
			knee = [1.45, 1.45]
			up = [-1.3, -1.3]
			bend = [-.4, -.4]
			y = .5
			tilt = .75
		"ears":
			up = [-2.5, -2.5]
			bend = [-1.7, -1.7]
			side = [.5, .5]
		"work":
			up = [-1.2 + sin(_t * 7) * .15, -.9]
			bend = [-.7, -1.0]
		"phone":
			up = [-.7, .05]
			bend = [-1.5, -.1]
		"panic":
			up = [-2.7 + c * .3, -2.7 - c * .3]
			side = [.4, .4]
		"arms":
			up = [-.55, -.55]
			bend = [-1.7, -1.7]
			side = [-.25, -.25]
	if talk_t > 0 and p in ["stand", "arms", "sit"]:
		up[0] = -.8 + sin(_t * 5) * .25
		bend[0] = -1.0 + sin(_t * 6.3) * .3
	var q := 1 - exp(-dt * 12)
	body.position.y = lerpf(body.position.y, y, q)
	body.rotation.x = lerp_angle(body.rotation.x, tilt, q)
	for i in 2:
		var s := -1 if i == 0 else 1
		arms[i][0].rotation = arms[i][0].rotation.lerp(Vector3(up[i], 0, s * side[i]), q)
		arms[i][1].rotation.x = lerpf(arms[i][1].rotation.x, bend[i], q)
		legs[i][0].rotation.x = lerpf(legs[i][0].rotation.x, leg[i], q)
		legs[i][1].rotation.x = lerpf(legs[i][1].rotation.x, knee[i], q)
		brows[i].rotation.z = lerpf(brows[i].rotation.z, s * (.35 if mood < -.3 else (-.12 if mood > .3 else .02)), q)
		brows[i].position.y = .046 + (.009 if mood > .3 or p == "panic" else (-.007 if mood < -.3 else 0.0))
	var yaw := sin(_t * .37) * .15
	var pitch := 0.0
	if look_at_pos != null and p != "sleep":
		var l := body.to_local(look_at_pos) - Vector3(0, NECK, 0)
		yaw = clampf(atan2(l.x, l.z), -1.1, 1.1)
		pitch = clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -.6, .6)
	head.rotation = head.rotation.lerp(Vector3(pitch, yaw, 0), 1 - exp(-dt * 7))
	_blink -= dt
	if _blink < -.12:
		_blink = randf_range(1.5, 5)
	for l in lids:
		l.visible = _blink < 0 or p == "sleep"
	mouth.scale = Vector3(1.0 + .12 * clampf(mood, 0, 1), 1 + (absf(sin(_t * 17)) * 1.7 if talk_t > 0 else (2.6 if p == "panic" else 0.0)), 1)
