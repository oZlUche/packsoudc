## MOD-187：回放里「首次反应讲解」的候选开关。缺键 = 原样（讲）；布尔照用；别的值只停这一项并说明原因。
## 只管讲不讲；反应事实（百科点亮的那份记录）不归它管，关了照常登记。
class_name Mod187Keys
extends RefCounted

const KEY := "assist.reaction_guide"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
