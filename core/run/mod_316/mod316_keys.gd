## MOD-316：秒杀收尾明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只记录同一份挂战走秒杀或真打两条路的收尾差别；不改秒杀来源、战斗引擎与胜场统计。
class_name Mod316Keys
extends RefCounted

const KEY := "assist.smite_outcome"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
