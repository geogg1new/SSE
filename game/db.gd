extends Node
## База данных игры (SQLite). Вся работа с таблицами собрана только здесь:
## остальные скрипты не знают SQL, они вызывают функции этого файла.

const SCHEMA := [
	"""CREATE TABLE IF NOT EXISTS players (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		name TEXT NOT NULL,
		day INTEGER NOT NULL DEFAULT 1 CHECK (day BETWEEN 1 AND 15),
		stage INTEGER NOT NULL DEFAULT 0,
		status TEXT NOT NULL DEFAULT 'active',
		state TEXT NOT NULL DEFAULT '{}',
		created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')),
		played_at TEXT NOT NULL DEFAULT (datetime('now','localtime')))""",
	"""CREATE TABLE IF NOT EXISTS subjects (
		day INTEGER PRIMARY KEY,
		title TEXT NOT NULL)""",
	"""CREATE TABLE IF NOT EXISTS questions (
		id TEXT PRIMARY KEY,
		day INTEGER NOT NULL REFERENCES subjects(day),
		text TEXT NOT NULL,
		options TEXT NOT NULL,
		explanation TEXT NOT NULL,
		critical INTEGER NOT NULL DEFAULT 0)""",
	"""CREATE TABLE IF NOT EXISTS grades (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		player_id INTEGER NOT NULL REFERENCES players(id) ON DELETE CASCADE,
		day INTEGER NOT NULL REFERENCES subjects(day),
		kind TEXT NOT NULL CHECK (kind IN ('practice','rk1','rk2')),
		score REAL NOT NULL CHECK (score BETWEEN 0 AND 100),
		UNIQUE (player_id, day, kind))""",
	"""CREATE TABLE IF NOT EXISTS answers (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		player_id INTEGER NOT NULL REFERENCES players(id) ON DELETE CASCADE,
		question_id TEXT NOT NULL REFERENCES questions(id),
		is_correct INTEGER NOT NULL,
		answered_at TEXT NOT NULL DEFAULT (datetime('now','localtime')))""",
	"""CREATE TABLE IF NOT EXISTS violations (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		player_id INTEGER NOT NULL REFERENCES players(id) ON DELETE CASCADE,
		day INTEGER NOT NULL REFERENCES subjects(day),
		description TEXT NOT NULL,
		critical INTEGER NOT NULL DEFAULT 0)""",
	"""CREATE TABLE IF NOT EXISTS orders (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		player_id INTEGER NOT NULL REFERENCES players(id) ON DELETE CASCADE,
		day INTEGER NOT NULL,
		client TEXT NOT NULL,
		job TEXT NOT NULL,
		score REAL NOT NULL,
		stars INTEGER NOT NULL CHECK (stars BETWEEN 1 AND 5),
		pay INTEGER NOT NULL,
		review TEXT NOT NULL)""",
	"""CREATE TABLE IF NOT EXISTS npc_memory (
		player_id INTEGER NOT NULL REFERENCES players(id) ON DELETE CASCADE,
		npc TEXT NOT NULL,
		opinion REAL NOT NULL DEFAULT 0,
		memory TEXT NOT NULL DEFAULT '[]',
		PRIMARY KEY (player_id, npc))""",
]

var _db: SQLite


func _ready() -> void:
	open("user://sse3d.db")


func open(path: String) -> void:
	if _db:
		_db.close_db()
	_db = SQLite.new()
	_db.path = path
	_db.foreign_keys = true
	_db.verbosity_level = SQLite.QUIET
	if not _db.open_db():
		push_error("Не удалось открыть базу: " + _db.error_message)
		return
	for sql in SCHEMA:
		run(sql)


## Выполняет запрос и возвращает строки. Значения передаются отдельно от SQL
## (знаки "?"), поэтому имя игрока не может сломать запрос (защита от SQL injection).
func run(sql: String, args: Array = []) -> Array:
	if not _db.query_with_bindings(sql, args):
		push_error("SQL: " + _db.error_message)
		return []
	return _db.query_result


