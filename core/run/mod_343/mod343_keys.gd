## MOD-343：奖励池抽样明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只复核奖励池实抽统计与期望；不改概率，不另写抽取。
class_name Mod343Keys
extends RefCounted

const KEY := "assist.reward_sampling"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
