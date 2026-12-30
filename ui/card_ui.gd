class_name CardUI
extends Screen
## Простая карточка: заголовок, текст, кнопки.

var title := ""
var text := ""
var buttons := []            # [[подпись, Callable или null]]
var pic := ""


func build() -> void:
	can_close = false
	var v := frame(title, Vector2(720, 430), .8)
	var h := row(v, 20)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	if pic: image(h, pic, 190)
	txt(scroll(h), text, 20)
	var b := row(v)
	for i in buttons.size():
		var act = buttons[i][1]
		btn(b, buttons[i][0], func():
			close()
			if act: act.call(), i == 0, 20)
