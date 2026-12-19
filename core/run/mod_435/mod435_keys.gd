## MOD-435：对白时间线明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每个对白候选何时出现、说了哪句或为何略过；不改选句、不写战后记忆、不碰战斗随机。
class_name Mod435Keys
extends RefCounted

const KEY := "assist.bark_timeline"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
