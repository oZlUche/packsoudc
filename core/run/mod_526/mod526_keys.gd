## MOD-526：孤点收留与回接明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明生成期孤点收留与断开分量回接的逐轮候选、容量、加边与可达集合；不改生成与隔离规则。
class_name Mod526Keys
extends RefCounted

const KEY := "assist.stranded_reconnect"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
