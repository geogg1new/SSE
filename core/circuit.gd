class_name Circuit
## Честный расчёт цепи методом узловых потенциалов.
## Провода без сопротивления склеиваются в узлы, автоматы и нагрузки это проводимости между узлами.

var _parent := {}
var branches := []           # [{a, b, g, tag}]
var fixed := {}              # имя узла -> напряжение источника
var volts := {}              # узел -> вольты после solve()
var amps := {}               # tag -> ток ветви


func root(n: String) -> String:
	if not _parent.has(n):
		_parent[n] = n
	while _parent[n] != n:
		_parent[n] = _parent[_parent[n]]
		n = _parent[n]
	return n


func join(a: String, b: String) -> void:
	_parent[root(a)] = root(b)


func same(a: String, b: String) -> bool:
	return root(a) == root(b)


func branch(a: String, b: String, ohm: float, tag: String) -> void:
	branches.append({"a": a, "b": b, "g": 1.0 / maxf(ohm, .001), "tag": tag})


func source(name: String, v: float) -> void:
	fixed[name] = v


func volt(n: String) -> float:
	return volts.get(root(n), 0.0)


func solve() -> void:
	volts.clear()
	amps.clear()
	var fix := {}
	for f in fixed:
		fix[root(f)] = fixed[f]
	var ids := {}
	for b in branches:
		for n in [root(b.a), root(b.b)]:
			if not fix.has(n) and not ids.has(n):
				ids[n] = ids.size()
	var n := ids.size()
	var m := []
	for i in n:
		var row := PackedFloat64Array()
		row.resize(n + 1)
		row[i] = 1e-9            # утечка на землю: висящий узел не ломает расчёт
		m.append(row)
	for b in branches:
		var a := root(b.a)
		var c := root(b.b)
		if a == c:
			continue
		for pair in [[a, c], [c, a]]:
			if ids.has(pair[0]):
				var i: int = ids[pair[0]]
				m[i][i] += b.g
				if ids.has(pair[1]):
					m[i][ids[pair[1]]] -= b.g
				else:
					m[i][n] += b.g * fix[pair[1]]
	for i in n:                  # метод Гаусса с выбором главного элемента
		var p := i
		for r in range(i + 1, n):
			if absf(m[r][i]) > absf(m[p][i]):
				p = r
		var t = m[i]
		m[i] = m[p]
		m[p] = t
		var top: PackedFloat64Array = m[i]
		for r in range(i + 1, n):
			var k: float = m[r][i] / top[i]
			if k != 0.0:
				var row: PackedFloat64Array = m[r]
				for c in range(i, n + 1):
					row[c] -= k * top[c]
				m[r] = row
	var x := PackedFloat64Array()
	x.resize(n)
	for i in range(n - 1, -1, -1):
		var s: float = m[i][n]
		for c in range(i + 1, n):
			s -= m[i][c] * x[c]
		x[i] = s / m[i][i]
	for k in ids:
		volts[k] = x[ids[k]]
	for k in fix:
		volts[k] = fix[k]
	for b in branches:
		amps[b.tag] = (volt(b.a) - volt(b.b)) * b.g
