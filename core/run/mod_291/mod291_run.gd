## MOD-291 宿主接点。只存开关（"mod291" = {cfg}）；经验与两份历史原样在 LevelModule.xp / history、FaithPower.history 里，跟存档走；明细现算，不进存档。
class_name Mod291Run
extends RefCounted

const KEY := "mod291"

const HOST_POINTS := [
	{"at": "core/run/faith/faith_power.gd credit / _add / _record / changed / history / points", "use": "只读照用：记点本身一行不改；接线时 RunState 里喂 credit 的各处（金钱、战斗、走图、事件、置入、取得）可先 Mod291Credit.explain 看明细，或改走 Mod291Credit.credit（原 credit 一次 + 对账）"},
	{"at": "core/run/modules/level_module.gd gain / mult / paused / history / rules().level_of", "use": "只读：实际进账、难度系数、跨级"},
	{"at": "core/run/faith/deeds/*.gd gain", "use": "只读：各 deed 原值（无状态，可重复问）"},
	{"at": "save / load", "use": "Mod291Run.save / restore（开关）"},
]


static func save(cfg: Mod291Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod291Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod291Config.from({})
	return Mod291Config.from(m["cfg"])
