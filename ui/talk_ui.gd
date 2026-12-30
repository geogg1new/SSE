class_name TalkUI
extends Screen
## Разговор: портрет слева, реплики по одной, потом ответы. Клик или пробел листает.

var who := ""
var lines := []
var opts := []               # [[текст, Callable или null]]
var then := Callable()
var i := 0
var pt: Portrait
var text: Label
var box: VBoxContainer
var _vis := 0.0


func build() -> void:
	can_close = false
	var n := main.npc_of(who)
	if n:
		n.talking = true
		closed.connect(func(): if is_instance_valid(n): n.talking = false)
	var p := UI.panel(Color(UI.NAVY, .96), UI.BLUE, 18)
	p.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	p.offset_left = 110
	p.offset_right = -110
	p.offset_top = -330
	p.offset_bottom = -26
	add_child(p)
	var h := row(p, 22)
	var left := VBoxContainer.new()
	h.add_child(left)
	pt = Portrait.new()
	left.add_child(pt)
	pt.show_who(who, 200)
	left.add_child(UI.centered(UI.label(Game.who_name(who), 17, UI.WHITE, true)))
	left.custom_minimum_size.x = 200
	box = scroll(h, 8)
	next()


func next() -> void:
	wipe(box)
	text = null
	if i < lines.size():
		text = txt(box, lines[i], 22)
		text.visible_ratio = 0
		_vis = 0
		pt.person.say_for(clampf(str(lines[i]).length() * .05, 1, 5))
		Sfx.play("blip", -12, .8 + fmod(absf(who.hash() * .001), .6))
		i += 1
		if i < lines.size() or opts.is_empty():
			btn(box, "Дальше", next if i < lines.size() else _end, true, 17)
		else:
			_opts()
	elif opts: _opts()
	else: _end()


func _opts() -> void:
	for o in opts:
		var act = o[1]
		btn(box, o[0], func():
			close()
			if act: act.call(), false, 17)


func _end() -> void:
	close()
	if then.is_valid(): then.call()


## Продолжить разговор в том же окне.
func say(l: Array, o := []) -> void:
	lines = l
	opts = o
	i = 0
	next()


func _process(dt: float) -> void:
	if text and text.visible_ratio < 1:
		_vis += dt * 55
		text.visible_characters = int(_vis)
		if _vis > text.text.length(): text.visible_ratio = 1


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
		get_viewport().set_input_as_handled()
		if text and text.visible_ratio < 1: text.visible_ratio = 1
		elif i < lines.size(): next()
		elif opts.is_empty(): _end()
	elif e is InputEventKey and e.pressed and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9 and i >= lines.size():
		var k: int = e.physical_keycode - KEY_1
		if k < opts.size():
			get_viewport().set_input_as_handled()
			var act = opts[k][1]
			close()
			if act: act.call()
