class_name Parts
## Каталог деталей и устройство каждого типа прибора: размер, крепление, клеммы.
## Здесь только данные. Как прибор выглядит, решает view/device_view.gd.

## mount: hole = в отверстие, box = в подрозетник, wall = на стену, niche = щиток, rail = на DIN-рейку, ceil = под потолок
## term: имя -> место на приборе в метрах (x вправо, y вверх)
const T := {
	"feed": {"n": "Ввод 230 В", "size": Vector2(.26, .3), "mount": "wall", "term": {"L": Vector2(-.07, -.1), "N": Vector2(0, -.1), "PE": Vector2(.07, -.1)}},
	"bat12": {"size": Vector2(.2, .16), "mount": "wall", "term": {"+": Vector2(-.05, .06), "-": Vector2(.05, .06)}},
	"box68": {"size": Vector2(.075, .075), "mount": "hole", "term": {}},
	"socket": {"size": Vector2(.085, .085), "mount": "box", "term": {"L": Vector2(-.026, -.012), "PE": Vector2(0, -.026), "N": Vector2(.026, -.012)}},
	"sw1": {"size": Vector2(.085, .085), "mount": "box", "term": {"IN": Vector2(0, .024), "OUT": Vector2(0, -.024)}},
	"sw2": {"size": Vector2(.085, .085), "mount": "box", "term": {"IN": Vector2(0, .024), "O1": Vector2(-.022, -.022), "O2": Vector2(.022, -.022)}},
	"swpass": {"size": Vector2(.085, .085), "mount": "box", "term": {"IN": Vector2(0, .024), "O1": Vector2(-.022, -.022), "O2": Vector2(.022, -.022)}},
	"rj": {"size": Vector2(.085, .085), "mount": "box", "term": {"P": Vector2(0, 0)}},
	"jbox": {"size": Vector2(.16, .16), "mount": "wall", "term": {
		"A1": Vector2(-.055, .045), "A2": Vector2(-.035, .045), "A3": Vector2(-.015, .045), "A4": Vector2(-.055, .02),
		"B1": Vector2(.015, .045), "B2": Vector2(.035, .045), "B3": Vector2(.055, .045), "B4": Vector2(.055, .02),
		"C1": Vector2(-.055, -.025), "C2": Vector2(-.035, -.025), "C3": Vector2(-.015, -.025), "C4": Vector2(-.055, -.05),
		"D1": Vector2(.015, -.025), "D2": Vector2(.035, -.025), "D3": Vector2(.055, -.025), "D4": Vector2(.055, -.05)}},
	"lampw": {"size": Vector2(.16, .22), "mount": "wall", "term": {"L": Vector2(-.04, -.05), "N": Vector2(0, -.05), "PE": Vector2(.04, -.05)}},
	"lampc": {"size": Vector2(.3, .1), "mount": "ceil", "term": {"L": Vector2(-.05, 0), "N": Vector2(0, 0), "PE": Vector2(.05, 0)}},
	"chand": {"size": Vector2(.4, .1), "mount": "ceil", "term": {"L1": Vector2(-.075, 0), "L2": Vector2(-.025, 0), "N": Vector2(.025, 0), "PE": Vector2(.075, 0)}},
	"lamp12": {"size": Vector2(.12, .16), "mount": "wall", "term": {"+": Vector2(-.03, -.05), "-": Vector2(.03, -.05)}},
	"strip12": {"size": Vector2(.7, .05), "mount": "wall", "term": {"+": Vector2(-.3, 0), "-": Vector2(-.26, 0)}},
	"psu12": {"size": Vector2(.2, .1), "mount": "wall", "term": {"L": Vector2(-.08, -.02), "N": Vector2(-.05, -.02), "+": Vector2(.05, -.02), "-": Vector2(.08, -.02)}},
	"ppsu": {"size": Vector2(.26, .2), "mount": "wall", "term": {"L": Vector2(-.1, -.06), "N": Vector2(-.065, -.06), "PE": Vector2(-.03, -.06), "+": Vector2(.06, -.06), "-": Vector2(.1, -.06)}},
	"panel12": {"size": Vector2(.32, .3), "mount": "niche", "rows": 1, "mods": 12},
	"panel24": {"size": Vector2(.32, .45), "mount": "niche", "rows": 2, "mods": 12},
	"breaker1": {"w": 1, "mount": "rail", "term": {"IN": Vector2(0, .034), "OUT": Vector2(0, -.034)}},
	"breaker2": {"w": 2, "mount": "rail", "term": {"L": Vector2(-.009, .034), "N": Vector2(.009, .034), "OL": Vector2(-.009, -.034), "ON": Vector2(.009, -.034)}},
	"rcd": {"w": 2, "mount": "rail", "term": {"L": Vector2(-.009, .034), "N": Vector2(.009, .034), "OL": Vector2(-.009, -.034), "ON": Vector2(.009, -.034)}},
	"dif": {"w": 2, "mount": "rail", "term": {"L": Vector2(-.009, .034), "N": Vector2(.009, .034), "OL": Vector2(-.009, -.034), "ON": Vector2(.009, -.034)}},
	"vrel": {"w": 2, "mount": "rail", "term": {"L": Vector2(-.009, .034), "N": Vector2(.009, .034), "OL": Vector2(0, -.034)}},
	"meter": {"w": 4, "mount": "rail", "term": {"L": Vector2(-.027, .034), "N": Vector2(.027, .034), "OL": Vector2(-.027, -.034), "ON": Vector2(.027, -.034)}},
	"psudin": {"w": 3, "mount": "rail", "term": {"L": Vector2(-.018, .034), "N": Vector2(.018, .034), "+": Vector2(-.018, -.034), "-": Vector2(.018, -.034)}},
	"dinsock": {"w": 3, "mount": "rail", "term": {"L": Vector2(-.018, .034), "PE": Vector2(0, .034), "N": Vector2(.018, .034)}},
	"swpoe": {"size": Vector2(.3, .09), "mount": "wall", "plug": true, "term": {"P1": Vector2(-.11, -.01), "P2": Vector2(-.06, -.01), "P3": Vector2(-.01, -.01), "P4": Vector2(.04, -.01), "UP": Vector2(.1, -.01)}},
	"swit": {"size": Vector2(.3, .09), "mount": "wall", "plug": true, "term": {"P1": Vector2(-.11, -.01), "P2": Vector2(-.06, -.01), "P3": Vector2(-.01, -.01), "P4": Vector2(.04, -.01), "UP": Vector2(.1, -.01)}},
	"router": {"size": Vector2(.26, .1), "mount": "wall", "plug": true, "term": {"WAN": Vector2(-.09, -.02), "L1": Vector2(-.02, -.02), "L2": Vector2(.03, -.02), "L3": Vector2(.08, -.02)}},
	"ont": {"size": Vector2(.2, .1), "mount": "wall", "plug": true, "term": {"LAN": Vector2(.04, -.02)}},
	"nvr": {"size": Vector2(.32, .1), "mount": "wall", "plug": true, "term": {"P": Vector2(.1, -.02)}},
	"pc": {"size": Vector2(.4, .3), "mount": "wall", "plug": true, "term": {"P": Vector2(.12, -.11)}},
	"cam": {"size": Vector2(.12, .12), "mount": "wall", "term": {"P": Vector2(0, -.02)}},
	"cbox": {"size": Vector2(.14, .14), "mount": "wall", "term": {}},
	"signcam": {"size": Vector2(.2, .14), "mount": "wall", "term": {}},
	"ctrl": {"size": Vector2(.24, .18), "mount": "wall", "term": {"12V": Vector2(-.09, .06), "GND": Vector2(-.06, .06), "D0": Vector2(0, .06), "D1": Vector2(.03, .06),
		"LOCK": Vector2(-.09, -.06), "COM": Vector2(-.06, -.06), "EXIT": Vector2(.03, -.06), "EG": Vector2(.06, -.06), "DS": Vector2(.09, -.06)}},
	"reader": {"size": Vector2(.08, .13), "mount": "wall", "term": {"12V": Vector2(-.024, -.03), "GND": Vector2(-.008, -.03), "D0": Vector2(.008, -.03), "D1": Vector2(.024, -.03)}},
	"lockm": {"size": Vector2(.25, .06), "mount": "wall", "term": {"+": Vector2(-.09, 0), "-": Vector2(.09, 0)}},
	"locke": {"size": Vector2(.12, .1), "mount": "wall", "term": {"+": Vector2(-.03, 0), "-": Vector2(.03, 0)}},
	"turn": {"size": Vector2(.3, .2), "mount": "wall", "term": {"12V": Vector2(-.1, .03), "GND": Vector2(-.05, .03), "+": Vector2(.05, .03), "-": Vector2(.1, .03)}},
	"exitb": {"size": Vector2(.085, .085), "mount": "wall", "term": {"1": Vector2(-.02, -.02), "2": Vector2(.02, -.02)}},
	"emerg": {"size": Vector2(.1, .1), "mount": "wall", "term": {"1": Vector2(-.025, -.025), "2": Vector2(.025, -.025)}},
	"firem": {"size": Vector2(.12, .09), "mount": "wall", "term": {"1": Vector2(-.03, -.02), "2": Vector2(.03, -.02)}},
	"reed": {"size": Vector2(.08, .04), "mount": "wall", "term": {"1": Vector2(-.02, 0), "2": Vector2(.02, 0)}},
}
const MOD := .0178           # ширина одного модуля на рейке, м
const FEED_ITEM := {"id": "feed", "n": "Ввод 230 В", "t": "feed", "p": 0, "u": "шт", "c": "", "d": ""}
const NET := ["swpoe", "swit", "router", "ont", "nvr", "pc", "cam", "rj"]

