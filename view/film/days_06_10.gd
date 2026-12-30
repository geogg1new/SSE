extends FilmKit
## Видеоуроки: коробка, защита, электроника 12 В, СКС, сети.


# --- День 6 ---

func s6_0() -> void:
	var a := (p > .5 and p < .68) or p > .82
	var b := p > .66
	rect(330, 110, 260, 330, W)
	for i in 2: rect(345 + i * 118, 140, 112, 180, Color("#dfe4ee") if [a, b][i] else Color("#b9c2d6"))
	wire([60, 400, 359, 400, 359, 235], L, u(.12, .28))
	wire([359, 400, 477, 400, 477, 235], L, u(.22, .3))
	tx("фаза, один вход", 170, 355, 25, L.lightened(.3), pop(.25))
	for i in 2:
		var on: bool = [a, b][i]
		var y := 170 + i * 200
		var way := [443, 230, 443, 125, 620, 125, 660, y, 780, y] if i == 0 else [561, 230, 620, 230, 660, y, 780, y]
		wire(way, O if on else Color("#5a6788"))
		if on: flow(way, Y)
		bulb(830, y, float(on), 48)
		tx("выход %d" % (i + 1), 690, y - 40, 22)
	key(401, 230, 0.0 if a else 1.0)
	key(519, 230, 0.0 if b else 1.0)
	for c in [.5, .66, .82]: cue(c, "click", -2)


func s6_1() -> void:
	var a := (p > .14 and p < .3) or p > .44
	var b := p > .3
	draw_line(Vector2(560, 70), Vector2(560, 180), M, 10)
	for i in 3:
		var x := 420 + i * 140
		draw_line(Vector2(560, 180), Vector2(x, 270), Color("#c9a24a"), 9, true)
		bulb(x, 300, float(a if i == 1 else b), 46)
	for i in 2:
		var on: bool = [a, b][i]
		rect(100, 140 + i * 120, 150, 95, Y if on else Color("#dfe4ee"))
		tx(["1", "2"][i], 175, 187 + i * 120, 46, INK if on else M)
	for c in [.14, .3, .44]: cue(c, "click", -2)
	tx("одна" if a and not b else ("две" if b and not a else ("все три" if a else "")), 175, 410, 36, Y)
	if p > .72:
		wire([420, 370, 420, 440, 860, 440], N, u(.72, .84))
		wire([560, 370, 560, 440], N, u(.76, .8))
		wire([700, 370, 700, 440], N, u(.78, .82))
		tx("ноль общий", 780, 485, 28, N, pop(.8))


func s6_2() -> void:
	rect(300, 95, 360, 370, Color("#dfe4ee"))
	rect(320, 115, 320, 330, Color("#8a94ad"))
	for i in 3:
		var a := u([.16, .3, .46][i], [.28, .42, .58][i])
		var c: Color = [N, E, L][i]
		var y := 175 + i * 105
		wire([60, y - 16, 460, y - 16], c, a)
		wire([60, y + 16, 460, y + 16], c, a)
		wire([900, y, 500, y], c, a)
		pic("w_wago", 480, y, 90, pop([.24, .38, .54][i]))
		tx(["НУЛИ", "ЗЕМЛИ", "ФАЗА"][i], 780, y - 34, 26, c.lightened(.2), pop([.24, .38, .54][i]))
		tick(620, y, pop([.76, .82, .88][i]), .9)
		cue([.24, .38, .54][i], "click")
	pic("t_tester_on", 690, 400, 90, u(.72, .76) * (1 - u(.94, .98)))


func s6_3() -> void:
	var h := u(.12, .4)
	wire([40, 170, 330, 170], O)
	wire([40, 210, 330, 210], O)
	pic("w_twist", 390, 190, 190)
	draw_circle(Vector2(390, 190), 70, Color(R, .4 * h * (1 - u(.5, .56))))
	flame(390, 200, 130, u(.36, .44) * (1 - u(.52, .56)))
	smoke(390, 150, u(.2, .3))
	cross(390, 190, pop(.48), 2)
	var l := ["клемма", "пайка", "сварка", "гильза"]
	for i in 4:
		var a := pop(.56 + i * .09)
		var x := 140 + i * 226
		box(x, 390, 205, 150, "", G, a)
		tx(l[i], x, 440, 26, W, a)
		if a <= 0: continue
		if i == 0: pic("w_wago", x, 375, 80, a)
		elif i == 1: disc(x, 375, 20, Color("#c9cfdb"))
		elif i == 2: bolt(x - 30, 350, x + 20, 390)
		else: rect(x - 45, 360, 90, 32, Color("#e08a4a"))
	tx("скрутка под изолентой", 690, 190, 30, R, pop(.1))


func s6_4() -> void:
	pic("w_socket", 330, 270, 190)
	pic("w_sw1", 560, 270, 190)
	wire([60, 130, 200, 130, 200, 410, 288, 410, 288, 348], L, u(.16, .3))
	wire([60, 460, 370, 460, 370, 348], N, u(.24, .38))
	wire([288, 348, 288, 410, 530, 410, 530, 348], O, u(.48, .6), 9)
	wire([592, 348, 592, 410, 710, 410, 710, 130, 830, 130, 830, 210], O, u(.72, .84))
	bulb(830, 260, u(.88, .9), 46)
	cue(.88, "click", -2)
	tx("фаза", 100, 95, 24, L.lightened(.3))
	tx("ноль", 100, 495, 24, N)
	tx("перемычка", 455, 440, 24, Y, pop(.56))
	wire([830, 310, 830, 490, 370, 490, 370, 460], N, u(.76, .88), 6)


