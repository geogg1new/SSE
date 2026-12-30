extends Level
## Аудитория 101: лекция и тест.

const TEACHERS := ["te", "t2", "t3", "t4"]
const PUPILS := ["di", "ai", "sa"]
var head: Label3D            # тема на доске


func build(_a: Dictionary) -> void:
	room(Vector2(9.6, 7.4), 3.0, {"up": Color("#5a78c0"), "low": Color("#2c5a6a"), "floor": Color("#5b4a40"), "floor_tex": "planks"})
	Props.board(self, Vector3(4.8, 1.75, .02))
	head = Kit.text(self, Game.lesson(Game.lesson_id()).title, Vector3(4.8, 2.05, .09), .15, Color("#e6f2ea"), 0, true, 2.9)
	Kit.text(self, "I = U / R      P = U · I", Vector3(4.6, 1.6, .09), .16, Color("#ffd98a"))
	Props.table(self, Vector3(4.8, 0, 1.5), 0, Vector3(1.7, .78, .65))
	block(Vector2(4.8, 1.5), Vector2(1.7, .65))
	Kit.poster(self, "mug", Vector3(5.3, .92, 1.45), .2)
	Props.computer(self, Vector3(4.3, .81, 1.45), PI)
	for z in 3:
		for x in 3:
			var p := Vector2(2.0 + x * 2.7, 3.2 + z * 1.45)
			Props.desk(self, Vector3(p.x, 0, p.y), PI)
			block(p, Vector2(1.2, .55))
			Props.chair(self, Vector3(p.x, 0, p.y + .62), PI)
			if z != 1 or x != 1: spot("sit", Vector2(p.x, p.y + .58), PI, Vector2(p.x + .75, p.y + .6), PUPILS)
	Props.chair(self, Vector3(5.35, 0, .92), 0)
	spot("work", Vector2(4.2, .6), PI, Vector2.INF, TEACHERS)          # пишет на доске
	spot("sit", Vector2(5.35, .96), 0.0, Vector2(5.95, .85), TEACHERS)      # свой стул за своим столом
	spot("look", Vector2(3.6, .85), 0.0, Vector2.INF, TEACHERS)
	spot("look", Vector2(6.3, 2.35), 0.0, Vector2.INF, TEACHERS)
	spot("look", Vector2(8.6, 2.0), -.6)
	spot("clean", Vector2(1.0, 2.0), .4, Vector2.INF, ["ro"])
	for z in [2.4, 5.0]:
		Props.window(self, Vector3(9.58, 1.75, z), -PI / 2, 1.7)
		Props.radiator(self, Vector3(9.57, 0, z), -PI / 2)
	Kit.poster(self, "ohm", Vector3(1.6, 1.8, .03), .9)
	Kit.poster(self, "t568", Vector3(8.1, 1.8, .03), .9)
	Kit.poster(self, "beam", Vector3(.03, 1.8, 3.0), .9, PI / 2)
	Kit.poster(self, "order", Vector3(.03, 1.8, 5.0), .8, PI / 2)
	Props.door(self, Vector3(1.0, 0, 7.37), PI, Color("#2f6b8a"), "КОРИДОР")
	for q in [[2.4, 2.4], [7.2, 2.4], [2.4, 5.4], [7.2, 5.4]]: lamp(Vector3(q[0], 2.6, q[1]), 0, false, 2.4, q[1] < 3)
	entries = {"": [Vector2(1.0, 6.6), 0.0]}
	exit_point = Vector2(1.0, 6.9)
	use(Vector3(1.0, 1.2, 7.3), "В коридор", func(): get_parent().go("corridor", "class101"))
	use(Vector3(4.7, .9, 4.65), func(): return "Сесть: лекция начинается" if Game.phase() in ["theory", "law"] else "Твоя парта", start_lesson, 2.0)
	look(Vector3(4.8, 1.8, .1), "Доска", "board")


func start_lesson() -> void:
	var m: Main = get_parent()
	if not Game.phase() in ["theory", "law"]:
		Game.toast.emit("Лекция прошла. Дальше: " + Game.goal_text(), "think")
		return
	var lines: Array = Game.talk.lecture.get(str(Game.lesson_id()), ["Садись. Записывай. Телефон в рюкзак."])
	var u := m.talk(Game.teacher(), lines)
	u.then = func():
		var s := m.open(LessonUI.new())
		s.closed.connect(func():
			head.text = Game.lesson(Game.lesson_id()).title
			Game.toast.emit("Дальше: " + Game.goal_text(), "good"))
