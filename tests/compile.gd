extends Node
## Проверка: все скрипты собираются.
func _ready() -> void:
	var bad := 0
	for d in ["core", "game", "ui", "view", "levels", "scenes"]:
		for f in DirAccess.get_files_at("res://" + d):
			if f.ends_with(".gd"):
				var s = load("res://%s/%s" % [d, f])
				if s == null or not s.can_instantiate():
					print("НЕ СОБРАЛСЯ: ", d, "/", f)
					bad += 1
	print("Скрипты: не собралось %d" % bad)
	get_tree().quit()
