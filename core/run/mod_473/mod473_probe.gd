## MOD-473：同一批定义同时登记进宿主 ItemDatabase 与独立家族账，按 id 问家族，对照宿主 variants_of；
## 另列家族里哪些不在可生成索引 ids() 里（封存、锁着、赐福版等）。明细关时只登记宿主。
class_name Mod473Probe
extends RefCounted

const F := preload("res://core/run/mod_473/mod473_family.gd")

var cfg: Dictionary
var db := ItemDatabase.new()
var own: Mod473Family = null
var rows: Array = []


func _init(raw: Variant = {}) -> void:
	cfg = Mod473Keys.resolve(raw)
	if bool(cfg.on):
		own = F.new()


## 依次登记；返回宿主每条的结果
func register_all(list: Array) -> Array:
	var res: Array = []
	for d in list:
		res.append(db.register(d))
		if own != null:
			own.add(d)
	return res


static func _txt(a: Array) -> Array:
	return a.map(func(x: Variant) -> String: return String(x))


## 宿主家族（文本）；明细开时记一行对照
func ask(id: String) -> Array:
	var host := _txt(db.variants_of(StringName(id)))
	if own != null:
		var f := own.family(id)
		var gen := _txt(db.ids())
		var all := _txt(db.all_ids())
		rows.append({"id": id, "host": host, "own": f.members, "root": f.root, "root_state": f.root_state,
			"not_in_ids": (f.members as Array).filter(func(m: String) -> bool: return not gen.has(m)),
			"not_in_all": (f.members as Array).filter(func(m: String) -> bool: return not all.has(m))})
	return host


func first_diff() -> Dictionary:
	for r in rows:
		if (r as Dictionary).host != (r as Dictionary).own:
			return r
	return {}


func clear() -> void:
	db.clear()
	if own != null:
		own.clear()
