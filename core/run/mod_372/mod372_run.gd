## MOD-372 宿主接点。只存开关（"mod372" = {cfg}）；逐步明细现算，不进存档，只读写本卡隔离目录。
class_name Mod372Run
extends RefCounted

const KEY := "mod372"

const HOST_POINTS := [
	{"at": "core/battle/battle_diagnostics.gd write / write_viewing / pin / prune / list / load_pack", "use": "原入口照调，目录一律显式给；Mod372Pin 记每步目录、计数与字节，独立算该留哪几份"},
	{"at": "core/battle/battle_diag_pack.gd capture / rerun / summary / compare", "use": "只读：固定副本读回后重跑，与抓时摘要比"},
	{"at": "core/run/node_events.gd（开打处 on() 才抓、stem_of 起名、write 落盘）", "use": "只读：采集设置与正式接线归一线"},
	{"at": "save / load", "use": "Mod372Run.save / restore（开关）"},
]


static func save(cfg: Mod372Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod372Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod372Config.from({})
	return Mod372Config.from(m["cfg"])
