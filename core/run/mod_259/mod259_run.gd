## MOD-259 宿主接点。只存开关（"mod259" = {cfg}）；查询不写档、不发物、不动随机流。
class_name Mod259Run
extends RefCounted

const KEY := "mod259"

const HOST_POINTS := [
	{"at": "core/run/unique_items.gd owned_ids / can_give", "use": "只读：原独一闸（本卡结果与它逐件对照）"},
	{"at": "core/run/run_state.gd 事件给物（UniqueItems.can_give）/ core/run/jimie_path.gd / core/meta/npcs/npc_chatter.gd", "use": "接线时发放前调 Mod259Unique.look 取凭据，真正发之前调 Mod259Unique.claim(凭据) 重查最新位置；拒了就不发"},
	{"at": "meta.reward_pending / warehouse / board / market_stock；run.board / storage / SafeModule / NodeStorageModule.nodes / pending_loot / events.current_search.haul_box / current_shop / pending_battle / map node content(items, shop)", "use": "只读：各处占用"},
	{"at": "save / load", "use": "Mod259Run.save / restore（开关）"},
]


static func save(cfg: Mod259Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod259Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod259Config.from({})
	return Mod259Config.from(m["cfg"])
