class_name Main
extends Node
## Сцена игры: меняет локации, держит экраны поверх 3D, переводит клавиши в действия.

const LEVELS := {"dorm": "Общага, комната 13", "kitchen": "Кухня общаги", "street": "Улица", "corridor": "Колледж, коридор", "class101": "Аудитория 101", "lab": "Подвал, лаборатория",
	"hall": "Колледж, вход", "shop": "Магазин «220 с апой»", "client": "У клиента"}
var level: Level
var hud: Hud
var layer: CanvasLayer       # HUD
var over: CanvasLayer        # экраны: диалоги, магазин, меню
var fade: ColorRect
var post: ShaderMaterial
var stack: Array[Screen] = []
var focus_ui: FocusUI
var target := {}             # что под прицелом
var busy := false            # идёт смена локации
var _zap := 0.0
var _rush := 0.0
var _pace_t := 0.0           # окно замера скорости: время и кадры
var _pace_n := 0
var _warned := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var pl := CanvasLayer.new()
	pl.layer = 1
	add_child(pl)
	var pr := ColorRect.new()
	pr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = load("res://view/shaders/post.gdshader")
	pr.material = post
	pl.add_child(pr)
	layer = CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	over = CanvasLayer.new()
	over.layer = 3
	add_child(over)
	var fl := CanvasLayer.new()
	fl.layer = 4
	add_child(fl)
	fade = ColorRect.new()
	fade.color = Color(UI.INK, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade)
	hud = Hud.new()
	hud.game_main = self
	layer.add_child(hud)
	layer.visible = false
	Settings.load_all()
	get_tree().auto_accept_quit = false
	menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: quit()


func quit() -> void:
	leave_level()
	Game.save()
	get_tree().quit()


func menu() -> void:
	leave_level()
	Game.save()
	Game.player_id = 0
	close_all()
	layer.visible = false
	open(MenuUI.new())


## Продолжить с того места, где остановился.
func play() -> void:
	close_all()
	if Game.status != "active":
		open(FinalUI.new())
		return
	var l := Game.last_level if Game.last_level != "client" else "street"
	go(l, "", {}, true)


# --- Локации ---

func leave_level() -> void:
	if not level: return
	if level.work and level.work.focus_host != "": level.work.unfocus()
	level.leaving()
	hud.set_work(null)
	level.queue_free()
	remove_child(level)
	level = null
	Sfx.stop_loops()


func go(to: String, from := "", args := {}, instant := false) -> void:
	if busy: return
	busy = true
	get_tree().paused = false
	if not instant:
		Sfx.play("door")
		var t := create_tween()
		t.tween_property(fade, "color:a", 1.0, .22)
		await t.finished
	leave_level()
	Game.last_level = to
	level = load("res://levels/%s.gd" % to).new()
	add_child(level)
	level.process_mode = PROCESS_MODE_PAUSABLE
	level.create(to, args)
	var p := Player.new()
	level.add_child(p)
	level.player = p
	var e: Array = level.entries.get(from, level.entries.get("", [level.size / 2, 0.0]))
	p.position = Vector3(e[0].x, 0, e[0].y)
	p.face(e[1])
	p.floor_snd = "snowstep" if level.snow_floor else "step"
	for q in level.find_children("*", "Mirror", true, false):
		q.player = p
		if q.vp and not p.twin: p.reflect()
	level.populate()
	layer.visible = true
	attach_work()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.save()
	busy = false
	var t2 := create_tween()
	t2.tween_property(fade, "color:a", 0.0, .3).from(1.0)
	level.arrived()


## Рабочая стена готова к работе: показываем инструменты и цели.
func attach_work() -> void:
	var w := level.work
	if not w or not level.work_open: return
	hud.set_work(w)
	if Game.flags.get("show", "") == w.key:
		if Game.helped(w.key) or not w.key.begins_with("lab:"): w.show_me()
		else: Game.flags.erase("show")        # показ из версии 1.4, когда он был бесплатным: штраф без спроса не берём
	if not w.focused.is_connected(_on_focus): w.focused.connect(_on_focus)


func _on_focus(host: String) -> void:
	if focus_ui:
		focus_ui.queue_free()
		focus_ui = null
	hud.goals.visible = host == "" and level.work != null
	hud.bar.visible = host == ""
	hud.help.visible = host == ""
	if host:
		focus_ui = FocusUI.new()
		over.add_child(focus_ui)
		focus_ui.open(level.work)


