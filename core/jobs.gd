class_name Jobs
## Все задания: 15 практик семестра и заказы LOX. pre готовит стену, sol показывает одно рабочее решение
## (по нему автотест доказывает, что задание выполнимо), goals проверяет Checker.

static func panel(fx := .3, px := .85) -> Array:
	return ["dev f feed %s 1.5" % fx, "dev p box12out %s 1.6" % px, "cab cf vvg6 f p duct",
		"mod q1 c25x2 p 0", "mod u1 rcd30 p 2", "mod a1 c16 p 5", "mod a2 c10 p 7",
		"end cf a f.L f.N f.PE", "end cf b q1.L q1.N p.PE1", "con q1.OL u1.L", "con q1.ON u1.N puv_n",
		"con u1.OL a1.IN", "con a1.IN a2.IN", "con u1.ON p.N1 puv_n",
		"set q1 on 1", "set u1 on 1", "set a1 on 1", "set a2 on 1"]


## Живая розетка для оборудования.
static func live(x: float, y: float) -> Array:
	return ["dev s0 sock %s %s" % [x, y], "cab c0 vvg25 p s0", "end c0 a a1.OUT p.N3 p.PE3", "end c0 b s0.L s0.N s0.PE"]


const LIGHT := ["dev j jbox 2.2 2.2", "dev s sw1 2.2 0.9", "dev l lampw 3.0 2.1", "cab c1 vvg15 p j", "cab c2 vvg215 j s", "cab c3 vvg15 j l",
	"end c1 a a2.OUT p.N2 p.PE2", "end c1 b j.A1 j.B1 j.C1", "end c2 a j.A2 j.D1", "end c2 b s.IN s.OUT", "end c3 a j.D2 j.B2 j.C2", "end c3 b l.L l.N l.PE"]
const PANEL_NEW := ["dev p box12in 1.1 1.5", "cab cf vvg6 f p", "mod q1 c25x2 p 0", "mod u1 rcd30 p 2", "mod a1 c16 p 5",
	"end cf a f.L f.N f.PE", "end cf b q1.L q1.N p.PE1", "con q1.OL u1.L", "con q1.ON u1.N puv_n", "con u1.OL a1.IN", "con u1.ON p.N1 puv_n",
	"set q1 on 1", "set u1 on 1", "set a1 on 1", "set f on 1"]
const CHAND := ["dev j jbox 2.0 2.2", "dev s sw2 2.0 0.9", "dev h chand 2.9 2.67", "cab c1 vvg15 p j", "cab c2 vvg515 j s", "cab c3 vvg515 j h",
	"end c1 a a2.OUT p.N2 p.PE2", "end c1 b j.A1 j.B1 j.C1", "end c2 a j.A2 - - j.D1 -", "end c2 b s.IN - - s.O1 s.O2",
	"end c3 a - j.B2 j.C2 j.D2 -", "con @c2.a.4 @c3.a.4 wago", "end c3 b - h.N h.PE h.L1 h.L2"]
const SKUD := ["dev r reader 0.5 1.2", "dev k ctrl 2.4 2.3", "dev b exitb 2.1 1.1", "dev z lockm 1.3 2.1", "dev ps ppsu 3.0 2.3", "dev fr firem 1.95 2.4",
	"cab c1 vvg15 p ps duct", "end c1 a a2.OUT p.N2 p.PE2", "end c1 b ps.L ps.N ps.PE", "set ps akb 1",
	"cab c2 shvvp ps k duct", "end c2 a ps.+ ps.-", "end c2 b k.12V k.GND",
	"cab c3 kspv4 k r duct", "end c3 a k.12V k.GND k.D0 k.D1", "end c3 b r.12V r.GND r.D0 r.D1",
	"cab c4 kspv2 k fr duct", "end c4 a k.LOCK k.COM", "end c4 b fr.1", "cab c5 kspv2 fr z duct", "end c5 a fr.2", "con @c4.b.1 @c5.a.1 wago", "end c5 b z.+ z.-",
	"cab c6 kspv2 k b duct", "end c6 a k.EXIT k.EG", "end c6 b b.1 b.2"]


## Турникет: та же схема, что у двери, только вместо магнита планка, и ей нужны свои 12 В.
const GATE := ["dev z turn 1.3 0.75", "dev r reader 0.65 1.1", "dev k ctrl 2.4 2.3", "dev b exitb 2.1 1.1", "dev ps ppsu 3.0 2.3", "dev fr firem 1.95 2.4",
	"cab c1 vvg15 p ps duct", "end c1 a a2.OUT p.N2 p.PE2", "end c1 b ps.L ps.N ps.PE", "set ps akb 1",
	"cab c2 shvvp ps k duct", "end c2 a ps.+ ps.-", "end c2 b k.12V k.GND",
	"cab c7 shvvp ps z duct", "end c7 a ps.+ ps.-", "end c7 b z.12V z.GND",
	"cab c3 kspv4 k r duct", "end c3 a k.12V k.GND k.D0 k.D1", "end c3 b r.12V r.GND r.D0 r.D1",
	"cab c4 kspv2 k fr duct", "end c4 a k.LOCK k.COM", "end c4 b fr.1", "cab c5 kspv2 fr z duct", "end c5 a fr.2", "con @c4.b.1 @c5.a.1 wago", "end c5 b z.+ z.-",
	"cab c6 kspv2 k b duct", "end c6 a k.EXIT k.EG", "end c6 b b.1 b.2", "card stud", "card petrov"]


