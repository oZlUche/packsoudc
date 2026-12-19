## MOD-427：状态监听明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每条增层与清空事件上谁订阅、谁命中、谁响应；不改到期时间与清除算法。
class_name Mod427Keys
extends RefCounted

const KEY := "assist.status_listeners"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
