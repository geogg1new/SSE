class_name Portrait
extends SubViewportContainer
## Живой портрет собеседника: тот же 3D-персонаж, снятый крупно.

var person: Person


func show_who(id: String, s := 250) -> Portrait:
	custom_minimum_size = Vector2(s, s)
	stretch = true
	var v := SubViewport.new()
	v.own_world_3d = true
	v.transparent_bg = true
	v.size = Vector2i(s, s)
	v.msaa_3d = Viewport.MSAA_4X
	add_child(v)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("#1c3a78")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("#8ea6e8")
	e.environment.ambient_light_energy = .7
	v.add_child(e)
	var k := DirectionalLight3D.new()
	k.light_color = Color("#ffe0b0")
	k.light_energy = 1.3
	k.rotation = Vector3(-.6, .7, 0)
	v.add_child(k)
	var b := OmniLight3D.new()
	b.light_color = Color("#2f7bff")
	b.light_energy = 3
	b.position = Vector3(-.8, 1.6, -.5)
	v.add_child(b)
	person = Person.new()
	v.add_child(person)
	person.setup(id)
	var c := Camera3D.new()
	c.fov = 30
	c.position = Vector3(.15, 1.58, 1.65)
	v.add_child(c)
	c.look_at(Vector3(0, 1.45, 0))
	person.look_at_pos = c.position
	return self
