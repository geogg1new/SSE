class_name CardPickUI
extends Screen
## Пачка карт: выбрать, какую приложить. У стенда лежат пробные карты всех, в жизни только те, что есть у студента.

var ids := []
var title := "Какую карту приложить?"
var note := ""
var pick := Callable()


func build() -> void:
	var w := maxf(ids.size() * 158 + 60, 560)
	var v := frame(title, Vector2(w, 330))
	if note: txt(v, note, 17, UI.MUTED)
	var r := row(v, 12)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.size_flags_vertical = SIZE_EXPAND_FILL
	for id in ids: _card(r, id)


func _card(p: Node, id: String) -> void:
	var c: Dictionary = Cards.LIST[id]
	var col := Color(c.color)
	var b := Button.new()
	b.name = id
	b.custom_minimum_size = Vector2(146, 200)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	for k in [["normal", 0.0, UI.INK], ["hover", .12, UI.WHITE], ["pressed", 0.0, UI.WHITE], ["focus", 0.0, UI.WHITE]]:
		b.add_theme_stylebox_override(k[0], UI.style(col.lightened(k[1]), k[2], 3, 12, 0))
	b.pressed.connect(func():
		close()
		pick.call(id))
	p.add_child(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 12)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(v)
	var hole := Panel.new()                         # прорезь под клипсу
	hole.custom_minimum_size = Vector2(36, 8)
	hole.size_flags_horizontal = SIZE_SHRINK_CENTER
	hole.add_theme_stylebox_override("panel", UI.style(UI.INK, Color.TRANSPARENT, 0, 4, 0))
	v.add_child(hole)
	UI.centered(txt(v, c.n, 18 if c.n.length() < 11 else 14, UI.WHITE, true))
	var s := UI.centered(txt(v, c.who, 16, UI.WHITE))
	s.size_flags_vertical = SIZE_EXPAND_FILL
	UI.centered(txt(v, "№ " + c.num, 15, UI.WHITE))
	for x in b.find_children("*", "Control", true, false): x.mouse_filter = MOUSE_FILTER_IGNORE
