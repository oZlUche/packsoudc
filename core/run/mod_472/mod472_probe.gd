## MOD-472：一次查询同时问宿主（RecipeDef.find / matches）与独立索引，记差异。明细关时只问宿主。
class_name Mod472Probe
extends RefCounted

var cfg: Dictionary
var recipes: Array
var ix: Mod472Index = null
var rows: Array = []


func _init(list: Array, raw: Variant = {}) -> void:
	recipes = list
	cfg = Mod472Keys.resolve(raw)
	if bool(cfg.on):
		ix = Mod472Index.build(list)


## 宿主结果：选中配方 id（没有为空串）
func ask(a: StringName, b: StringName) -> String:
	var r := RecipeDef.find(recipes, a, b)
	var got := String(r.id) if r != null else ""
	if ix != null:
		var own := ix.pick(a, b)
		var raw: Array = []
		for x in recipes:
			var d := x as RecipeDef
			if d != null and d.matches(a, b):
				raw.append(String(d.id))
		rows.append({"a": String(a), "b": String(b), "host": got, "own": own.id, "reason": own.reason,
			"host_raw": raw, "own_raw": ix.raw_hits(a, b).map(func(h: Dictionary) -> String: return h.id)})
	return got


func first_diff() -> Dictionary:
	for r in rows:
		var d: Dictionary = r
		if d.host != d.own or d.host_raw != d.own_raw:
			return d
	return {}


## 定义快照：用来核重复查询不改原定义
static func snapshot(list: Array) -> Array:
	var out: Array = []
	for x in list:
		var d := x as RecipeDef
		out.append([String(d.id), Array(d.inputs).map(func(s: StringName) -> String: return String(s)), String(d.output), d.adjacent])
	return out
