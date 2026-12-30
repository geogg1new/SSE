extends Node
## Снимки видеоуроков: каждая сцена дня в четырёх моментах. Запуск: res://tests/film.tscn -- 1 5   (дни с 1 по 5)

func _ready() -> void:
	RenderingServer.render_loop_enabled = false      # кадры рисуются только для снимка
	var a := OS.get_cmdline_user_args()
	for d in range(int(a[0]), int(a[1]) + 1):
		var f := FilmUI.make(d)
		f.size = Vector2(480, 270)
		var vp := SubViewport.new()
		vp.size = Vector2i(480, 270)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		vp.add_child(f)
		var says: Array = Game.film[str(d)]
		var sheet := Image.create_empty(1920, 270 * says.size(), false, Image.FORMAT_RGB8)
		for n in says.size():
			for k in 4:
				var len := FilmUI.length(d, n)
				f.at_time(d, n, Game.lesson(d).cards[n].t, [.22, .47, .7, .93][k] * len, len, false)
				await get_tree().process_frame
				RenderingServer.force_draw(false)
				var im := vp.get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i(k * 480, n * 270))
		sheet.save_jpg("/tmp/film_%02d.jpg" % d, .8)
		vp.queue_free()
	get_tree().quit()