func s6_5() -> void:
	var night := u(.56, .6)
	draw_rect(Rect2(0, 52, 960, 490), Color(0, 0, .03, night * .6))
	wire([60, 160, 318, 160], L)
	wire([402, 160, 720, 160], O)
	wire([780, 210, 780, 420, 60, 420], N)
	key(360, 160, night)
	pic("w_socket", 360, 280, 140, pop(.1))
	wire([270, 160, 270, 375, 328, 375, 328, 337], L, u(.1, .14))
	wire([450, 160, 450, 375, 390, 375, 390, 337], O, u(.1, .14))
	bulb(780, 170, 1 - night, 46)
	cue(.57, "click", -2)
	pic("a_phone", 540, 300, 110, pop(.3))
	wire([375, 270, 495, 300], W, u(.3, .34), 5)
	gauge(600, 285, 130, night * fmod(t * .3, 1), G, "", 32)
	tx("свет горит: розетка пустая" if night < .5 else "темно: заряжается через лампу", 480, 480, 28, R if night < .5 else Y)


func s6_6() -> void:
	draw_rect(Rect2(60, 90, 420, 390), Color("#6a7aa8"))
	for i in 4:
		for j in 5: draw_rect(Rect2(66 + j * 82, 96 + i * 96, 76, 90), Color("#8fa0cc"))
	var shut := u(.08, .2) * (1 - u(.32, .36))
	rect(210, 210, 130, 130, Color("#dfe4ee"))
	tx("1 кухня\n2 свет", 275, 275, 24, INK, u(.44, .52))
	if shut > 0: draw_rect(Rect2(148, 192, 240 * shut, 180), Color("#8fa0cc"))
	cross(275, 280, pop(.22) * (1 - u(.32, .36)), 1.8)
	tick(275, 390, pop(.56), 1.3)
	cue(.56, "good")
	man(640, 480, Color("#3d8f6a"), .4, 1.2 + wob(3, .2), 1, 1.1)
	if p > .68:
		man(820, 480, B, 1.5, .3, 1, 1.1)
		tx("через год:\nо, я сам!", 760, 200, 32, Y, pop(.8))


# --- День 7 ---

func s7_0() -> void:
	var i1 := u(.14, .34)
	var off := u(.36, .38) * (1 - u(.44, .46)) + u(.56, .57)
	pic("w_c16", 150, 220, 170, 1, 0)
	tx("ВЫКЛ" if off > .5 else "ВКЛ", 150, 335, 28, G if off > .5 else R)
	var c := Color("#dfe4ee").lerp(R, i1 * (1 - u(.38, .5)))
	wire([240, 220, 660, 220], c, 1, 20)
	if off < .5: flow([240, 220, 660, 220], Y, 80 + 300 * i1, 40 - 20 * i1)
	smoke(450, 210, u(.24, .32) * (1 - u(.4, .5)))
	boom(660, 220, 80, u(.53, .54) * (1 - u(.6, .64)))
	for q in [.37, .56]: cue(q, "breaker", -2)
	cue(.54, "pop")
	tx("много тока" if p < .5 else "короткое: сразу", 450, 130, 32, O, pop(.16))
	var h := man(810, 480, B, 1.6, .3, 1 if p < .72 else -1, 1.1)
	if p > .72:
		bolt(660, 240, h[0].x, h[0].y)
		tx("0.1 А для автомата\nне повод", 420, 420, 30, R, pop(.76))


func s7_1() -> void:
	var leak := u(.42, .46)
	var off := u(.72, .73)
	pic("w_rcd", 200, 270, 210)
	wire([310, 190, 760, 190], L)
	wire([310, 350, 760, 350], N)
	bulb(790, 270, 1 - off, 50)
	if off < .5:
		flow([310, 190, 760, 190], Y, 120)
		flow([760, 350, 310, 350], Y, 120, 36 + 14 * leak)
	tx("ушло 5.00 А", 500, 145, 30, Y, pop(.14))
	tx("вернулось 5.00 А" if leak < .5 else "вернулось 4.97 А", 500, 400, 30, G if leak < .5 else R, pop(.2))
	if p > .4 and p < .8:
		var h := man(690, 500, B, .4, 2.6, -1, .85)
		bolt(690, 195, h[1].x, h[1].y, leak * (1 - off))
	cue(.43, "zap", -16)
	cue(.72, "breaker", -1)
	tx("30 мА мимо: ВЫКЛЮЧИЛО", 480, 470, 34, G, pop(.78))


func s7_2() -> void:
	for i in 2:
		var y := 180 + i * 150
		var a := pop([.2, .42][i])
		pic(["w_c10", "w_c16"][i], 170, y, 130, a)
		tx(["10 А", "16 А"][i], 290, y, 36, Y, a)
		wire([360, y, 700, y], Color("#dfe4ee"), minf(a, 1), [14, 24][i])
		tx(["1.5 мм2", "2.5 мм2"][i], 530, y - 38, 24, W, a)
		if i: pic("w_socket", 780, y, 110, a)
		else: bulb(780, y, a, 38)
	if p > .68:
		draw_rect(Rect2(60, 410, 840, 110), Color(INK, .7))
		tx("автомат", 200, 465, 34, G)
		tx("<", 390, 465, 60, Y, pop(.72))
		tx("кабель", 560, 465, 34, W)
		tick(780, 465, pop(.8), 1.3)


