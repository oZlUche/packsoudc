## MOD-265 宿主接点。只存开关（"mod265" = {cfg}）；凭据只在这一下内存里，不进存档（附魔本身照原样写在武器 state.enchant）。
class_name Mod265Run
extends RefCounted

const KEY := "mod265"

const HOST_POINTS := [
	{"at": "core/inventory/inventory_service.gd enchant", "use": "原入口：本卡先摘牌（摘不下就停）、再以 token_from = null 调它一次，失败把牌放回原处"},
	{"at": "core/forge/forge.gd is_token / accepts / enchant_of / KEY", "use": "只读：牌、能不能附、旧附魔"},
	{"at": "ui 拖拽放手（铸牌压到武器上）", "use": "接线时放手先 Mod265Enchant.look 取凭据，确认后 confirm(凭据)；关 / 非布尔 = 照原入口直走"},
	{"at": "save / load", "use": "Mod265Run.save / restore（开关）"},
]


static func save(cfg: Mod265Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod265Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod265Config.from({})
	return Mod265Config.from(m["cfg"])
