## MOD-553：连走打断明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只记录连走途中每一步、打断、旧计时器回调前后的位置、剩余队列、信号与实扣；不改动画、寻路与界面。
class_name Mod553Keys
extends RefCounted

const KEY := "assist.walk_interrupt_log"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