func s7_3() -> void:
	draw_line(Vector2(480, 80), Vector2(480, 500), Color("#2b4778"), 4)
	tx("КОРОТКОЕ", 240, 100, 32, R)
	wire([60, 230, 200, 230, 240 if p > .14 else 220, 260], L)
	wire([420, 230, 280, 230, 240 if p > .14 else 260, 260], N)
	boom(240, 255, 90, u(.14, .15) * (1 - u(.24, .3)))
	cue(.14, "pop", -2)
	cue(.15, "breaker")
	shown(240, 400, "0.01 с" if p > .15 else "0.00 с", R, 190)
	tx("ПЕРЕГРУЗКА", 720, 100, 32, O, pop(.36))
	if p > .36:
		var n := int(p > .42) + int(p > .48) + int(p > .54)
		for i in n: pic(["f_kettle", "a_heater", "a_iron"][i], 580 + i * 140, 190, 100, pop(.42 + i * .06))
		var h := u(.5, .84)
		wire([530, 280, 910, 280], Color("#dfe4ee").lerp(R, h), 1, 16)
		smoke(720, 270, u(.68, .76) * (1 - u(.86, .9)))
		shown(720, 400, "%d с" % int(60 * h), O, 190)
		tx("выбило", 720, 465, 28, G, pop(.85))
		cue(.85, "breaker")


func s7_4() -> void:
	var bad := p > .4 and p < .62
	pic("w_c16", 150, 270, 190)
	for i in 3:
		var a := 1 - u(.12, .2) if i != 1 or p < .7 else 0.0
		var x := 420 + i * 190
		pic("w_socket", x, 210, 120)
		var back := pop([.74, .82, .9][i])
		pic(["f_kettle", "f_lamp", "a_iron"][i], x, 350 + 60 * (1 - maxf(a, minf(back, 1))), 110, 1)
		if back > 0 or a > .5: wire([x, 305, x, 235], W, 1, 7)
	cue(.3, "breaker")
	tx("все вилки вон" if p < .28 else ("взвести ОДИН раз" if p < .42 else ("выбило сразу: короткое в линии" if bad else "держит: включай по одному")), 520, 110, 32, Y if not bad else R)
	if bad: boom(300, 270, 50, u(.42, .43) * (1 - u(.5, .55)))
	if p > .92:
		ring(800, 350, 75, R, 1, 8)
		tx("вот он", 800, 460, 32, R, pop(.93))
	cue(.92, "breaker", -1)


func s7_5() -> void:
	draw_rect(Rect2(40, 80, 420, 370), Color("#7a6a4a"))
	tx("сухо", 250, 110, 28, W)
	man(250, 440, B, .4, 1.4, 1, 1.2)
	tx("50 В", 370, 230, 36, G, pop(.14))
	if p > .34:
		draw_rect(Rect2(500, 80, 420, 370), Color("#2a5a86"))
		tx("сырая ванная", 710, 110, 28, W)
		draw_style_box(UI.style(W, INK, 4, 26, 0), Rect2(540, 350, 230, 90))
		for i in 8: disc(560 + i * 45, 150 + fmod(t * 90 + i * 57, 260), 5, Color("#8fd0ff"))
		var h := man(820, 440, B, 1.6, .4, -1, 1.2)
		bolt(660, 260, h[0].x, h[0].y, u(.5, .54))
		tx("25 В", 610, 210, 36, R, pop(.5))
		cue(.5, "zap", -14)
	tx("безопасно: выключено и проверено", 480, 490, 34, G, pop(.76))


func s7_6() -> void:
	var cut := u(.44, .47)
	pic("w_socket", 230, 250, 220)
	wire([50, 190, 110, 190, 110, 380, 184, 380, 184, 330], L)
	wire([50, 430, 278, 430, 278, 330], N, 1 - cut * .6)
	wire([231, 330, 231, 372, 266, 372, 266, 330], Y, pop(.08), 8)
	cross(350, 385, pop(.14), 1.2)
	tx("перемычка", 420, 430, 24, Y)
	rect(560, 160, 170, 250, Color("#dfe4ee"))
	disc(645, 290, 52, Color("#8fb0e8"))
	wire([330, 250, 560, 270], W, 1, 9)
	tx("ноль оборвался", 120, 465, 22, R, pop(.46))
	if cut > .5:
		draw_style_box(UI.style(Color(R, .4 + .3 * wob(8, 1)), R, 5, 8, 0), Rect2(556, 156, 178, 258))
		tx("220 В на корпусе", 650, 120, 28, R, pop(.52))
		var h := man(840, 480, B, 1.5, .3, -1, 1.1)
		bolt(735, 300, h[0].x, h[0].y, u(.58, .6) * (1 - u(.74, .76)))
		cue(.58, "zap", -14)
	if p > .78:
		box(420, 505, 560, 56, "УЗО: кнопка ТЕСТ раз в месяц", G, pop(.8), 28)
		cue(.84, "breaker")