static var _items := {}
static var order := []


static func items() -> Dictionary:
	if _items.is_empty():
		for it in JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json")):
			_items[it.id] = it
			order.append(it.id)
		_items["feed"] = FEED_ITEM
	return _items


static func item(id: String) -> Dictionary:
	return items()[id]


## Клеммы прибора: словарь имя -> место. У щитка это шины N и PE.
static func terms(t: String) -> Dictionary:
	if not t.begins_with("panel"):
		return T[t].term
	var h: float = T[t].size.y
	var d := {}
	for i in 8:
		d["N%d" % (i + 1)] = Vector2(-.13 + i * .015, -h / 2 + .035)
		d["PE%d" % (i + 1)] = Vector2(.025 + i * .015, -h / 2 + .035)
	return d


static func size(t: String) -> Vector2:
	return T[t].size if T[t].has("size") else Vector2(T[t].w * MOD, .085)


static func color(core: String) -> Color:
	return {"кор": Color("#9a5428"), "син": Color("#2f7bff"), "ж/з": Color("#c9d93a"), "чёр": Color("#23262f"), "сер": Color("#8d95a3"),
		"крас": Color("#e2413a"), "зел": Color("#2fae66"), "бел": Color("#f1f3f7"), "жёл": Color("#f1c232"), "ор": Color("#f08a24"),
		"б-ор": Color("#ffd2a3"), "б-зел": Color("#a9ecc6"), "б-син": Color("#a9c8ff"), "б-кор": Color("#d9b79c")}.get(core, Color.WHITE)
