extends FilmKit
## Видеоуроки сверх календаря. 16: СВН и закон.


func _sign(x: float, y: float, a := 1.0, s := 1.0) -> void:
	if a <= .02: return
	box(x, y, 200 * s, 130 * s, "", Y, a, 20, Color("#5a4a18"))
	if a < .95: return
	cam(x - 20 * s, y - 28 * s, 0, .5, 60 * s, Y)
	tx("Ведётся съёмка", x, y + 32 * s, int(22 * s))


func _lock(x: float, y: float, c := G, s := 1.0) -> void:
	draw_arc(Vector2(x, y - 14 * s), 17 * s, PI, TAU, 16, INK, 15 * s)
	draw_arc(Vector2(x, y - 14 * s), 17 * s, PI, TAU, 16, W, 7 * s)
	rect(x - 27 * s, y - 14 * s, 54 * s, 44 * s, c)
	draw_circle(Vector2(x, y + 6 * s), 6 * s, INK)


func _paper(x: float, y: float, s: String, a := 1.0, w := 150.0, h := 180.0) -> void:
	if a <= .02: return
	var k := minf(a, 1.1)
	rect(x - w * k / 2, y - h * k / 2, w * k, h * k, Color("#f5f2e6"))
	for i in (4 if h > 130 else 2): draw_line(Vector2(x - w * .34 * k, y + (i * 22 - 5) * k), Vector2(x + w * (.34 if i < 3 else .05) * k, y + (i * 22 - 5) * k), Color("#b9b39c"), 5)
	tx(s, x, y - h * .32 * k, 22, INK, a)


func _face(x: float, y: float, r: float, mood := 1) -> void:
	disc(x, y, r, SKIN)
	for e in [-1, 1]: draw_circle(Vector2(x + r * .36 * e, y - r * .12), r * .13, INK)
	if mood > 0: draw_arc(Vector2(x, y + r * .18), r * .4, .3, PI - .3, 12, INK, r * .1, true)
	else: draw_line(Vector2(x - r * .3, y + r * .45), Vector2(x + r * .3, y + r * .45), INK, r * .1, true)


func s16_0() -> void:
	cam(90, 130, .42, .5, 330, Y, .25)
	man(330, 400, B, .3, .3, 1, 1.1, Color.TRANSPARENT)
	arrow(420, 300, 520, 300, O, u(.12, .2))
	box(720, 270, 330, 290, "", B, pop(.16))
	if p > .22:
		_face(640, 220, 52)
		tx("лицо", 640, 300, 24, Y)
		for i in 3:
			var a := pop(.26 + i * .06)
			tx(["имя", "номер", "адрес"][i], 790, 185 + i * 44, 25, W, a)
		tx("персональные данные", 720, 375, 26, G, pop(.38))
	var l := ["без причины", "тайком", "раздали запись"]
	for i in 3: box(170 + i * 310, 480, 280, 60, l[i], R, pop(.68 + i * .08), 25, Color("#4a1a2a"))
	cue(.68, "bad", -14)


func s16_1() -> void:
	var l := ["зачем", "кто смотрит", "сколько храним", "кто отвечает"]
	for i in 4:
		var a := pop(.1 + i * .09)
		box(170, 130 + i * 88, 260, 66, l[i], B, a, 26)
		tick(330, 130 + i * 88, pop(.16 + i * .09), .9)
		cue(.1 + i * .09, "blip")
	door(690, 440, u(.72, .86), Color("#2f6b8a"), 130, 250)
	cam(880, 110, 2.1, .7, 250, Y, .25 * u(.52, .6))
	_sign(530, 200, pop(.56))
	man(lerpf(400, 625, u(.6, .8)), 440, O, .3, .3, 1, .9, Color.TRANSPARENT, 1.0 if p > .6 and p < .8 else 0.0)
	tx("сначала табличка, потом кадр", 640, 495, 26, G, pop(.8))


