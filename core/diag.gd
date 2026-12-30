class_name Diag
## Диагноз по переписке. Клиент отвечает по настоящему состоянию своей стены, а не по сценарию.

const BURN := ["breaker1", "breaker2", "rcd", "dif"]
const DEVICE := ["lampw", "lampc", "chand", "strip12", "cam", "lockm", "locke", "ppsu", "psu12", "router", "swpoe", "nvr", "ctrl"]


static func truth(s: Site, q: String) -> bool:
	var burnt := func(types: Array) -> bool: return s.devs.values().any(func(d): return d.t in types and d.burnt)
	match q:
		"others": return not s.devs.values().any(func(d): return d.t == "breaker2" and d.burnt)
		"breaker": return burnt.call(BURN)
		"socket": return burnt.call(["socket"])
		"cable": return s.cabs.values().any(func(c): return c.broken)
		"device": return burnt.call(DEVICE)
		"led": return s.devs.values().any(func(d): return d.st.get("hung", false))
		"short": return burnt.call(BURN + ["socket"])
	return false


## Из чего можно собрать смету: всё, что висит у клиента и может выйти из строя.
static func parts(s: Site) -> Array:
	var out := []
	for d in s.devs.values():
		if (d.t in BURN or d.t in DEVICE or d.t == "socket") and not d.item in out: out.append(d.item)
	for c in s.cabs.values():
		if c.a != "f" and not c.item in out: out.append(c.item)
	return out


## Что покупать под одну строку сметы. Новый кабель кладут в кабель-канал, витой паре нужны коннекторы, автомату перемычка.
static func pack(s: Site, item: String) -> Dictionary:
	var it := Parts.item(item)
	if not it.has("cores"): return {item: 1}.merged({"ppsu": {"akb7": 1}, "cam": {"plug45": 1}, "breaker1": {"puv_l": 1}, "breaker2": {"puv_l": 1, "puv_n": 1}}.get(it.t, {}))
	var m := 0.0
	for c in s.cabs.values():
		if c.item == item: m = maxf(m, c.len)
	var out := {item: ceili(m) + 1, "duct": ceili(m) + 1}
	if it.get("utp", 0): out["plug45"] = 1
	return out


## Что сломано на самом деле.
static func broken(s: Site) -> Array:
	var out := []
	for d in s.devs.values():
		if d.burnt and not d.item in out: out.append(d.item)
	for c in s.cabs.values():
		if c.broken and not c.item in out: out.append(c.item)
	return out


static func bag(s: Site, items: Array) -> Dictionary:
	var out := {}
	for i in items:
		var p := pack(s, i)
		for k in p: out[k] = out.get(k, 0) + p[k]
	return out


static func price(b: Dictionary) -> int:
	var n := 0.0
	for k in b: n += Parts.item(k).p * b[k]
	return int(n)