## Переносит темы и вопросы из data/course.json в базу при каждом запуске.
func load_course(days: Array) -> void:
	run("BEGIN")
	for d in days:
		run("INSERT INTO subjects(day,title) VALUES(?,?) ON CONFLICT(day) DO UPDATE SET title=excluded.title",
			[int(d.day), d.title])
		for i in d.questions.size():
			var q: Dictionary = d.questions[i]
			run("""INSERT INTO questions(id,day,text,options,explanation,critical) VALUES(?,?,?,?,?,?)
				ON CONFLICT(id) DO UPDATE SET text=excluded.text, options=excluded.options,
				explanation=excluded.explanation, critical=excluded.critical""",
				["d%d_q%d" % [d.day, i + 1], int(d.day), q.q, JSON.stringify(q.a), q.why, int(q.get("critical", false))])
	run("COMMIT")


# --- Игроки ---

func create_player(player_name: String) -> int:
	run("INSERT INTO players(name) VALUES(?)", [player_name])
	return run("SELECT last_insert_rowid() AS id")[0].id


func get_player(id: int) -> Dictionary:
	var rows := run("SELECT * FROM players WHERE id=?", [id])
	return rows[0] if rows else {}


func last_active_player() -> Dictionary:
	var rows := run("SELECT * FROM players WHERE status='active' ORDER BY played_at DESC, id DESC LIMIT 1")
	return rows[0] if rows else {}


func save_progress(id: int, day: int, stage: int, status: String, state: Dictionary) -> void:
	run("UPDATE players SET day=?, stage=?, status=?, state=?, played_at=datetime('now','localtime') WHERE id=?",
		[day, stage, status, JSON.stringify(state), id])


# --- Заказы и память NPC ---

func add_order(id: int, o: Dictionary) -> void:
	run("INSERT INTO orders(player_id,day,client,job,score,stars,pay,review) VALUES(?,?,?,?,?,?,?,?)",
		[id, o.day, o.client, o.job, o.score, o.stars, o.pay, o.review])


func get_orders(id: int) -> Array:
	return run("SELECT * FROM orders WHERE player_id=? ORDER BY id DESC", [id]).duplicate(true)


func save_npc(id: int, npc: String, d: Dictionary) -> void:
	run("""INSERT INTO npc_memory(player_id,npc,opinion,memory) VALUES(?,?,?,?)
		ON CONFLICT(player_id,npc) DO UPDATE SET opinion=excluded.opinion, memory=excluded.memory""",
		[id, npc, d.opinion, JSON.stringify(d.memory)])


func load_npc(id: int, npc: String) -> Dictionary:
	var r := run("SELECT opinion, memory FROM npc_memory WHERE player_id=? AND npc=?", [id, npc])
	return {"opinion": r[0].opinion, "memory": JSON.parse_string(r[0].memory)} if r else {}


# --- Оценки, ответы, нарушения ---

func set_grade(id: int, day: int, kind: String, score: float) -> void:
	run("""INSERT INTO grades(player_id,day,kind,score) VALUES(?,?,?,?)
		ON CONFLICT(player_id,day,kind) DO UPDATE SET score=excluded.score""", [id, day, kind, score])


func get_grades(id: int) -> Array:
	return run("SELECT day,kind,score FROM grades WHERE player_id=? ORDER BY day", [id])


func add_answer(id: int, question_id: String, correct: bool) -> void:
	run("INSERT INTO answers(player_id,question_id,is_correct) VALUES(?,?,?)", [id, question_id, int(correct)])


func add_violation(id: int, day: int, text: String, critical: bool) -> void:
	run("INSERT INTO violations(player_id,day,description,critical) VALUES(?,?,?,?)", [id, day, text, int(critical)])


func count_violations(id: int) -> int:
	return run("SELECT COUNT(*) AS n FROM violations WHERE player_id=?", [id])[0].n


# --- Вопросы ---

## Вопросы по темам дней from_day..to_day и урока also. Сначала те, на которые игрок отвечал реже всего.
func get_questions(id: int, from_day: int, to_day: int, limit: int, also := 0) -> Array:
	var rows := run("""SELECT q.*, (SELECT COUNT(*) FROM answers a WHERE a.question_id=q.id AND a.player_id=?) AS seen
		FROM questions q WHERE day BETWEEN ? AND ? OR day=? ORDER BY seen, RANDOM() LIMIT ?""", [id, from_day, to_day, also, limit])
	var out := []
	for r in rows:
		var q: Dictionary = r.duplicate()
		q.options = JSON.parse_string(r.options)
		out.append(q)
	return out
