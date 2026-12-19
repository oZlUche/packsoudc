## MOD-472：配方双料索引。按两个输入的标识及次数独立建键（与先后无关），每个键下按原列表次序留全部命中；
## 原始双料匹配（不看 adjacent）与可选配方（adjacent 为真）分开。不调 RecipeDef.matches / find。
class_name Mod472Index
extends RefCounted

## 键 -> [{pos, id, output, adjacent}]，pos 为原列表下标
var by_key: Dictionary = {}
## 输入长度不是 2 的：[{pos, id, size}]
var bad_len: Array = []
## 空位（输入里有空标识）的：[pos]
var blank: Array = []
var total := 0


## 两个标识 + 次数 → 键：同料 "a*2"，异料按字典序 "a+b"
static func key_of(a: StringName, b: StringName) -> String:
	var x := String(a)
	var y := String(b)
	if x == y:
		return "%s*2" % x
	if x > y:
		var t := x
		x = y
		y = t
	return "%s+%s" % [x, y]


static func build(recipes: Array) -> Mod472Index:
	var ix := Mod472Index.new()
	for p in recipes.size():
		var r := recipes[p] as RecipeDef
		if r == null:
			continue
		ix.total += 1
		if r.inputs.size() != 2:
			ix.bad_len.append({"pos": p, "id": String(r.id), "size": r.inputs.size()})
			continue
		if r.inputs[0] == &"" or r.inputs[1] == &"":
			ix.blank.append(p)
		var k := key_of(r.inputs[0], r.inputs[1])
		if not ix.by_key.has(k):
			ix.by_key[k] = []
		(ix.by_key[k] as Array).append({"pos": p, "id": String(r.id), "output": String(r.output), "adjacent": r.adjacent})
	return ix


## 原始双料命中（不看 adjacent），按原次序
func raw_hits(a: StringName, b: StringName) -> Array:
	return (by_key.get(key_of(a, b), []) as Array).duplicate(true)


## 首个可用：命中里第一条 adjacent 为真的；reason = picked / only_off / none
func pick(a: StringName, b: StringName) -> Dictionary:
	var hits := raw_hits(a, b)
	for h in hits:
		if bool((h as Dictionary).adjacent):
			return {"reason": "picked", "id": (h as Dictionary).id, "pos": (h as Dictionary).pos, "hits": hits.size()}
	return {"reason": "only_off" if not hits.is_empty() else "none", "id": "", "pos": -1, "hits": hits.size()}


## 同一键下多条可用（会被首条遮住的）
func shadowed() -> Array:
	var out: Array = []
	var keys := by_key.keys()
	keys.sort()
	for k in keys:
		var on: Array = (by_key[k] as Array).filter(func(h: Dictionary) -> bool: return bool(h.adjacent))
		if on.size() > 1:
			out.append({"key": k, "ids": on.map(func(h: Dictionary) -> String: return h.id)})
	return out
