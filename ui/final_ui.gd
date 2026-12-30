class_name FinalUI
extends Screen
## Конец семестра.

func build() -> void:
	can_close = false
	var ok := Game.status == "passed"
	var v := frame("Зачёт" if ok else "Осенью увидимся", Vector2(820, 520), .9)
	var h := row(v, 20)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	var p := Portrait.new()
	h.add_child(p)
	p.show_who("te", 240)
	p.person.mood = 1.0 if ok else -.5
	var o := DB.get_orders(Game.player_id)
	var sum := 0
	for x in o: sum += x.pay
	txt(h, "%s\n\nИтог: %.1f из 100\nЗаказов на LOX: %d, заработано %d тг\nНарушений ТБ: %d\nЗвание: %s" % ["Держи диплом. И каску не снимай, она тебе идёт." if ok else "Не набрал. Петров тоже не с первого раза. Вообще ни с какого.",
		Game.total_score(), o.size(), sum, DB.count_violations(Game.player_id), Game.rank()], 21)
	btn(v, "В меню", main.menu, true, 21)
