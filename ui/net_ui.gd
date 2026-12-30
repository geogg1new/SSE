class_name NetUI
extends Screen
## Настройки сети на компьютере: адрес, маска, шлюз руками и ping. Считает core/net.gd.

var work: WorkSite
var id := ""
var fields := {}
var map: Map
var say_l: Label
var tries := 0


func build() -> void:
	var d: Dictionary = work.site.devs[id]
	var v := frame("Компьютер: настройки сети", Vector2(900, 600))
	map = Map.new()
	map.custom_minimum_size = Vector2(840, 170)
	v.add_child(map)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for f in [["ip", "IP-адрес"], ["mask", "Маска"], ["gw", "Основной шлюз"]]:
		var l := UI.label(f[1], 19)
		l.custom_minimum_size.x = 230
		g.add_child(l)
		var e := LineEdit.new()
		e.text = d.st.get(f[0], "")
		e.placeholder_text = "не задано"
		e.max_length = 15
		e.custom_minimum_size = Vector2(340, 42)
		e.add_theme_font_size_override("font_size", 20)
		e.text_changed.connect(func(t): d.st[f[0]] = t.strip_edges())
		g.add_child(e)
		fields[f[0]] = e
	say_l = txt(v, "Пока тишина. Ping покажет, где разговор обрывается.", 19, UI.MUTED)
	say_l.size_flags_vertical = SIZE_EXPAND_FILL
	var h := row(v)
	btn(h, "Ping роутер", func(): ping("router"), false, 19)
	btn(h, "Ping интернет", func(): ping("net"), true, 19)


func ping(to: String) -> void:
	if map.busy: return
	work.site.solve()
	var r := Net.ping(work.site, id, to)
	say_l.text = "Пакет пошёл..."
	say_l.add_theme_color_override("font_color", UI.MUTED)
	await map.fly(r.hops, r.ok)
	if not is_inside_tree(): return
	Sfx.play("good" if r.ok else "bad", -4)
	say_l.text = ("Ответ от роутера: 1 мс. Дома снова разговаривают." if to == "router" else "Ответ из интернета: 14 мс. Первым делом все ищут котов. Вторым ищут работу.") if r.ok else r.why
	say_l.add_theme_color_override("font_color", UI.GOOD if r.ok else UI.BAD)
	work.after_change()


## Путь пакета: компьютер, роутер, терминал, интернет.
class Map extends Control:
	const N := [["n_pc", "компьютер"], ["n_router", "роутер"], ["n_ont", "терминал"], ["n_cloud", "интернет"]]
	var at := 0.0
	var fall := 0.0
	var busy := false
	var pics := N.map(func(n): return Kit.pic(n[0]))      # держим картинки: без ссылки они выгрузятся сразу после рисования

	func _x(i: float) -> float:
		return 90 + i * (size.x - 180) / 3

	func fly(hops: int, ok: bool) -> void:
		busy = true
		at = 0
		fall = 0
		var to := float(hops) if ok or hops > 0 else .45
		var t := create_tween()
		t.tween_method(func(x): at = x; queue_redraw(), 0.0, to, maxf(.3, to * .32))
		if not ok: t.tween_method(func(x): fall = x; queue_redraw(), 0.0, 1.0, .35)
		await t.finished
		busy = false
		queue_redraw()

	func _draw() -> void:
		draw_style_box(UI.style(UI.INK, UI.LINE, 2, 8, 0), Rect2(Vector2.ZERO, size))
		draw_line(Vector2(_x(0), 70), Vector2(_x(3), 70), Color("#2b4778"), 6)
		var f := UI.heading_font(700)
		for i in 4:
			var t: Texture2D = pics[i]
			var k := minf(110.0 / t.get_width(), 84.0 / t.get_height())
			var s := t.get_size() * k
			draw_texture_rect(t, Rect2(Vector2(_x(i), 70) - s / 2, s), false)
			var w := f.get_string_size(N[i][1], 0, -1, 17).x
			draw_string(f, Vector2(_x(i) - w / 2, 148), N[i][1], 0, -1, 17, UI.MUTED)
		if busy:
			var p := Vector2(_x(at), 70 + fall * 60)
			draw_set_transform(p, fall * 2.0)
			draw_rect(Rect2(-19, -13, 38, 26), UI.INK)
			draw_rect(Rect2(-16, -10, 32, 20), Color("#fff3b0"))
			draw_polyline(PackedVector2Array([Vector2(-16, -10), Vector2(0, 3), Vector2(16, -10)]), UI.INK, 2.5, true)
