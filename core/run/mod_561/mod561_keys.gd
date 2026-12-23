## MOD-561：停走再点的输入与落地时序明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只记鼠标手势、每一步到达与站定的时刻；不改输入、连走队列与计时。
class_name Mod561Keys
extends RefCounted

const KEY := "assist.walk_pointer_log"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