## Просьбы людей: не практика и не заказ LOX. Материалы даёт тот, кто попросил.
static func side(id: String) -> Dictionary:
	match id:
		"gate": return {"title": "Турникет на входе", "manual": "skud", "w": 4.6, "zone": 0, "pre": panel(4.3, 3.75), "marks": [[1.3, .75, "турникет"], [.65, 1.1, "считыватель"], [2.1, 1.1, "кнопка вахты"]],
			"brief": "Слева улица, справа колледж. Турникету нужны две пары: 12 В на саму тумбу и отдельно планка, её держит контроллер через пожарное реле. Пропал ток или сработала тревога: планка падает, люди выходят. Потом проверь картами.",
			"give": {"turn": 1, "reader": 1, "ctrl": 1, "exitb": 1, "ppsu": 1, "akb7": 1, "firem": 1, "vvg15": 5, "shvvp": 8, "kspv4": 8, "kspv2": 12, "duct": 30, "wago": 1},
			"goals": ["marks", "gate", "cards", "exit gate", "fire gate", "akb", "on"], "sol": GATE}
	return {}


const NET := ["dev ro router 2.3 2.25", "dev c pc 3.1 1.1", "cab u1 utp5 o ro duct", "cab u2 utp5 ro c duct", "utp u1 a o.LAN", "utp u1 b ro.WAN", "utp u2 a ro.L1", "utp u2 b c.P"]


