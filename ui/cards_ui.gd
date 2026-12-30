class_name CardsUI
extends Screen
## Вечер на кухне: «двадцать одно» с Димой. Играют на мытьё посуды.

var deck := []
var me := []
var di := []
var over := false
var body: VBoxContainer


func build() -> void:
	body = frame("Двадцать одно. Проигравший моет посуду", Vector2(820, 520))
	_new()


func _new() -> void:
	deck.clear()
	for s in ["♠", "♥", "♦", "♣"]:
		for c in [["6", 6], ["7", 7], ["8", 8], ["9", 9], ["10", 10], ["В", 2], ["Д", 3], ["К", 4], ["Т", 11]]: deck.append([c[0] + s, c[1]])
	deck.shuffle()
	me = [deck.pop_back(), deck.pop_back()]
	di = [deck.pop_back(), deck.pop_back()]
	over = false
	_show("Дима держит карты вверх ногами. Это тактика.")


static func sum(h: Array) -> int:
	var s := 0
	for c in h: s += c[1]
	return s


func _hand(t: String, h: Array, hide: bool) -> void:
	txt(body, t, 19, UI.MUTED)
	var r := row(body, 8)
	for i in h.size():
		var p := UI.panel(Color("#f5f2e6") if not (hide and i > 0) else UI.BLUE, UI.INK, 10)
		p.custom_minimum_size = Vector2(72, 98)
		r.add_child(p)
		var red: bool = h[i][0].ends_with("♥") or h[i][0].ends_with("♦")
		p.add_child(UI.centered(UI.label(h[i][0] if not (hide and i > 0) else "SSE", 26, UI.BAD.darkened(.2) if red else UI.INK, true)))


func _show(say: String) -> void:
	var head := body.get_child(0)
	for c in body.get_children():
		if c != head:
			body.remove_child(c)
			c.queue_free()
	_hand("Дима" + (": %d" % sum(di) if over else ""), di, not over)
	_hand("Ты: %d" % sum(me), me, false)
	txt(body, say, 20)
	var r := row(body)
	if over:
		btn(r, "Ещё раз", _new, true)
		btn(r, "Хватит", close)
	else:
		btn(r, "Ещё карту", func():
			me.append(deck.pop_back())
			Sfx.play("paper")
			if sum(me) > 21: _end()
			else: _show("Дима считает на пальцах. Пальцев не хватает."), true)
		btn(r, "Хватит, вскрываемся", func():
			while sum(di) < 17: di.append(deck.pop_back())
			_end())


func _end() -> void:
	over = true
	Game.add_minutes(10)
	var a := sum(me)
	var b := sum(di)
	var win := a <= 21 and (b > 21 or a > b)
	var n := main.npc_of("di")
	if n:
		n.brain.needs.fun = 1.0
		n.brain.like(1)
	Sfx.play("good" if win else "bad")
	_show("Твоя взяла! Дима пошёл мыть посуду. Слышно, как она заканчивается." if win else ("Ничья. Посуда моется сама. В теории." if a == b and a <= 21 else "Проиграл. Губка справа, философия слева."))
