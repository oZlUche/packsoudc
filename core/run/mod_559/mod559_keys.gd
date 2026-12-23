## MOD-559：离点监听影响明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只列 leaving 上实际接着的监听、单步前后与离点那一刻的状态差；不移除监听、不改顺序。
class_name Mod559Keys
extends RefCounted

const KEY := "assist.leave_listener_effects"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
