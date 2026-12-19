## MOD-520：共用撤离点明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明生成期每对相邻路线的撤离环间候选、最近出口距离、锁定与补位；不改生成、不含收费标记。
class_name Mod520Keys
extends RefCounted

const KEY := "assist.shared_extracts"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
