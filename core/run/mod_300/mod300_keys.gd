## MOD-300：持有物掉落明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只列敌人持有物逐件掷骰、必掉、最低件数与最低占比补足；不改珍宝、精英宝箱、劣化武器与并箱。
class_name Mod300Keys
extends RefCounted

const KEY := "assist.held_drop"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
