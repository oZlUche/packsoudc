## MOD-247 宿主接点。只存开关（"mod247" = {cfg}）；明细从一场的日志现读，不进存档。
class_name Mod247Run
extends RefCounted

const KEY := "mod247"

const HOST_POINTS := [
	{"at": "core/battle/combatant_runtime.gd mark_dead / settle_death / settle_undying", "use": "只读：EFFECT_RESOLVED undying（until）与 DIED"},
	{"at": "core/battle/battle_sim.gd _resolve_instant（settle_regen → settle_undying → 出手）", "use": "只读：同一刻的先后，决定到期同刻的回复算不算"},
	{"at": "BattleResult.log / 回放读回的事件", "use": "Mod247Run.read(log, cfg)：开着时返回 Mod247Death.read，关 / 非布尔返回 {why}"},
	{"at": "save / load", "use": "Mod247Run.save / restore（开关）"},
]


static func read(events: Array, cfg: Mod247Config = null) -> Dictionary:
	var why := cfg.why() if cfg != null else ""
	if why != "":
		return {"why": why}
	var res := Mod247Death.read(events)
	res["why"] = ""
	return res


static func save(cfg: Mod247Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod247Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod247Config.from({})
	return Mod247Config.from(m["cfg"])
