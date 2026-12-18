## MOD-183：可选「收起」入口（把这个点的叠层最小化回地图）的候选开关。缺键 = 原样（能收）；布尔照用；别的值只停这一项并说明原因。
## 只管可选收起；必须先处理的选择、战利品收起后的强制后续（搜索阶段落地、猎手、精英宝箱、BOSS 撤离）和「回到这个点」都不归它管。
class_name Mod183Keys
extends RefCounted

const KEY := "assist.overlay_minimize"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
