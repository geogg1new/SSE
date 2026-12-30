class_name FilmKit
extends Control
## Холст видеоурока 960 на 540 и готовые кирпичики: провода с бегущим током, человечки, искры, подписи.
## Сцена это функция sДЕНЬ_НОМЕР. Она рисует кадр по p (доля сцены, 0..1) и t (секунды), поэтому ролик можно мотать.

const W := Color("#f4f8ff")
const M := Color("#a9bddf")
const Y := Color("#ffd23a")
const O := Color("#ff9a3a")
const B := Color("#2f7bff")
const R := Color("#ff6b6b")
const G := Color("#58d6a0")
const L := Color("#b0703a")        # фаза
const N := Color("#3f8bff")        # ноль
const E := Color("#a8d83a")        # земля
const INK := Color("#070d1d")
const NAVY := Color("#16294f")
const SKIN := Color("#f0c09a")

var day := 1
var num := 0
var title := ""
var t := 0.0
var d := 8.0
var p := 0.0
var loud := false            # звуки сцены слышны только при обычном просмотре, не при перемотке
var _was := 0.0
var _k := 1.0
var _f: Font
var _tex := {}               # холст помнит только номер картинки, поэтому держим её сами


func at_time(day_: int, num_: int, title_: String, time: float, length: float, sound: bool) -> void:
	if day_ != day or num_ != num or time < t: _was = time / length
	else: _was = p
	day = day_
	num = num_
	title = title_
	t = time
	d = length
	p = clampf(t / d, 0, 1)
	loud = sound
	queue_redraw()


func _draw() -> void:
	_f = UI.heading_font(800)
	_k = size.x / 960.0
	_o()
	draw_rect(Rect2(0, 0, 960, 540), Color("#0b1530"))
	for i in 13: draw_line(Vector2(i * 80 + fmod(t * 6, 80) - 80, 0), Vector2(i * 80 + fmod(t * 6, 80) - 80, 540), Color("#16244a"), 2)
	for i in 7: draw_line(Vector2(0, i * 80 + 60), Vector2(960, i * 80 + 60), Color("#16244a"), 2)
	call("s%d_%d" % [day, num])
	_o()
	draw_rect(Rect2(0, 0, 960, 52), Color(INK, .85))
	draw_rect(Rect2(0, 52, 960 * p, 3), O)
	draw_string(_f, Vector2(22, 36), title, 0, 900, 27, W)
	var shut := maxf(1 - t / .35, 1 - (d - t) / .25)              # склейка между сценами
	if shut > 0: draw_rect(Rect2(0, 0, 960, 540), Color(INK, clampf(shut, 0, 1)))


func _o(pos := Vector2.ZERO, rot := 0.0, sc := 1.0) -> void:
	draw_set_transform(pos * _k, rot, Vector2(_k, _k) * sc)


# --- Время ---

## Плавно 0..1, пока сцена идёт от доли a до доли b.
func u(a: float, b: float) -> float:
	return smoothstep(a, b, p)


## Выскакивает с перелётом после доли a.
func pop(a: float) -> float:
	var x := clampf((p - a) * d / .4, 0, 1)
	return 0.0 if x <= 0 else 1 + 2.7 * pow(x - 1, 3) + 1.7 * pow(x - 1, 2)


func wob(speed: float, amp: float) -> float:
	return sin(t * speed) * amp


func cue(a: float, n: String, db := -8.0) -> void:
	if loud and _was < a and p >= a: Sfx.play(n, db)


# --- Рисунки ---

