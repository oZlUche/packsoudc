## MOD-430：状态带轴明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把一条轴的合计拆成直接层、系统层与每个状态带的层；不改轴、不改状态。
class_name Mod430Keys
extends RefCounted

const KEY := "assist.buff_axis_share"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
