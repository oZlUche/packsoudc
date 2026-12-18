## MOD-278：首领强化清单开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 关了只给开关结果；开局仍由原 DifficultyMap.upgrade_bosses 处理。
class_name Mod278Keys
extends RefCounted

const KEY := "assist.boss_upgrade"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