func s7_7() -> void:
	wire([110, 290, 840, 290], Color("#dfe4ee"), 1, 40)
	wire([110, 290, 840, 290], L, 1, 12)
	var leak := u(.12, .2)
	for i in 4: disc(500 + sin(i * 9) * 8, 318 + fmod(t * 60 + i * 28, 90), 4, Y, leak)
	if p < .4:
		pic("k_dmm", 200, 420, 150)
		shown(400, 430, "всё хорошо", G, 220)
	else:
		pic("k_mega", 200, 420, 160, pop(.4))
		bolt(260, 380, 500, 300, u(.46, .48))
		tx("500 В", 340, 210, 38, Y, pop(.46))
		cue(.47, "zap", -16)
		shown(400, 430, "0.1 МОм", R, 200)
		ring(500, 300, 50, R, pop(.52), 7)
	tx("слабое место", 640, 380, 24, R, pop(.54))
	box(740, 450, 370, 60, "норма: от 0.5 МОм", G, pop(.68), 26)
	for i in 2: pic(["w_socket", "f_kettle"][i], 640 + i * 190, 150 + 40 * u(.82, .9) * i, 100, pop(.8))


# --- День 8 ---

func s8_0() -> void:
	pic("psu12", 150, 270, 200)
	var n := 0
	for i in 4:
		var a := pop(.16 + i * .07)
		if a > 0: n += 1
		wire([250, 270, 380, 270, 440, 130 + i * 90, 560, 130 + i * 90], R, minf(a, 1), 6)
		if a >= 1: flow([440, 130 + i * 90, 560, 130 + i * 90], Y, 80, 30, 1, 4)
		pic("dev_cam", 610, 130 + i * 90, 84, a)
		tx("1 А", 700, 130 + i * 90, 26, Y, a)
		cue(.16 + i * .07, "blip")
	tx("%d А" % n, 840, 180, 60, Y)
	tx("+ 25%", 840, 270, 40, O, pop(.58))
	draw_line(Vector2(760, 315), Vector2(920, 315), W, 4)
	tx("5 А", 840, 370, 66, G, pop(.76))


func s8_1() -> void:
	var burn := u(.12, .15) * (1 - u(.26, .3))
	var r := p > .3
	wire([90, 210, 90, 170, 470 if r else 700, 170], R)
	if r: wire([610, 170, 700, 170], R)
	wire([700, 240, 700, 350, 90, 350, 90, 320], Color("#5a6788"))
	box(90, 260, 110, 120, "12 В", R, 1, 26)
	if r:
		draw_style_box(UI.style(Color("#d8b98a"), INK, 4, 18, 0), Rect2(470, 145, 140, 50))
		for i in 4: draw_rect(Rect2(490 + i * 28, 149, 10, 42), [G, Color("#7a4a26"), Color("#2a2f40"), Y][i])
		flow([90, 170, 700, 170], Y, 60)
	pic("c_led", 700, 225, 110)
	draw_circle(Vector2(700, 210), 60, Color(R, .35 * (u(.3, .34) if r else 1 - u(.12, .15))))
	boom(700, 215, 90, burn)
	cue(.13, "pop")
	tx("без резистора", 420, 120, 26, R, 1 - u(.28, .3))
	tx("(12 - 2) / 0.02 = 500 Ом", 420, 440, 42, Y, pop(.52))
	tx("P = I x I x R = 0.2 Вт, резистор на 0.25 держит", 480, 500, 24, G, pop(.84))


func s8_2() -> void:
	pic("c_cap25", 160, 220, 180)
	var q := PackedVector2Array()
	var r := PackedVector2Array()
	for i in 80:
		var x := 300.0 + i * 5
		q.append(Vector2(x, 260 - absf(sin(i * .2 + t * 3)) * 110))
		r.append(Vector2(x, 160 + sin(i * .4 + t * 6) * 5))
	draw_polyline(q, Color(M, .6), 4, true)
	if p > .1: draw_polyline(r, G, 7, true)
	tx("пульсации сглажены", 500, 300, 24, G, pop(.14))
	if p > .3:
		pic("c_cap25", 820, 200, 130, 1 - u(.38, .39), PI)
		boom(820, 200, 110, u(.38, .39) * (1 - u(.5, .56)))
		cue(.38, "pop", -2)
		tx("плюс на минус: хлоп", 800, 320, 23, R, pop(.4))
	box(250, 420, 400, 70, "12 В, берём на 25 В", O, pop(.56), 26)
	pic("c_f1", 590, 420, 110, pop(.8))
	tx("нагрузка 0.5 А,\nпредохранитель 1 А", 780, 420, 25, W, pop(.82))


func s8_3() -> void:
	var on := 1.0 if p > .1 and p < .62 else 0.0
	pic("c_npn", 400, 270, 170)
	wire([80, 270, 180, 270], O, 1, 5)
	wire([260, 270, 330, 270], O, 1, 5)
	draw_style_box(UI.style(Color("#d8b98a"), INK, 4, 12, 0), Rect2(180, 252, 80, 36))
	tx("малый ток", 150, 220, 24, O)
	wire([430, 190, 430, 120, 700, 120, 700, 245], R, 1, 18)
	wire([430, 340, 430, 440, 700, 440, 700, 295], R, 1, 18)
	if on > 0:
		flow([80, 270, 330, 270], Y, 40, 40, 1, 4)
		flow([700, 120, 430, 120, 430, 190], Y, 160, 28, 1, 8)
		flow([430, 340, 430, 440, 700, 440], Y, 160, 28, 1, 8)
	pic("dev_lock", 700, 270, 150)
	tx("большой ток", 560, 85, 24, R)
	cue(.1, "click")
	if p > .62:
		bolt(700, 190, 860, 110, 1 - u(.76, .82), W)
		cue(.63, "spark")
		tx("выброс", 870, 85, 26, W, 1 - u(.78, .84))
		wire([700, 170, 860, 170, 860, 370, 700, 370], O, u(.74, .8), 6)
		pic("c_diode", 860, 265, 100, pop(.78), -PI / 2)
		tx("полоска к плюсу", 820, 420, 24, G, pop(.84))


