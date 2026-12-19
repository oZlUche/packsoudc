## MOD-420：编辑器字段说明明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只对照字段标签、说明的来源与最终显示；不改编辑器、注释和翻译。
class_name Mod420Keys
extends RefCounted

const KEY := "assist.field_help"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
