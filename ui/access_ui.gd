class_name AccessUI
extends Screen
## Практика 13: права доступа. Правила даны словами, матрицу заполняет студент.

const WHO := ["Студент группы", "Преподаватель", "Уборщица Роза", "Охранник Ильич", "Петров (отчислен)", "Стажёр на неделю"]
const WHERE := ["Главный вход", "Аудитория 101", "Серверная", "Склад"]
const LV := ["нет", "в часы занятий", "всегда"]
const RULES := ["Студенты ходят в здание и аудиторию только в часы занятий.",
	"Преподаватель в здание и аудиторию может всегда. На склад только в часы занятий.",
	"Роза убирает здание, аудиторию и склад по ночам. В серверную тряпку не пускаем.",
	"Охрана при тревоге открывает любую дверь в любое время.",
	"Уволенным и отчисленным карту блокируют в тот же день.",
	"Стажёр неделю помогает в серверной. Днём, под присмотром. На склад ему не нужно."]
const OK := Cards.RIGHTS
var m := []
var grid: GridContainer
var tries := 0
var tell: Label              # что говорит препод, когда показывает


func build() -> void:
	for i in 6: m.append([0, 0, 0, 0] if i != 4 else [2, 2, 2, 2])
	var v := frame("База СКУД: права доступа", Vector2(1160, 660))
	var h := row(v, 20)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	var l := scroll(h, 10)
	l.get_parent().size_flags_stretch_ratio = .55
	txt(l, "Приказ по колледжу", 20, UI.WHITE, true)
	for r in RULES: txt(l, r, 16, UI.MUTED)
	grid = GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	h.add_child(grid)
	tell = txt(v, "", 18, Color("#ffd23a"))
	_fill()
	var rr := row(v)
	btn(rr, "Начать заново", func():
		Game.forget_help()
		close()
		main.open(AccessUI.new()), false, 17)
	btn(rr, "Покажи, я повторю (сразу -50%)", func():
		if Game.flags.get("show", "") == "lab:13": Game.flags.erase("show")
		else: Game.help("lab:13")
		_fill(), false, 17)
	btn(v, "Записать права в контроллер", _send, true, 20)


## Первая клетка, где права не по приказу. Препод показывает на неё, студент щёлкает.
func _next() -> Vector2i:
	if Game.flags.get("show", "") == "lab:13":
		for i in 6:
			for j in 4:
				if m[i][j] != OK[i][j]: return Vector2i(i, j)
	return Vector2i(-1, -1)


func _fill() -> void:
	wipe(grid)
	var nx := _next()
	tell.text = "" if Game.flags.get("show", "") != "lab:13" else ("Всё по приказу. Записывай в контроллер." if nx.x < 0 else "%s, %s: щёлкай, пока не станет «%s». %s" % [WHO[nx.x], WHERE[nx.y].to_lower(), LV[OK[nx.x][nx.y]], RULES[[0, 1, 2, 3, 4, 5][nx.x]]])
	txt(grid, "", 15)
	for w in WHERE: txt(grid, w, 16, UI.WHITE, true)
	for i in WHO.size():
		txt(grid, WHO[i], 16)
		for j in 4:
			var b := btn(grid, LV[m[i][j]], func():
				m[i][j] = (m[i][j] + 1) % 3
				Sfx.play("click")
				_fill(), false, 15)
			UI.paint(b, [Color("#4a2030"), Color("#5a4a18"), Color("#1f6a48")][m[i][j]], Color("#ffd23a") if nx == Vector2i(i, j) else UI.LINE)


func _send() -> void:
	var bad := []
	var danger := false
	for i in 6:
		for j in 4:
			if m[i][j] != OK[i][j]:
				bad.append("%s, %s" % [WHO[i], WHERE[j].to_lower()])
				if m[i][j] > OK[i][j]: danger = true
	tries += 1
	if bad and tries == 1:
		Game.toast.emit("Проверка: расхождений с приказом %d. Перечитай и отправь ещё раз" % bad.size(), "bad")
		return
	var score := clampf(100.0 - bad.size() * 7 - (8 if danger else 0) - (0 if tries == 1 else 5), 0, 100)
	close()
	main.level.graded(score, [{"t": "Права совпадают с приказом", "ok": bad.is_empty(), "why": "Расходится: " + "; ".join(bad.slice(0, 4))},
		{"t": "Лишнего доступа никому не дано", "ok": not danger, "why": "Кто-то зайдёт туда, куда нельзя"}], [])
