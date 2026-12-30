class_name Cards
## Карты доступа: чья карта, куда и когда пускает. Права берутся из того же приказа, что и практика 13-го дня.

## row это строка таблицы прав RIGHTS, hold: карта охраны держит дверь открытой, пока её не приложат снова.
const LIST := {
	"stud": {"n": "Студент", "who": "Твоя карта", "row": 0, "color": "#2f7bff", "num": "0142"},
	"teach": {"n": "Преподаватель", "who": "Амперыч", "row": 1, "color": "#2fae66", "num": "0007"},
	"roza": {"n": "Уборщица", "who": "Роза", "row": 2, "color": "#c05aa0", "num": "0031"},
	"guard": {"n": "Охрана", "who": "Ильич", "row": 3, "color": "#d6362f", "num": "0001", "hold": true},
	"petrov": {"n": "Отчислен", "who": "Петров", "row": 4, "color": "#6a7386", "num": "0066"},
	"intern": {"n": "Стажёр", "who": "На неделю", "row": 5, "color": "#e08a2a", "num": "0145"},
	"alien": {"n": "Проездной", "who": "Нет в базе", "row": -1, "color": "#8a6ad0", "num": "????"},
}
## Кто куда ходит: 0 нет, 1 в часы занятий, 2 всегда. Строки как в приказе, столбцы как в ZONE.
const RIGHTS := [[1, 1, 0, 0], [2, 2, 0, 1], [2, 2, 0, 2], [2, 2, 2, 2], [0, 0, 0, 0], [1, 1, 1, 0]]
const ZONE := ["Главный вход", "Аудитория 101", "Серверная", "Склад"]
const OPEN := 480            # часы занятий: с 8:00 до 18:00
const SHUT := 1080


## Пустит ли контроллер. Возвращает {ok, why, hold}.
static func check(id: String, zone: int, minute: int) -> Dictionary:
	var c: Dictionary = LIST[id]
	if c.row < 0: return {"ok": false, "hold": false, "why": "этой карты нет в базе"}
	var lv: int = RIGHTS[c.row][zone]
	if lv == 0: return {"ok": false, "hold": false, "why": "карта заблокирована" if c.row == 4 else "нет прав: " + ZONE[zone].to_lower()}
	if lv == 1 and (minute < OPEN or minute >= SHUT): return {"ok": false, "hold": false, "why": "только в часы занятий, с 8 до 18"}
	return {"ok": true, "hold": c.get("hold", false), "why": ""}
