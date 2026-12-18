## MOD-332：格阵分段材料明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只复演格阵逐段写产物与挑材料点；不改生成，不套用环图的外溢规则。
class_name Mod332Keys
extends RefCounted

const KEY := "assist.segment_materials"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
