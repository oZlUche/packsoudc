## MOD-241：反伤关联查询开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管「这一下反伤是哪一下引出的」；伤害分类、结算与战报照旧。
class_name Mod241Keys
extends RefCounted

const KEY := "assist.reflect_links"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
