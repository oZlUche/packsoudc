## MOD-250：状态区间明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管把状态的生效区间与到期列出来；续期、到期效果、出手顺序与系统时钟照旧，关了也不额外结算。
class_name Mod250Keys
extends RefCounted

const KEY := "assist.status_spans"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