# --- Экраны ---

func open(s: Screen, pause := true) -> Screen:
	stack.append(s)
	s.main = self
	over.add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.build()
	if level:
		if pause: get_tree().paused = true
		if level.player: level.player.frozen = true
	hud.ask("")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return s


func close(s: Screen) -> void:
	if not s in stack: return
	stack.erase(s)
	s.closed.emit()
	s.queue_free()
	if stack: return
	get_tree().paused = false
	if level and level.player:
		var f := level.work != null and level.work.focus_host != ""
		level.player.frozen = f
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if f else Input.MOUSE_MODE_CAPTURED


func close_all() -> void:
	for s in stack.duplicate(): close(s)


func card(title: String, text: String, buttons := [["Дальше", null]], pic := "") -> Screen:
	var c := CardUI.new()
	c.title = title
	c.text = text
	c.buttons = buttons
	c.pic = pic
	return open(c)


## Разговор: строки по очереди, потом варианты [[текст, действие]].
func talk(who: String, lines: Array, opts := []) -> TalkUI:
	var d := TalkUI.new()
	d.who = who
	d.lines = lines
	d.opts = opts
	open(d, false)
	return d


func npc_of(who: String) -> Npc:
	if level:
		for n in level.npcs:
			if n.who == who: return n
	return null


# --- Удар и больница ---

func zap() -> void:
	_zap = 1.0


func hospital(why: String) -> void:
	await get_tree().create_timer(.9).timeout
	if level and level.work and level.work.focus_host: level.work.unfocus()
	Game.award("hospital")
	Game.money -= 1000
	Game.add_minutes(180)
	var order := ""
	if level and level.id == "client":
		Game.rep = maxf(Game.rep - 5, 0)
		order = "\nКлиент видел всё. Репутация -5."
	var w := level.work
	level.work = null            # недоделанная стена не сохраняется: начнёшь заново
	if w: Game.sites.erase(w.key)
	if w and Game.helped(w.key): Game.forget_help()
	if w: hud.set_work(null)
	close_all()
	card("Больница", "%s.\n\nВторой удар за одну работу. Врач сказал «повезло», санитар сказал «опять из колледжа».\n\nПорядок спасает: выключил, повесил плакат, проверил указателем. Всё остальное потом.\n\nПотеряно: 1000 тг и три часа. Работу придётся начать заново.%s" % [why, order], [["Выписаться", func(): go("dorm")]], "stop")


# --- Каждый кадр ---

func _process(dt: float) -> void:
	_zap = maxf(_zap - dt * 1.3, 0)
	post.set_shader_parameter("zap", _zap)
	var pl: Player = level.player if level else null
	var blur := pl != null and Settings.blur and not Settings.low and not stack and not pl.frozen
	_rush = lerpf(_rush, .05 if blur and pl.running and pl.velocity.length() > 3 else 0.0, minf(dt * 5, 1))
	post.set_shader_parameter("rush", _rush if _rush > .002 else 0.0)
	post.set_shader_parameter("pan", Vector2(pl.pan.x, -pl.pan.y) * Vector2(.56, 1) if blur else Vector2.ZERO)
	if not level or not level.player: return
	if OS.has_feature("template"): _pace(dt)
	post.set_shader_parameter("dust", level.work.dust if level.work else 0.0)
	if busy or stack or level.player.frozen:
		hud.ask("")
		target = {}
		return
	target = _find()
	var w := level.work if level.work_open else null
	var tip := w.tip if w and w.aim != Vector2.INF else ""
	if target and (target.has("npc") or tip == ""): hud.ask("E  " + target.text)
	else: hud.ask(tip)


## Следит за скоростью: две секунды ниже 42 кадров, и картинка упрощается на ступень. Назад сама не возвращается, чтобы не мигала.
func _pace(dt: float) -> void:
	if busy or stack or dt > .25 or not Settings.auto or Settings.q == 0 or not DisplayServer.window_is_focused():
		_pace_t = -2.0                     # после загрузки и меню две секунды не считаем
		_pace_n = 0
		return
	_pace_t += dt
	if _pace_t < 0: return
	_pace_n += 1
	if _pace_t < 2.0: return
	var fps := _pace_n / _pace_t
	_pace_t = -.5
	_pace_n = 0
	if fps >= 42: return
	if Settings.step < 4:
		Settings.step += 1
		Settings.quality()
		Settings.effects(level.env)
		Settings.save_all()
	elif not _warned:
		_warned = true
		Game.toast.emit("Видеокарте тяжело. Esc, настройки, графика «Простая»", "")


