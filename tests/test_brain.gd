extends SceneTree
## Автотест поведения: голодный идёт есть, плакат останавливает Диму, события запоминаются.
var bad := 0
func ok(c: bool, t: String) -> void:
	if not c:
		bad += 1
		print("ПРОВАЛ: ", t)
func _init() -> void:
	var spots := [{"id": 0, "kind": "sit", "dist": 2, "free": true}, {"id": 1, "kind": "eat", "dist": 5, "free": true}, {"id": 2, "kind": "chat", "dist": 3, "free": true}, {"id": 3, "kind": "work", "dist": 2, "free": true}]
	var b := Brain.new("di", 1)
	b.needs = {"food": .05, "rest": .9, "social": .9, "fun": .9, "duty": .9}
	ok(b.choose(spots).kind == "eat", "голодный идёт есть")
	b.needs = {"food": .9, "rest": .9, "social": .05, "fun": .5, "duty": .9}
	ok(b.choose(spots).kind == "chat", "одинокий идёт болтать")
	spots[2].free = false
	ok(b.choose(spots).kind != "chat", "занятое место не выбирает")
	ok(b.react("dark", 3, {"day": 1}).do == "fix", "Дима идёт к рубильнику")
	ok(b.at_switch(false).flip and not b.at_switch(true).flip, "плакат останавливает")
	ok(Brain.new("ai").react("dark", 3).do != "fix", "Айгерим рубильник не трогает")
	ok(b.recall(2) in Brain.SAY.remember_dark.di, "назавтра вспоминает темноту")
	ok(b.recall(2) not in Brain.SAY.remember_dark.di, "второй раз не повторяет")
	var g := Brain.new("gu")
	var angry := false
	for i in 40: angry = angry or g.react("noise", 2, {"day": 1}).get("say", "") != "" and g.opinion < 0
	ok(angry, "вахтёр злится на долгий шум")
	# неделя жизни: никто не застревает на одном занятии и не умирает с голоду
	for id in ["di", "ai", "sa", "te"]:
		b = Brain.new(id, 5)
		var seen := {}
		spots[2].free = true
		var low := 1.0
		for m in 3000:
			b.tick(1)
			if not b.busy():
				b.begin(b.choose(spots + [{"id": 4, "kind": "phone", "dist": 3, "free": true}]))
				seen[b.act.kind] = true
			if m > 200: low = minf(low, b.needs.food)
		ok(seen.size() >= 4, "%s меняет занятия: %s" % [id, seen.keys()])
		ok(low > .02, "%s ест вовремя, минимум %.2f" % [id, low])
	for d in range(1, 16):
		for ph in ["theory", "practice", "free"]:
			for id in Brain.TRAIT:
				if not id.begins_with("c"): Brain.place(id, d, ph, 600)
	print("Поведение: провалов ", bad)
	quit(1 if bad else 0)
