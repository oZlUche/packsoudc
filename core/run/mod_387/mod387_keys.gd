## MOD-387：解锁对象索引明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每个解锁键由谁授予、开了什么、现在锁没锁；不发奖、不改解锁顺序。
class_name Mod387Keys
extends RefCounted

const KEY := "assist.unlock_index"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
