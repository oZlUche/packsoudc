## MOD-462：读回后物品编号续接明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明读回各容器后下一件正式物品的编号、跳过项与重号来源；不改编号、不重编存档。
class_name Mod462Keys
extends RefCounted

const KEY := "assist.restore_counter"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
