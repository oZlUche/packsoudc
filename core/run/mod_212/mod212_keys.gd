## MOD-212：终局时「开着的搜索 / 交易、没揭示的收获、桌上的货去了哪」报告开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管报告；真实清理（关会话、落地、退货、记阶段）照原版做，开关怎么拨都一样。
class_name Mod212Keys
extends RefCounted

const KEY := "assist.end_report"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
