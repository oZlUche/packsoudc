## MOD-349：代表棋盘明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只还原分组、均值、每份离均值的距离与代表棋盘；不写作者表。
class_name Mod349Keys
extends RefCounted

const KEY := "assist.snapshot_representative"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
