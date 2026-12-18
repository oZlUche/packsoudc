## MOD-285：战记筛选明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 关了只给开关结果；战记栏与回放簿照旧按原路径贴行。
class_name Mod285Keys
extends RefCounted

const KEY := "assist.log_filter"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
