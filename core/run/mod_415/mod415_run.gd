## MOD-415 宿主接点。只存开关（"mod415" = {cfg}）；逐批现跑，不进存档；输入只在内存里造，不落盘。
class_name Mod415Run
extends RefCounted

const KEY := "mod415"

const HOST_POINTS := [
	{"at": "core/authoring/content_importer.gd import_of / Context", "use": "原入口照调；每份一张 ImportReport，Mod415Diag 合并后独立对照"},
	{"at": "core/authoring/import_report.gd error / warn / merge / ok / to_text / bbcode / summary", "use": "原入口照调：来源、路径、严重度与三种输出的定位"},
	{"at": "tools/import_content.gd / tools/normalize_content.gd", "use": "只读：共用一张报告换来源 / 每份一张再合并 两种原用法"},
	{"at": "save / load", "use": "Mod415Run.save / restore（开关）"},
]


static func save(cfg: Mod415Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod415Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod415Config.from({})
	return Mod415Config.from(m["cfg"])