func _pts(l: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in range(0, l.size(), 2): r.append(Vector2(l[i], l[i + 1]))
	return r


func _part(q: PackedVector2Array, g: float) -> PackedVector2Array:
	if g >= 1: return q
	var all := 0.0
	for i in q.size() - 1: all += q[i].distance_to(q[i + 1])
	var left := all * g
	var r := PackedVector2Array([q[0]])
	for i in q.size() - 1:
		var s := q[i].distance_to(q[i + 1])
		if left <= s:
			r.append(q[i].lerp(q[i + 1], left / maxf(s, .001)))
			break
		r.append(q[i + 1])
		left -= s
	return r


## Провод. g: какая его часть уже проложена.
func wire(l: Array, c := L, g := 1.0, th := 8.0) -> void:
	if g <= .001: return
	var q := _part(_pts(l), g)
	draw_polyline(q, INK, th + 6, true)
	draw_polyline(q, c, th, true)
	if c == E:
		for i in q.size() - 1: draw_dashed_line(q[i], q[i + 1], Color("#2fae66"), th, 14)


## Бегущие заряды вдоль провода.
func flow(l: Array, c := Y, speed := 90.0, gap := 36.0, a := 1.0, r := 5.5) -> void:
	if a <= .01: return
	var q := _pts(l)
	var x := fmod(t * speed, gap)
	if x < 0: x += gap
	for i in q.size() - 1:
		var s := q[i].distance_to(q[i + 1])
		while x < s:
			var v := q[i].lerp(q[i + 1], x / s)
			draw_circle(v, r + 2.5, Color(INK, a))
			draw_circle(v, r, Color(c, a))
			x += gap
		x -= s


func tx(s: String, x: float, y: float, fs := 26, c := W, a := 1.0) -> void:
	if a <= .01: return
	a = minf(a, 1)
	var ln := s.split("\n")
	for i in ln.size():
		var w := _f.get_string_size(ln[i], 0, -1, fs).x
		var q := Vector2(x - w / 2, y + fs * .35 + (i - (ln.size() - 1) / 2.0) * fs * 1.2)
		if c != INK: draw_string_outline(_f, q, ln[i], 0, -1, fs, 8, Color(INK, a))      # тёмный текст стоит на светлом, контур ему не нужен
		draw_string(_f, q, ln[i], 0, -1, fs, Color(c, c.a * a))


func box(x: float, y: float, w: float, h: float, s := "", c := B, a := 1.0, fs := 21, bg := NAVY) -> void:
	if a <= .01: return
	var z := minf(a, 1.12)
	var st := UI.style(Color(bg, minf(a, 1)), Color(c, minf(a, 1)), 4, 10, 0)
	st.shadow_color = Color(INK, .5 * minf(a, 1))
	st.shadow_size = 5
	draw_style_box(st, Rect2(x - w * z / 2, y - h * z / 2, w * z, h * z))
	if s: tx(s, x, y, fs, W, a)


func pic(n: String, x: float, y: float, s: float, a := 1.0, rot := 0.0) -> void:
	if a <= .01: return
	if not _tex.has(n): _tex[n] = Kit.pic(n)
	var im: Texture2D = _tex[n]
	var z := s / maxf(im.get_width(), im.get_height()) * minf(a, 1.12)
	_o(Vector2(x, y), rot)
	var v := im.get_size() * z
	draw_texture_rect(im, Rect2(-v / 2, v), false, Color(1, 1, 1, minf(a, 1)))
	_o()


func disc(x: float, y: float, r: float, c: Color, a := 1.0) -> void:
	draw_circle(Vector2(x, y), r + 4, Color(INK, a))
	draw_circle(Vector2(x, y), r, Color(c, a))


func ring(x: float, y: float, r: float, c := Y, a := 1.0, th := 5.0) -> void:
	draw_arc(Vector2(x, y), r, 0, TAU, 48, Color(INK, a), th + 5, true)
	draw_arc(Vector2(x, y), r, 0, TAU, 48, Color(c, a), th, true)


func arrow(x1: float, y1: float, x2: float, y2: float, c := O, g := 1.0, th := 8.0) -> void:
	if g <= .02: return
	var a := Vector2(x1, y1)
	var b := a.lerp(Vector2(x2, y2), g)
	var v := (b - a).normalized()
	var h := PackedVector2Array([b, b - v * 24 + v.orthogonal() * 14, b - v * 24 - v.orthogonal() * 14])
	draw_line(a, b - v * 16, INK, th + 7, true)
	draw_polyline(h + PackedVector2Array([b, h[1]]), INK, 8, true)
	draw_line(a, b - v * 16, c, th, true)
	draw_colored_polygon(h, c)


## Искра дрожит сама, a: видимость.
func bolt(x1: float, y1: float, x2: float, y2: float, a := 1.0, c := Y) -> void:
	if a <= .05: return
	var q := PackedVector2Array()
	var s := int(t * 16)
	for i in 8:
		var v := Vector2(x1, y1).lerp(Vector2(x2, y2), i / 7.0)
		if i > 0 and i < 7: v += Vector2(sin(s * 7.3 + i * 91), cos(s * 5.1 + i * 57)) * 17
		q.append(v)
	draw_polyline(q, Color(B, a * .5), 17, true)
	draw_polyline(q, Color(c, a), 6, true)
	draw_polyline(q, Color(1, 1, 1, a), 2.5, true)


func boom(x: float, y: float, r: float, a := 1.0) -> void:
	if a <= .02: return
	for q in [[1.0, R], [.72, O], [.42, Y]]:
		var v := PackedVector2Array()
		for i in 20: v.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 20 + t) * r * q[0] * minf(a, 1) * (1.0 if i % 2 else .58))
		draw_colored_polygon(v, q[1])


