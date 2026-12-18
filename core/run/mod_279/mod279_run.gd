## MOD-279 宿主接点。只存开关（"mod279" = {cfg}）；解释是现算的，不进存档。
class_name Mod279Run
extends RefCounted

const KEY := "mod279"

const HOST_POINTS := [
	{"at": "core/run/search_session.gd draw_items / item_weights / candidates / _draw_at_least / _pick / _from_kind", "use": "只读照用：抽取本身一行不改；本卡在随机数副本上逐步重走一遍并与原入口比对"},
	{"at": "core/run/search_session.gd 搜索会话里 draw_items 的调用（search_floor = floor_for）", "use": "接线时（开发 / 回放面板）把同样参数和会话随机数交给 Mod279Draw.explain；真实会话不动"},
	{"at": "玩家可见文字", "use": "揭示前只给 Mod279Draw.for_player(res, false) = 空；揭示后只给件数与保底说明，不给哪一件是保底"},
	{"at": "save / load", "use": "Mod279Run.save / restore（开关）"},
]


static func save(cfg: Mod279Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod279Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod279Config.from({})
	return Mod279Config.from(m["cfg"])