static func practice(day: int) -> Dictionary:
	match day:
		1: return {"title": "Замени автомат LAB", "manual": "breaker", "pre": panel() + ["dev s0 sock 2.2 0.3", "cab c0 vvg25 p s0", "end c0 a a1.OUT p.N3 p.PE3", "end c0 b s0.L s0.N s0.PE", "set a1 burnt 1"],
			"brief": "В щитке сгорел автомат розеток. Сними старый, поставь новый такой же, включи линию.",
			"give": {"c16": 1, "c40": 1}, "goals": ["whole", "sock 1", "prot", "on"],
			"sol": ["cut a1.OUT", "cut a1.IN", "cut a1.IN", "rem a1", "mod a9 c16 p 5", "con u1.OL a9.IN", "con a9.IN a2.IN", "end c0 a a9.OUT", "set a9 on 1"]}
		2: return {"title": "Первая цепь на 12 В", "surface": true, "manual": "circuit", "pre": ["dev f bat12 0.5 1.3"], "marks": [[1.4, 1.1, "выключатель"], [2.4, 1.7, "лампа"]],
			"brief": "Батарея, выключатель, лампа. Плюс рвётся выключателем, минус идёт прямо. Кабель лежит поверх стены в кабель-канале, штробить не надо: отверстие нужно одно, под выключатель.",
			"give": {"lamp12": 1, "sw1": 1, "box68": 1, "shvvp": 8, "duct": 6}, "goals": ["marks", "lamp 1", "switch", "on"],
			"sol": ["dev s sw1 1.4 1.1", "dev l lamp12 2.4 1.7", "cab c1 shvvp f s duct", "cab c2 shvvp s l duct", "end c1 a f.+ f.-", "end c1 b s.IN", "end c2 a s.OUT", "con @c1.b.1 @c2.a.1 wago", "end c2 b l.+ l.-"]}
		3: return {"title": "Штроба и подрозетники", "manual": "chase", "pre": ["dev f feed 0.3 1.5", "set f on 0"], "marks": [[.9, .3, "розетка 1"], [2.6, .3, "розетка 2"]],
			"hidden": [[[2.1, 2.7], [2.1, .7], [1.3, .7]]],
			"brief": "Два подрозетника на высоте 30 см, кабель в штробе, стена заделана. В стене живёт чужой кабель под напряжением: найди его раньше диска.",
			"give": {"box68": 2, "vvg25": 12, "plaster": 8, "clips": 1}, "goals": ["marks", "box 2 0.2 0.4", "hidden", "closed"],
			"sol": ["dev b1 box68 0.9 0.3", "dev b2 box68 2.6 0.3", "cab c1 vvg25 f b1", "cab c2 vvg25 b1 b2"]}
		4: return {"title": "Лампа и выключатель", "manual": "light", "pre": panel(), "marks": [[2.2, .9, "выключатель"], [3.0, 2.1, "светильник"]],
			"brief": "Свет через распаячную коробку. Линия от автомата C10. Выключатель рвёт фазу.",
			"give": {"jbox": 1, "sw1": 1, "box68": 1, "lampw": 1, "vvg15": 10, "vvg215": 4, "plaster": 6}, "goals": ["marks", "lamp 1", "switch", "prot", "closed", "on"], "sol": LIGHT}
		5: return {"title": "Две лампы на одну линию", "manual": "parallel", "pre": panel(), "marks": [[2.0, .9, "выключатель"], [2.6, 2.0, "лампа 1"], [3.4, 2.0, "лампа 2"]],
			"brief": "Обе лампы горят в полную силу от одного выключателя. Если горят вполнакала, значит, соединил последовательно.",
			"give": {"jbox": 1, "sw1": 1, "box68": 1, "lampw": 2, "vvg15": 12, "vvg215": 4, "plaster": 7}, "goals": ["marks", "lamp 2", "switch", "prot", "closed", "on"],
			"sol": ["dev j jbox 2.0 2.3", "dev s sw1 2.0 0.9", "dev l lampw 2.6 2.0", "dev l2 lampw 3.4 2.0", "cab c1 vvg15 p j", "cab c2 vvg215 j s", "cab c3 vvg15 j l", "cab c4 vvg15 l l2",
				"end c1 a a2.OUT p.N2 p.PE2", "end c1 b j.A1 j.B1 j.C1", "end c2 a j.A2 j.D1", "end c2 b s.IN s.OUT", "end c3 a j.D2 j.B2 j.C2", "end c3 b l.L l.N l.PE", "end c4 a l.L l.N l.PE", "end c4 b l2.L l2.N l2.PE"]}
		6: return {"title": "Люстра на две клавиши", "manual": "chandelier", "pre": panel(), "marks": [[2.0, .9, "двухклавишный"], [2.9, 2.65, "люстра"]],
			"brief": "Каждая клавиша включает свою половину люстры. Ноль общий, фаз две. В кабеле пять жил: прозвони его, пока стена обесточена.",
			"give": {"jbox": 1, "sw2": 1, "box68": 1, "chand": 1, "vvg15": 6, "vvg515": 10, "wago": 1, "plaster": 6}, "goals": ["marks", "lamp 1", "groups", "switch", "prot", "tested 1", "closed", "on"], "sol": CHAND + ["ring c3"]}
		7: return {"title": "Собери и установи щиток", "manual": "panel", "pre": ["dev f feed 0.3 1.5", "set f on 0", "dev s0 sock 2.4 0.3"], "marks": [[1.1, 1.5, "щиток"]],
			"brief": "Ниша, корпус, вводной автомат, УЗО, автомат розеток. Потом линия до розетки и проверка коротким и утечкой.",
			"give": {"box12in": 1, "c25x2": 1, "rcd30": 1, "c16": 1, "c40": 1, "vvg6": 4, "vvg25": 6, "puv_l": 3, "puv_n": 3, "puv_pe": 2, "plaster": 6},
			"goals": ["marks", "panel in", "sock 1", "rcd", "prot", "short", "closed", "on"],
			"sol": PANEL_NEW + ["cab c1 vvg25 p s0", "end c1 a a1.OUT p.N2 p.PE2", "end c1 b s0.L s0.N s0.PE"]}
		8: return {"title": "Лента на 12 В", "manual": "psu", "pre": panel(), "marks": [[2.0, 1.9, "блок питания"], [3.0, 2.2, "лента"]],
			"brief": "Лента питается от блока 12 В, а не от розетки. Полярность важна: красная жила на плюс.",
			"give": {"psu12": 1, "psu12s": 1, "strip12": 1, "vvg15": 6, "shvvp": 4, "duct": 4, "plaster": 5}, "goals": ["marks", "strip 1", "prot", "closed", "on"],
			"sol": ["dev ps psu12 2.0 1.9", "dev t strip12 3.0 2.2", "cab c1 vvg15 p ps", "cab c2 shvvp ps t duct", "end c1 a a2.OUT p.N2", "end c1 b ps.L ps.N", "end c2 a ps.+ ps.-", "end c2 b t.+ t.-"]}
		9: return {"title": "Две розетки RJ-45", "manual": "rj45", "pre": panel() + live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2"], "marks": [[2.4, .3, "RJ-45"], [3.3, .3, "RJ-45"]],
			"brief": "Витая пара от коммутатора к двум розеткам. Восемь жил по T568B с каждой стороны, иначе линк не встанет. Обе линии проверь LAN-тестером и подпиши с двух концов: через год никто не вспомнит, где чья.",
			"give": {"rj": 2, "box68": 2, "utp5": 12, "cca": 12, "plug45": 1, "plaster": 8}, "goals": ["marks", "outlet 2 0.2 0.4", "tested 2", "tags 2", "closed", "on"],
			"sol": ["dev r1 rj 2.4 0.3", "dev r2 rj 3.3 0.3", "cab u1 utp5 sw r1", "cab u2 utp5 sw r2", "utp u1 a sw.P1", "utp u1 b r1.P", "utp u2 a sw.P2", "utp u2 b r2.P", "ring u1", "ring u2", "tag u1 К1", "tag u2 К2"]}
		10: return {"title": "Интернет для бухгалтерии", "manual": "network", "pre": panel() + live(2.0, 1.8) + ["dev o ont 1.6 2.25"], "marks": [[2.3, 2.25, "роутер"], [3.1, 1.1, "компьютер"]],
			"hosts": {"192.168.1.10": "компьютер директора", "192.168.1.50": "видеосервер"},
			"brief": "Терминал провайдера уже висит. Повесь роутер, подключи терминал в WAN, компьютер в LAN. Потом открой компьютер, задай адрес, маску и шлюз и добейся ответа на ping. Занято: 192.168.1.10 у директора, 192.168.1.50 у видеосервера.",
			"give": {"router": 1, "pc": 1, "utp5": 8, "duct": 8, "plug45": 1}, "goals": ["marks", "online 1", "ping", "closed", "on"],
			"sol": NET + ["ip c 192.168.1.25 255.255.255.0 192.168.1.1"]}
		11: return {"title": "Видеосервер: сборка и система", "manual": "server", "kind": "pc", "stages": ["build", "os"], "goals": [],
			"brief": "Корпус и детали на столе у правой стены. Собери видеосервер, включи, потом поставь систему. Диск с наклейкой деканата не трогай."}
		12: return {"title": "Две камеры и табличка", "manual": "camera", "out": 3.1, "pre": panel() + live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2"], "marks": [[2.5, 2.45, "камера"], [3.6, 2.45, "камера"], [2.8, 1.5, "табличка"]],
			"hidden": [[[2.0, 1.5], [2.0, .1], [3.8, .1]]],
			"brief": "Одна камера в помещении, вторая на улице, за светлой полосой. Каждая садится на свою монтажную коробку, разъём прячется внутрь. На улицу идёт уличная камера и чёрный уличный кабель. Кабели подпиши с двух концов. Табличка обязательна: сначала предупреди, потом снимай.",
			"give": {"cam28": 1, "cam12": 1, "camout": 1, "camjb": 2, "sign_cam": 1, "utp5": 10, "utpout": 10, "plug45": 1, "plaster": 7},
			"goals": ["marks", "cam 2 2.2 2.7", "cambox 2", "street 1", "tags 2", "sign", "hidden", "closed", "on"],
			"sol": ["dev b1 camjb 2.5 2.45", "dev b2 camjb 3.6 2.45", "dev t sign_cam 2.8 1.5", "cab u1 utp5 sw b1", "cab u2 utpout sw b2", "dev k1 cam28 2.5 2.45", "dev k2 camout 3.6 2.45",
				"utp u1 a sw.P1", "utp u1 b k1.P", "utp u2 a sw.P2", "utp u2 b k2.P", "tag u1 К1", "tag u2 К2"]}
		13: return {"title": "Права доступа", "manual": "access", "kind": "access", "brief": "Раздай права в базе: кому, куда и когда можно.", "goals": []}
		14: return {"title": "Дверь серверной", "manual": "skud", "w": 4.6, "door": {"x": 1.3, "w": .9}, "pre": panel(4.3, 3.75), "marks": [[.5, 1.2, "считыватель"], [2.1, 1.1, "кнопка"], [1.3, 2.1, "замок"]],
			"brief": "Слева от двери улица, справа серверная. Считыватель, контроллер, замок, кнопка, пожарное реле и питание с аккумулятором. В конце приложи к считывателю разные карты: кому можно, тому открыто, остальным отказ.",
			"give": {"reader": 1, "ctrl": 1, "exitb": 1, "lockm": 1, "ppsu": 1, "akb7": 1, "firem": 1, "vvg15": 5, "shvvp": 4, "kspv4": 8, "kspv2": 12, "duct": 25, "wago": 1},
			"goals": ["marks", "inside", "door", "cards", "exit", "fire", "akb", "on"], "sol": SKUD + ["card guard", "card petrov"]}
		15: return {"title": "Объект под ключ", "manual": "project", "w": 5.0, "pre": ["dev f feed 0.3 1.5", "set f on 0"], "marks": [[1.1, 1.5, "щиток"], [2.0, .3, "розетка"], [3.0, .3, "RJ-45"], [4.4, 2.45, "камера"]],
			"hidden": [[[3.5, 0], [3.5, 1.4], [4.8, 1.4]]],
			"brief": "Пустая стена. Щиток, розетка, коммутатор с питанием, RJ-45 и камера на монтажной коробке. Сетевые кабели подписаны и проверены тестером. Всё, что ты умеешь, на одном объекте.",
			"give": {"box12in": 1, "c25x2": 1, "rcd30": 1, "c16": 1, "vvg6": 4, "vvg25": 10, "puv_l": 3, "puv_n": 3, "puv_pe": 2, "sock": 2, "box68": 3, "swpoe": 1, "rj": 1, "cam28": 1, "camjb": 1, "utp5": 14, "plug45": 1, "plaster": 16},
			"goals": ["marks", "panel in", "sock 2", "rcd", "prot", "outlet 1 0.2 0.4", "cam 1 2.2 2.7", "cambox 1", "tested 2", "tags 2", "hidden", "closed", "on"],
			"sol": PANEL_NEW + ["dev s2 sock 2.0 1.8", "dev s1 sock 2.0 0.3", "dev sw swpoe 2.0 2.2", "dev r rj 3.0 0.3", "dev kb camjb 4.4 2.45", "cab c1 vvg25 p s2", "cab c2 vvg25 s2 s1",
				"end c1 a a1.OUT p.N2 p.PE2", "end c1 b s2.L s2.N s2.PE", "end c2 a s2.L s2.N s2.PE", "end c2 b s1.L s1.N s1.PE",
				"cab u1 utp5 sw r", "cab u2 utp5 sw kb", "dev k cam28 4.4 2.45", "utp u1 a sw.P1", "utp u1 b r.P", "utp u2 a sw.P2", "utp u2 b k.P", "ring u1", "ring u2", "tag u1 К1", "tag u2 К2"]}
	return {}


