## MOD-301：敌人装备选取明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只列招牌、套路、流派、通用与保底替换；不选敌人、不排棋盘。
class_name Mod301Keys
extends RefCounted

const KEY := "assist.enemy_loadout"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
