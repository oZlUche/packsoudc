## MOD-488：独一物品持有范围明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明独一物品事件条件看到的持有来源与含当前局的发放预查的差别；不改发放与条件。
class_name Mod488Keys
extends RefCounted

const KEY := "assist.event_owned_sources"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
