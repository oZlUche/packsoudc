## MOD-322：材料点落位明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只记录生成时每环材料点的需求、承接、落位与外溢；不改生成，不重做难度留点。
class_name Mod322Keys
extends RefCounted

const KEY := "assist.ring_materials"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