func s8_4() -> void:
	var fix := u(.72, .8)
	pic("psu12", 100, 230, 150)
	wire([170, 230, 800, 230], R, 1, 7 + 13 * fix)
	flow([170, 230, 790, 230], Y, 70)
	pic("dev_cam", 850, 230, 130)
	for i in 6: tx("%.1f" % (12 - i * lerpf(.6, .08, fix) * u(.1, .5)), 200 + i * 118, 170, 28, G.lerp(R, i / 5.0 * (1 - fix)))
	for i in 6: gauge(165 + i * 118, 290, 70, 1 - i * lerpf(.12, .015, fix) * u(.1, .5), G.lerp(R, i / 5.0 * (1 - fix)), "", 24)
	tx("U = I x R теряется в проводе", 480, 380, 30, W, pop(.3))
	tx("9 В: камера не тянет" if fix < .5 else "толще провод: почти 12 В", 480, 450, 34, R if fix < .5 else G, pop(.54))
	cue(.8, "good")


# --- День 9 ---

func s9_0() -> void:
	rect(400, 95, 170, 390, Color("#2a3657"), O)
	tx("шкаф", 485, 120, 22, M)
	for i in 4:
		var side := i % 2
		var x := 130 if side == 0 else 830
		var y := 200 + (i / 2) * 190
		var a := u(.08 + i * .08, .18 + i * .08)
		wire([485, 180 + i * 34, 300 if side == 0 else 670, 180 + i * 34, 300 if side == 0 else 670, y, x, y], [B, G, O, Y][i], a, 7)
		if a >= 1: flow([485, 180 + i * 34, 300 if side == 0 else 670, 180 + i * 34, 300 if side == 0 else 670, y, x, y], W, 130, 70, 1, 4)
		pc(x, y - 10, "место %d" % (i + 1), [B, G, O, Y][i], pop(.06 + i * .06))
	rect(415, 330, 140, 60, Color("#101c3c"), W)
	for i in 5: disc(435 + i * 25, 360, 8, G if fmod(t + i * .3, 1) > .4 else Color("#1f4a3a"))
	if p > .6:
		var k := u(.66, .76)
		wire([450, 200, 450 + 50 * k, 250, 440 + 60 * k, 345], R, 1, 8)
		tx("переключили один шнур", 480, 510, 26, G, pop(.72))
		cue(.76, "click")


func s9_1() -> void:
	rect(50, 180, 90, 170, Color("#2a3657"), O)
	tx("панель", 95, 160, 22)
	pic("f_lan", 700, 260, 110)
	pc(880, 260, "", G)
	wire([140, 260, 645, 260], B, u(.12, .4), 12)
	wire([755, 260, 835, 260], O, u(.46, .56), 8)
	flow([140, 260, 645, 260], W, 200, 60, u(.4, .44), 5)
	tx("%d м" % int(90 * u(.12, .4)), 390, 210, 54, Y)
	tx("+ 10 м шнуры", 780, 370, 28, O, pop(.52))
	draw_line(Vector2(95, 430), Vector2(880, 430), W, 5)
	for x in [95, 880]: draw_line(Vector2(x, 410), Vector2(x, 450), W, 5)
	tx("100 м, и ни метром больше", 487, 475, 34, G, pop(.72))


func s9_2() -> void:
	var c := [O, O, Color("#2fae66"), B, B, Color("#2fae66"), Color("#8a5230"), Color("#8a5230")]
	for i in 8:
		var a := pop(.12 + i * .085)
		if a <= 0: continue
		var x := 130 + i * 100
		var h := 270 * minf(a, 1)
		draw_rect(Rect2(x - 27, 110, 54, h + 6), INK)
		draw_rect(Rect2(x - 22, 110, 44, h), W if i in [0, 2, 4, 6] else c[i])
		if i in [0, 2, 4, 6]:
			for j in 5: draw_rect(Rect2(x - 22, 122 + j * 54, 44, 26 * minf(a, 1)), c[i])
		draw_rect(Rect2(x - 14, 110 + h, 28, 22), Y)
		tx(str(i + 1), x, 435, 38, W, a)
		cue(.12 + i * .085, "click", -12)
	tx("T568B: оранжевый, зелёный через один, синий, зелёный, коричневый", 480, 492, 23, Y, pop(.84))


