extends Node3D
## Смотровая: люди крупно, без игры. Запуск: tests/look.tscn -- te,t2,t3 [поза] [высота камеры] [расстояние]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("#0b1530")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("#7f98e0")
	e.environment.ambient_light_energy = .8
	e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(e)
	Kit.box(self, Vector3(12, .2, 6), Vector3(0, -.1, 0), Color("#2a3350"), "tiles")
	Kit.box(self, Vector3(12, 4, .2), Vector3(0, 2, -1.6), Color("#5a78c0"), "grain")
	Kit.lamp_light(self, Vector3(-1.5, 2.8, 1.6), Color("#ffd9a0"), 4, 7, true, true)
	Kit.lamp_light(self, Vector3(1.5, 2.8, 1.6), Color("#cfe0ff"), 4, 7, true, true)
	var ids: PackedStringArray = a[0].split(",")
	for i in ids.size():
		var p := Person.new().setup(ids[i])
		add_child(p)
		p.position = Vector3((i - (ids.size() - 1) / 2.0) * (float(a[4]) if a.size() > 4 else .72), 0, 0)
		p.pose = a[1] if a.size() > 1 else "stand"
		p.look_at_pos = Vector3(p.position.x * .5, 1.55, 6)
		p.rotation.y = (i % 3 - 1) * .35
		p._blink = 90
	var c := Camera3D.new()
	c.position = Vector3(0, float(a[2]) if a.size() > 2 else 1.0, float(a[3]) if a.size() > 3 else 3.4)
	c.fov = 40
	add_child(c)
	RenderingServer.render_loop_enabled = false      # нужен --fixed-fps 60; снять, если появятся частицы на GPU
	for i in 40: await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/shots/look_%s.jpg" % ids[0], .9)
	get_tree().quit()
