extends "res://tests/play.gd"
## Снимки экранов. Пока ждём, отрисовка выключена (render_loop_enabled = false), иначе на программной
## графике это минуты. Работает только вместе с --fixed-fps 60; если в игре появятся частицы на GPU, выключатель убрать.

func snap(n: String, frames := 30) -> void:
	RenderingServer.render_loop_enabled = false
	await wait(frames)
	RenderingServer.render_loop_enabled = true
	await wait(4)
	get_viewport().get_texture().get_image().save_jpg("/tmp/shots/%s.jpg" % n, .9)


func view(p: Vector2, yaw: float, pitch := 0.0) -> void:
	m.level.player.position = Vector3(p.x, 0, p.y)
	m.level.player.yaw = yaw
	m.level.player.pitch = pitch


func _ready() -> void:
	for a in OS.get_cmdline_user_args(): part = a
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	DB.open("user://shots_%s.db" % part)
	DB.load_course(Game.days + Game.extra)
	m = load("res://scenes/main.tscn").instantiate()
	get_parent().add_child.call_deferred(m)
	await wait(4)
	if part == "a": await snap("menu")
	Game.new_game("Студент")
	m.play()
	await idle()
	match part:
		"w1":
			for k in ["control", "basics", "wires"]:
				var h := ManualUI.new()
				h.start = k
				m.open(h)
				await snap("w_" + k, 10)
				if k == "wires":
					(h.page.get_parent() as ScrollContainer).scroll_vertical = 620
					await snap("w_wires2", 6)
					h._notes(3)
					await snap("w_notes", 6)
				await clear()
			await place("class101", 4, 0, 600)
			var u := LessonUI.new()
			m.open(u)
			await snap("w_lesson", 100)
			u.ci = 2
			u._card()
			await snap("w_lesson2", 700)
			var f := FilmUI.new()
			f.day = 4
			m.open(f)
			f.seek(f.before(2) + 11)
			await snap("w_film", 40)
			await clear()
			m.open(SettingsUI.new())
			await snap("w_set", 20)
			await clear()
			await place("lab", 4, 1, 600)
			m.level.open_work()
			m.level.work.show_me()
			await snap("w_help", 20)
			m.open(TaskUI.new())
			await snap("w_task", 20)
		"w2":
			await place("lab", 4, 1, 600)
			Game.help("lab:4")
			m.level.open_work()
			await snap("w_demo1", 90)
			var w := m.level.work
			for n in 60:
				if w.demo.step().kind in ["wire"]: break
				_repeat(w, w.demo.step())
				w.after_change()
				w.demo._tick = 0
				if w.demo.step().kind in ["dev", "groove"] and n < 14: await snap("w_demo_%d" % n, 80)
				await wait(3)
			await snap("w_demo3", 80)
			w.demo.stop()
		"w3":
			await place("lab", 12, 1, 600)
			m.level.open_work()
			view(Vector2(4.9, 1.5), 0, .2)
			m.level.work.gear = true
			await snap("w_cord", 60)
			var o := Game.make_order("f_lamp1", "ermek")
			o.state = "accepted"
			for q in [["vvg15", 9], ["duct", 9]]: Game.give(q[0], q[1])
			Game.day = 14
			Game.stage = 9
			m.go("client", "", {"order": o}, true)
			await idle()
			await clear()
			m.level.open_work()
			var w := m.level.work
			var c: Dictionary = w.site.cabs.values().filter(func(x): return x.broken)[0]
			var p := w.site.wall.center(c.path[c.path.size() / 2])
			view(Vector2(w.position.x + p.x, 1.3), 0, atan2(p.y - 1.6, 1.3))
			await snap("w_broken", 60)
			w.focus(c.b)
			await snap("w_burnt", 60)
			w.press(w.feed().id)
			w.site.checked["x"] = true
			w.replace(c.id)
			await snap("w_swap", 60)
		"w4":
			await place("lab", 11, 1, 600)
			Game.flags["show"] = "lab:11"
			m.level.open_bench()
			await snap("w_bench", 60)
		"a":
			await snap("dorm")
			await place("class101", 9, 0, 600)
			view(Vector2(4.8, 5.6), 0)
			await snap("class101", 200)
			await place("corridor", 5, 1, 600)
			view(Vector2(1.6, 2.0), -PI / 2 - .1)
			await snap("corridor", 300)
		"g":
			view(Vector2(2.6, 2.4), PI, -.05)
			await snap("g_mirror", 30)
			view(Vector2(3.6, 3.2), .45, 0)
			await snap("g_dorm", 30)
			await place("street", 5, 9, 1100)
			view(Vector2(4.8, 7.0), 0, -.3)
			await snap("g_ice", 200)
			m.level.player.stamina = .6
			Input.action_press("ui_up")
			m.level.player.running = true
			m._rush = .05
			m.set_process(false)
			m.post.set_shader_parameter("rush", .05)
			m.hud._process(.01)
			await snap("g_run", 2)
			Input.action_release("ui_up")
			m.set_process(true)
			view(Vector2(12, 9), -.35, .25)
			await snap("g_sky", 30)
			await place("lab", 7, 1, 600)
			m.level.open_work()
			view(Vector2(4.4, 1.9), 0, -.15)
			var gw := m.level.work
			gw.gear = true
			gw.pick("t_chaser")
			gw._spark.emitting = true
			gw._spark.position = Vector3(1.5, 1.3, .03)
			gw.set_process(false)
			await snap("g_spark", 30)
		"low":
			Settings.choose(0)
			Settings.quality()
			await place("street", 5, 9, 1100)
			view(Vector2(4.8, 7.0), 0, -.3)
			await snap("low_street", 60)
			await place("dorm", 5, 9, 1100)
			view(Vector2(2.6, 2.4), PI, -.05)
			await snap("low_dorm", 30)
		"b":
			await place("street", 5, 9, 1100)
			view(Vector2(3, 6.5), -.95)
			await snap("street", 300)
			await place("kitchen", 5, 9, 1250)
			view(Vector2(1.5, 5.2), -.85)
			await snap("kitchen", 600)
			await place("shop", 5, 9, 1000)
			view(Vector2(3.0, 5.6), -.5)
			await snap("shop", 200)
		"c":
			await place("lab", 7, 1, 600)
			view(Vector2(5.2, 4.6), 0)
			await snap("lab", 300)
			m.level.open_work()
			view(Vector2(4.4, 1.9), 0, -.15)
			var w := m.level.work
			w.gear = true
			w.pick("t_grind")
			for x in range(30, 46):
				for y in range(52, 66):
					if x in [30, 45] or y in [52, 65]: w.site.wall.set_depth(Vector2i(x, y), WallGrid.NICHE)
			for x in range(32, 38):
				for y in range(54, 62): w.site.wall.set_depth(Vector2i(x, y), WallGrid.NICHE)
			for x in range(12, 30): w.site.wall.set_depth(Vector2i(x, 60), WallGrid.GROOVE)
			for y in range(12, 60): w.site.wall.set_depth(Vector2i(80, y), WallGrid.GROOVE)
			Robot.drill(w.site, Vector2(.9, .5))
			w.wall_view.refresh()
			await snap("chase", 30)
			m.level.autosolve()
			await idle()
			w = m.level.work
			w.focus(w.site.devs.keys().filter(func(k): return w.site.devs[k].t == "panel12")[0])
			await snap("panel", 60)
			var c := CrimpUI.new()
			m.focus_ui.add_child(c)
			m.focus_ui.crimp = c
			c.open(false)
			c.slots = [0, 1, 2, -1, -1, -1, -1, -1]
			await snap("crimp", 10)
			c.queue_free()
		"d":
			Game.rep = 60
			var o := Game.make_order("o_chand", "milana")
			o.state = "accepted"
			o.met = true
			m.go("client", "", {"order": o}, true)
			await idle()
			m.level.autosolve()
			await idle()
			view(Vector2(4.6, 4.9), .25)
			await snap("client_glam", 100)
			o = Game.make_order("o_socket", "nyura")
			o.state = "accepted"
			m.go("client", "", {"order": o}, true)
			await idle()
			await snap("client_village", 60)
			await clear()
			Game.money = 30000
			m.open(ShopUI.new())
			await snap("shop_ui", 10)
			await clear()
			var u := ManualUI.new()
			u.start = "panel"
			m.open(u)
			await snap("manual", 10)
			await clear()
			Game.day = 3
			Game.post_ad(1)
			Game.orders.append(Game.make_order("o_lamp" if Jobs.orders().has("o_lamp") else "o_net", "stas"))
			var p := PhoneUI.new()
			m.open(p)
			p.chat(Game.orders.back())
			await snap("phone", 10)
		"e":
			await place("lab", 14, 1, 600)
			m.level.open_work()
			m.level.autosolve()
			await idle()
			view(Vector2(5.3, 3.6), 0, -.05)
			await snap("skud", 60)
			var w := m.level.work
			w.focus("k")
			await snap("skud_focus", 60)
			w.unfocus()
			await place("class101", 1, 0, 600)
			var l := LessonUI.new()
			m.open(l)
			l.ci = 1
			l._card()
			await snap("lesson", 40)
			await clear()
			await place("lab", 5, 1, 600)
			for n in m.level.npcs:
				if n.who == "te":
					view(Vector2(n.position.x, n.position.z + 1.5), 0)
					People.talk(m, n)
			await snap("brief", 140)
		"gate":
			Game.day = 9
			Game.stage = 9
			Game.minute = 960
			m.go("corridor", "street", {}, true)
			await idle()
			view(Vector2(4.2, 2.8), 1.1, -.15)
			await snap("gt_box", 20)
			m.go("hall", "", {}, true)
			await idle()
			await clear()
			view(Vector2(4.6, 3.6), 0, -.12)
			await snap("gt_hall0", 20)
			m.level.autosolve()
			await idle()
			view(Vector2(3.6, 2.7), .1, -.2)
			await snap("gt_hall", 20)
			var w := m.level.work
			w.focus("z")
			await snap("gt_focus", 50)
			w.unfocus()
			await wait(3)
			w.focus("r")
			await wait(40)
			w.press("r")
			await snap("gt_cards", 10)
			await clear()
			w.unfocus()
			Game.flags["gate"] = true
			Game.flags["gate_new"] = true
			m.go("corridor", "hall", {}, true)
			await idle()
			await clear()
			view(Vector2(4.6, 2.2), 1.25, -.18)
			await snap("gt_pass1", 90)
			await snap("gt_pass2", 60)
			await snap("gt_pass3", 60)
			view(Vector2(.9, 1.3), -1.1, -.25)
			await snap("gt_out", 200)
			view(Vector2(16.6, 2.6), -.45, -.05)
			await snap("gt_srv0", 20)
			Game.flags["card"] = "guard"
			m.level._swipe_srv()
			await snap("gt_srv1", 90)
			view(Vector2(17.7, .3), 0, -.05)
			await snap("gt_srv2", 20)
		"os":
			await place("lab", 11, 1, 600)
			m.level.bench.build.solve()
			var u := OsUI.new()
			u.os = m.level.os
			m.open(u)
			var seen := {}
			for i in 90:
				var k := u.os.step + u.os.win
				if k == "disks": u.os.sel = [0, 0]
				if not seen.has(k):
					seen[k] = 1
					u.show_page()
					await snap("os_" + k, 3)
				if u.os.done: break
				var n := u.os.next()
				u.os.act(n[0], n[1])
			await clear()
		"g":
			await place("lab", 11, 1, 600)
			view(Vector2(7.9, 2.35), -PI / 2, -.35)
			await snap("bench_room", 40)
			m.level.open_bench()
			await snap("bench", 40)
			var b: PcBuild = m.level.bench.build
			for x in [["", "plug"], ["strap", ""]]: b.act(x[0], x[1])
			b.cpu_rot = 0
			for x in [["cpu", "cpu"], ["paste", "cpu"], ["ram1", "ram0"], ["ram2", "ram2"], ["ssd", "ssd"], ["power", "bpower"], ["hdd1", "hdd0"]]: b.act(x[0], x[1])
			m.level.bench.hand = "cooler"
			m.level.bench.sync()
			await snap("bench2", 30)
			m.level.bench.hand = ""
			b.solve()
			m.level.bench.sync()
			await snap("bench3", 30)
			await clear()
			m.level.open_bench()
			m.stack.back().os.step = "disk"
			m.stack.back().show_page()
			await snap("os", 10)
			await clear()
			var o := Game.make_order("f_net1", "stas")
			o.state = "accepted"
			o.met = true
			m.go("client", "", {"order": o}, true)
			await idle()
			m.level.work.focus("ro")
			await snap("router", 60)
			m.level.work.unfocus()
			m.level.work.focus("c")
			await wait(30)
			var n := NetUI.new()
			n.work = m.level.work
			n.id = "c"
			m.open(n)
			n.say_l.text = Net.ping(n.work.site, "c", "net").why
			await snap("net", 10)
			await clear()
			m.level.work.unfocus()
			o = Game.make_order("f_sock1", "nyura")
			Game.orders.append(o)
			var p := PhoneUI.new()
			m.open(p)
			p.chat(o)
			p._ask(o, Game.lox.clarify[1])
			await snap("diag", 10)
			o.diag = "bag"
			o.picked = ["c16"]
			p.chat(o)
			await snap("quote", 10)
			p.show_tab("bz")
			await snap("bazaar", 10)
			await clear()
			o = Game.make_order("o_pc", "ermek")
			o.met = true
			m.go("client", "work", {"order": o}, true)
			await idle()
			view(Vector2(4.2, 2.6), 0, -.25)
			await snap("client_pc", 40)
		"h":
			await place("lab", 1, 1, 600)
			m.level.open_work()
			var w := m.level.work
			w.focus("p")
			await snap("h_burnt", 60)
			w.unfocus()
			view(Vector2(4.2, 1.5), 0, -.05)
			await snap("h_wall", 40)
			w.focus("f")
			await snap("h_feed", 60)
			w.unfocus()
			await place("lab", 6, 1, 600)
			m.level.open_work()
			m.level.autosolve()
			await idle()
			w = m.level.work
			for q in ["j", "s"]:
				w.focus(q)
				await snap("h_" + q, 60)
				w.unfocus()
			await place("lab", 15, 1, 600)
			m.level.open_work()
			m.level.autosolve()
			await idle()
			w = m.level.work
			view(Vector2(4.9, 1.2), 0, -.35)
			await snap("h_low", 40)
			w.focus("s1")
			await snap("h_sock", 60)
			w.unfocus()
			w.focus("sw")
			await snap("h_sw", 60)
			w.unfocus()
			view(Vector2(7.3, 1.0), 0, .55)
			await snap("h_cam", 40)
			for t in ["t_det", "t_chaser", "t_crown", "t_hammer", "cable", "t_putty", "t_grind", "mount", "t_laser"]:
				view(Vector2(5.8, 1.6), 0, -.1)
				w.pick(t)
				await snap("tool_" + t, 20)
		"f":
			var i := 0
			for c in ["arnold", "timur", "valery", "vlad"]:
				var o := Game.make_order(["o_panel", "o_strip", "o_cam", "o_chand"][i] if Jobs.orders().has("o_strip") else "o_cam", c)
				i += 1
				o.state = "accepted"
				o.met = true
				m.go("client", "", {"order": o}, true)
				await idle()
				view(Vector2(1.6, 4.6), -.75)
				await snap("cl_" + c, 60)
	get_tree().quit()


func place(l: String, d: int, st: int, minute: int) -> void:
	Game.day = d
	Game.stage = st
	Game.minute = minute
	m.go(l, "", {}, true)
	await idle()
