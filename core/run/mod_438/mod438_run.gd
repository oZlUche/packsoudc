## MOD-438 宿主接点。只存开关（"mod438" = {cfg}）；逐包现算，不进存档；只读，不改宿主。
class_name Mod438Run
extends RefCounted

const KEY := "mod438"

const HOST_POINTS := [
	{"at": "core/battle/effects/modify_damage.gd apply", "use": "原入口照调：受伤前规则改当前包；包外调用看是否静默跳过"},
	{"at": "core/battle/damage/damage_packet.gd add_flat / add_percent / invert / cancel / pending", "use": "只读包上的合计、反转与取消标志"},
	{"at": "core/battle/damage/damage_resolver.gd resolve 第 2、3、5 步", "use": "原结算照跑：先乘百分比、再加固定、减到 0、反转、落血或治疗"},
	{"at": "core/battle/battle_context.gd dispatch_before_damage / current_damage", "use": "登记次序 = 挨打一方的摆放次序；结算后包栈清空"},
	{"at": "save / load", "use": "Mod438Run.save / restore（开关）"},
]


static func save(cfg: Mod438Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod438Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod438Config.from({})
	return Mod438Config.from(m["cfg"])
