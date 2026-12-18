## MOD-242：治疗明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管把一口治疗拆成「真回上 / 溢出 / 被截」给人看；回复公式和结算照旧，关了也不重放治疗。
class_name Mod242Keys
extends RefCounted

const KEY := "assist.heal_detail"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
