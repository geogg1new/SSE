class_name ShopUI
extends Screen
## Магазин: все позиции каталога по разделам, корзина, поиск, список для заказа.

var cat := ""
var cats: VBoxContainer
var list: VBoxContainer
var cart := {}
var cart_l: Label
var find: LineEdit
var k := 1.0                 # наценка доставки


func build() -> void:
	key = 0
	var v := frame("Магазин «220 с апой»", Vector2(1200, 680))
	var h := row(v, 14)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 230
	h.add_child(left)
	find = LineEdit.new()
	find.placeholder_text = "Найти"
	find.add_theme_font_size_override("font_size", 17)
	find.text_changed.connect(func(_t): _fill())
	left.add_child(find)
	cats = scroll(left, 4)
	list = scroll(h, 6)
	var b := row(v)
	cart_l = txt(b, "", 19)
	cart_l.size_flags_vertical = SIZE_SHRINK_CENTER
	btn(b, "Собрать по списку заказа", _by_list, false, 17, false)
	btn(b, "Очистить", func():
		cart = {}
		_fill(), false, 17, false)
	btn(b, "Купить", _buy, true, 20, false).custom_minimum_size.x = 150
	cat = Parts.item(Parts.order[0]).c
	_fill()


func _fill() -> void:
	wipe(cats)
	var seen := []
	for id in Parts.order:
		var c: String = Parts.item(id).c
		if c in seen: continue
		seen.append(c)
		var b := btn(cats, c, func():
			cat = c
			find.text = ""
			_fill(), c == cat and find.text == "", 15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	wipe(list)
	for id in Parts.order:
		var it := Parts.item(id)
		if find.text != "" and not (it.n + " " + it.c).to_lower().contains(find.text.to_lower()): continue
		if find.text == "" and it.c != cat: continue
		_row(id, it)
	_sum()


func _row(id: String, it: Dictionary) -> void:
	var p := UI.panel(UI.INK, UI.LINE, 8)
	list.add_child(p)
	var h := row(p, 12)
	image(h, it.pic, 50)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	txt(v, it.n, 18, UI.WHITE, true)
	txt(v, it.d, 14, UI.MUTED)
	var have := Game.have(id)
	var r := VBoxContainer.new()
	r.custom_minimum_size.x = 118
	h.add_child(r)
	txt(r, "%d тг/%s" % [int(Game.part_price(id) * k), it.u], 17, UI.GOOD)
	if have > 0: txt(r, "есть: %s" % num(have), 13, UI.MUTED)
	for d in [[-1, "-"], [1, "+"]] + ([[5, "+5"]] if it.u in ["м", "кг"] else []):
		var b := btn(h, d[1], func(): _add(id, d[0]), false, 18, false)
		b.custom_minimum_size = Vector2(42, 42)
	var n := UI.centered(txt(h, num(cart.get(id, 0)), 18))
	n.name = "n_" + id
	n.size_flags_horizontal = SIZE_FILL
	n.custom_minimum_size.x = 34
	n.size_flags_vertical = SIZE_SHRINK_CENTER
	n.add_to_group("cart_n")
	n.set_meta("id", id)


static func num(x: float) -> String:
	return str(int(x)) if absf(x - roundf(x)) < .05 else "%.1f" % x


func _add(id: String, n: int) -> void:
	if n > 0 and not Game.unlocked(id):
		Game.toast.emit("Серик: «Это с %d-го дня, брат. Амперыч лично просил студентам не продавать»" % Game.UNLOCK[id], "bad")
		return
	cart[id] = maxi(cart.get(id, 0) + n, 0)
	if cart[id] == 0: cart.erase(id)
	Sfx.play("click", -8)
	_sum()


func total() -> int:
	var s := 0.0
	for id in cart: s += Game.part_price(id) * cart[id] * k
	return int(s)


func _sum() -> void:
	for l in get_tree().get_nodes_in_group("cart_n"): l.text = num(cart.get(l.get_meta("id"), 0))
	cart_l.text = "В корзине %d поз. на %d тг. У тебя %d тг" % [cart.size(), total(), Game.money]
	cart_l.add_theme_color_override("font_color", UI.BAD if total() > Game.money else UI.WHITE)


## Чего не хватает для принятых заказов.
static func missing() -> Dictionary:
	var need := {}
	for o in Game.orders:
		if o.state == "accepted":
			var n := Jobs.needs(o)
			for id in n: need[id] = need.get(id, 0) + n[id]
	for id in need.keys():
		need[id] = ceili(need[id] - Game.have(id) - .001)
		if need[id] <= 0: need.erase(id)
	return need


func _by_list() -> void:
	var m := missing()
	if m.is_empty():
		Game.toast.emit("Заказов нет или всё уже есть", "")
		return
	for id in m: cart[id] = m[id]
	_fill()


func _buy() -> void:
	if cart.is_empty(): return
	if total() > Game.money:
		Game.toast.emit("Не хватает %d тг" % (total() - Game.money), "bad")
		Sfx.play("bad")
		return
	Game.money -= total()
	for id in cart: Game.give(id, cart[id])
	cart = {}
	Sfx.play("cash")
	Game.toast.emit("Куплено. Чек не выбрасывай", "good")
	Game.save()
	_fill()
