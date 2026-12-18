## MOD-223：切局收尾的追踪开关（收尾前后各对象还挂着几条连接、丢了几个迟到回调）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管追踪；收尾照做，开关怎么拨都一样。
class_name Mod223Keys
extends RefCounted

const KEY := "assist.dispose_trace"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