func s16_2() -> void:
	var l := ["душ", "номер", "чужое окно"]
	for i in 3:
		var x := 175.0 + i * 305
		var a := pop(.08 + i * .13)
		box(x, 230, 270, 260, "", R, a, 20, Color("#122248"))
		if a < 1: continue
		if i == 0:
			wire([x + 60, 330, x + 60, 140, x, 140, x, 165], M, 1, 9)
			for k in 12: draw_line(Vector2(x - 40 + (k % 4) * 26, 185 + fmod(k * 37 + t * 160, 130)), Vector2(x - 42 + (k % 4) * 26, 200 + fmod(k * 37 + t * 160, 130)), Color("#8fb8ff"), 4)
		elif i == 1:
			rect(x - 100, 245, 200, 60, Color("#7a4a68"))
			rect(x - 92, 215, 60, 36, W)
			rect(x - 104, 180, 14, 140, Color("#5a3a28"))
			tx("z z", x + 30 + wob(2, 8), 180, 28, M)
		else:
			rect(x - 70, 130, 140, 160, Color("#ffe9a8"), Color("#8a5a38"))
			draw_line(Vector2(x, 130), Vector2(x, 290), Color("#8a5a38"), 8)
			man(x + 32, 288, Color("#3a4468"), .3, .3, 0, .6, Color("#3a4468"))
		tx(l[i], x, 338, 26, W)
		cross(x + 105, 125, pop(.2 + i * .13), 1.3)
	cue(.2, "bad", -14)
	box(480, 450, 620, 76, "статья 147 УК: частная жизнь", O, pop(.68), 32, Color("#4a2a14"))


func s16_3() -> void:
	cam(100, 110, .55, .7, 420, Y, .22)
	rect(230, 400, 250, 20, M)
	man(300, 400, B, 1.2, 1.2 + wob(6, .2), 1, .9)
	pic("n_switch", 410, 370, 90)
	tx("работа", 350, 455, 28, G, pop(.7))
	tick(440, 455, pop(.74), 1)
	rect(560, 330, 160, 16, Color("#7a5a38"))
	man(640, 330, O, .8, 1.9 + wob(4, .3), 1, .75, Color.TRANSPARENT)
	pic("mug", 700, 305, 50)
	tx("обед", 640, 380, 28, R, pop(.8))
	cross(720, 380, pop(.84), 1)
	for i in 4:
		var a := pop(.2 + i * .1)
		box(850, 110 + i * 62, 190, 50, ["зачем", "сколько", "кто видит", "согласие"][i], G if i == 3 else B, a, 23)
		if i < 3: cue(.2 + i * .1, "blip")
	cue(.5, "good", -14)


func s16_4() -> void:
	var k := u(.2, .34)
	rect(40, 80, 880, 260, Color("#1b2f5c"), M)
	door(200, 340, 0, Color("#2f6b8a"), 100, 190)
	door(620, 340, 0, Color("#7a5a38"), 100, 190)
	tx("моя", 250, 120, 25, G)
	tx("соседа", 670, 120, 25, O)
	var col := Y.lerp(G, k)
	cam(430, 110, lerpf(1.35, 2.15, k), lerpf(1.5, .75, k), 235, col, .28)
	if p > .36: rect(612, 142, 116, 200, INK, R)
	tx("маска", 670, 240, 26, W, pop(.38))
	box(430, 300, 150, 46, "без звука", G, pop(.48), 21)
	for i in 3: box(150 + i * 175, 420, 155, 62, ["подъезд", "лифт", "двор"][i], B, pop(.62 + i * .05), 24)
	for i in 5: man(650 + i * 62, 485, [G, O, R, B, Y][i], .3, lerpf(.3, 2.8, u(.76 + i * .02, .84 + i * .02)), 1, .55, Color.TRANSPARENT)
	tx("решают вместе", 325, 490, 26, G, pop(.82))


func s16_5() -> void:
	disc(200, 230, 95, Color("#f5f2e6"))
	for i in 12: draw_line(Vector2(200, 230) + Vector2.from_angle(i * TAU / 12) * 78, Vector2(200, 230) + Vector2.from_angle(i * TAU / 12) * 88, INK, 5)
	draw_line(Vector2(200, 230), Vector2(200, 230) + Vector2.from_angle(t * .5) * 62, INK, 7, true)
	draw_line(Vector2(200, 230), Vector2(200, 230) + Vector2.from_angle(t * .06 - 1) * 42, INK, 9, true)
	var a := pop(.12)
	if a > 0:
		disc(200, 270, 15 * a, INK)
		disc(200, 270, 6 * a, R)
		ring(200, 270, 30 + wob(6, 4), R)
	wire([370, 330, 450, 150], B, 1, 20)
	disc(446, 160, 7, INK)
	if a > 0: ring(446, 160, 22 + wob(6, 3), R)
	tx("часы, ручка, зарядка", 310, 375, 26)
	box(700, 150, 380, 80, "решает экспертиза", O, pop(.3), 30, Color("#4a2a14"))
	box(700, 265, 380, 100, "статья 399 УК\nдо 7 лет", R, pop(.48), 30, Color("#4a1a2a"))
	cue(.48, "bad", -14)
	man(620, 500, O, .3, 1.5, 0, .85, Color.TRANSPARENT)
	man(800, 500, B, .3 + u(.72, .8) * 1.2, .3, 0, .85)
	tx("тайно?", 540, 380, 26, O, pop(.66))
	tx("нет", 885, 395, 36, G, pop(.78))


