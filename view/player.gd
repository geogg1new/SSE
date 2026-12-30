class_name Player
extends CharacterBody3D
## Игрок от первого лица. Ходит, смотрит, находит предмет перед собой. Инструмент в руке рисует Hand.

const SPEED := 2.7
const EYE := 1.6
const FOV := 68.0
const RUN := 1.85            # во сколько раз бег быстрее шага
var cam: Camera3D
var hand: Node3D
var torch: SpotLight3D
var yaw := 0.0
var pitch := 0.0
var frozen := false          # диалог, меню, работа крупным планом
var floor_snd := "step"
var shake := 0.0
var running := false
var stamina := 1.0           # силы на бег
var tired := false           # выдохся: пока не отдышится, не побежит
var pan := Vector2.ZERO      # поворот головы за кадр, для смаза
var twin: Person             # тело, которое видно только в зеркале
var _seen := Vector2.ZERO
var _bob := 0.0
var _model := ""


func _ready() -> void:
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = .24
	s.height = 1.6
	c.shape = s
	c.position.y = .82
	add_child(c)
	cam = Camera3D.new()
	cam.position.y = EYE
	cam.fov = FOV
	cam.near = .02
	cam.far = 120
	cam.cull_mask = 0xFFFFF & ~Mirror.BODY
	add_child(cam)
	hand = Node3D.new()
	hand.position = Vector3(.2, -.165, -.36)
	cam.add_child(hand)
	torch = SpotLight3D.new()
	torch.spot_range = 7
	torch.spot_angle = 32
	torch.light_energy = 0
	torch.light_color = Color("#e6eeff")
	cam.add_child(torch)
	var glow := OmniLight3D.new()                  # подсвечивает только руку с инструментом
	glow.light_cull_mask = 2
	glow.light_color = Color("#ffe8cc")
	glow.light_energy = .55
	glow.omni_range = 1.4
	glow.position = Vector3(-.25, .35, .1)
	cam.add_child(glow)


func face(y: float) -> void:
	yaw = y
	pitch = 0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * Game.sens
		pitch = clampf(pitch - e.relative.y * Game.sens, -1.45, 1.45)


func _physics_process(dt: float) -> void:
	rotation.y = yaw
	var v := Vector2.ZERO
	if not frozen:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"): v.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"): v.y += 1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"): v.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"): v.x += 1
	run(dt, v != Vector2.ZERO and Input.is_physical_key_pressed(KEY_SHIFT))
	var sp := SPEED * (RUN if running else 1.0) * (.8 if Game.food < 20 else 1.0)
	var d := (transform.basis * Vector3(v.x, 0, v.y)).normalized() * sp
	velocity = Vector3(lerpf(velocity.x, d.x, dt * 12), 0, lerpf(velocity.z, d.z, dt * 12))
	move_and_slide()
	position.y = 0
	var moving := Vector2(velocity.x, velocity.z).length()
	var was := _bob
	_bob += moving * dt * (1.7 if running else 2.1)
	if int(_bob / PI) != int(was / PI) and moving > .5:
		Sfx.play(floor_snd, -13, randf_range(.9, 1.1))
	shake = maxf(shake - dt * 2.5, 0)
	if not frozen:
		var k := 2.1 if running else 1.0
		cam.position = Vector3(cos(_bob) * .012 * k, EYE + sin(_bob * 2) * .016 * k, 0)
		cam.fov = lerpf(cam.fov, FOV + (7.0 if running else 0.0), minf(dt * 6, 1))
		cam.rotation = Vector3(pitch, 0, 0) + Vector3(randf() - .5, randf() - .5, randf() - .5) * shake * .05
		hand.position = Vector3(.2 + cos(_bob) * .008, -.165 + absf(sin(_bob)) * .01, -.36) + Vector3(randf() - .5, randf() - .5, randf() - .5) * shake * .02


## Бег тратит силы. На голодный желудок их хватает вдвое меньше.
func run(dt: float, want: bool) -> void:
	running = want and not tired
	if running: stamina -= dt / (4.0 if Game.food < 20 else 8.0)
	else: stamina = minf(stamina + dt / 5.0, 1)
	if stamina <= 0:
		stamina = 0
		tired = true
		running = false
		Game.toast.emit(Game.talk.tired.pick_random(), "think")
	elif stamina > .35: tired = false