func flame(x: float, y: float, s: float, a := 1.0) -> void:
	if a <= .02: return
	for q in [[1.0, R], [.7, O], [.4, Y]]:
		var h: float = s * q[0] * minf(a, 1)
		var v := PackedVector2Array()
		for i in 13:
			var k := i / 12.0
			var e := (1 - absf(k * 2 - 1))
			v.append(Vector2(x + (k - .5) * h * .9 + sin(t * 11 + i) * h * .05 * e, y - h * e * (1.15 + .22 * sin(t * 13 + i * 2.1))))
		v.append(Vector2(x, y + h * .12))
		draw_colored_polygon(v, q[1])


func smoke(x: float, y: float, a := 1.0, s := 1.0) -> void:
	for i in 6:
		var k := fmod(t * .45 + i / 6.0, 1)
		draw_circle(Vector2(x + sin(k * 7 + i) * 14 * s, y - k * 110 * s), (8 + k * 20) * s, Color(.62, .66, .74, (1 - k) * .55 * a))


func bulb(x: float, y: float, on: float, r := 32.0) -> void:
	if on > .02:
		for i in 4: draw_circle(Vector2(x, y), r * (1.3 + i * .45), Color(1, .82, .3, .11 * on))
	draw_style_box(UI.style(Color("#8a94ad"), INK, 4, 4, 0), Rect2(x - r * .42, y + r * .7, r * .84, r * .75))
	disc(x, y, r, Color("#34466f").lerp(Color("#ffe27a"), on))
	draw_polyline(PackedVector2Array([Vector2(x - r * .4, y + r * .3), Vector2(x - r * .2, y - r * .25), Vector2(x, y + r * .1), Vector2(x + r * .2, y - r * .25), Vector2(x + r * .4, y + r * .3)]), Color("#fff4cf") if on > .3 else M, 3, true)


## Рубильник на схеме: клеммы в x-42 и x+42. open: 1 разомкнут.
func key(x: float, y: float, open: float) -> void:
	var a := Vector2(x - 42, y)
	var b := a + Vector2(84, 0).rotated(-open * .6)
	draw_line(a, b, INK, 16, true)
	draw_line(a, b, O, 9, true)
	disc(a.x, a.y, 8, W)
	disc(x + 42, y, 8, W)


func tick(x: float, y: float, a := 1.0, s := 1.0) -> void:
	if a <= .02: return
	var q := PackedVector2Array([Vector2(x - 20 * s * a, y), Vector2(x - 5 * s * a, y + 16 * s * a), Vector2(x + 24 * s * a, y - 20 * s * a)])
	draw_polyline(q, INK, 17, true)
	draw_polyline(q, G, 10, true)


func cross(x: float, y: float, a := 1.0, s := 1.0) -> void:
	if a <= .02: return
	var v := Vector2(19, 19) * s * a
	for c in [[INK, 17], [R, 10]]:
		draw_line(Vector2(x, y) - v, Vector2(x, y) + v, c[0], c[1], true)
		draw_line(Vector2(x - v.x, y + v.y), Vector2(x + v.x, y - v.y), c[0], c[1], true)


func gauge(x: float, y: float, w: float, v: float, c: Color, s := "", h := 28.0) -> void:
	draw_style_box(UI.style(INK, M, 3, 8, 0), Rect2(x, y, w, h))
	if v > .02: draw_style_box(UI.style(c, c, 0, 5, 0), Rect2(x + 5, y + 5, (w - 10) * minf(v, 1), h - 10))
	if s: tx(s, x + w / 2, y - 18, 19)


func shown(x: float, y: float, s: String, c := G, w := 150.0) -> void:       # табло прибора
	draw_style_box(UI.style(Color("#0c1a14"), Color("#e8b62a"), 5, 10, 0), Rect2(x - w / 2, y - 32, w, 64))
	tx(s, x, y, 30, c)