func s9_3() -> void:
	var s := 0 if p < .3 else (1 if p < .56 else 2)
	if s == 0:
		var pull := absf(wob(6, 30))
		var h := man(200 - pull, 460, B, .4, 1.5, -1, 1.2)
		wire([h[1].x, h[1].y, 480, 300, 560, 180, 600, 330, 900, 330], B, 1, 12)
		cross(570, 250, pop(.14), 2)
		tx("не дёргать, не заламывать", 600, 440, 32, R, pop(.08))
	elif s == 1:
		wire([60, 170, 900, 170], O, 1, 16)
		tx("220 В", 120, 125, 26, O)
		var y := lerpf(210, 370, u(.4, .46))
		wire([60, y, 900, y], B, 1, 12)
		var q := PackedVector2Array()
		for i in 90: q.append(Vector2(60 + i * 9.4, y + 45 + sin(i * .8 + t * 9) * (18 * (1 - u(.4, .46)) + 2)))
		draw_polyline(q, R.lerp(G, u(.4, .46)), 4, true)
		arrow(480, 190, 480, y - 12, Y, u(.44, .48))
		tx("держи расстояние", 680, 270, 30, G, pop(.46))
	else:
		wire([130, 260, 830, 260], B, 1, 14)
		for x in [200, 760]:
			rect(x - 45, 232, 90, 56, Y)
			tx("К-14", x, 260, 27, W, pop(.62))
		pic("t_tester_on", 130, 380, 130, pop(.76))
		for i in 8: disc(330 + i * 45, 400, 14, G if p > .78 + i * .018 else Color("#1f4a3a"))
		for i in 8: cue(.78 + i * .018, "blip2", -14)
		tx("подписать с двух концов, проверить", 480, 470, 28, W, pop(.6))


func s9_4() -> void:
	var l := [["Cat 5e", "1 Гбит/с", 100, G], ["Cat 6", "10 Гбит/с", 55, O], ["Cat 6A", "10 Гбит/с", 100, B]]
	for i in 3:
		var y := 160 + i * 125
		var a := u([.1, .32, .6][i], [.24, .48, .76][i])
		tx(l[i][0], 120, y, 36, W, pop([.08, .3, .58][i]))
		draw_line(Vector2(230, y), Vector2(730, y), Color("#2b4778"), 14)
		wire([230, y, 230 + 5 * l[i][2], y], l[i][3], a, 14)
		if a > 0: flow([230, y, 230 + 5 * l[i][2] * a, y], W, 110 if i == 0 else 420, 40, 1, 5)
		tx("%d м" % int(l[i][2] * a), 230 + 5 * l[i][2] * a + 5, y - 38, 26, Y, float(a > 0))
		tx(l[i][1], 840, y, 26, l[i][3], pop([.2, .42, .7][i]))


func s9_5() -> void:
	if p < .4:
		for j in 4:
			for k in 2:
				var q := PackedVector2Array()
				for i in 70: q.append(Vector2(60 + i * 12, 150 + j * 75 + sin(i * .45 + k * PI + t) * 16))
				draw_polyline(q, INK, 13, true)
				draw_polyline(q, [O, G, B, Color("#8a5230")][j] if k else W, 7, true)
		bolt(480, 70, 480, 440, u(.16, .2) * (1 - u(.3, .34)), R)
		tx("помеха гасит сама себя", 480, 470, 32, G, pop(.24))
	elif p < .6:
		wire([80, 220, 860, 220], Color("#aeb8c8"), 1, 50)
		wire([80, 220, 860, 220], B, 1, 14)
		wire([700, 245, 700, 420], E, u(.46, .52))
		for i in 3: draw_line(Vector2(660 + i * 13, 432 + i * 14), Vector2(740 - i * 13, 432 + i * 14), E, 6)
		tx("экран на землю", 400, 370, 36, G, pop(.5))
	else:
		wire([60, 230, 470, 230], B, 1, 16)
		wire([260, 90, 260, 400], O, u(.62, .7), 16)
		tx("под 90 градусов", 260, 450, 26, G, pop(.68))
		var v := []
		for i in 13:
			var g := Vector2(700, 330) + Vector2.from_angle(PI + i * PI / 24) * 130
			v += [g.x, g.y]
		wire([570, 470] + v + [900, 200], B, u(.76, .88), 16)
		tx("плавно,\nот 4 диаметров", 780, 400, 26, G, pop(.86))


func s9_6() -> void:
	rect(110, 80, 330, 420, Color("#1d2540"), M)
	var l := [["патч-панель", B], ["органайзер", M], ["коммутатор", G], ["ИБП", O]]
	for i in 4:
		var a := pop(.1 + i * .1)
		var y: float = [140, 210, 280, 440][i]
		box(275, y - (1 - minf(a, 1)) * 60, 290, 58, l[i][0], l[i][1], a, 26)
		cue(.1 + i * .1, "click")
	var h := pop(.56)
	rect(530, 130, 370, 300, Color("#122248"), W)
	draw_line(Vector2(715, 130), Vector2(715, 430), M, 3)
	draw_line(Vector2(530, 280), Vector2(900, 280), M, 3)
	for q in [[570, 170], [860, 170], [570, 390], [860, 390]]:
		wire([715, 280, q[0], 280, q[0], q[1]], B, u(.74, .88), 5)
		disc(q[0], q[1], 10, G)
	box(715, 280, 60, 70, "", O, h)
	tx("сухо, под замком, в центре", 715, 475, 28, Y, pop(.6))


# --- День 10 ---

