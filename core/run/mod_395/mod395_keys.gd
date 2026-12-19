## MOD-395：百科检索明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明一次搜索命中了哪些页、每页打开后能不能看到这段字；不改搜索、不改解锁。
class_name Mod395Keys
extends RefCounted

const KEY := "assist.help_search"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
