## MOD-554：地面提醒与去向明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明当前点地面清单（件数、摞数、两种标价）、点击后的弹窗与真实第一步、原点物品归属与下一次提醒状态；不改提示与正式设置。
class_name Mod554Keys
extends RefCounted

const KEY := "assist.ground_warn_detail"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
