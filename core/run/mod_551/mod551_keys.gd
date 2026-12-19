## MOD-551：事件首访与新地点探索分别计数明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每次移动、挂起、完成、取消、等待与预览前后的首访、到过的点、探索、路程与历史，独立记账后与原旅程对照；不改结算。
class_name Mod551Keys
extends RefCounted

const KEY := "assist.arrival_ledger"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
