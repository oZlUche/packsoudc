## MOD-428：回放冷却遮罩明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明回放某一刻每件道具的遮罩该怎样、实际怎样；不改出手调度与绘制。
class_name Mod428Keys
extends RefCounted

const KEY := "assist.replay_mask"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