func s10_0() -> void:
	rect(480, 90, 400, 390, Color("#1c3362"), W)
	for i in 6:
		var x := 580 + (i % 2) * 200
		var y := 150 + (i / 2) * 125
		var dup := p > .66 and i == 3
		rect(x - 80, y - 45, 160, 90, Color("#ffdf9a") if i == 2 and p > .34 and p < .66 else NAVY, R if dup or (p > .66 and i == 2) else M)
		tx(".10" if dup else [".8", ".9", ".10", ".11", ".12", ".13"][i], x, y, 34, INK if i == 2 and p > .34 and p < .66 else W)
	var g := u(.2, .34)
	var q := Vector2(130, 270).lerp(Vector2(470, 275), g)
	if p > .66: q = Vector2(400, 275 + wob(9, 50))
	rect(q.x - 45, q.y - 28, 90, 56, W)
	draw_polyline(PackedVector2Array([q + Vector2(-42, -25), q + Vector2(0, 6), q + Vector2(42, -25)]), INK, 4)
	tx("192.168.1.10", 210, 200, 34, Y, pop(.08))
	tx("дом 192.168.1, квартира 10", 230, 390, 24, M, pop(.2))
	tx("кому?", 330, 450, 40, R, pop(.7))
	cue(.34, "blip")
	cue(.68, "bad")


func s10_1() -> void:
	var l := ["192", "168", "1", "10"]
	var s := u(.3, .4)
	for i in 4:
		var x := 180 + i * 200 + (30 if i == 3 else -15) * s
		box(x, 190, 160, 100, l[i], O if i == 3 else B, 1, 50)
		box(x, 330, 160, 80, ["255", "255", "255", "0"][i], O if i == 3 else B, pop(.12 + i * .05), 40)
	tx("дом: сеть", 365, 430, 34, B.lightened(.3), pop(.42))
	tx("квартира", 810, 430, 34, O, pop(.54))
	tx("адресов: %d" % int(254 * u(.72, .86)), 480, 495, 34, G, pop(.72))


func s10_2() -> void:
	for i in 4:
		var x := 90 + (i % 2) * 340
		var y := 145 + (i / 2) * 250
		wire([260, 270, x, y], B, 1, 6)
		flow([x, y, 260, 270] if i % 2 else [260, 270, x, y], G, 120, 80, 1, 6)
		pc(x, y - 8, "", G)
	pic("n_switch", 260, 270, 150)
	tx("коммутатор: свои", 260, 480, 28, G, pop(.12))
	var a := u(.42, .54)
	wire([340, 270, 590, 270], O, a, 9)
	pic("n_router", 640, 270, 140, pop(.46))
	tx("маршрутизатор:\nв другую сеть", 640, 420, 26, O, pop(.5))
	wire([700, 270, 830, 270], O, u(.56, .64), 9)
	pic("n_cloud", 850, 220, 170, pop(.62))
	tx("интернет", 850, 330, 24, W, pop(.62))
	if p > .66: flow([340, 270, 830, 270], Y, 180, 60)


func s10_3() -> void:
	var on := 1.0 - u(.52, .56) if p < .6 else u(.7, .74)      # вилка в розетке, выдернули, воткнули обратно
	pic("n_switch", 300, 230, 220)
	wire([410, 230, 780, 230], B, 1, 14)
	pic("dev_cam", 840, 230, 150)
	var live := on > .5
	if live:
		flow([410, 222, 770, 222], Y, 130, 60, 1, 7)
		flow([780, 240, 410, 240], G, 170, 40, 1, 4)
	tx("питание", 600, 170, 28, Y, pop(.1))
	tx("данные", 600, 290, 28, G, pop(.16))
	box(560, 370, 420, 60, "порт: 15.4 Вт или 30 Вт", O, pop(.32), 26)
	pic("w_socket", 110, 430, 120)
	wire([300, 268, 300, 430, lerpf(240, 165, on), 430], INK.lightened(.25), 1, 9)
	rect(lerpf(222, 150, on), 412, 36, 36, Color("#2a3657"))
	if not live: tx("нет розетки, нет и PoE", 580, 460, 32, R)
	elif p > .7: tx("вилка воткнута, камера ожила", 580, 460, 30, G)
	cue(.72, "click", -1)


func s10_4() -> void:
	var l := [["витая пара", "100 м", O, .16], ["многомод", "сотни метров", G, .45], ["одномод", "километры", B, 1.0]]
	for i in 3:
		var y := 130 + i * 85
		var a := u(.08 + i * .16, .22 + i * .16)
		tx(l[i][0], 130, y, 27)
		wire([240, y, 240 + 640 * l[i][3], y], l[i][2], a, 12 if i == 0 else 7)
		if a > 0: flow([240, y, 240 + 640 * l[i][3] * a, y], W if i else Y, 120 if i == 0 else 500, 44, 1, 4)
		tx(l[i][1], 240 + 640 * l[i][3] * .5 + (90 if i == 0 else 0), y - 32, 22, l[i][2], pop(.18 + i * .16))
	if p > .62:
		bolt(130, 370, 130, 470)
		wire([60, 420, 280, 420], B, 1, 7)
		tick(220, 380, pop(.66))
		tx("помехи", 170, 495, 22, G)
		wire([370, 420, 580, 420], B, 1, 7)
		for i in 6: disc(560 + sin(i * 5) * 20, 420 + cos(i * 7) * 18, 7, Color("#6a5236"))
		cross(470, 380, pop(.76))
		tx("грязь", 470, 495, 22, R)
		wire([690, 440, 780, 440, 770, 385, 880, 385], B, 1, 7)
		cross(830, 440, pop(.84))
		tx("залом", 790, 495, 22, R)


