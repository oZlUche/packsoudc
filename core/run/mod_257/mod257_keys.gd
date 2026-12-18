## MOD-257：元素之躯明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把每包打在元素之躯上的结果列出来；不改伤害、不改敌人表，后续反应照旧。
class_name Mod257Keys
extends RefCounted

const KEY := "assist.element_body"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
