## MOD-364 宿主接点。只存开关（"mod364" = {cfg}）；重建与对照明细现算，不进存档，只写本卡临时目录。
class_name Mod364Run
extends RefCounted

const KEY := "mod364"

const HOST_POINTS := [
	{"at": "core/battle/battle_trace_writer.gd write / flush / _write_files", "use": "原入口照写；after 回调里记顺序与目录；Mod364Family.rebuild 从三份文件独立重建"},
	{"at": "core/battle/battle_archive.gd new_stem / stems / prune / load_replay", "use": "只读：主干与重名判断、按文件名排的滚动删旧；Mod364Family.keep_by_order 按写入先后另算"},
	{"at": "core/run/node_events.gd（开打处填 info、调 write）", "use": "只读：正式接线归一线"},
	{"at": "save / load", "use": "Mod364Run.save / restore（开关）"},
]


static func save(cfg: Mod364Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod364Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod364Config.from({})
	return Mod364Config.from(m["cfg"])
