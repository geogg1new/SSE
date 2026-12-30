class_name PauseUI
extends Screen
## Меню по Esc.

func build() -> void:
	key = KEY_ESCAPE
	var v := frame("Пауза", Vector2(460, 420))
	btn(v, "Продолжить", close, true, 21)
	btn(v, "Методички", func(): main.open(ManualUI.new()), false, 19)
	btn(v, "Настройки", func(): main.open(SettingsUI.new()), false, 19)
	btn(v, "Сохранить и выйти в меню", main.menu, false, 19)
	btn(v, "Сохранить и выйти из игры", main.quit, false, 19)
