## MOD-192：切档前原档写失败时「不切」的候选开关。缺键 = 开（写失败就不切）；布尔照用；别的值只停这一项（照原版切）并说明原因。
## 关着也照实报原档写失败，只是不拦切换。
class_name Mod192Keys
extends RefCounted

const KEY := "assist.slot_switch_guard"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
