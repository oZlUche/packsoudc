## MOD-495：托付入口与出口关闭明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明撤离点「撤离」「托付」两项的可选性与保险箱余位；不改保险箱、倒计时、收费与撤离结算。
class_name Mod495Keys
extends RefCounted

const KEY := "assist.entrust_access"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
