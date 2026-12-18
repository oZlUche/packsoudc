## MOD-333：沙漏中轴明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只按实际规模解释沙漏形状与中轴附加点；不改生成，不碰双侧出生重标与门禁事件。
class_name Mod333Keys
extends RefCounted

const KEY := "assist.hourglass_axis"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
