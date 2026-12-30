class_name Npc
extends Person
## NPC в 3D-мире: исполняет то, что решил Brain. Ходит по сетке, занимает места, говорит облачком.

const WALK := 1.25
var brain: Brain
var level: Level
var spot := {}
var path := PackedVector2Array()
var goal_pose := "stand"
var bubble: Label3D
var bubble_bg: MeshInstance3D
var hold_t := 0.0            # сколько секунд ещё держать реакцию
var errand := ""             # fix: идёт к рубильнику, leave: уходит
var fixed := false           # стоит на месте и не живёт своей жизнью
var talking := false         # говорит с игроком
var watch_t := 0.0
var _blocked := 0.0


func start(id: String, lv: Level) -> Npc:
	level = lv
	setup(id)
	brain = Brain.new(id, Game.day)
	brain.load_dict(DB.load_npc(Game.player_id, id))
	bubble = Kit.text(self, "", Vector3(0, 1.95, 0), .085, Kit.INK, 0, false, 1.7)
	bubble.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	bubble.outline_size = 34
	bubble.outline_modulate = Color("#f5f2e6")
	bubble.visible = false
	return self


func say(t: String, sec := 0.0) -> void:
	if t == "": return
	bubble.text = t
	bubble.visible = true
	hold_t = maxf(hold_t, 0)
	talk_t = sec if sec > 0 else clampf(t.length() * .06, 1.6, 6)
	var me := talk_t + .8
	Sfx.play("blip", -14, .8 + fmod(absf(who.hash() * .001), .6))
	get_tree().create_timer(me).timeout.connect(func(): if is_instance_valid(self) and bubble.text == t: bubble.visible = false)


func _process(dt: float) -> void:
	super(dt)
	if get_tree().paused: return
	var pl := level.player.global_position if level.player else Vector3(0, 0, 99)
	var d := pl.distance_to(global_position)
	if brain:
		brain.tick(dt / 1.5)
	mood = clampf(brain.opinion / 12.0, -1, 1) if hold_t <= 0 else mood
	if talking:
		speed = 0
		look_at_pos = pl + Vector3(0, 1.6, 0)
		_turn(pl, dt)
		return
	if hold_t > 0:
		hold_t -= dt
		speed = 0
		if hold_t <= 0:
			pose = "stand"
			look_at_pos = null
		return
	look_at_pos = pl + Vector3(0, 1.6, 0) if d < 2.6 and pose != "sleep" else null
	if d < 2.4 and path.is_empty() and errand == "":
		var r := brain.react("near", d, {"day": Game.day})
		if r: say(r.say)
	if path.size() > 0:
		_walk(dt, pl)
		return
	speed = 0
	if errand == "leave":
		level.gone(self)
		return
	if errand == "fix":
		errand = ""
		level.npc_at_switch(self)
		return
	if fixed:
		return
	if spot:
		if not brain.busy():
			_free()
			brain.act = {}
		else:
			pose = goal_pose
			if spot.has("face"): _turn_yaw(spot.face, dt)
			if goal_pose in ["sit", "sleep"]:
				global_position = global_position.lerp(Vector3(spot.pos.x, 0, spot.pos.y), dt * 6)
			_watch(dt, d)
			return
	pose = "stand"
	_choose()


## Любопытные подходят смотреть, как ты работаешь, и комментируют.
func _watch(dt: float, d: float) -> void:
	watch_t -= dt
	if watch_t < 0 and spot.kind == "look" and level.work and level.work.busy_recently() and d < 5:
		watch_t = randf_range(25, 45)
		say(brain.line("watch"))


func _choose() -> void:
	var opts := []
	var me := Vector2(position.x, position.z)
	for s in level.spots:
		opts.append({"id": s.id, "kind": s.kind, "dist": me.distance_to(s.pos), "free": s.user == null, "only": s.get("only", Brain.TRAIT.keys())})
	var best := brain.choose(opts)
	if best.is_empty():
		hold_t = 2
		return
	for s in level.spots:
		if s.id == best.id:
			spot = s
			s.user = self
	brain.begin(spot)
	goal_pose = Brain.KINDS[spot.kind].pose
	go(spot.get("stand", spot.pos))
	if spot.kind == "chat":
		level.chat_arrived(self)


func _free() -> void:
	if spot: spot.user = null
	spot = {}


func go(to: Vector2) -> void:
	pose = "stand"
	path = level.find_path(Vector2(position.x, position.z), to)


func _walk(dt: float, pl: Vector3) -> void:
	var me := Vector2(position.x, position.z)
	var t := path[0]
	var dir := t - me
	if dir.length() < .12:
		path.remove_at(0)
		_blocked = 0
		return
	var ahead := Vector3(dir.normalized().x, 0, dir.normalized().y)
	if (pl - global_position).length() < .75 and (pl - global_position).normalized().dot(ahead) > .5:
		speed = 0
		_blocked += dt
		look_at_pos = pl + Vector3(0, 1.6, 0)
		if _blocked > 1.5 and brain.once("excuse"): say("Дай пройти, а?")
		if _blocked < 3: return
	var k := WALK * (1.7 if errand == "fix" or pose == "panic" else 1.0)
	speed = k
	position += ahead * minf(k * dt, dir.length())
	_turn(global_position + ahead, dt)


func _turn(to: Vector3, dt: float) -> void:
	var v := to - global_position
	_turn_yaw(atan2(v.x, v.z), dt)


func _turn_yaw(y: float, dt: float) -> void:
	rotation.y = lerp_angle(rotation.y, y, 1 - exp(-dt * 8))


## Событие рядом: шум, пыль, темнота, удар током, хорошая работа.
func event(ev: String, pos: Vector3) -> void:
	if errand != "" or talking: return
	var r := brain.react(ev, pos.distance_to(global_position), {"day": Game.day})
	if r.is_empty(): return
	say(r.say)
	look_at_pos = pos + Vector3(0, 1.4, 0)
	match r.do:
		"ears":
			pose = "ears"
			hold_t = 2.5
			mood = -1
		"cough":
			pose = "arms"
			hold_t = 2
			mood = -1
		"panic":
			pose = "panic"
			hold_t = 4
		"help":
			_free()
			brain.act = {}
			go(Vector2(pos.x, pos.z) + Vector2(.7, .9))
		"fix":
			_free()
			brain.act = {}
			errand = "fix"
			go(level.switch_spot())
		"look":
			if spot and goal_pose == "sit": return
			hold_t = 2


func save_memory() -> void:
	if Game.player_id: DB.save_npc(Game.player_id, who, brain.to_dict())
