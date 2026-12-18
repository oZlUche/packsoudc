## MOD-244：资源明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管把资源变化按来路列出来；结算时钟、回复与消耗照旧，开关怎么拨都一样。
class_name Mod244Keys
extends RefCounted

const KEY := "assist.resource_ledger"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
