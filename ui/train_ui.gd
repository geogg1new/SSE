class_name TrainUI
extends Screen
## Тренировка: любая пройденная практика без оценки.

func build() -> void:
	var v := frame("Тренировка", Vector2(760, 600))
	txt(v, "Без оценки, материалы казённые. Стена стерпит.", 17, UI.MUTED)
	var l := scroll(v, 6)
	for d in range(1, Game.day + 1):
		var j := Jobs.practice(d)
		if j.get("kind", "") == "access": continue
		btn(l, "День %d. %s" % [d, j.title], func():
			close()
			main.go("lab", "work" if d != 11 else "bench", {"train": d}), false, 17).alignment = HORIZONTAL_ALIGNMENT_LEFT
