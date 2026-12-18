## MOD-119 入口：冻结本趟地图开关（[Mod06Config]），给一张交易盘（报价 / 确认 / 撤单 / 关店退回）。营地集市的键原样留在未知键里，不起作用
class_name Mod119Run
extends RefCounted

const T := preload("res://core/run/mod_119/mod119_table.gd")

const ID := "mod119"
const HOST_POINTS := [
	{"at": "shop screen deal key", "use": "Mod119Run.quote then Mod119Run.confirm(ticket, rid)"},
	{"at": "shop screen leave / cancel", "use": "Mod119Run.cancel / Mod119Run.shut"},
	{"at": "map.shop switched off while a table is open", "use": "Mod119Run.shut (items go home, nothing swallowed)"},
	{"at": "run save", "use": "Mod119Run.save(book) next to node.content.shop"},
]

var session: ShopSession = null
var cfg: Mod06Config = null
var book: Dictionary = {}
var belt_room: Callable = Callable()


static func open(s: ShopSession, raw: Variant = {}, p_book: Variant = null) -> Mod119Run:
	var r := Mod119Run.new()
	r.session = s
	r.cfg = Mod06Config.from(raw)
	r.book = p_book if p_book is Dictionary else T.new_book()
	return r


func _opts() -> Dictionary:
	return {"belt_room": belt_room} if belt_room.is_valid() else {}


func quote() -> Dictionary:
	return T.quote(session, cfg, _opts())


func confirm(ticket: Dictionary, rid: String) -> Dictionary:
	return T.confirm(session, cfg, book, ticket, rid, _opts())


func cancel() -> Dictionary:
	return T.cancel(session)


func shut() -> Dictionary:
	return T.shut(session)


static func save(p_book: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(p_book)) as Dictionary


## 读回：整数还原
static func restore(d: Variant) -> Dictionary:
	var b := T.new_book()
	if not d is Dictionary:
		return b
	for rid in (d as Dictionary).get("done", {}):
		var r: Dictionary = (d["done"][rid] as Dictionary).duplicate(true)
		r["node"] = int(r.get("node", -1))
		for k in ["wallet", "purse"]:
			r[k] = (r.get(k, []) as Array).map(func(v: Variant) -> int: return int(v))
		var ev: Dictionary = r.get("event", {})
		for k in ["got", "gave"]:
			ev[k] = (ev.get(k, []) as Array).map(func(v: Variant) -> int: return int(v))
		for k in ["paid", "change"]:
			ev[k] = int(ev.get(k, -1))
		b["done"][String(rid)] = r
	return b