func _process(dt: float) -> void:
	var now := Vector2(yaw, pitch)
	var a := deg_to_rad(cam.fov)
	var to := Vector2(angle_difference(_seen.x, now.x), now.y - _seen.y) / a if running else Vector2.ZERO
	_seen = now
	pan = pan.lerp((to * .5 / maxf(dt * 60, .5)).limit_length(.035), minf(dt * 25, 1))
	if twin:
		twin.position = Vector3(0, 0, .12)
		twin.speed = Vector2(velocity.x, velocity.z).length()
		twin.pose = "walk" if twin.speed > .3 else "stand"
		twin.look_at_pos = cam.global_position - cam.global_basis.z * 3


## Тело появляется там, где есть зеркало. Сам игрок его не видит.
func reflect() -> void:
	twin = Person.new()
	add_child(twin)
	twin.setup("me")
	twin.rotation.y = PI
	for q in twin.find_children("*", "VisualInstance3D", true, false): q.layers = Mirror.BODY


const RED := Color("#c9342c")
const DARK := Color("#1b2338")
const RUBBER := Color("#262c3a")
const METAL := Color("#b4bcc9")


## Кулак вокруг рукояти. Рукоять идёт по Y узла, запястье уходит назад, по +Z.
func _fist(pos: Vector3, rot: Vector3, r: float, bend := 0.0) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation = rot
	hand.add_child(n)
	var skin := Color("#dba585")
	Kit.loft(n, [[-.044, .016, .016, .02], [-.03, .026, .012, .03], [.0, .029, .012, .034], [.03, .027, .012, .032], [.043, .015, .012, .02]], skin, "skin", .0025, 14, Vector3(.004, 0, r + .012))
	for i in 4:
		var y := .031 - i * .0205
		var k := r + .0085
		var pts := []
		for a in 9: pts.append(Vector3(cos(1.35 - a * .5) * k * (1.0 if a < 7 else .97), y - .001 * a, sin(1.35 - a * .5) * k))
		Kit.tube(n, pts, [.0105, .011, .0105, .0092][i], skin, .0022, 9, "skin", .8)
		Kit.ball(n, .0062, pts[-1] + Vector3(-.001, 0, .003), skin.lightened(.22), "", .0008, Vector3(.6, .9, .9))
		Kit.tube(n, [pts[2] + Vector3(.0098, .004, -.003), pts[2] + Vector3(.0106, -.004, -.003)], .0011, skin.darkened(.35), 0, 4)
	Kit.tube(n, Kit.bezier(Vector3(-.02, .032, r + .012), Vector3(-r - .004, .05, -r * .4), Vector3(-.012, .012, -.006), Vector3(0, .004, .014), 7), .0118, skin, .0022, 9, "skin", .78)
	# запястье, манжета, рукав с часами
	var w := Node3D.new()
	w.position = Vector3(.004, -.004, r + .03)
	w.rotation = Vector3(PI / 2 + bend, 0, 0)
	n.add_child(w)
	Kit.loft(w, [[-.01, .022, .024, .024], [.03, .021, .026, .026], [.06, .023, .028, .028]], skin, "skin", .0025, 14)
	var blue := Color("#2f6be0")
	Kit.loft(w, [[.045, .029, .034, .034], [.052, .031, .036, .036], [.075, .031, .036, .036], [.08, .029, .034, .034]], blue.darkened(.25), "fabric", .003, 16)
	Kit.loft(w, [[.074, .031, .037, .037], [.12, .035, .041, .041], [.22, .042, .048, .048], [.34, .05, .055, .055]], blue, "fabric", .0035, 16)
	for i in 3: Kit.tube(w, [Vector3(-.03, .1 + i * .035, -.022), Vector3(0, .108 + i * .035, -.0425 - i * .003), Vector3(.03, .098 + i * .035, -.024)], .0012, blue.darkened(.45), 0, 4)
	Kit.loft(w, [[.022, .0245, .029, .029], [.036, .0245, .029, .029]], Color("#1c1a22"), "", .0015, 14)
	Kit.cyl(w, .0125, .006, Vector3(0, .029, -.029), Color("#d9b04a"), "metal", .0015).rotation.x = PI / 2
	Bake.fuse(w, "hand/wrist")
	Bake.fuse(n, "hand/fist%.3f" % r)


