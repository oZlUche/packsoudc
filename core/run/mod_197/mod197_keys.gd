## MOD-197：开局「整理」（把带回来的棋盘倒进暂存）这个可选入口的候选开关。缺键 = 原样（能整理）；布尔照用；别的值只停这一项并说明原因。
## 只管整理入口；已经暂存的东西归还不归它管，关了照样能还。
class_name Mod197Keys
extends RefCounted

const KEY := "assist.stash_tidy"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
