## MOD-369：候选表配对明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把难度候选表逐场配对与分组归属摆出来；不改候选表。
class_name Mod369Keys
extends RefCounted

const KEY := "assist.candidate_pairs"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