## Человечек в каске: стоит в точке x, y. la и ra: руки, 0 вниз, 1.6 в сторону, 3 вверх. Возвращает кисти.
func man(x: float, y: float, c := B, la := .35, ra := .35, mood := 1, s := 1.0, helm := O, walk := 0.0) -> Array:
	var o := Vector2(x, y)
	var hip := o + Vector2(0, -62) * s
	var neck := o + Vector2(0, -122) * s
	var st := sin(t * 8) * walk
	for q in [[INK, 20], [Color("#2a3657"), 13]]:
		draw_line(hip, o + Vector2(-15 + st * 16, 0) * s, q[0], q[1] * s, true)
		draw_line(hip, o + Vector2(15 - st * 16, 0) * s, q[0], q[1] * s, true)
	var lh := neck + Vector2(-20, 8) * s + Vector2(0, 58).rotated(la) * s
	var rh := neck + Vector2(20, 8) * s + Vector2(0, 58).rotated(-ra) * s
	for q in [[INK, 18], [c.darkened(.15), 11]]:
		draw_line(neck + Vector2(-17, 8) * s, lh, q[0], q[1] * s, true)
		draw_line(neck + Vector2(17, 8) * s, rh, q[0], q[1] * s, true)
	draw_style_box(UI.style(c, INK, int(4 * s), int(11 * s), 0), Rect2(o + Vector2(-25, -128) * s, Vector2(50, 74) * s))
	for h in [lh, rh]: disc(h.x, h.y, 7 * s, SKIN)
	var hd := o + Vector2(0, -154) * s
	disc(hd.x, hd.y, 25 * s, SKIN)
	for e in [-1, 1]: draw_circle(hd + Vector2(9 * e, -1) * s, 3.4 * s, INK)
	if mood > 0: draw_arc(hd + Vector2(0, 5) * s, 9 * s, .3, PI - .3, 10, INK, 3 * s, true)
	elif mood < 0: draw_arc(hd + Vector2(0, 17) * s, 8 * s, PI + .3, TAU - .3, 10, INK, 3 * s, true)
	else: draw_line(hd + Vector2(-7, 11) * s, hd + Vector2(7, 11) * s, INK, 3 * s, true)
	if helm.a > 0:
		draw_arc(hd + Vector2(0, -7) * s, 23 * s, PI, TAU, 18, INK, 17 * s)
		draw_circle(hd + Vector2(0, -13) * s, 18 * s, helm)
		draw_arc(hd + Vector2(0, -7) * s, 20 * s, PI, TAU, 18, helm, 12 * s)
		draw_line(hd + Vector2(-31, -7) * s, hd + Vector2(31, -7) * s, INK, 8 * s, true)
	return [lh, rh]


func skull(x: float, y: float, a := 1.0) -> void:
	if a <= .02: return
	var s := minf(a, 1.1)
	disc(x, y, 30 * s, W)
	draw_style_box(UI.style(W, INK, 3, 5, 0), Rect2(x - 15 * s, y + 18 * s, 30 * s, 20 * s))
	for e in [-1, 1]: draw_circle(Vector2(x + 11 * e * s, y - 2 * s), 8 * s, INK)
	for e in [-5, 5]: draw_line(Vector2(x + e * s, y + 22 * s), Vector2(x + e * s, y + 36 * s), INK, 3)


## Камера в точке, смотрит под углом ang. fov: раствор в радианах.
func cam(x: float, y: float, ang: float, fov: float, ln: float, c := Y, a := .28) -> void:
	var o := Vector2(x, y)
	var v := PackedVector2Array([o])
	for i in 13: v.append(o + Vector2.from_angle(ang - fov / 2 + fov * i / 12) * ln)
	draw_colored_polygon(v, Color(c, a))
	draw_polyline(v + PackedVector2Array([o]), Color(c, .8), 2.5, true)
	_o(o, ang)
	draw_style_box(UI.style(W, INK, 4, 6, 0), Rect2(-26, -13, 44, 26))
	draw_style_box(UI.style(Color("#2a3657"), INK, 3, 4, 0), Rect2(16, -9, 13, 18))
	_o()


## Дверь в проёме: x слева, y низ. open 0..1 сужает створку.
func door(x: float, y: float, open: float, c := Color("#7a5a38"), w := 110.0, h := 210.0) -> void:
	draw_rect(Rect2(x - 8, y - h - 8, w + 16, h + 8), INK)
	draw_rect(Rect2(x, y - h, w, h), Color("#ffdf9a") if open > .03 else c)
	var ww := w * (1 - open * .78)
	draw_colored_polygon(PackedVector2Array([Vector2(x, y - h), Vector2(x + ww, y - h + open * 20), Vector2(x + ww, y - open * 6), Vector2(x, y)]), c)
	draw_line(Vector2(x + ww, y - h + open * 20), Vector2(x + ww, y - open * 6), INK, 4)
	draw_circle(Vector2(x + ww - 14, y - h * .46), 6, Y)


