class_name Net
## IP-адреса и ping. Считает по-настоящему: маска, адрес сети, широковещательный, занятые адреса, шлюз.
## Настройки лежат в приборе: devs[id].st.ip, .mask, .gw.

const ROUTER := "192.168.1.1"


## "192.168.1.10" -> число или -1, если это не адрес.
static func num(t: String) -> int:
	var p := t.strip_edges().split(".")
	if p.size() != 4: return -1
	var n := 0
	for x in p:
		if not x.is_valid_int() or int(x) < 0 or int(x) > 255 or x.length() > 3: return -1
		n = n * 256 + int(x)
	return n


## Маска: сначала только единицы, потом только нули.
static func is_mask(m: int) -> bool:
	if m <= 0: return false
	var inv := 0xFFFFFFFF ^ m
	return inv & (inv + 1) == 0


## Что не так с настройками компьютера. "" если всё верно. out: нужен ли выход наружу.
static func wrong(st: Dictionary, hosts: Dictionary, out: bool) -> String:
	var ip := num(st.get("ip", ""))
	var mask := num(st.get("mask", ""))
	if st.get("ip", "") == "": return "У компьютера нет IP-адреса. Письмо без обратного адреса."
	if ip < 0: return "Это не IP-адрес: нужны четыре числа от 0 до 255 через точку."
	if not is_mask(mask): return "Маска не похожа на маску. Она отделяет номер сети от номера компьютера."
	var r := num(ROUTER)
	if ip & mask != r & mask: return "Компьютер и роутер в разных сетях. Кричит через забор, а забор в другой деревне."
	if ip == ip & mask: return "Это адрес самой сети. Компьютеру его не дают."
	if ip == ip | (0xFFFFFFFF ^ mask): return "Адрес широковещательный. Ты сейчас крикнул на весь дом."
	if ip == r: return "Конфликт: этот адрес уже носит роутер. Два директора, один стул."
	for h in hosts:
		if num(h) == ip: return "Конфликт адресов: такой уже занял %s. Два директора, один стул." % hosts[h]
	if out and num(st.get("gw", "")) != r: return "Шлюз не тот. Компьютер не знает, где дверь наружу."
	return ""


## Ping от компьютера до "router" или "net". Возвращает {ok, why, hops}: докуда долетел пакет.
static func ping(s: Site, from: String, target: String) -> Dictionary:
	var no := func(why: String, hops: int) -> Dictionary: return {"ok": false, "why": why, "hops": hops}
	var d: Dictionary = s.devs[from]
	if not s.powered(d): return no.call("Компьютер выключен. Рядом нет живой розетки.", 0)
	var bad := wrong(d.st, s.hosts, target == "net")
	if bad.begins_with("У компьютера") or bad.begins_with("Это не") or bad.begins_with("Маска"): return no.call(bad, 0)
	if not s.reaches(from, "router"): return no.call("Роутер недоступен: по пути обрыв, нет питания или пары перепутаны.", 0)
	for r in s.devs.values():
		if r.t == "router" and r.st.get("hung", false): return no.call("До роутера долетело, а ответа нет. Он на месте, но не разговаривает.", 1)
	if bad: return no.call(bad, 0 if bad.begins_with("Шлюз") else 1)
	if target == "router": return {"ok": true, "why": "", "hops": 1}
	if not s.reaches(from, "ont"): return no.call("Роутер отвечает, но наружу выхода нет. Проверь WAN и терминал провайдера.", 1)
	return {"ok": true, "why": "", "hops": 3}
