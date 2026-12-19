## MOD-407：说明词条链接明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只对照说明里认出的词、标出的链接和链接目标；不改词表、不改标记。
class_name Mod407Keys
extends RefCounted

const KEY := "assist.term_links"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
