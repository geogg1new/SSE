class_name Bake
## Склеивает неподвижные предметы локации в крупные меши: видеокарте в разы меньше отдельных вызовов.
## Цвет предмета уходит в вершины, направление и толщина контура в CUSTOM0 (outline.gdshader, mode 3).

const CELL := 3.0            # на кусок действует не больше 8 ламп, поэтому клеим по клеткам
static var _mats := {}
static var _line: ShaderMaterial


static func run(root: Node3D) -> void:
	var groups := {}
	_collect(root, Transform3D.IDENTITY, groups)
	for g in groups.values(): root.add_child(_mesh(g))


## Склеивает детали одного узла (кость человека, корпус прибора). Вложенные узлы не трогает: они двигаются сами.
## С ключом результат запоминается: второй такой же человек или автомат не считается заново.
static var _done := {}
static func fuse(n: Node3D, key := "") -> void:
	var parts := n.get_children().filter(func(c): return c is MeshInstance3D and c.get_child_count() == 0 and not c.has_meta("live"))
	if key == "" or not _done.has(key):
		var groups := {}
		for c in parts:
			if not _take(c, c.transform, groups, false): c.set_meta("live", true)
		var out := []
		for g in groups.values():
			var i := _mesh(g)
			out.append([i.mesh, i.material_override])
			i.free()
		if key == "": key = "_"
		_done[key] = out
	else:
		for c in parts:
			if _solid(c) == null: c.set_meta("live", true)
	for c in parts:
		if not c.has_meta("live"):
			n.remove_child(c)
			c.free()
	for q in _done[key]: Kit.add(n, q[0], q[1], Vector3.ZERO)


## Материал, который можно клеить, или null.
static func _solid(i: MeshInstance3D) -> StandardMaterial3D:
	var m := i.material_override as StandardMaterial3D
	if not m or not i.mesh or i.mesh.get_surface_count() != 1 or i.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA: return null
	return m


static func _collect(n: Node3D, t: Transform3D, groups: Dictionary) -> void:
	for c in n.get_children():
		if not c is Node3D or c is Person or c is PcView or c is WorkSite or c is CollisionObject3D or c is Light3D: continue
		if c.has_node("beam") or c.has_meta("moves"): continue                      # лампы гаснут вместе с рубильником
		var q: Transform3D = t * c.transform
		if c is MeshInstance3D and _take(c, q, groups):
			if c.get_child_count() == 0: c.queue_free()
			else: c.mesh = null
		if c.get_child_count(): _collect(c, q, groups)


static func _take(i: MeshInstance3D, t: Transform3D, groups: Dictionary, cells := true) -> bool:
	var m := _solid(i)
	if not m: return false
	var box := t * i.mesh.get_aabb()
	if maxf(box.size.x, box.size.z) > 5: return false
	var c := Vector3i((box.get_center() / CELL).floor()) if cells else Vector3i.ZERO
	var own := m.emission_enabled or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	var tn := m.albedo_texture.resource_path if m.albedo_texture else ""
	var k := "%d_%d_%s_%s" % [c.x, c.z, m.get_instance_id() if own else "%s_%.2f_%.2f_%s" % [tn, m.uv1_scale.x, m.metallic, m.detail_enabled], m.next_pass != null]
	if not groups.has(k): groups[k] = {"src": m, "own": own, "line": m.next_pass != null, "key": k.substr(k.find("_", k.find("_") + 1)), "v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(), "u2": PackedVector2Array(), "spots": m.detail_enabled, "c": PackedColorArray(), "d": PackedFloat32Array(), "i": PackedInt32Array()}
	var g: Dictionary = groups[k]
	var a := i.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var base: int = g.v.size()
	var rot := t.basis.orthonormalized()
	g.v.append_array(t * v)
	var nn: PackedVector3Array = Transform3D(t.basis.inverse().transposed(), Vector3.ZERO) * n
	g.n.append_array(nn)
	g.uv.append_array(a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else _zeros(v.size()))
	if g.spots:                                          # шум по миру: соседние куски стены сходятся без шва
		var uu := PackedVector2Array()
		uu.resize(v.size())
		for j in v.size():
			var p := t * v[j]
			var q := nn[j].abs()
			uu[j] = Vector2(p.x, p.z) if q.y > .7 else (Vector2(p.z, p.y) if q.x > q.z else Vector2(p.x, p.y))
		g.u2.append_array(uu)
	var col := PackedColorArray()
	col.resize(v.size())
	col.fill(Color.WHITE if own else m.albedo_color)
	g.c.append_array(col)
	var tg = a[Mesh.ARRAY_TANGENT]
	var tt := PackedFloat32Array()
	tt.resize(v.size() * 4)
	for j in v.size():
		var x := rot * Vector3(tg[j * 4], tg[j * 4 + 1], tg[j * 4 + 2]) if tg else Vector3.RIGHT
		tt[j * 4] = x.x
		tt[j * 4 + 1] = x.y
		tt[j * 4 + 2] = x.z
		tt[j * 4 + 3] = tg[j * 4 + 3] if tg else 1.0
	g.t.append_array(tt)
	if g.line:
		var mode: int = m.next_pass.get_shader_parameter("mode")
		var w: float = m.next_pass.get_shader_parameter("w")
		var dd := PackedFloat32Array()
		dd.resize(v.size() * 3)
		for j in v.size():
			var p := v[j]
			var d := n[j]
			if mode == 0: d = p.sign()
			elif mode == 1:
				var r := Vector2(p.x + 1e-5, p.z + 1e-5).normalized()
				d = Vector3(r.x, signf(p.y), r.y)
			d = rot * d * w
			dd[j * 3] = d.x
			dd[j * 3 + 1] = d.y
			dd[j * 3 + 2] = d.z
		g.d.append_array(dd)
	var ix = a[Mesh.ARRAY_INDEX]
	var flip := t.basis.determinant() < 0
	if ix == null: ix = PackedInt32Array(range(v.size()))
	var out := PackedInt32Array()
	out.resize(ix.size())
	for j in ix.size(): out[j] = ix[j] + base
	if flip: out.reverse()
	g.i.append_array(out)
	return true


static func _zeros(n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	p.resize(n)
	return p


static func _mesh(g: Dictionary) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = g.v
	a[Mesh.ARRAY_NORMAL] = g.n
	a[Mesh.ARRAY_TANGENT] = g.t
	a[Mesh.ARRAY_TEX_UV] = g.uv
	if g.spots: a[Mesh.ARRAY_TEX_UV2] = g.u2
	a[Mesh.ARRAY_COLOR] = g.c
	a[Mesh.ARRAY_INDEX] = g.i
	var f := 0
	if g.line:
		a[Mesh.ARRAY_CUSTOM0] = g.d
		f = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, f)
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = _mat(g)
	return i


static func _mat(g: Dictionary) -> StandardMaterial3D:
	if _mats.has(g.key): return _mats[g.key]
	var m: StandardMaterial3D = g.src.duplicate()
	if not g.own:
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
	if g.line:
		if not _line:
			_line = ShaderMaterial.new()
			_line.shader = load("res://view/shaders/outline.gdshader")
			_line.set_shader_parameter("mode", 3)
			_line.set_shader_parameter("w", 1.0)
		m.next_pass = _line
	_mats[g.key] = m
	return m
