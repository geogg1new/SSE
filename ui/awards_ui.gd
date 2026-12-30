class_name AwardsUI
extends Screen
## Ачивки: слева за хорошую работу, справа за косяки. Закрытые показывают только, что они есть.


func build() -> void:
	var got: Dictionary = Game.flags.get("awards", {})
	var v := frame("Ачивки: %d из %d" % [got.size(), Game.awards.size()], Vector2(1100, 640))
	var h := row(v, 22)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	for good in [1, 0]:
		var l := scroll(h, 7)
		txt(l, "За работу" if good else "За косяки", 22, UI.GOOD if good else UI.BAD, true)
		var list: Array = Game.awards.filter(func(a): return got.has(a.id)) + Game.awards.filter(func(a): return not got.has(a.id))
		for a in list:
			if int(a.good) != good: continue
			var open: bool = got.has(a.id)
			var p := UI.panel(UI.INK, (Color("#ffd23a") if good else UI.BAD) if open else UI.LINE, 8)
			l.add_child(p)
			var r := row(p, 12)
			var pic := image(r, a.pic, 46)
			if not open: pic.modulate = Color(.12, .17, .3)
			var t := VBoxContainer.new()
			t.size_flags_horizontal = SIZE_EXPAND_FILL
			t.add_theme_constant_override("separation", 0)
			r.add_child(t)
			txt(t, a.n if open else "???", 18, UI.WHITE if open else UI.MUTED, true)
			txt(t, "%s День %d." % [a.d, int(got[a.id])] if open else ("Ещё не заслужил" if good else "Ещё не накосячил"), 14, UI.MUTED)