func _cyl_z(r: float, l: float, p: Vector3, c: Color, t := "", w := .0025, r2 := -1.0) -> MeshInstance3D:
	var m := Kit.cyl(hand, r, l, p, c, t, w, r2)
	m.rotation.x = PI / 2                          # верх цилиндра смотрит на игрока, r2 это задний радиус
	return m


## Кабель питания, уходящий вниз за кадр.
func _cord(from: Vector3) -> void:
	Kit.tube(hand, Kit.bezier(from, from + Vector3(.1, -.3, .16), Vector3(0, -.02, .09), Vector3(-.02, .12, .02), 10), .0055, Color("#12151f"), .0018, 7)
	Kit.cyl(hand, .008, .03, from, RUBBER, "", .0015).rotation.x = 1.3


## Модель инструмента в руке. Сделано по настоящим: мотор, редуктор, курок, вентиляция, кожух, винты.
func hold(tool: String) -> void:
	if tool == _model: return
	_model = tool
	Kit.clear(hand)
	if tool == "": return
	match tool:
		"t_det":
			_fist(Vector3(0, -.035, .012), Vector3(0, -.25, 0), .03, .5)
			Kit.loft(hand, [[-.095, .024, .012, .012], [-.08, .029, .016, .016], [.0, .029, .017, .017], [.05, .034, .018, .018], [.09, .039, .018, .018], [.105, .03, .012, .012]], Color("#c98410"), "", .003, 22, Vector3.ZERO, .6)
			for x in [-1, 1]: Kit.box(hand, Vector3(.006, .1, .026), Vector3(x * .029, -.03, 0), RUBBER, "", .0015)
			Kit.box(hand, Vector3(.046, .034, .004), Vector3(0, .042, .0175), RUBBER, "", .0015)
			var l := Kit.box(hand, Vector3(.04, .028, .003), Vector3(0, .042, .0195), Color("#1d6a52"), "", .001, 1, .5)
			l.name = "led"
			l.set_meta("live", true)
			for i in 3: Kit.cyl(hand, .0055, .004, Vector3(-.014 + i * .014, .008, .0185), [Color("#d6362f"), Color("#eef1f7"), Color("#2f7bff")][i], "", .001).rotation.x = PI / 2
			Kit.tube(hand, range(13).map(func(i): return Vector3(cos(i * TAU / 12) * .02, .083 + sin(i * TAU / 12) * .014, .018)), .002, RUBBER, 0, 5)
			Kit.text(hand, "ДЕТЕКТОР", Vector3(0, .0635, .0195), .0075, Kit.INK)
			hand.get_child(-1).no_depth_test = false
		"chalk":
			_fist(Vector3(0, -.03, .012), Vector3(0, -.25, 0), .012, .5)
			Kit.cyl(hand, .0095, .1, Vector3(0, .03, 0), Color("#f4f7ff"), "", .002)
		"t_laser":
			_fist(Vector3(0, -.03, .012), Vector3(0, -.25, 0), .034, .5)
			Kit.loft(hand, [[-.05, .03, .04, .035], [-.042, .036, .047, .042], [.032, .036, .047, .042], [.045, .028, .038, .034]], Color("#c98410"), "", .003, 22, Vector3.ZERO, .5)
			Kit.box(hand, Vector3(.058, .02, .09), Vector3(0, -.045, 0), RUBBER, "", .002)
			Kit.box(hand, Vector3(.034, .03, .006), Vector3(0, .004, -.046), Color("#0d1220"), "", .0015)
			_cyl_z(.008, .008, Vector3(0, .008, -.05), METAL, "metal", .0012)
			Kit.ball(hand, .005, Vector3(0, .008, -.054), Color("#ff3a2a"), "", 0, Vector3.ONE, 4)
			Kit.box(hand, Vector3(.03, .006, .012), Vector3(0, .046, .004), Color("#b8e04a"), "", .001)
			Kit.ball(hand, .004, Vector3(.002, .049, .004), Color("#eaffc0"), "", .0006, Vector3(1.4, .5, 1))
			Kit.box(hand, Vector3(.012, .004, .012), Vector3(.0, .012, .0435), Color("#d6362f"), "", .001)
		"t_chaser", "t_grind":
			var c := RED if tool == "t_chaser" else Color("#2a64d0")
			_fist(Vector3(.0, -.004, .04), Vector3(PI / 2 - .25, 0, .35), .031, -.9)
			var body := Kit.loft(hand, [[0, .026, .026, .026], [.012, .032, .033, .033], [.06, .029, .03, .03], [.13, .029, .03, .03], [.19, .036, .036, .036], [.215, .034, .034, .034]], c, "", .003, 20, Vector3(0, 0, .11))
			body.rotation.x = -PI / 2
			for i in 5:
				for x in [-1, 1]: Kit.box(hand, Vector3(.002, .016, .004), Vector3(x * .033, .004, -.055 - i * .008 + .02), Color("#0a0d15"), "", 0)
			Kit.box(hand, Vector3(.012, .007, .034), Vector3(-.012, .031, -.0), RUBBER, "", .0014)
			Kit.loft(hand, [[0, .034, .034, .034], [.02, .034, .032, .036], [.055, .027, .024, .034], [.075, .02, .016, .03]], METAL.darkened(.12), "metal", .003, 18, Vector3(0, 0, -.1)).rotation.x = -PI / 2
			for x in [-1, 1]:
				for y in [-1, 1]: _cyl_z(.004, .008, Vector3(x * .023, y * .021, -.107), Color("#5a6478"), "metal", .001)
			# кожух полукругом и диски с сегментами
			var dc := Vector3(-.04, -.012, -.155)
			var hood := []
			for i in 11: hood.append(dc + Vector3(0, sin(-.25 + i * .33) * .079, -cos(-.25 + i * .33) * .079))
			var two := tool == "t_chaser"
			for q in ([-.018, 0, .018] if two else [-.004, .008]): Kit.tube(hand, hood.map(func(p): return p + Vector3(q, 0, 0)), .011, c.darkened(.25) if two else METAL.darkened(.2), .0025, 8, "metal")
			for i in (2 if two else 1):
				var disk := Node3D.new()
				disk.name = "spin%d" % i
				disk.position = dc + Vector3(-.012 + i * .024 if two else .0, 0, 0)
				disk.rotation.z = PI / 2
				hand.add_child(disk)
				Kit.cyl(disk, .07, .0026, Vector3.ZERO, Color("#c9cfdb"), "metal", .002)
				Kit.cyl(disk, .03, .0034, Vector3.ZERO, Color("#d9a43a") if two else Color("#7a2a2a"), "", .001)
				Kit.cyl(disk, .0085, .012, Vector3.ZERO, DARK, "metal", .0015)
				for k in 12: Kit.box(disk, Vector3(.013, .0044, .006), Vector3(cos(k * TAU / 12) * .0705, 0, sin(k * TAU / 12) * .0705), Color("#8d95a3"), "metal", .0008).rotation.y = -k * TAU / 12
				Bake.fuse(disk, "hand/disk%s" % two)
			# боковая рукоять
			Kit.cyl(hand, .006, .03, Vector3(-.036, .02, -.115), METAL, "metal", .001).rotation.z = PI / 2 - .5
			Kit.loft(hand, [[0, .013, .013, .013], [.01, .016, .016, .016], [.05, .013, .013, .013], [.09, .0155, .0155, .0155], [.1, .01, .01, .01]], RUBBER, "", .0025, 14, Vector3(-.05, .028, -.115)).rotation.z = 1.05
			Kit.text(hand, "ШТРОБ-2" if two else "БОЛГАРКА", Vector3(-.0005, .034, .03), .014, Color.WHITE)
			hand.get_child(-1).rotation = Vector3(-PI / 2, 0, PI / 2)
			if two: _cyl_z(.014, .06, dc + Vector3(.012, .068, .06), RUBBER, "", .002)            # патрубок пылесоса
			_cord(Vector3(0, -.01, .125))
		"t_crown", "t_hammer":
			var c := Color("#2a64d0") if tool == "t_crown" else RED
			_fist(Vector3(0, -.052, .03), Vector3(-.2, 0, 0), .021, .75)
			# рукоять с курком и аккумулятором, корпус мотора
			Kit.loft(hand, [[-.1, .017, .025, .024], [-.05, .016, .021, .023], [.0, .018, .024, .026], [.03, .02, .03, .03]], RUBBER, "", .0025, 16, Vector3(0, -.01, .032)).rotation.x = -.2
			Kit.box(hand, Vector3(.05, .032, .085), Vector3(0, -.128, .048), DARK, "", .003)
			Kit.box(hand, Vector3(.052, .009, .087), Vector3(0, -.112, .048), c, "", .002)
			for i in 3: Kit.box(hand, Vector3(.007, .004, .002), Vector3(-.012 + i * .012, -.128, .0915), UI.GOOD if i < 2 else Color("#3a4254"), "", .0006, 1, .8 if i < 2 else 0.0)
			Kit.box(hand, Vector3(.012, .026, .014), Vector3(0, -.028, -.002), Color("#e8ebf2"), "", .0015)
			Kit.loft(hand, [[0, .024, .026, .026], [.01, .031, .034, .034], [.09, .031, .033, .033], [.12, .027, .028, .028]], c, "", .003, 20, Vector3(0, .022, .07)).rotation.x = -PI / 2
			for x in [-1, 1]:
				for i in 5: Kit.box(hand, Vector3(.0015, .019, .0035), Vector3(x * .0312, .024, .045 - i * .009), Color("#0a0d15"), "", 0)
				_screwdot(Vector3(x * .0305, .006, -.02))
			Kit.box(hand, Vector3(.022, .005, .024), Vector3(0, .0575, .03), RUBBER, "", .001)
			Kit.loft(hand, [[0, .026, .027, .027], [.03, .025, .026, .026], [.04, .02, .02, .02]], RUBBER, "", .002, 18, Vector3(0, .022, -.05)).rotation.x = -PI / 2
			for i in 10: _nub(Vector3(cos(i * TAU / 10) * .0265, .022 + sin(i * TAU / 10) * .0265, -.066))
			if tool == "t_crown":
				_cyl_z(.0135, .03, Vector3(0, .022, -.1), METAL, "metal", .002, .017)
				var b := Node3D.new()
				b.name = "spin0"
				b.position = Vector3(0, .022, -.15)
				b.rotation.x = PI / 2
				hand.add_child(b)
				Kit.cyl(b, .034, .05, Vector3(0, -.012, 0), METAL, "metal", .003)
				Kit.cyl(b, .034, .008, Vector3(0, .012, 0), Color("#d9a43a"), "metal", .002)
				Kit.cyl(b, .029, .004, Vector3(0, -.036, 0), Color("#0a0d15"), "", 0)
				Kit.cyl(b, .004, .075, Vector3(0, -.022, 0), Color("#5a6478"), "metal", .001, .002)
				for k in 8: Kit.box(b, Vector3(.009, .01, .005), Vector3(cos(k * TAU / 8) * .0335, -.038, sin(k * TAU / 8) * .0335), Color("#d9a43a"), "metal", .001).rotation.y = -k * TAU / 8
				Bake.fuse(b, "hand/crown")
			else:
				_cyl_z(.016, .035, Vector3(0, .022, -.105), DARK, "", .002)
				_cyl_z(.0065, .07, Vector3(0, .022, -.15), METAL, "metal", .0014)
				Kit.loft(hand, [[0, .006, .005, .005], [.03, .02, .004, .004], [.075, .024, .0022, .0022], [.08, .024, .0006, .0006]], METAL, "metal", .002, 14, Vector3(0, .022, -.18), .5).rotation.x = -PI / 2
				Kit.loft(hand, [[0, .013, .013, .013], [.01, .016, .016, .016], [.08, .014, .014, .014], [.088, .009, .009, .009]], RUBBER, "", .0025, 14, Vector3(-.026, .022, -.062)).rotation.z = 1.35
		"cable":
			_fist(Vector3(.0, .04, -.0), Vector3(PI / 2, 0, .1), .016, -.7)
			for i in 7:                                       # бухта: витки лежат неровно
				var rr := .078 + .006 * sin(i * 2.2)
				var tilt := .1 * sin(i * 1.7)
				var pts := []
				for k in 25:
					var a := k * TAU / 24
					pts.append(Vector3(cos(a) * rr, sin(a) * rr - .045 + .003 * sin(i * 3.1), -.03 + (i - 3) * .0085 + sin(a) * tilt * .05))
				Kit.tube(hand, pts, .0056, Color("#dfe4ee") if i % 3 else Color("#c3cbda"), .0016, 7)
			for a in [.6, 2.4, 4.4]: Kit.tube(hand, range(9).map(func(k): return Vector3(cos(a) * (.078 + cos(k * TAU / 8) * .012), sin(a) * (.078 + cos(k * TAU / 8) * .012) - .045, -.03 + sin(k * TAU / 8) * .036)), .0026, Color("#12151f"), .0008, 6)
			var e := Vector3(-.07, -.05, -.07)
			Kit.tube(hand, Kit.bezier(Vector3(-.078, -.04, -.03), e, Vector3(0, .05, -.01), Vector3(.0, .03, .02), 8), .0056, Color("#dfe4ee"), .0016, 7)
			for i in 3: Kit.tube(hand, [e, e + Vector3(-.006 + i * .006, -.022, -.008 - absi(i - 1) * .003), e + Vector3(-.01 + i * .01, -.036, -.012)], .0024, [Color("#8a4a24"), Color("#2f7bff"), Color("#b9cf3a")][i], .0008, 6)
		"t_putty":
			_fist(Vector3(0, -.03, .02), Vector3(-.5, 0, 0), .014, .6)
			Kit.loft(hand, [[0, .012, .01, .01], [.03, .0145, .0125, .0125], [.075, .012, .01, .01], [.09, .013, .011, .011]], Color("#a5683a"), "wood", .0025, 14, Vector3(0, -.075, .044)).rotation.x = -.5
			Kit.loft(hand, [[0, .011, .009, .009], [.012, .011, .009, .009]], Color("#d9b04a"), "metal", .0015, 14, Vector3(0, .003, .001)).rotation.x = -.5
			Kit.loft(hand, [[0, .012, .003, .003], [.03, .05, .0018, .0018], [.1, .066, .0009, .0009], [.104, .066, .0004, .0004]], METAL, "metal", .002, 16, Vector3(0, .012, -.004), .45).rotation.x = -.5
			for q in [[.0, .038, .05], [-.03, .03, .03], [.028, .034, .035]]: Kit.ball(hand, q[2] * .6, Vector3(q[0], .012 + .086 * cos(.5), -.004 - .086 * sin(.5) + .002), Color("#e9e4d8"), "grain", .0015, Vector3(1, .55, .2)).rotation.x = -.5
		"mount":
			_fist(Vector3(0, -.03, .02), Vector3(-1.0, 0, 0), .017, .9)
			var n := Node3D.new()
			n.position = Vector3(0, -.03, .02)
			n.rotation.x = -1.0
			hand.add_child(n)
			Kit.loft(n, [[-.05, .009, .009, .009], [-.045, .015, .015, .015], [-.01, .0165, .0165, .0165], [.03, .014, .014, .014], [.048, .009, .009, .009], [.056, .0125, .0125, .0125], [.062, .008, .008, .008]], RED, "", .0025, 14)
			for i in 6: Kit.tube(n, [Vector3(cos(i * TAU / 6) * .0155, -.04, sin(i * TAU / 6) * .0155), Vector3(cos(i * TAU / 6) * .0168, -.01, sin(i * TAU / 6) * .0168), Vector3(cos(i * TAU / 6) * .0142, .03, sin(i * TAU / 6) * .0142)], .0022, RUBBER, 0, 5)
			Kit.cyl(n, .0052, .085, Vector3(0, .1, 0), Color("#d6362f"), "", .0014)
			Kit.cyl(n, .0032, .03, Vector3(0, .155, 0), METAL, "metal", .001)
			for i in 2: Kit.box(n, Vector3(.0062 if i == 0 else .0014, .008, .0014 if i == 0 else .0062), Vector3(0, .173, 0), METAL, "metal", .0005)
			Kit.text(n, "1000 В", Vector3(0, .1, .0058), .009, Color.WHITE)
			Bake.fuse(n, "hand/driver")
	Bake.fuse(hand, "hand/" + tool)
	for q in hand.find_children("*", "VisualInstance3D", true, false): q.layers = 2      # свои источники света, см. Level.fill


func _screwdot(p: Vector3) -> void:
	var m := Kit.cyl(hand, .0032, .002, p, METAL, "metal", .0008)
	m.rotation.z = PI / 2


func _nub(p: Vector3) -> void:
	Kit.box(hand, Vector3(.003, .003, .02), p, Color("#3a4254"), "", 0)


func spin(dt: float) -> void:
	for n in ["spin0", "spin1"]:
		if hand.has_node(n):
			hand.get_node(n).rotate_object_local(Vector3.UP, dt * 40)
	shake = maxf(shake, .25)
