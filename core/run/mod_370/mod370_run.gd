## MOD-370 宿主接点。只存开关（"mod370" = {cfg}）；逐份判定现算，不进存档，只读本卡隔离目录。
class_name Mod370Run
extends RefCounted

const KEY := "mod370"

const HOST_POINTS := [
	{"at": "core/battle/battle_archive.gd stems / list / load_replay / result_of", "use": "原入口照调；Mod370Archive 独立逐份判定存在 / 列得出 / 还原得了，并给列不出的原因"},
	{"at": "core/battle/battle_trace_writer.gd write / _write_files（文件头与三份文本的格式）", "use": "只读：照它的格式同步摆样本，不调异步写入、不滚动删旧"},
	{"at": "开发工具的战斗回放浏览（列表与读回）", "use": "只读：正式接线归一线"},
	{"at": "save / load", "use": "Mod370Run.save / restore（开关）"},
]


static func save(cfg: Mod370Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod370Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod370Config.from({})
	return Mod370Config.from(m["cfg"])