## Ближайший к центру взгляда предмет или человек.
func _find() -> Dictionary:
	var cam := level.player.cam
	var from := cam.global_position
	var fwd := -cam.global_basis.z
	var best := {}
	var top := .82
	for u in level.uses:
		var to: Vector3 = u.pos - from
		if Vector2(to.x, to.z).length() > u.r: continue
		var k := fwd.dot(to.normalized()) + (.1 if to.length() < 1.0 else 0.0)
		if k > top:
			top = k
			best = {"text": u.text.call() if u.text is Callable else u.text, "act": u.act}
	for n in level.npcs:
		var to := n.global_position + Vector3(0, 1.4, 0) - from
		if to.length() > 2.6: continue
		var k := fwd.dot(to.normalized()) + .02
		if k > top:
			top = k
			var who := n
			best = {"text": Game.who_name(n.who), "npc": n, "act": func(): People.talk(self, who)}
	return best


func _unhandled_input(e: InputEvent) -> void:
	if busy or not level or not level.player: return
	if e is InputEventMouseButton and e.pressed and not stack and level.work and level.work_open and not level.player.frozen:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: level.work.scroll(-1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: level.work.scroll(1)
	if not e is InputEventKey or not e.pressed or e.echo: return
	var k: int = e.physical_keycode
	if stack:
		var s: Screen = stack.back()
		if k == KEY_ESCAPE or (s.key != 0 and k == s.key):
			if s.can_close: close(s)
			get_viewport().set_input_as_handled()
		return
	if level.work and level.work.focus_host != "": return
	var w := level.work if level.work_open else null
	match k:
		KEY_ESCAPE: open(PauseUI.new())
		KEY_L: open(PhoneUI.new())
		KEY_J: open(JournalUI.new())
		KEY_F1: open(CheatUI.new())
		KEY_K:
			var u := CardPickUI.new()
			u.ids = Game.cards()
			u.title = "Какую карту держать в руке?"
			u.note = "Сейчас в руке: «%s». Считыватель покажет её." % Cards.LIST[Game.flags.get("card", "stud")].n
			u.key = KEY_K
			u.pick = func(id): Game.flags["card"] = id
			open(u)
		KEY_H:
			var m := ManualUI.new()
			m.start = w.job.get("manual", "") if w else ""
			open(m)
		KEY_E:
			if target and (target.has("npc") or not w or w.aim == Vector2.INF or w.hover == ""): target.act.call()
			elif w and w.aim != Vector2.INF:
				var h := w.device_at(w.aim)
				if h: w.focus(h)
		_:
			if w: _work_key(w, k)


func _work_key(w: WorkSite, k: int) -> void:
	match k:
		KEY_TAB: open(TaskUI.new())
		KEY_T:
			if w.demo: w.demo.again()
		KEY_Y:
			if w.demo: w.demo.stop()
		KEY_G:
			if not w.free and not Game.has_tool("p_gog"):
				Game.toast.emit("Очков нет. Купи или возьми сумку у Амперыча", "bad")
				return
			w.gear = not w.gear
			Sfx.play("click")
		KEY_V:
			if not w.free and not Game.has_tool("t_vac"):
				Game.toast.emit("Пылесоса нет. В магазине есть", "bad")
				return
			w.vac = not w.vac
			Sfx.play("click")
		KEY_M when w.tool == "chalk":
			w.chalk.mode = 1 - w.chalk.mode
			Sfx.play("click")
		KEY_M:
			if w.job.get("surface", false):
				Game.toast.emit("Тут кабель идёт поверх стены. Штроба не нужна", "")
				return
			w.duct = not w.duct
			Sfx.play("click")
		KEY_X:
			if w.hover: w.remove(w.hover)
			elif w.hover_cab: w.pull(w.hover_cab)
		KEY_R:
			if w.hover_cab: w.replace(w.hover_cab)
		KEY_0: w.pick(WorkSite.TOOLS[9][0])
		KEY_MINUS, KEY_KP_SUBTRACT: w.pick("chalk")
		_:
			if k >= KEY_1 and k <= KEY_9: w.pick(WorkSite.TOOLS[k - KEY_1][0])
