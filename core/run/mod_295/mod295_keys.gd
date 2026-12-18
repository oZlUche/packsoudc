## MOD-295：手绘地图往返明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只在内存里核文本与图的双向往返；不覆盖编辑器当前图或源文件。
class_name Mod295Keys
extends RefCounted

const KEY := "assist.grid_roundtrip"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
