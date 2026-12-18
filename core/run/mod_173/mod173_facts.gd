## MOD-173：真实动作事实账。每次真的做成（合成成功、入库搬动了东西）凭一个事件键记一条；
## 同一个键再到 = 同一通知重复到达，不再记；同类动作再次真正发生 = 新键，新记一条。
## 读档回来的记录只是历史，不会再被当成新的成功。
class_name Mod173Facts
extends RefCounted

var facts: Array = []          # [{key, kind, n}]
var keys := {}                 # 事件键 → 第几条
var counts := {}               # 动作 → 真正发生几次
var dups := {}                 # 动作 → 重复到达几次
var store_seq := 0             # 入库事件号（候选自带；原版没有）


## 返回 {"fresh": 是不是新事实, "kind", "n": 这类第几次}
func record(kind: StringName, key: String) -> Dictionary:
	var k := String(kind)
	if key == "" or keys.has(key):
		dups[k] = int(dups.get(k, 0)) + 1
		return {"fresh": false, "kind": k, "n": int(counts.get(k, 0))}
	counts[k] = int(counts.get(k, 0)) + 1
	keys[key] = facts.size()
	facts.append({"key": key, "kind": k, "n": int(counts[k])})
	return {"fresh": true, "kind": k, "n": int(counts[k])}


func next_store_key() -> String:
	store_seq += 1
	return "store:%d" % store_seq


func count(kind: StringName) -> int:
	return int(counts.get(String(kind), 0))


func dup_count(kind: StringName) -> int:
	return int(dups.get(String(kind), 0))


func to_dict() -> Dictionary:
	return {"facts": facts.duplicate(true), "store_seq": store_seq}


static func from_dict(d: Variant) -> Mod173Facts:
	var f := Mod173Facts.new()
	if not (d is Dictionary):
		return f
	f.store_seq = int((d as Dictionary).get("store_seq", 0))
	for row in (d as Dictionary).get("facts", []):
		if not (row is Dictionary):
			continue
		var key := String(row.get("key", ""))
		var kind := String(row.get("kind", ""))
		if key == "" or kind == "" or f.keys.has(key):
			continue
		f.counts[kind] = int(f.counts.get(kind, 0)) + 1
		f.keys[key] = f.facts.size()
		f.facts.append({"key": key, "kind": kind, "n": int(f.counts[kind])})
	return f
