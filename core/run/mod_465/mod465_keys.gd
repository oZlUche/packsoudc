## MOD-465：缺格统计明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明缺格变更前后每格的禁用、可用、空闲与下一次放入落点；不改棋盘。
class_name Mod465Keys
extends RefCounted

const KEY := "assist.blocked_cells"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
