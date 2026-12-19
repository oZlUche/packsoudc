## MOD-397 宿主接点。只存开关（"mod397" = {cfg}）；逐件分类现算，不进存档；不更新快照或迁移表。
class_name Mod397Run
extends RefCounted

const KEY := "mod397"

const HOST_POINTS := [
	{"at": "core/authoring/content_snapshot.gd load_frozen / capture / item_entry / problems", "use": "原入口照调；Mod397Diff 在副本上独立分类后对照"},
	{"at": "core/authoring/id_aliases.gd ITEMS / RETIRED_ITEMS / RESHAPED / RETIRED / resolve / old_names", "use": "只读；造变化时传自造表，不改常量"},
	{"at": "tests/fixtures/content_snapshot.json", "use": "只读：冻结快照，不重生成"},
	{"at": "save / load", "use": "Mod397Run.save / restore（开关）"},
]


static func save(cfg: Mod397Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod397Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod397Config.from({})
	return Mod397Config.from(m["cfg"])