## Заказы LOX. need это части, которые понадобятся, level это репутация, day это день семестра,
## с которых заказ приходит. kind "pc" это работа за столом с компьютером, стена там не нужна.
static func orders() -> Dictionary:
	var sock := ["dev s sock 2.4 0.3", "cab c1 vvg25 p s", "end c1 a a1.OUT p.N2 p.PE2", "end c1 b s.L s.N s.PE"]
	var out := {
		"o_socket": {"title": "Нужна ещё одна розетка", "day": 3, "sym": "Тройник на тройнике, и всё греется. Хочу нормальную розетку у пола.", "pay": 5000, "level": 0, "manual": "socket",
			"pre": panel(), "marks": [[2.4, .3, "розетка"]], "goals": ["marks", "sock 1 0.2 0.5", "rcd", "prot", "closed", "on"], "sol": sock,
			"need": {"sock": 1, "box68": 1, "vvg25": 5, "plaster": 4}},
		"o_light": {"title": "Свет в кладовку", "day": 3, "sym": "Ищу огурцы с телефоном в зубах. Нужна лампа и выключатель.", "pay": 6500, "level": 10, "manual": "light",
			"pre": panel(), "marks": [[2.2, .9, "выключатель"], [3.0, 2.1, "светильник"]], "goals": ["marks", "lamp 1", "switch", "prot", "closed", "on"], "sol": LIGHT,
			"need": {"jbox": 1, "sw1": 1, "box68": 1, "lampw": 1, "vvg15": 9, "vvg215": 3, "plaster": 6}},
		"o_valera": {"title": "Щиплет от выключенной лампы", "sym": "Менял лампочку, свет выключен, а меня дёрнуло. Делал мастер Валера, хвалил себя.", "pay": 5000, "level": 10, "manual": "light",
			"pre": panel() + LIGHT + ["cut j.D2", "cut j.A2", "cut j.D1", "cut j.B2", "con @c3.a.0 j.A2 wago", "con @c3.a.1 j.D2 wago", "con @c2.a.0 j.B2 wago", "con @c2.a.1 j.D1 wago"],
			"goals": ["lamp 1", "switch", "on"], "need": {},
			"sol": ["cut j.A2", "cut j.D2", "cut j.B2", "cut j.D1", "end c2 a j.A2 j.D1", "end c3 a j.D2 j.B2"]},
		"o_strip": {"title": "Лента не горит, вилка пахнет", "day": 3, "sym": "Купила ленту, отрезала коробочку, воткнула в розетку. Красиво. Полсекунды.", "pay": 6000, "level": 10, "manual": "psu",
			"pre": panel(), "marks": [[2.0, 1.9, "блок питания"], [3.0, 2.2, "лента"]], "goals": ["marks", "strip 1", "prot", "closed", "on"],
			"need": {"psu12": 1, "strip12": 1, "vvg15": 5, "shvvp": 3, "duct": 3, "plaster": 4},
			"sol": ["dev ps psu12 2.0 1.9", "dev t strip12 3.0 2.2", "cab c1 vvg15 p ps", "cab c2 shvvp ps t duct", "end c1 a a2.OUT p.N2", "end c1 b ps.L ps.N", "end c2 a ps.+ ps.-", "end c2 b t.+ t.-"]},
		"o_net": {"title": "Розетка есть, интернета нет", "sym": "Прошлый мастер сделал сетевую розетку. Лампочка на коммутаторе не горит. Он тоже.", "pay": 4500, "level": 20, "manual": "rj45",
			"pre": panel() + live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2", "dev r1 rj 2.8 0.3", "cab u1 utp5 sw r1", "utp u1 a sw.P1", "utp u1 b r1.P x"], "goals": ["outlet 1", "on"], "need": {"plug45": 1},
			"sol": ["unplug u1 b", "utp u1 b r1.P"]},
		"o_chand": {"title": "Люстра на две клавиши", "day": 3, "sym": "Купили люстру как в театре. Хочу, чтобы половина для гостей, половина для экономии.", "pay": 8500, "level": 25, "manual": "chandelier",
			"pre": panel(), "marks": [[2.0, .9, "двухклавишный"], [2.9, 2.65, "люстра"]], "goals": ["marks", "lamp 1", "groups", "switch", "prot", "closed", "on"], "sol": CHAND,
			"need": {"jbox": 1, "sw2": 1, "box68": 1, "chand": 1, "vvg15": 5, "vvg515": 8, "wago": 1, "plaster": 6}},
		"o_cam": {"title": "Кто-то ворует печенье", "day": 3, "sym": "Печенье пропадает. Нужны камера повыше и табличка, чтобы вор читал.", "pay": 8000, "level": 30, "manual": "camera",
			"pre": panel() + live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2"], "marks": [[3.3, 2.45, "камера"], [3.0, 1.5, "табличка"]], "goals": ["marks", "cam 1 2.2 2.7", "sign", "closed", "on"],
			"need": {"cam28": 1, "sign_cam": 1, "utp5": 5, "plug45": 1, "duct": 4, "plaster": 4},
			"sol": ["dev k1 cam28 3.3 2.45", "dev t sign_cam 3.0 1.5", "cab u1 utp5 sw k1 duct", "utp u1 a sw.P1", "utp u1 b k1.P"]},
		"o_yard": {"title": "Кто паркуется на клумбе", "day": 12, "sym": "Во дворе клумба. Утром на ней стоит машина, вечером уже другая. Нужна камера на фасад, чтобы видеть номера, и табличка.", "pay": 11500, "level": 30, "manual": "camera", "yard": true, "out": 0.0,
			"pre": panel() + live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2"], "marks": [[3.3, 2.45, "камера"], [2.9, 1.5, "табличка"]], "goals": ["marks", "cam 1 2.2 2.7", "cambox 1", "street 1", "sign", "closed", "on"],
			"need": {"camout": 1, "camjb": 1, "sign_cam": 1, "utpout": 5, "plug45": 1, "duct": 4, "plaster": 4},
			"sol": ["dev b1 camjb 3.3 2.45", "dev t sign_cam 2.9 1.5", "cab u1 utpout sw b1 duct", "dev k1 camout 3.3 2.45", "utp u1 a sw.P1", "utp u1 b k1.P"]},
		"o_yard2": {"title": "Склад смотрит в темноту", "day": 12, "sym": "Со склада пропал снег. Точнее, лопаты для снега. Две камеры на улицу: на ворота и на калитку. Кабели подпишите, прошлый мастер не подписал и исчез.", "pay": 16500, "level": 40, "manual": "camera", "yard": true, "out": 0.0,
			"pre": panel() + live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2"], "marks": [[2.4, 2.45, "ворота"], [3.6, 2.45, "калитка"]], "goals": ["marks", "cam 2 2.2 2.7", "cambox 2", "street 2", "tags 2", "closed", "on"],
			"need": {"camout": 2, "camjb": 2, "utpout": 8, "plug45": 1, "duct": 7, "mark": 1, "plaster": 4},
			"sol": ["dev b1 camjb 2.4 2.45", "dev b2 camjb 3.6 2.45", "cab u1 utpout sw b1 duct", "cab u2 utpout sw b2 duct", "dev k1 camout 2.4 2.45", "dev k2 camout 3.6 2.45",
				"utp u1 a sw.P1", "utp u1 b k1.P", "utp u2 a sw.P2", "utp u2 b k2.P", "tag u1 К1", "tag u2 К2"]},
		"o_nvr": {"title": "Камера есть, записи нет", "day": 2, "sym": "Камеру повесили, а она молчит. Один конец обжимал какой-то Дима, просил передать привет. И нужен регистратор с диском.", "pay": 7500, "level": 25, "manual": "nvr",
			"pre": panel() + live(1.7, 1.8) + ["dev sw swpoe 1.6 2.25", "dev k cam28 3.6 2.45", "cab u5 utp5 sw k duct", "utp u5 a sw.P1 x", "utp u5 b k.P"], "marks": [[2.4, 2.25, "регистратор"]], "goals": ["marks", "rec", "cam 1 2.2 2.7", "closed", "on"],
			"need": {"nvr": 1, "hdd": 1, "utp5": 2, "duct": 2, "plug45": 1}, "sol": ["dev n nvr 2.4 2.25", "set n hdd 1", "cab u1 utp5 sw n duct", "utp u1 a sw.UP", "utp u1 b n.P", "unplug u5 a", "utp u5 a sw.P1"]},
		"o_pc": {"title": "Собрать компьютер внуку", "sym": "Детали купили по совету продавца. Продавец уволился. Соберите и поставьте систему, а то внук уже плачет.", "pay": 8000, "level": 20, "day": 11, "manual": "server",
			"kind": "pc", "home": true, "stages": ["build", "os"], "pre": panel(), "goals": [], "need": {}, "sol": []},
		"o_os": {"title": "Компьютер поймал что-то", "sym": "Нажал «Получить миллион». Миллион не пришёл, пришли картинки. Переставьте систему, только фото не сотрите.", "pay": 4200, "level": 10, "day": 11, "manual": "server",
			"kind": "pc", "home": true, "virus": true, "stages": ["os"], "pre": panel(), "goals": [], "need": {}, "sol": []},
		"o_panel": {"title": "Щитка нет, есть пробки", "day": 7, "sym": "На вводе стоят пробки с жучком из гвоздя. Гвоздь тёплый. Нужен щиток в стену и розетка.", "pay": 14000, "level": 40, "manual": "panel", "brick": 1,
			"pre": ["dev f feed 0.3 1.5"], "marks": [[1.1, 1.5, "щиток"], [2.4, .3, "розетка"]], "goals": ["marks", "panel in", "sock 1", "rcd", "prot", "short", "closed", "on"],
			"need": {"box12in": 1, "c25x2": 1, "rcd30": 1, "c16": 1, "vvg6": 3, "vvg25": 5, "puv_l": 2, "puv_n": 2, "sock": 1, "box68": 1, "plaster": 7},
			"sol": PANEL_NEW + ["dev s0 sock 2.4 0.3", "cab c1 vvg25 p s0", "end c1 a a1.OUT p.N2 p.PE2", "end c1 b s0.L s0.N s0.PE"]},
		"o_skud": {"title": "Дверь по картам", "day": 3, "sym": "Все ходят в склад за скрепками. Скрепок нет. Нужна дверь по картам, и чтобы при пожаре открылась.", "pay": 18000, "level": 50, "manual": "skud",
			"w": 4.6, "door": {"x": 1.3, "w": .9}, "pre": panel(4.3, 3.75), "marks": [[.5, 1.2, "считыватель"], [2.1, 1.1, "кнопка"], [1.3, 2.1, "замок"]],
			"goals": ["marks", "inside", "door", "cards", "exit", "fire", "akb", "on"], "sol": SKUD + ["card guard", "card petrov"],
			"need": {"reader": 1, "ctrl": 1, "exitb": 1, "lockm": 1, "ppsu": 1, "akb7": 1, "firem": 1, "vvg15": 3, "shvvp": 2, "kspv4": 6, "kspv2": 8, "duct": 18, "wago": 1}},
	}
	out.merge(repairs())
	return out


