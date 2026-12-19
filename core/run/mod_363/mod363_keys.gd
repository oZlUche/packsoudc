## MOD-363：敌人清单与实遇明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把覆盖清单与图上实遇的逐点明细摆出来；不改扫表结果。
class_name Mod363Keys
extends RefCounted

const KEY := "assist.population_detail"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
