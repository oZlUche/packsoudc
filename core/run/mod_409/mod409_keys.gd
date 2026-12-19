## MOD-409：模板引用明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只对照模板里的内容引用和实际解析到的对象；不改模板、不改库。
class_name Mod409Keys
extends RefCounted

const KEY := "assist.typed_refs"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
