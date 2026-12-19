## MOD-481：事件增益条件明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明增益标签与地图增益编号两条条件按激活来源的预期命中、宿主结果与说明文本；不改授予、过期与事件。
class_name Mod481Keys
extends RefCounted

const KEY := "assist.event_buff_match"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
