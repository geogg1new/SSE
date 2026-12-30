class_name Kit
## Строительный набор для 3D: фигуры с чернильным контуром, материалы, провода, подписи.
## Всё собирается из кода, поэтому стиль меняется в одном месте.

const INK := Color("#070d1d")
static var _mats := {}
static var _boxes := {}
static var _outs := {}
static var _tex := {}


static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://assets/tex/%s.png" % n)
	return _tex[n]


## Процедурный шум без швов: считается при запуске. Цвет: пятна, прозрачность: насколько они заметны.
static var _noise: ImageTexture
static func noise() -> ImageTexture:
	if _noise: return _noise
	var f := FastNoiseLite.new()
	f.seed = 13
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = .012
	f.fractal_octaves = 5
	var src := f.get_seamless_image(256, 256)
	var img := Image.create_empty(256, 256, true, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var v := .5 + clampf((src.get_pixel(x, y).r - .5) * 1.5 + .5, 0, 1) * .5
			img.set_pixel(x, y, Color(v, v, v, .5))
	img.generate_mipmaps()
	_noise = ImageTexture.create_from_image(img)
	return _noise


static func pic(n: String) -> Texture2D:
	return load("res://assets/pic/%s.png" % n)


static func outline(mode: int, w := .006) -> ShaderMaterial:
	var k := "%d_%.4f" % [mode, w]
	if not _outs.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://view/shaders/outline.gdshader")
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("w", w)
		_outs[k] = m
	return _outs[k]


static func mat(color: Color, t := "grain", mode := 0, w := .006, glow := 0.0, uv := 1.0) -> StandardMaterial3D:
	var k := "%s_%s_%d_%.4f_%.2f_%.2f" % [color.to_html(), t, mode, w, glow, uv]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = .5
	m.metallic = .35 if t == "metal" else 0.0
	m.metallic_specular = .4
	if t != "":
		m.albedo_texture = tex(t)
		m.normal_enabled = true
		m.normal_texture = tex(t + "_n")
		m.normal_scale = {"fabric": .22, "skin": .35}.get(t, .8)
		m.roughness = 1.0
		m.roughness_texture = tex(t + "_r")
		m.uv1_scale = Vector3.ONE * uv
		if t == "skin":                            # свет проходит сквозь уши и пальцы, край лица мягко светится
			m.backlight_enabled = true
			m.backlight = Color(.42, .11, .06)
			m.rim_enabled = true
			m.rim = .35
			m.rim_tint = .7
		if w == 0 and uv != 1.0 and Settings.q == 2:      # стены, пол, снег: крупные пятна по миру, плитка рисунка не повторяется
			m.detail_enabled = true
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			m.detail_albedo = noise()
			m.uv2_scale = Vector3.ONE * .23        # UV2 в метрах мира, их считает Bake
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	if w > 0:
		m.next_pass = outline(mode, w)
	_mats[k] = m
	return m


static func add(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = pos
	i.rotation = rot
	parent.add_child(i)
	return i


## Коробка со снятой фаской и сглаженными нормалями: выглядит сделанной руками.
static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, t := "grain", w := .006, uv := 1.0, glow := 0.0) -> MeshInstance3D:
	return add(parent, box_mesh(size), mat(color, t, 0, w, glow, uv), pos)


static func cyl(parent: Node3D, r: float, h: float, pos: Vector3, color: Color, t := "grain", w := .006, r2 := -1.0, glow := 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r if r2 < 0 else r2
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 16 if maxf(r, r2) > .03 else 10
	m.rings = 1
	return add(parent, m, mat(color, t, 1, w, glow), pos)


static func ball(parent: Node3D, r: float, pos: Vector3, color: Color, t := "grain", w := .006, squash := Vector3.ONE, glow := 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	m.radial_segments = 20
	m.rings = 10
	var i := add(parent, m, mat(color, t, 2, w, glow), pos)
	i.scale = squash
	return i


static func pill(parent: Node3D, r: float, h: float, pos: Vector3, color: Color, t := "fabric", w := .006) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2)
	m.radial_segments = 14
	m.rings = 5
	return add(parent, m, mat(color, t, 2, w), pos)


static func box_mesh(s: Vector3) -> ArrayMesh:
	var key := str(s)
	if _boxes.has(key):
		return _boxes[key]
	var c := minf(minf(s.x, minf(s.y, s.z)) * .22, .018)
	var hs := s / 2
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var tg := PackedFloat32Array()
	var idx := {}
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				for ax in 3:
					var p := Vector3(x, y, z) * (hs - Vector3.ONE * c)
					p[ax] = Vector3(x, y, z)[ax] * hs[ax]
					var nn := Vector3.ZERO
					nn[ax] = Vector3(x, y, z)[ax]
					idx[Vector4i(x, y, z, ax)] = v.size()
					v.append(p)
					n.append(nn)
					var q := p + hs
					uv.append([Vector2(q.z, -q.y), Vector2(q.x, q.z), Vector2(q.x, -q.y)][ax])
					tg.append_array([0, 0, 1, 1] if ax == 0 else [1, 0, 0, 1])
	var tris := PackedInt32Array()
	var tri := func(a: int, b: int, d: int):
		if (v[b] - v[a]).cross(v[d] - v[a]).dot(v[a] + v[b] + v[d]) > 0:
			tris.append_array([a, d, b])
		else:
			tris.append_array([a, b, d])
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for sg in [-1, 1]:
			var q := []
			for uvp in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var k := Vector4i(0, 0, 0, ax)
				k[ax] = sg
				k[u] = uvp[0]
				k[w] = uvp[1]
				q.append(idx[k])
			tri.call(q[0], q[1], q[2])
			tri.call(q[0], q[2], q[3])
		for su in [-1, 1]:              # ребро вдоль оси ax между гранями u и w
			for sw in [-1, 1]:
				var q := []
				for e in [[-1, u], [1, u], [1, w], [-1, w]]:
					var k := Vector4i(0, 0, 0, e[1])
					k[ax] = e[0]
					k[u] = su
					k[w] = sw
					q.append(idx[k])
				tri.call(q[0], q[1], q[2])
				tri.call(q[0], q[2], q[3])
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				tri.call(idx[Vector4i(x, y, z, 0)], idx[Vector4i(x, y, z, 1)], idx[Vector4i(x, y, z, 2)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv
	arr[Mesh.ARRAY_TANGENT] = tg
	arr[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_boxes[key] = m
	return m


## Провод: трубка по сглаженной ломаной.
## tip сужает трубку к концу: пряди, усы, хвостики. flat сплющивает её: ремни, лацканы, губы.
static func tube(parent: Node3D, pts: Array, r: float, color: Color, w := .0012, sides := 7, t := "", tip := 1.0) -> MeshInstance3D:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	var up := Vector3.UP
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if d == Vector3.ZERO: d = Vector3.RIGHT
		var side := d.cross(up)
		if side.length() < .1: side = d.cross(Vector3.FORWARD)
		side = side.normalized()
		up = side.cross(d).normalized()
		for k in sides:
			var a := TAU * k / sides
			var nn := side * cos(a) + up * sin(a)
			n.append(nn)
			v.append(pts[i] + nn * r * lerpf(1.0, tip, i / maxf(pts.size() - 1, 1)))
			if i > 0:
				var p := (i - 1) * sides
				var q := i * sides
				var k2 := (k + 1) % sides
				ix.append_array([p + k, p + k2, q + k, p + k2, q + k2, q + k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return add(parent, m, mat(color, t, 2, w), Vector3.ZERO)


## Тело по сечениям, снизу вверх. Сечение: [высота, полуширина, вперёд, назад, сдвиг по z, сдвиг по x].
## Так сделано всё живое и обтекаемое: головы, куртки, руки, ботинки, корпуса инструмента.
static func loft(parent: Node3D, rings: Array, color: Color, t := "fabric", w := .005, sides := 18, pos := Vector3.ZERO, square := 1.0) -> MeshInstance3D:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var rows := [[rings[0][0], 0.0, 0.0, 0.0] + rings[0].slice(4)] + rings + [[rings[-1][0], 0.0, 0.0, 0.0] + rings[-1].slice(4)]
	var m := sides + 1
	for j in rows.size():
		var q: Array = rows[j]
		for k in m:
			var a := TAU * k / sides
			var c := cos(a)
			var s := sin(a)
			c = signf(c) * pow(absf(c), square)
			s = signf(s) * pow(absf(s), square)
			v.append(Vector3(c * q[1] + (q[5] if q.size() > 5 else 0.0), q[0], s * (q[2] if s > 0 else q[3]) + (q[4] if q.size() > 4 else 0.0)))
			uv.append(Vector2(k * .5 / sides, -q[0]) * .8)
			if j > 0 and k < sides:
				var p := (j - 1) * m + k
				ix.append_array([p, p + 1, p + m, p + 1, p + m + 1, p + m])
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, ix.size(), 3):
		var f := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])
		for e in 3: n[ix[i + e]] += f
	for j in rows.size():
		var a := j * m
		var both := n[a] + n[a + sides]
		n[a] = both
		n[a + sides] = both
		if j in [0, rows.size() - 1]:
			for k in m: n[a + k] = Vector3(0, -1 if j == 0 else 1, 0)
	for i in n.size(): n[i] = n[i].normalized()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return add(parent, mesh, mat(color, t, 2, w), pos)


static func bezier(a: Vector3, b: Vector3, ha: Vector3, hb: Vector3, n := 14) -> Array:
	var out := []
	for i in n + 1:
		out.append(a.bezier_interpolate(a + ha, b + hb, b, float(i) / n))
	return out


## Картинка на плоскости: плакаты и экраны из 2D-версии.
static func poster(parent: Node3D, n: String, pos: Vector3, width: float, rot_y := 0.0, glow := 0.0) -> MeshInstance3D:
	var t := pic(n)
	var q := QuadMesh.new()
	q.size = Vector2(width, width * t.get_height() / t.get_width())
	var k := "pic_%s_%.1f" % [n, glow]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = .4
		m.roughness = .9
		if glow > 0:
			m.emission_enabled = true
			m.emission_texture = t
			m.emission_energy_multiplier = glow
		_mats[k] = m
	return add(parent, q, _mats[k], pos, Vector3(0, rot_y, 0))


static func text(parent: Node3D, s: String, pos: Vector3, size := .06, color := Color.WHITE, rot_y := 0.0, heading := true, width := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = UI.heading_font() if heading else load("res://assets/fonts/Exo2.ttf")
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = size / 64.0
	l.modulate = color
	l.position = pos
	l.rotation.y = rot_y
	l.double_sided = false
	l.shaded = false
	if width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.width = width / l.pixel_size
	parent.add_child(l)
	return l


static func lamp_light(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float, shadow := false, spot := false) -> Light3D:
	var l: Light3D
	if spot:
		l = SpotLight3D.new()
		l.spot_range = rng
		l.spot_angle = 62
		l.spot_attenuation = .9
		l.rotation.x = -PI / 2
	else:
		l = OmniLight3D.new()
		l.omni_range = rng
		l.omni_attenuation = 1.1
	l.light_color = color
	l.light_energy = energy
	l.shadow_enabled = shadow
	l.shadow_bias = .04
	l.shadow_normal_bias = 3.0
	l.position = pos
	parent.add_child(l)
	return l


## Конус света под лампой, как лучи в 2D-версии. Пыль внутри плывёт (beam.gdshader).
static func beam(parent: Node3D, pos: Vector3, h: float, r: float, color: Color, a := .1) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r * .14
	c.bottom_radius = r
	c.height = h
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 28
	var k := "beam" + color.to_html() + str(a)
	if not _outs.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://view/shaders/beam.gdshader")
		m.set_shader_parameter("color", color)
		m.set_shader_parameter("power", a * 4.6)
		_outs[k] = m
	var i := MeshInstance3D.new()
	i.mesh = c
	i.material_override = _outs[k]
	i.position = pos
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	return i


## Пылинки в воздухе комнаты: видны на свету.
static func motes(parent: Node3D, pos: Vector3, ext: Vector3, amount: int) -> CPUParticles3D:
	var p := dust(parent, pos, amount, Color(1, .95, .85, .6), .016)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.lifetime = 9
	p.preprocess = 9
	p.gravity = Vector3(0, -.004, 0)
	p.spread = 180
	p.initial_velocity_min = .01
	p.initial_velocity_max = .07
	_fade(p)
	return p


## Пар: изо рта на морозе, над шаурмой.
static func steam(parent: Node3D, pos: Vector3, size := .22, amount := 12) -> CPUParticles3D:
	var p := dust(parent, pos, amount, Color(.85, .9, 1, .35), size)
	p.direction = Vector3.UP
	p.spread = 25
	p.lifetime = 2.2
	p.gravity = Vector3(.05, .12, 0)
	p.initial_velocity_min = .1
	p.initial_velocity_max = .3
	_fade(p)
	return p


## Искры от диска.
static func sparks(parent: Node3D) -> CPUParticles3D:
	var p := dust(parent, Vector3.ZERO, 60, Color("#ffd27a"), .012)
	p.lifetime = .45
	p.direction = Vector3(.3, .5, 1)
	p.spread = 38
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.4
	p.gravity = Vector3(0, -7, 0)
	p.particle_flag_align_y = true
	var m: StandardMaterial3D = p.mesh.material
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(5, 3, 1.1)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	p.mesh.size = Vector2(.011, .075)
	return p


static func _fade(p: CPUParticles3D) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, .25, .7, 1])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = g
	p.mesh.material.vertex_color_use_as_albedo = true
	var a: Array = p.mesh.get_mesh_arrays()            # без белых вершин этот рендер красит частицы в чёрный
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var q := ArrayMesh.new()
	q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	q.surface_set_material(0, p.mesh.material)
	p.mesh = q


static func dust(parent: Node3D, pos: Vector3, amount := 40, color := Color(.75, .7, .66), size := .06, one_shot := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 1.4
	p.one_shot = one_shot
	p.explosiveness = .8 if one_shot else 0.0
	p.direction = Vector3(0, .3, 1)
	p.spread = 50
	p.initial_velocity_min = .3
	p.initial_velocity_max = 1.3
	p.gravity = Vector3(0, -1.2, 0)
	p.scale_amount_min = .5
	p.scale_amount_max = 1.6
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true                  # иначе ещё не вылетевшие частицы видны пятном в центре
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = pic("light")
	m.albedo_color = Color(color, .5)
	q.material = m
	p.mesh = q
	p.position = pos
	parent.add_child(p)
	return p


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
