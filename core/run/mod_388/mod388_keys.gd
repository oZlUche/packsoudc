## MOD-388：存档位摘要明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每个存档位各份文件的状态与摘要从哪来；不读档、不迁移、不删、不备份、不换位。
class_name Mod388Keys
extends RefCounted

const KEY := "assist.slot_summary"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
