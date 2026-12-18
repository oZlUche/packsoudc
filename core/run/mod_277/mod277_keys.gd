## MOD-277：随机流预演开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 关了只给开关结果；原调用方照旧直接取用 RunRNG。
class_name Mod277Keys
extends RefCounted

const KEY := "assist.stream_preview"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
