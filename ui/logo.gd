class_name Logo
extends Control
## Логотип: SPECIAL + квадрат с двумя шевронами, ниже STUDENT EDITION.

func _init() -> void:
	custom_minimum_size = Vector2(560, 170)


func _draw() -> void:
	var f := UI.heading_font(800)
	var x0 := size.x / 2 - 280
	var w := f.get_string_size("SPECIAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 112).x
	draw_string(f, Vector2(x0, 100), "SPECIAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 112, UI.WHITE)
	var s := 78.0
	var r := Rect2(x0 + w + 18, 22, s, s)
	draw_rect(r, UI.BLUE)
	for i in 2:
		var y := r.position.y + 36 + i * 22
		draw_polyline([Vector2(r.position.x + 15, y), Vector2(r.position.x + s / 2, y - 18),
			Vector2(r.end.x - 15, y)], UI.WHITE, 9, true)
	# Вторая строка растянута ровно на ширину первой.
	var text := "STUDENT EDITION"
	var f2 := UI.heading_font(600)
	var plain := 0.0
	for c in text:
		plain += f2.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var gap := (r.end.x - x0 - plain) / (text.length() - 1)
	var x := x0
	for c in text:
		draw_string(f2, Vector2(x, 150), c, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UI.WHITE)
		x += f2.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + gap
