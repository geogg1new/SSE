class_name Settings
## Настройки: громкость, мышь, полный экран. Хранятся отдельно от сохранений.

static var q := 1            # графика: 0 простая, 1 средняя, 2 красивая
static var low: bool:        # простая графика для слабых видеокарт
	get: return q == 0
static var step := 0         # на сколько ступеней игра сама упростила картинку, чтобы не тормозить
static var auto := true
static var blur := true      # смаз при беге
const PATH := "user://settings.cfg"


static func load_all() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
	Sfx.volume = c.get_value("s", "volume", .8)
	Sfx.music_on = c.get_value("s", "music", true)
	Game.sens = c.get_value("s", "sens", .0022)
	q = c.get_value("s", "q", 0 if c.get_value("s", "low", false) else 1)       # до 1.5 хранилась одна галочка
	step = c.get_value("s", "step", 0)
	auto = c.get_value("s", "auto", true)
	blur = c.get_value("s", "blur", true)
	quality()
	full(c.get_value("s", "full", false))
	Sfx.apply()


static func save_all() -> void:
	var c := ConfigFile.new()
	c.set_value("s", "volume", Sfx.volume)
	c.set_value("s", "music", Sfx.music_on)
	c.set_value("s", "sens", Game.sens)
	c.set_value("s", "q", q)
	c.set_value("s", "step", step)
	c.set_value("s", "auto", auto)
	c.set_value("s", "blur", blur)
	c.set_value("s", "full", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	c.save(PATH)
	Sfx.apply()


static func full(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


## Мир рисуется в части размера экрана, интерфейс всегда остаётся чётким.
static func quality() -> void:
	var v := (Engine.get_main_loop() as SceneTree).root
	v.scaling_3d_scale = [.7, .85, 1.0][q] * [1.0, 1.0, .85, .72, .6][step if q else 0]
	v.msaa_3d = Viewport.MSAA_2X if q and step < 1 else Viewport.MSAA_DISABLED


## Эффекты всего кадра. Сглаживание и затенение углов дают больше всего нагрузки, поэтому уходят первыми.
static func effects(e: Environment) -> void:
	e.ssao_enabled = q == 2 and step < 1
	e.glow_enabled = q > 0 and step < 4


static func choose(x: int) -> void:
	q = x
	step = 0
	quality()
