## MOD-180：读档修复摘要（「存档修复：……」那一句）的候选开关。缺键 = 原样（显示）；布尔照用；别的值只停这一项并说明原因。
## 只管这句可选摘要；新版只读、备份位置两句警示不归它管，永远照原版显示。
class_name Mod180Keys
extends RefCounted

const KEY := "assist.repair_summary"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
