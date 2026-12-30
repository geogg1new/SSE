class_name WallGrid
## Стена как сетка клеток 2.5 см. В каждой клетке глубина выреза.
## Штроба, отверстие и ниша это одно и то же: клетки, у которых глубина больше нуля.

const CELL := .025
const GROOVE := .03          # глубина штробы под кабель
const HOLE := .05            # глубина под подрозетник
const NICHE := .1            # глубина ниши под щиток

var w := 4.0
var h := 2.7
var nx := 160
var ny := 108
var mat := "brick"           # brick, concrete, block, logs
var bearing := false         # несущая: горизонтально штробить нельзя
var depth := PackedFloat32Array()
var flag := PackedByteArray()        # 1 заштукатурено, 2 прорез болгаркой
var hidden := []             # скрытые кабели: [{"pts": [Vector2..], "cut": false}]
var holes := []              # отверстия под подрозетники: [Vector2]
var ragged := 0              # клетки, выбитые мимо контура
var changed := {}            # клетки, которые надо перерисовать
var _hid := {}


func _init(width := 4.0, height := 2.7, material := "brick") -> void:
	w = width
	h = height
	mat = material
	nx = int(round(w / CELL))
	ny = int(round(h / CELL))
	depth.resize(nx * ny)
	flag.resize(nx * ny)


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < nx and c.y < ny


func idx(c: Vector2i) -> int:
	return c.y * nx + c.x


func cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


func center(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(.5, .5)) * CELL


func at(c: Vector2i) -> float:
	return depth[idx(c)] if inside(c) else 0.0


func set_depth(c: Vector2i, d: float) -> void:
	if inside(c):
		depth[idx(c)] = d
		changed[c] = true


## Клетки, которых касался инструмент: вырезанные и уже замазанные. По ним видно, сколько стены испорчено.
func touched() -> Dictionary:
	var out := {}
	for i in depth.size():
		if depth[i] > .004 or flag[i] > 0: out[Vector2i(i % nx, i / nx)] = true
	return out


## Клетка открыта для кабеля: вырезана и не заштукатурена.
func open(c: Vector2i) -> bool:
	return inside(c) and depth[idx(c)] >= .02


func add_hidden(pts: Array) -> void:
	hidden.append({"pts": pts, "cut": false})
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := int(a.distance_to(b) / (CELL * .5)) + 1
		for k in n + 1:
			_hid[cell(a.lerp(b, float(k) / n))] = hidden.size() - 1


## Номер скрытого кабеля в клетке или -1.
func hidden_at(c: Vector2i) -> int:
	return _hid.get(c, -1)


func hidden_distance(p: Vector2) -> float:
	var best := 99.0
	for hc in hidden:
		for i in hc.pts.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, hc.pts[i], hc.pts[i + 1])))
	return best


func line_cells(a: Vector2i, b: Vector2i) -> Array:
	var out := []
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in n + 1:
		out.append(a if n == 0 else Vector2i((Vector2(a).lerp(Vector2(b), float(i) / n)).round()))
	return out


func circle_cells(p: Vector2, r: float) -> Array:
	var out := []
	var c := cell(p)
	var n := int(ceil(r / CELL))
	for y in range(-n, n + 1):
		for x in range(-n, n + 1):
			var k := c + Vector2i(x, y)
			if inside(k) and center(k).distance_to(p) <= r:
				out.append(k)
	return out


func rect_cells(p: Vector2, s: Vector2) -> Array:
	var out := []
	var a := cell(p - s / 2 + Vector2(.004, .004))
	var b := cell(p + s / 2 - Vector2(.004, .004))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if inside(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


## Лопатка выбивает клетки вокруг точки, но не перескакивает прорез болгарки.
## Поэтому сначала режут контур, а уже потом долбят середину.
func chisel_cells(p: Vector2, r: float) -> Array:
	var start := cell(p)
	if not inside(start) or flag[idx(start)] == 2:
		return []
	var seen := {start: true}
	var queue := [start]
	while queue:
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var k: Vector2i = c + d
			if inside(k) and not seen.has(k) and flag[idx(k)] != 2 and center(k).distance_to(p) <= r:
				seen[k] = true
				queue.append(k)
	return seen.keys()


## Путь кабеля по вырезанным клеткам (поиск в ширину). from и to это клетки приборов.
func route(from: Array, to: Array) -> Array:
	var goal := {}
	for c in to:
		goal[c] = true
	var prev := {}
	var queue := []
	for c in from:
		prev[c] = c
		queue.append(c)
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		if goal.has(c):
			var path := [c]
			while prev[c] != c:
				c = prev[c]
				path.push_front(c)
			return path
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var k: Vector2i = c + d
			if not prev.has(k) and (open(k) or goal.has(k)):
				prev[k] = c
				queue.append(k)
	return []


func to_dict() -> Dictionary:
	return {"w": w, "h": h, "mat": mat, "bearing": bearing, "depth": depth, "flag": flag, "hidden": hidden, "holes": holes, "ragged": ragged}


static func from_dict(d: Dictionary) -> WallGrid:
	var g := WallGrid.new(d.w, d.h, d.mat)
	g.bearing = d.bearing
	g.depth = d.depth
	g.flag = d.flag
	g.holes = d.holes
	g.ragged = d.ragged
	for x in d.hidden:
		g.add_hidden(x.pts)
		g.hidden[-1].cut = x.cut
	return g
