## MOD-414 宿主接点。只存开关（"mod414" = {cfg}）；逐份现查，不进存档；负例只在内存里造。
class_name Mod414Run
extends RefCounted

const KEY := "mod414"

const HOST_POINTS := [
	{"at": "core/authoring/text_lint.gd scan / message / has_bare_number", "use": "原入口照调；Mod414Lint 逐段归类后对照命中、路径与语言"},
	{"at": "core/authoring/text_lint.gd scan_all", "use": "只读：正式作者内容逐份照查（不改校验级别）"},
	{"at": "tools/import_content.gd / tools/check_content.gd", "use": "只读：原报错出口（本卡不改级别）"},
	{"at": "save / load", "use": "Mod414Run.save / restore（开关）"},
]


static func save(cfg: Mod414Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod414Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod414Config.from({})
	return Mod414Config.from(m["cfg"])
