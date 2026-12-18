## MOD-334 宿主接点。只存开关（"mod334" = {cfg}）；标签原样在道具定义 tags 里，注册表从 data/tags 装，明细现算，不进存档。
class_name Mod334Run
extends RefCounted

const KEY := "mod334"

const HOST_POINTS := [
	{"at": "core/inventory/tag_registry.gd implied / shown / first_per_category / is_internal / category_of / name_of", "use": "只读照用：Mod334Tags.look 分列原标签、直接父类、隐藏项、类别代表与选择依据"},
	{"at": "ui/inventory/item_tooltip.gd 标签行", "use": "只读：悬浮窗副行 = first_per_category(def.tags)"},
	{"at": "core/meta/meta_state.gd sell_tags", "use": "只读：一键出售下拉 = shown(仓库标签) 按类别名次、登记顺序排"},
	{"at": "core/inventory/item_def.gd has_tag / has_any_tag", "use": "只读：玩法过滤只看 tags（加材质），不推父类"},
	{"at": "core/authoring/content_importer.gd _implied_tags", "use": "只读：带子类就得带上级（导入期报错）"},
	{"at": "save / load", "use": "Mod334Run.save / restore（开关）"},
]


static func save(cfg: Mod334Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod334Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod334Config.from({})
	return Mod334Config.from(m["cfg"])
