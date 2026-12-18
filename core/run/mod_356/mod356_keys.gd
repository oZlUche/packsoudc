## MOD-356：按局抽样明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把按局抽整组与逐对取差的入样明细摆出来；不改统计结果。
class_name Mod356Keys
extends RefCounted

const KEY := "assist.run_clusters"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
