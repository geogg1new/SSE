class_name WallView
extends Node3D
## Картинка стены. Стена разбита на куски 16x18 клеток: перестраивается только тот, где режут.

const CW := 16
const CH := 18
var grid: WallGrid
var _parts := {}
var _mat: ShaderMaterial


func setup(g: WallGrid, look: Dictionary) -> WallView:
	grid = g
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://view/shaders/wall.gdshader")
	var t: String = look.get("tex", "grain")
	for p in [["finish", t], ["finish_n", t + "_n"], ["finish_r", t + "_r"], ["raw", look.get("raw", "rawbrick")], ["raw_n", look.get("raw", "rawbrick") + "_n"], ["grain", "grain"]]:
		_mat.set_shader_parameter(p[0], Kit.tex(p[1]))
	_mat.set_shader_parameter("out_x", look.get("out", 999.0))
	_mat.set_shader_parameter("out_tex", Kit.tex("blocks"))
	_mat.set_shader_parameter("noise", Kit.noise())
	_mat.set_shader_parameter("tint", look.get("tint", Color("#5a78c0")))
	_mat.set_shader_parameter("low", look.get("low", Color("#2c4690")))
	_mat.set_shader_parameter("low_h", look.get("low_h", 0.0))
	_mat.set_shader_parameter("raw_tint", look.get("raw_tint", Color.WHITE))
	_mat.set_shader_parameter("scale", look.get("scale", .8))
	for y in range(0, grid.ny, CH):
		for x in range(0, grid.nx, CW):
			_build(Vector2i(x / CW, y / CH))
	grid.changed.clear()
	return self


func refresh() -> void:
	if grid.changed.is_empty():
		return
	var dirty := {}
	for c in grid.changed:
		for d in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if grid.inside(c + d):
				dirty[Vector2i((c.x + d.x) / CW, (c.y + d.y) / CH)] = true
	grid.changed.clear()
	for k in dirty:
		_build(k)


func _build(k: Vector2i) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var s := WallGrid.CELL
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nn: Vector3, cc: Color):
		v.append_array([a, b, c, a, c, d])
		for i in 6:
			n.append(nn)
			col.append(cc)
	for y in range(k.y * CH, mini((k.y + 1) * CH, grid.ny)):
		var x := k.x * CW
		var end := mini(x + CW, grid.nx)
		while x < end:
			var i := y * grid.nx + x
			var dep := grid.depth[i]
			var fl := grid.flag[i]
			var x2 := x + 1
			while x2 < end and grid.depth[y * grid.nx + x2] == dep and grid.flag[y * grid.nx + x2] == fl:
				x2 += 1
			var cc := Color(1 if dep > 0 else 0, 1 if fl == 1 and dep == 0 else 0, 0)
			quad.call(Vector3(x * s, y * s, -dep), Vector3(x * s, (y + 1) * s, -dep), Vector3(x2 * s, (y + 1) * s, -dep), Vector3(x2 * s, y * s, -dep), Vector3.BACK, cc)
			if dep > 0:
				for q in [[Vector2i(x - 1, y), 0], [Vector2i(x2, y), 1]]:
					var o := grid.at(q[0])
					if o < dep:
						var xx := (x if q[1] == 0 else x2) * s
						var c2 := Color(1, 0, .75 if o == 0 and dep < .02 else 0.0)
						quad.call(Vector3(xx, y * s, -dep), Vector3(xx, (y + 1) * s, -dep), Vector3(xx, (y + 1) * s, -o), Vector3(xx, y * s, -o), Vector3(1 if q[1] == 0 else -1, 0, 0), c2)
				for xi in range(x, x2):
					for q in [[-1, 0], [1, 1]]:
						var o := grid.at(Vector2i(xi, y + q[0]))
						if o < dep:
							var yy: float = (y + q[1]) * s
							quad.call(Vector3(xi * s, yy, -dep), Vector3(xi * s, yy, -o), Vector3((xi + 1) * s, yy, -o), Vector3((xi + 1) * s, yy, -dep), Vector3(0, -q[0], 0), Color(1, 0, 0))
			x = x2
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	var tg := PackedFloat32Array()
	for i in v.size():
		tg.append_array([1, 0, 0, 1] if absf(n[i].x) < .5 else [0, 0, 1, 1])
	arr[Mesh.ARRAY_TANGENT] = tg
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if not _parts.has(k):
		var mi := MeshInstance3D.new()
		mi.material_override = _mat
		add_child(mi)
		_parts[k] = mi
	_parts[k].mesh = m

