class_name Mirror
extends MeshInstance3D
## Плоское отражение: вторая камера стоит за плоскостью и смотрит ровно в её рамку.
## Работает, только пока игрок рядом и видит плоскость, поэтому не нагружает остальную игру.

const BODY := 4              # слой тела игрока: его видит только зеркало
const HAND := 2
var size := Vector2.ONE
var player: Player
var vp: SubViewport
var cam: Camera3D
var on := false
var _m: ShaderMaterial
var _room := 512              # сторона квадрата, равного кадру по площади: вблизи и вдали точек поровну
var _asp := 0.0


func setup(s: Vector2, ice := false) -> Mirror:
	size = s
	set_meta("live", true)
	var q := QuadMesh.new()
	q.size = s
	mesh = q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m = ShaderMaterial.new()
	_m.shader = load("res://view/shaders/mirror.gdshader")
	_m.set_shader_parameter("ice", 1.0 if ice else 0.0)
	_m.set_shader_parameter("noise", Kit.noise())
	_m.set_shader_parameter("off", 1.0 if Settings.low else 0.0)
	material_override = _m
	if Settings.low: return self
	vp = SubViewport.new()
	_room = (1000 if not ice else 480) if Settings.q == 2 else (720 if not ice else 320)
	_fit(s.x / s.y)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if Settings.q == 2 or not ice: vp.msaa_3d = Viewport.MSAA_4X if not ice else Viewport.MSAA_2X   # тонкие контуры лица без сглаживания рвутся в точки
	add_child(vp)
	cam = Camera3D.new()
	cam.cull_mask = 0xFFFFF & ~HAND
	vp.add_child(cam)
	_m.set_shader_parameter("view", vp.get_texture())
	return self


## Форма кадра под видимый кусок зеркала. Меняется ступенями, чтобы не пересоздавать картинку каждый кадр.
func _fit(a: float) -> void:
	if _asp > 0 and absf(a / _asp - 1) < .2: return
	_asp = clampf(a, .3, 3.5)
	vp.size = Vector2i(int(_room * sqrt(_asp)), int(_room / sqrt(_asp)))
	_asp = float(vp.size.x) / vp.size.y


## Какой кусок зеркала сейчас в кадре: по лучам через углы экрана. Вблизи он мал, и все точки достаются ему.
func _seen(eye: Vector3, right: Vector3, up: Vector3, n: Vector3) -> Rect2:
	var all := Rect2(-size / 2, size)
	var s := player.cam.get_viewport().get_visible_rect().size
	var out := Rect2()
	var first := true
	for i in 9:
		var ray := player.cam.project_ray_normal(Vector2((i % 3) * .5, (i / 3) * .5) * s)
		var k := ray.dot(-n)
		if k < .05: return all
		var p := eye + ray * ((eye - global_position).dot(n) / k) - global_position
		var q := Vector2(p.dot(right), p.dot(up))
		if first: out = Rect2(q, Vector2.ZERO)
		else: out = out.expand(q)
		first = false
	out = out.grow(.02).intersection(all)
	return out if out.size.x > .02 and out.size.y > .02 else all


## Своё окружение без свечения: цвет обработает основной кадр.
func look(e: Environment) -> void:
	if not cam: return
	var d: Environment = e.duplicate()
	d.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	d.tonemap_exposure = 1.0
	d.glow_enabled = false
	d.ssao_enabled = false
	d.adjustment_enabled = false
	cam.environment = d


func _process(_dt: float) -> void:
	if not vp or not player: return
	var eye := player.cam.global_position
	var n := global_basis.z.normalized()
	var to := eye - global_position
	var d := to.dot(n)
	on = d > .06 and to.length() < 7.5 and player.cam.global_basis.z.dot(to.normalized()) > .15
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on: return
	var up := global_basis.y.normalized()
	var right := n.cross(up)                       # камера смотрит вдоль нормали, её право
	var from := eye - n * d * 2
	cam.global_transform = Transform3D(Basis(right, up, -n), from)
	var c := global_position - from
	var win := _seen(eye, right, up, n)
	_fit(win.size.x / win.size.y)
	var mid := win.get_center()
	var ws := win.size                              # окно должно быть той же формы, что и кадр
	if ws.x / ws.y > _asp: ws.y = ws.x / _asp
	else: ws.x = ws.y * _asp
	cam.set_frustum(ws.y, Vector2(c.dot(right), c.dot(up)) + mid, maxf(d, .05), 60)
	_m.set_shader_parameter("size", size)
	_m.set_shader_parameter("win", Vector4(mid.x, mid.y, ws.x, ws.y))