## Ремонт по чужим следам: стена рабочая, а потом в ней что-то ломается. Причину студент ищет сам, сначала в переписке.
## tpl и set берут жалобу из data/jobs.json, sym перекрывает её.
static func repairs() -> Dictionary:
	var sock := ["dev s sock 2.4 0.3", "cab c1 vvg25 p s", "end c1 a a1.OUT p.N2 p.PE2", "end c1 b s.L s.N s.PE"]
	var wall := panel() + sock
	var light := panel() + LIGHT
	var net := panel() + live(2.0, 1.8) + ["dev o ont 1.6 2.25"] + NET
	var video := panel() + live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2", "dev n nvr 2.6 1.5", "set n hdd 1", "dev k cam28 3.4 2.45", "cab u1 utp5 sw n duct", "cab u2 utp5 sw k duct",
		"utp u1 a sw.UP", "utp u1 b n.P", "utp u2 a sw.P1", "utp u2 b k.P"]
	var yard := panel() + live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2", "dev n nvr 2.6 1.5", "set n hdd 1", "dev kb camjb 3.4 2.45", "cab u1 utp5 sw n duct", "cab u2 utpout sw kb duct", "dev k camout 3.4 2.45",
		"utp u1 a sw.UP", "utp u1 b n.P", "utp u2 a sw.P1", "utp u2 b k.P"]
	var skud := panel(4.3, 3.75) + SKUD
	var a1 := ["cut a1.OUT", "cut a1.IN", "cut a1.IN", "rem a1", "mod a9 c16 p 5", "con u1.OL a9.IN", "con a9.IN a2.IN", "set a9 on 1"]
	var a2 := ["cut a2.OUT", "cut a2.IN", "rem a2", "mod b9 c10 p 7", "con a1.IN b9.IN", "set b9 on 1"]
	var q1 := ["cut q1.L", "cut q1.N", "cut q1.OL", "cut q1.ON", "rem q1", "mod q9 c25x2 p 0", "end cf b q9.L q9.N", "con q9.OL u1.L", "con q9.ON u1.N puv_n", "set q9 on 1"]
	var s_new := ["cut s.L", "cut s.N", "cut s.PE", "rem s", "dev s9 sock 2.4 0.3"]
	var s0_new := ["cut s0.L", "cut s0.N", "cut s0.PE", "rem s0", "dev s9 sock %s 1.8", "end c0 b s9.L s9.N s9.PE"]
	var lamp := ["cut l.L", "cut l.N", "cut l.PE", "rem l", "dev l9 lampw 3.0 2.1"]
	var c3 := ["cut j.D2", "cut j.B2", "cut j.C2", "off c3", "cab c9 vvg15 j %s duct", "end c9 a j.D2 j.B2 j.C2", "end c9 b %s.L %s.N %s.PE"]
	var cam := ["unplug u2 b", "rem k", "dev k9 cam28 3.4 2.45", "utp u2 b k9.P"]
	var put := func(ops: Array, x: String) -> Array: return ops.map(func(o): return o.replace("%s", x))
	var g_sock := ["sock 1", "whole", "prot", "closed", "on"]
	var g_light := ["lamp 1", "switch", "whole", "closed", "on"]
	var g_net := ["online 1", "ping", "whole", "on"]
	var g_cam := ["cam 1 2.2 2.7", "rec", "whole", "on"]
	var g_door := ["door", "exit", "fire", "whole", "on"]
	var out := {}
	var fix := func(id: String, tpl: String, n: int, title: String, pay: int, level: int, day: int, manual: String, pre: Array, goals: Array, sol: Array, more := {}):
		var j := {"diag": true, "tpl": tpl, "set": n, "title": title, "pay": pay, "level": level, "day": day, "manual": manual, "pre": pre, "goals": goals, "sol": sol}
		j.merge(more)
		out[id] = j
	fix.call("f_sock1", "socket", 0, "Рыбой пахнет дважды", 4500, 0, 1, "breaker", wall + ["set a1 burnt 1", "set s burnt 1"], g_sock, a1 + s_new + ["end c1 a a9.OUT", "end c1 b s9.L s9.N s9.PE"])
	fix.call("f_sock2", "socket", 1, "Повесили картину, пропал ток", 4500, 0, 2, "chase", wall + ["break c1"], g_sock,
		["cut a1.OUT", "cut p.N2", "cut p.PE2", "off c1", "cab c9 vvg25 p s duct", "end c9 a a1.OUT p.N2 p.PE2", "end c9 b s.L s.N s.PE"])
	fix.call("f_sock3", "socket", 2, "Розетка пахнет рыбой", 3500, 0, 1, "socket", wall + ["set s burnt 1"], g_sock, s_new + ["end c1 b s9.L s9.N s9.PE"])
	fix.call("f_break", "socket", 0, "В щитке что-то чёрное", 4000, 0, 1, "breaker", wall + ["set a1 burnt 1"], g_sock, a1 + ["end c1 a a9.OUT"],
		{"sym": "Розетки сдохли все сразу. В щитке один рычажок чёрный и пахнет школьной столовой."})
	fix.call("f_lamp1", "lamp", 0, "Темно, как в душе", 4000, 5, 4, "light", light + ["break c3"], g_light, put.call(c3, "l"))
	fix.call("f_lamp2", "lamp", 1, "Хлопнуло в стерео", 4500, 5, 4, "breaker", light + ["set a2 burnt 1", "set l burnt 1"], g_light, a2 + ["end c1 a b9.OUT"] + lamp + ["end c3 b l9.L l9.N l9.PE"])
	fix.call("f_lamp3", "lamp", 2, "Лампа почернела", 5000, 10, 4, "light", light + ["set l burnt 1", "break c3"], g_light, lamp + put.call(c3, "l9"))
	fix.call("f_net1", "net", 0, "Интернет уехал в отпуск", 4600, 15, 10, "network", net + ["ip c 192.168.1.10 255.255.255.0 192.168.1.1", "set ro hung 1"], g_net,
		["set ro hung 0", "ip c 192.168.1.25 255.255.255.0 192.168.1.1"], {"hosts": {"192.168.1.10": "ноутбук племянника"}})
	fix.call("f_net2", "net", 1, "Кот против интернета", 5200, 15, 10, "network", net + ["ip c 10.0.0.5 255.255.255.0 10.0.0.1", "break u2"], g_net,
		["off u2", "cab u9 utp5 ro c duct", "utp u9 a ro.L1", "utp u9 b c.P", "ip c 192.168.1.25 255.255.255.0 192.168.1.1"])
	fix.call("f_net3", "net", 2, "Роутер не горит", 4400, 15, 10, "socket", net + ["ip c 192.168.1.25 255.255.255.0 192.168.1.1", "set s0 burnt 1"], g_net, put.call(s0_new, "2.0"),
		{"sym": "Интернета нет, роутер то гас, то просыпался, теперь не горит вообще. Розетка под ним коричневая."})
	fix.call("f_net4", "net", 3, "Гроза, шкаф и собака", 6200, 20, 10, "network", net + ["ip c 192.168.1.25 255.255.255.0 192.168.1.1", "set a1 burnt 1", "break u2"], g_net,
		a1 + ["end c0 a a9.OUT", "off u2", "cab u9 utp5 ro c duct", "utp u9 a ro.L1", "utp u9 b c.P"])
	fix.call("f_cam1", "camera", 0, "Камера показывает черноту", 7000, 25, 12, "camera", video + ["set a1 burnt 1", "break u2"], g_cam,
		a1 + ["end c0 a a9.OUT", "off u2", "cab u9 utp5 sw k duct", "utp u9 a sw.P1", "utp u9 b k.P"])
	fix.call("f_cam2", "camera", 1, "Гроза посмотрела в камеру", 6500, 25, 12, "camera", yard + ["set k burnt 1", "set sw hung 1"], g_cam + ["cambox 1", "street 1"], ["unplug u2 b", "rem k", "dev k9 camout 3.4 2.45", "utp u2 b k9.P", "set sw hung 0"], {"yard": true, "out": 0.0})
	fix.call("f_cam3", "camera", 2, "Видео ослепло", 6500, 25, 12, "breaker", video + ["set a1 burnt 1", "set s0 burnt 1"], g_cam, a1 + ["end c0 a a9.OUT"] + put.call(s0_new, "1.6"))
	fix.call("f_door1", "lock", 0, "Дверь не держит", 9000, 40, 14, "skud", skud + ["set ps burnt 1"], g_door,
		["cut ps.L", "cut ps.N", "cut ps.PE", "cut ps.+", "cut ps.-", "rem ps", "dev p9 ppsu 3.0 2.3", "end c1 b p9.L p9.N p9.PE", "end c2 a p9.+ p9.-", "set p9 akb 1"], {"w": 4.6, "door": {"x": 1.3, "w": .9}})
	fix.call("f_door2", "lock", 1, "Дверь открыта для всех", 9500, 40, 14, "skud", skud + ["set a2 burnt 1", "set z burnt 1"], g_door,
		a2 + ["end c1 a b9.OUT", "cut z.+", "cut z.-", "rem z", "dev z9 lockm 1.3 2.1", "end c5 b z9.+ z9.-"], {"w": 4.6, "door": {"x": 1.3, "w": .9}, "sym": "После грозы дверь открыта для всех. Рычажок в щитке чёрный, замок весь в копоти."})
	fix.call("f_door3", "lock", 2, "Дверь второй день думает", 7000, 40, 14, "skud", skud + ["set k hung 1"], g_door, ["set k hung 0"],
		{"w": 4.6, "door": {"x": 1.3, "w": .9}, "sym": "Приложил карту, дверь думает. Лампочка на контроллере мигнула и застыла. Второй день стоим в коридоре."})
	fix.call("f_main1", "vvod", 0, "Света нет вообще нигде", 9000, 35, 7, "panel", wall + ["set q1 burnt 1"], g_sock, q1)
	fix.call("f_main2", "vvod", 1, "Сгорел главный и второй за компанию", 10000, 35, 7, "panel", wall + ["set q1 burnt 1", "set a1 burnt 1"], g_sock, q1 + a1 + ["end c1 a a9.OUT"])
	fix.call("f_shop1", "shop", 0, "Магазин погас целиком", 12000, 50, 14, "camera", video + LIGHT + ["set a1 burnt 1", "set s0 burnt 1", "break u2"], ["lamp 1"] + g_cam,
		a1 + ["end c0 a a9.OUT"] + put.call(s0_new, "1.6") + ["off u2", "cab u9 utp5 sw k duct", "utp u9 a sw.P1", "utp u9 b k.P"])
	fix.call("f_shop2", "shop", 1, "Касса плачет, света нет", 12000, 50, 14, "light", video + LIGHT + ["set a2 burnt 1", "set l burnt 1", "set sw hung 1"], ["lamp 1"] + g_cam,
		a2 + ["end c1 a b9.OUT"] + lamp + ["end c3 b l9.L l9.N l9.PE", "set sw hung 0"])
	fix.call("f_shop3", "shop", 2, "После ремонта нужен ремонт", 13000, 50, 14, "light", video + LIGHT + ["break c3", "break u1", "set k burnt 1"], ["lamp 1", "closed"] + g_cam,
		put.call(c3, "l") + ["off u1", "cab u9 utp5 sw n duct", "utp u9 a sw.UP", "utp u9 b n.P"] + cam)
	return out


