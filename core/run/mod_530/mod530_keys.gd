## MOD-530：高危区内容落位明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明高危区精英与搜索点的候选顺序、实际锁定、缺额、后续改型与最终校验；不改路网、门数与遭遇。
class_name Mod530Keys
extends RefCounted

const KEY := "assist.zone_content"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
