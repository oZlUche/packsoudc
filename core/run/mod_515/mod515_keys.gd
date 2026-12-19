## MOD-515：逐次指定搜索收获明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明节点内容 search_finds 逐次指定、首轮固定追加与随机回退的实际结果；不改搜索规则、保底与抽签。
class_name Mod515Keys
extends RefCounted

const KEY := "assist.scripted_finds"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
