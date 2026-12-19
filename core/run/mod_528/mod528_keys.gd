## MOD-528：区块生长明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明生成期高危区每轮候选、实际连边、归属与停止原因；不改生成，不重算区门与隔离。
class_name Mod528Keys
extends RefCounted

const KEY := "assist.zone_growth"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
