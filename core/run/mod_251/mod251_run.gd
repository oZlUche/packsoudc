## MOD-251 宿主接点。只存开关（"mod251" = {cfg}）；时间表只在这一场内存里，不进存档。
class_name Mod251Run
extends RefCounted

const KEY := "mod251"

const HOST_POINTS := [
	{"at": "core/battle/cadences/cooldown_cadence.gd next_time / commit / chilled", "use": "只读：READY_AT 现值；预览用 Mod251Clock.duration_now / chilled_now 同算法，不调会写入的原函数"},
	{"at": "core/battle/rule_engine.gd fire_scheduled（commit → 入堆 → RULE_FIRE / RULE_SKIP）", "use": "只读：Mod251Tap 记每次尝试"},
	{"at": "BattleSim.run_context 调用方", "use": "Mod251Table.fight(ctx, sec, cfg)；已有 trace 时不挂"},
	{"at": "save / load", "use": "Mod251Run.save / restore（开关）"},
]


static func save(cfg: Mod251Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod251Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod251Config.from({})
	return Mod251Config.from(m["cfg"])