func s10_5() -> void:
	if p < .34:
		wire([60, 260, 420, 260], B, 1, 10)
		for i in 3: draw_line(Vector2(425, 260), Vector2(680, 235 + i * 25), Color(R, .3 + .3 * absf(wob(5, 1))), 7, true)
		man(760, 480, B, .3, .3, -1, 1.35)
		cross(560, 260, pop(.1), 2)
		tx("лазер не видно", 540, 150, 32, R, pop(.12))
		cue(.12, "bad")
	else:
		var l := ["провайдер", "терминал", "роутер", "коммутатор", "компьютер"]
		var g := ["n_cloud", "n_ont", "n_router", "n_switch", "n_pc"]
		for i in 5:
			var a := pop(.38 + i * .07)
			var x := 100 + i * 190
			if i: wire([x - 190 + 60, 220, x - 60, 220], [B, O, O, O, O][i], minf(a, 1), 7)
			pic(g[i], x, 220, 115, a)
			tx(l[i], x, 310, 23, W, a)
			cue(.38 + i * .07, "blip")
		tx("оптика", 195, 180, 20, B.lightened(.3), pop(.46))
		if p > .74: flow([100, 220, 860, 220], Y, 260, 90)
		box(480, 430, 620, 70, "шлюз = адрес роутера, 192.168.1.1", G, pop(.84), 28)


func s10_6() -> void:
	pic("n_router", 480, 190, 150)
	for i in 3:
		var x := 170 + i * 310
		wire([480, 230, x, 370], B, 1, 6)
		pc(x, 395, "", B)
		var a := pop(.12 + i * .08)
		var q := Vector2(480, 200).lerp(Vector2(x, 480), minf(a, 1))
		box(q.x, q.y, 190, 44, "192.168.1.%d" % (20 + i), O, a, 22)
		cue(.12 + i * .08, "blip")
	tx("DHCP раздаёт", 180, 150, 30, O, pop(.12))
	if p > .42 and p < .74:
		var k := fmod(t * .9, 2)
		var a := Vector2(170, 330)
		var b := Vector2(790, 330)
		var q := a.lerp(b, k) if k < 1 else b.lerp(a, k - 1)
		disc(q.x, q.y - sin(fmod(k, 1) * PI) * 60, 15, Y if k < 1 else G)
		tx("ping: ты тут?" if k < 1 else "тут, 1 мс", 180, 215, 28, Y if k < 1 else G)
	cue(.44, "beep")
	pic("dev_cam", 780, 160, 120, pop(.76))
	tx("закреплён", 780, 250, 26, G, pop(.8))


func s10_7() -> void:
	var dirty := p > .4 and p < .84
	wire([50, 210, 380, 210], B, 1, 8)
	box(480, 210, 200, 120, "медиа-\nконвертер", O, 1, 25)
	wire([580, 210, 910, 210], Color("#e08a4a"), 1, 11)
	flow([50, 210, 370, 210], W, 420, 30, 1, 4)
	flow([590, 210, 900, 210], Y, 160, 40, .25 if dirty else 1.0)
	tx("свет", 200, 160, 30, W, pop(.06))
	tx("электричество", 750, 160, 30, Y, pop(.12))
	disc(200, 390, 80, Color("#c9cfdb"))
	disc(200, 390, 14, Color("#8fd0ff"))
	if dirty:
		for i in 14: disc(200 + sin(i * 5.0) * 55, 390 + cos(i * 8.0) * 55, 8, Color("#6a5236"), 1 - u(.68, .82))
	gauge(420, 340, 380, .2 if dirty else .95, R if dirty else G, "сигнал")
	pic("k_wipe", 200 + wob(7, 50), 390, 130, u(.64, .68) * (1 - u(.84, .88)))
	tx("грязный торец" if dirty else "чисто", 610, 440, 34, R if dirty else G, pop(.42))
	cue(.84, "good")


func s10_8() -> void:
	rect(120, 220, 720, 100, Color("#2a3657"), W)
	tx("один коммутатор", 480, 190, 26, M)
	var c := [G, O, B]
	var s := pop(.14)
	for i in 9:
		rect(150 + i * 75, 245, 55, 50, Color("#101c3c").lerp(c[i / 3], .8 * minf(s, 1)))
	for i in 3:
		var x := 252 + i * 225
		var a := pop(.3 + i * .12)
		wire([x, 320, x, 400], c[i], minf(a, 1), 9)
		if a >= 1: flow([x, 320, x, 390], W, 90, 28, 1, 4)
		box(x, 440, 200, 70, ["камеры", "бухгалтерия", "гости"][i], c[i], a, 26)
		cue(.3 + i * .12, "blip")
	if p > .76:
		var k := fmod(t, 1.4) / 1.4
		disc(215 + minf(k * 2, 1) * 95 - maxf(k - .5, 0) * 120, 120, 13, G)
		draw_line(Vector2(330, 85), Vector2(330, 160), R, 9)
		draw_line(Vector2(630, 85), Vector2(630, 160), R, 9)
		tx("не видят друг друга", 480, 120, 22, R, pop(.8))
