extends SceneTree
## Хватает ли материалов: что тратит готовое решение и что обещает список заказа или практики.
func _init() -> void:
	var bad := 0
	var all := {}
	for d in range(1, 16):
		var j := Jobs.practice(d)
		if not j.has("kind"): all["день %d" % d] = [j, "give"]
	var o := Jobs.orders()
	for id in o: all[id] = [o[id], "need"]
	for k in all:
		var j: Dictionary = all[k][0]
		var s := Jobs.build(j, "brick")
		var had := s.cabs.keys()
		var use := {}
		var tally := func(i: String, n: float): use[i] = use.get(i, 0.0) + n
		for op in j.sol:
			var a: PackedStringArray = op.split(" ", false)
			var before := s.wall.depth.duplicate()
			var boxes: int = s.devs.values().filter(func(x): return x.t == "box68").size()
			Robot.step(s, op)
			boxes = s.devs.values().filter(func(x): return x.t == "box68").size() - boxes
			match a[0]:
				"dev":
					tally.call(a[2], 1)
					if a[2] != "box68" and boxes > 0: tally.call("box68", boxes)
				"mod": tally.call(a[2], 1)
				"set":
					if a[2] == "akb": tally.call("akb7", 1)
					if a[2] == "hdd": tally.call("hdd", 1)
				"cab":
					tally.call(a[2], s.cabs[a[1]].len)
					if a.size() > 5: tally.call("duct", s.cabs[a[1]].len - .3)
				"con":
					if a[1].begins_with("@") and a[2].begins_with("@"): tally.call("wago", .1)
					elif not a[1].begins_with("@"): tally.call(a[3] if a.size() > 3 else "puv_l", .3)
				"utp":
					if s.devs[a[3].get_slice(".", 0)].t != "rj": tally.call("plug45", .1)
			before = before
		var clean := Jobs.build(j, "brick")
		var give: Dictionary = Diag.bag(clean, Diag.broken(clean)) if j.has("diag") else j.get(all[k][1], {})
		for i in use:
			var common: bool = all[k][1] == "give" and i in ["wago", "puv_l", "puv_n", "puv_pe", "plug45"]
			if not common and give.get(i, 0) < use[i] - .001:
				bad += 1
				print("%s: %s нужно %.1f, есть %s" % [k, i, use[i], give.get(i, 0)])
	print("Материалы: не хватает в %d местах" % bad)
	quit()