## Что студент решил взять с собой. В ремонте это его собственный диагноз, в остальных заказах список известен.
## Похожа ли сохранённая стена на это задание: свои приборы на месте, чужих нет.
static func fits(data: Dictionary, job: Dictionary) -> bool:
	if not job.has("pre"): return false
	var own := {}
	for op in job.pre:
		var a: PackedStringArray = op.split(" ")
		if a[0] == "dev": own[a[1]] = a[2]
	for id in own:
		if data.devs.get(id, {}).get("item", "") != own[id]: return false
	for d in data.devs.values():
		if d.parent == "" and not own.has(d.id) and d.item != "box68" and not job.give.has(d.item): return false
	return data.wall.hidden.size() == job.get("hidden", []).size()


## Сколько клеток стены можно держать разрытыми, пока кабель ещё не лёг. Где кабеля в задании нет, там и резать нечего.
static func spare(job: Dictionary) -> int:
	if job.get("goals", []).is_empty(): return 100000
	var mats: Array = job.get("give", {}).keys() + job.get("need", {}).keys()
	if mats.any(func(i): return Parts.item(i).has("cores")): return 420 if mats.has("box12in") else 260
	return 60 if mats.has("box68") else 14


static func needs(o: Dictionary) -> Dictionary:
	var j: Dictionary = orders()[o.job]
	return o.get("bag", {}) if j.has("diag") else j.need



