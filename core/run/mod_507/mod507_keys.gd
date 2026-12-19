## MOD-507：摘传送边校验恢复明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明临时摘下传送边做道路校验前后的图对象、边表与下一步走法；不改生成器与校验规则。
class_name Mod507Keys
extends RefCounted

const KEY := "assist.portal_restore"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
