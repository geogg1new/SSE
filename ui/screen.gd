class_name Screen
extends Control
## Основа всех экранов поверх игры. Esc закрывает, если can_close.

signal closed
var main: Main
var key := 0                 # эта же клавиша закрывает экран
var can_close := true


func build() -> void:
	pass


func close() -> void:
	main.close(self)


## Панель по центру с заголовком и крестиком. Возвращает колонку для содержимого.
func frame(title: String, s := Vector2(1080, 640), dim := .72) -> VBoxContainer:
	var bg := ColorRect.new()
	bg.color = Color(UI.INK, dim)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var p := UI.panel(UI.NAVY, UI.LINE, 22)
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.custom_minimum_size = s
	p.offset_left = -s.x / 2
	p.offset_right = s.x / 2
	p.offset_top = -s.y / 2
	p.offset_bottom = s.y / 2
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var l := UI.label(title, 28, UI.WHITE, true)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	if can_close:
		var b := UI.button("Esc", close, false, 16)
		b.custom_minimum_size = Vector2(64, 38)
		h.add_child(b)
	return v


static func scroll(parent: Node, gap := 8) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", gap)
	s.add_child(v)
	return v


static func row(parent: Node, gap := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	parent.add_child(h)
	return h


static func btn(parent: Node, t: String, f: Callable, primary := false, fs := 18, grow := true) -> Button:
	var b := UI.button(t, f, primary, fs)
	b.custom_minimum_size.y = fs * 2.4
	if grow: b.size_flags_horizontal = SIZE_EXPAND_FILL
	else: b.autowrap_mode = TextServer.AUTOWRAP_OFF
	parent.add_child(b)
	return b


static func txt(parent: Node, t: String, fs := 18, c := UI.WHITE, heading := false) -> Label:
	var l := UI.label(t, fs, c, heading)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(l)
	return l


static func image(parent: Node, n: String, s := 56.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Kit.pic(n)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(s, s)
	parent.add_child(r)
	return r


static func wipe(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