func rect(x: float, y: float, w: float, h: float, c: Color, border := INK) -> void:
	draw_style_box(UI.style(c, border, 4, 6, 0), Rect2(x, y, w, h))


func pc(x: float, y: float, s := "", c := B, a := 1.0) -> void:
	if a <= .02: return
	rect(x - 44, y - 34, 88, 60, Color("#101c3c"), W)
	rect(x - 36, y - 26, 72, 44, Color(c, .8))
	rect(x - 12, y + 26, 24, 14, M)
	rect(x - 30, y + 38, 60, 8, M)
	if s: tx(s, x, y + 64, 18, W, a)


func mobo(x: float, y: float, s: float, a := 1.0) -> void:        # материнская плата
	if a <= .02: return
	var k := s / 200.0 * minf(a, 1.1)
	rect(x - 90 * k, y - 100 * k, 180 * k, 200 * k, Color("#1f6a48"), INK)
	rect(x - 50 * k, y - 75 * k, 70 * k, 70 * k, Color("#c9cfdb"))
	for i in 4: rect(x + (32 + i * 13) * k, y - 80 * k, 9 * k, 84 * k, [B, Color("#2a3657")][i % 2])
	for i in 3: rect(x - 75 * k, y + (18 + i * 25) * k, 120 * k, 12 * k, Color("#2a3657"))
	for i in 4: draw_circle(Vector2(x + 65 * k, y + (22 + i * 18) * k), 6 * k, Y)


func block(x: float, y: float, s: float, a := 1.0) -> void:       # блок питания компьютера
	if a <= .02: return
	var k := s / 200.0 * minf(a, 1.1)
	for i in 3: wire([x + 70 * k, y + (20 + i * 14) * k, x + 115 * k, y + (20 + i * 22) * k], [Y, R, INK][i], 1, 6 * k)
	rect(x - 90 * k, y - 65 * k, 170 * k, 130 * k, Color("#4a556e"), INK)
	disc(x - 15 * k, y, 48 * k, Color("#2a3657"))
	for i in 5: draw_line(Vector2(x - 15 * k, y), Vector2(x - 15 * k, y) + Vector2.from_angle(t * 5 + i * TAU / 5) * 42 * k, M, 9 * k, true)


func card(x: float, y: float, s: float, n: String, a := 1.0) -> void:      # карта доступа с нужным номером
	pic("s_card", x, y, s, a)
	if a < .95: return
	draw_rect(Rect2(x - s * .06, y + s * .06, s * .48, s * .15), Color("#eef1f8"))
	tx(n, x + s * .19, y + s * .135, int(s * .13), INK)


func cable(x1: float, y: float, x2: float, cores: Array, open := 90.0) -> void:       # кабель с разделанным концом справа
	for i in cores.size(): wire([x2 - open - 20, y + (i - (cores.size() - 1) / 2.0) * 10, x2 - open * .6, y + (i - (cores.size() - 1) / 2.0) * 26, x2, y + (i - (cores.size() - 1) / 2.0) * 26], cores[i], 1, 11)
	draw_style_box(UI.style(Color("#dfe4ee"), INK, 4, 9, 0), Rect2(x1, y - 14 - cores.size() * 5, x2 - x1 - open, 28 + cores.size() * 10))


func rows(l: Array, x: float, y: float, step := 58.0, from := .08, to := .75, fs := 25, c := B, wide := 520.0) -> void:        # пункты выезжают по очереди
	for i in l.size():
		var a := pop(lerpf(from, to, float(i) / maxf(l.size() - 1, 1)))
		if a <= 0: continue
		var xx := x + (1 - minf(a, 1)) * 60
		disc(xx, y + i * step, 19, c, minf(a, 1))
		tx(str(i + 1), xx, y + i * step, 22, W, a)
		draw_string_outline(_f, Vector2(xx + 34, y + i * step + fs * .35), l[i], 0, wide, fs, 8, Color(INK, minf(a, 1)))
		draw_string(_f, Vector2(xx + 34, y + i * step + fs * .35), l[i], 0, wide, fs, Color(W, minf(a, 1)))