static func build(job: Dictionary, mat := "brick") -> Site:
	var s := Site.new()
	s.wall = WallGrid.new(job.get("w", 4.0), 2.7, mat)
	s.door = job.get("door", {})
	s.hosts = job.get("hosts", {})
	s.out = job.get("out", -1.0)
	s.zone = job.get("zone", 2)
	for hc in job.get("hidden", []):
		s.wall.add_hidden(hc.map(func(p): return Vector2(p[0], p[1])))
	var err := Robot.run(s, job.pre)
	if err:
		push_error("Задание %s: %s" % [job.title, err])
	s.log.clear()
	return s


## Метки мелом: рядом с каждой должен стоять прибор.
static func marks_left(s: Site, job: Dictionary) -> Array:
	return job.get("marks", []).filter(func(m): return not s.devs.values().any(func(d): return d.parent == "" and d.pos.distance_to(Vector2(m[0], m[1])) < .2))


static func check(s: Site, job: Dictionary) -> Dictionary:
	var r := Checker.score(s, job.goals.filter(func(g): return g != "marks"))
	if job.goals.has("marks"):
		var left := marks_left(s, job)
		r.goals.push_front({"t": "Приборы стоят по меткам мелом", "ok": left.is_empty(), "why": "" if left.is_empty() else "Пусто на метке: " + left[0][2]})
		var ok: int = r.goals.filter(func(g): return g.ok).size()
		r.done = ok == r.goals.size()
		r.score = clampi(int(100.0 * ok / r.goals.size()) - s.penalty(), 0, 100)
	return r
