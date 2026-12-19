## MOD-473：独立的家族账。按登记次序收定义（同 id 先到先得），只读定义里的 blessed_of 归家族；
## 不调 ItemDatabase.variants_of / get_def。根分「已登记」「未登记但有异体」「空家族」三种。
class_name Mod473Family
extends RefCounted

## id 文本 -> ItemDef（首条保留）
var defs: Dictionary = {}
## 被拒的重复登记：[id]
var dup: Array = []


func add(d: ItemDef) -> bool:
	var k := String(d.id)
	if defs.has(k):
		dup.append(k)
		return false
	defs[k] = d
	return true


func clear() -> void:
	defs.clear()
	dup.clear()


## 查询 id 的根：异体给它的 blessed_of，其他给自己
func root_of(id: String) -> String:
	var d: ItemDef = defs.get(id, null)
	if d != null and d.blessed_of != &"":
		return String(d.blessed_of)
	return id


## 家族成员（按文本升序）与根的状态：registered / unregistered / empty
func family(id: String) -> Dictionary:
	var root := root_of(id)
	var out: Array = []
	for k in defs:
		var d: ItemDef = defs[k]
		if k == root or String(d.blessed_of) == root:
			out.append(k)
	out.sort()
	var state := "registered" if defs.has(root) else ("unregistered" if not out.is_empty() else "empty")
	return {"root": root, "members": out, "root_state": state}
