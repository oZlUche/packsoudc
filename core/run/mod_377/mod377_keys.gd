## MOD-377：操作分行明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明按钮怎么分行、各按钮对着哪件；不接管悬浮窗、不执行真实交易或销毁。
class_name Mod377Keys
extends RefCounted

const KEY := "assist.action_rows"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
