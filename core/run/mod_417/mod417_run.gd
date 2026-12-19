## MOD-417 宿主接点。只存开关（"mod417" = {cfg}）；逐件现核，不进存档；只在内存副本里改，不改磁盘库。
class_name Mod417Run
extends RefCounted

const KEY := "mod417"

const HOST_POINTS := [
	{"at": "core/authoring/content_library.gd parts / part / parts_for / instance_of / reset", "use": "原入口照调；Mod417Parts 跟踪原定义、两份实例与嵌套资源"},
	{"at": "core/authoring/content_exporter.gd dump / _encode_object", "use": "原入口照调：写 \"@id\" 还是内联"},
	{"at": "core/authoring/content_importer.gd import_of / _resolve_part", "use": "原入口照调：\"@id\" 读回与错类别拒绝"},
	{"at": "save / load", "use": "Mod417Run.save / restore（开关）"},
]


static func save(cfg: Mod417Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod417Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod417Config.from({})
	return Mod417Config.from(m["cfg"])
