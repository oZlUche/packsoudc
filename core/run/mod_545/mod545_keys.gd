## MOD-545：缺共用撤离点时两路绕行代价明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明相邻两条路线进入撤离带的首点各自到各出口的步数、共同可达出口的额外步数与不可达原因；不寻路、不移动、不改图与校验。
class_name Mod545Keys
extends RefCounted

const KEY := "assist.shared_exit_detour"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
