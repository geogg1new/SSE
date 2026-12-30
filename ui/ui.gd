class_name UI
## Общий стиль интерфейса: цвета, шрифты, кнопки, карточки.
## Поменяешь цвет здесь - он изменится во всей игре.

const INK := Color("#070d1d")     # почти чёрный синий: фон и контуры
const NAVY := Color("#10203f")    # карточки
const LINE := Color("#2b4778")    # рамки
const BLUE := Color("#2f7bff")    # главный акцент
const WHITE := Color("#f4f8ff")
const MUTED := Color("#a9bddf")
const GOOD := Color("#58d6a0")
const BAD := Color("#ff6b6b")


static var _fonts := {}           # готовые начертания, чтобы не создавать их каждый раз


static func heading_font(weight := 800) -> Font:
	if _fonts.has(weight):
		return _fonts[weight]
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Exo2-Italic.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	_fonts[weight] = f
	return f


static func label(text: String, size := 20, color := WHITE, heading := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if heading:
		l.add_theme_font_override("font", heading_font())
	return l


static func style(bg: Color, border := LINE, width := 2, radius := 8, pad := 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func panel(bg := NAVY, border := LINE, pad := 28) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(bg, border, 3, 10, pad))
	return p


static func button(text: String, action: Callable, primary := false, font_size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = 54
	b.add_theme_font_size_override("font_size", font_size)
	paint(b, BLUE if primary else NAVY, BLUE if primary else LINE)
	if action.is_valid(): b.pressed.connect(action)
	return b


static func paint(b: Button, bg: Color, border: Color) -> void:
	b.add_theme_stylebox_override("normal", style(bg, border, 2, 8, 12))
	b.add_theme_stylebox_override("hover", style(bg.lightened(0.12), WHITE, 2, 8, 12))
	b.add_theme_stylebox_override("pressed", style(bg.darkened(0.15), WHITE, 2, 8, 12))
	b.add_theme_stylebox_override("disabled", style(bg, border, 2, 8, 12))
	b.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, WHITE, 2, 8, 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(c, WHITE)


## Колонка по центру экрана: основа всех экранов с текстом.
static func column(root: Control, width: float, gap := 16) -> VBoxContainer:
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = width
	box.add_theme_constant_override("separation", gap)
	center.add_child(box)
	return box


static func centered(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
