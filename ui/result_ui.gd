class_name ResultUI
extends Screen
## Итог работы: цели, замечания, баллы.

var title := "Приёмка"
var score := 0.0
var goals := []
var log := []
var note := ""


func build() -> void:
	can_close = false
	var v := frame(title, Vector2(980, 640), .85)
	var h := row(v, 24)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	var a := VBoxContainer.new()
	a.custom_minimum_size.x = 230
	h.add_child(a)
	var n := UI.centered(txt(a, "0", 92, UI.GOOD if score >= 70 else (Color("#ffd23a") if score >= 50 else UI.BAD), true))
	n.create_tween().tween_method(func(x): n.text = str(int(x)), 0.0, score, .8)
	UI.centered(txt(a, "из 100", 20, UI.MUTED))
	UI.centered(txt(a, note, 17))
	var l := scroll(h, 6)
	for g in goals:
		txt(l, ("●  " if g.ok else "○  ") + g.t, 18, UI.GOOD if g.ok else UI.BAD)
		if not g.ok and g.get("why", ""): txt(l, "      " + g.why, 15, UI.MUTED)
	if log: txt(l, "Замечания", 21, UI.WHITE, true)
	for x in log: txt(l, "%s  (-%d)" % [x.text, x.get("p", Site.PENALTY.get(x.code, 5))], 16, UI.MUTED)
	if goals and log.is_empty(): txt(l, "Замечаний нет. Подозрительно чисто.", 17, UI.GOOD)
	btn(v, "Дальше", close, true, 21)