func s16_6() -> void:
	rect(60, 110, 270, 180, INK, W)
	man(195, 280, Color("#5a4a7a"), .9, .3, -1, .85, Color("#2a2f40"))
	pic("t_bag", 260, 250, 60)
	tx("запись", 195, 325, 25, M)
	wire([345, 170, 480, 130, 600, 130], R, u(.2, .32), 9)
	box(745, 130, 280, 90, "чат дома, сеть", R, pop(.26), 28, Color("#4a1a2a"))
	cross(880, 130, pop(.44), 1.7)
	cue(.44, "bad", -14)
	tx("публикация только с согласия", 700, 205, 24, M, pop(.4))
	wire([345, 250, 440, 360, 600, 360], G, u(.68, .8), 9)
	if p > .8: flow([345, 250, 440, 360, 600, 360], W, 110, 34, 1, 5)
	_paper(500, 380, "запрос", pop(.62), 120, 140)
	man(700, 450, Color("#2a4a8a"), .3, 1.3, 1, 1.0, Color("#2a4a8a"))
	tx("полиция", 700, 490, 27, W, pop(.6))
	tick(830, 370, pop(.82), 1.7)
	cue(.82, "good", -14)


func s16_7() -> void:
	var n := int(30 * u(.06, .38))
	for i in 30:
		var x := 70 + (i % 10) * 50
		var y := 110 + (i / 10) * 62
		var gone := p > .46 and i < int(30 * u(.46, .6))
		rect(x, y, 42, 52, Color("#122248") if i >= n or gone else O, Color("#2b4778") if i >= n or gone else W)
		if i < n and not gone: tx(str(i + 1), x + 21, y + 26, 19)
	tx("30 суток", 320, 340, 44, Y, pop(.36))
	tx("срок вышел: стёрли", 320, 395, 26, G, pop(.58))
	pic("n_server", 720, 170, 150)
	for i in 3:
		var a := pop(.68 + i * .07)
		if a <= 0: continue
		var x := 610.0 + i * 120
		man(x, 430, [B, G, O][i], .3, .3, 1, .7, Color.TRANSPARENT)
		_lock(x, 475, [B, G, O][i], .8)
		cue(.68 + i * .07, "click")
	tx("каждому свой пароль", 730, 275, 25, W, pop(.7))


func s16_8() -> void:
	rect(60, 100, 330, 330, INK, B)
	_face(225, 260, 100, 0 if p > .6 else 1)
	var q := [[165, 235], [285, 235], [225, 270], [180, 310], [270, 310], [225, 345], [140, 270], [310, 270]]
	for i in q.size():
		if p < .06 + i * .03: continue
		for k in range(i): if (i + k) % 3 == 0: draw_line(Vector2(q[i][0], q[i][1]), Vector2(q[k][0], q[k][1]), Color(G, .7), 2, true)
		disc(q[i][0], q[i][1], 5, G)
	draw_line(Vector2(66, 265 + wob(2, 150)), Vector2(384, 265 + wob(2, 150)), Color(G, .8), 4)
	tx("биометрия", 225, 470, 34, Y, pop(.3))
	box(680, 160, 430, 90, "порядок, права, здоровье", G, pop(.44), 28)
	tick(890, 160, pop(.52), 1)
	box(680, 300, 430, 90, "скидка и «здравствуйте»", O, pop(.68), 28, Color("#4a2a14"))
	arrow(680, 355, 680, 400, O, u(.8, .86))
	_paper(680, 465, "согласие", pop(.82), 210, 110)
	cue(.82, "paper", -10)


func s16_9() -> void:
	rect(60, 80, 540, 430, Color("#f5f2e6"))
	var l := ["цель записана", "табличка висит", "чужого в кадре нет", "звук выключен", "пароли личные", "срок настроен"]
	for i in 6:
		var y := 120.0 + i * 68
		rect(90, y - 20, 40, 40, W)
		draw_string(_f, Vector2(160, y + 10), l[i], 0, 420, 29, INK)
		tick(112, y - 2, pop(.18 + i * .09), .9)
		cue(.18 + i * .09, "click")
	man(710, 480, B, .4, 1.2, 1, 1.0)
	man(860, 480, Color("#2a2f40"), .4, .3, 1, 1.0, Color.TRANSPARENT)
	rect(872, 415, 52, 38, Color("#7a4a28"))
	tx("мастер", 710, 510, 22, W)
	tx("юрист", 860, 510, 22, W)
	box(780, 170, 300, 110, "спорно?\nспроси юриста", O, pop(.8), 28, Color("#4a2a14"))
