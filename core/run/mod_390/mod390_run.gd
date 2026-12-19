## MOD-390 宿主接点。只存开关（"mod390" = {cfg}）；逐步明细现算，不进存档；不说专属对话、不给道具。
class_name Mod390Run
extends RefCounted

const KEY := "mod390"

const HOST_POINTS := [
	{"at": "core/meta/npcs/npc_chatter.gd open_lines / next_line / recent / _remember", "use": "原入口照调；Mod390Chatter 独立推算合并、剔除、放开与掷中"},
	{"at": "core/meta/meta_state.gd npc_said / to_dict / from_dict", "use": "只读：近期历史的存读（读回截到最近十句）"},
	{"at": "core/meta/npcs/npc_chatter.gd talk / special_for / _give", "use": "不碰：专属对话、赠物与正式交谈归一线"},
	{"at": "save / load", "use": "Mod390Run.save / restore（开关）"},
]


static func save(cfg: Mod390Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod390Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod390Config.from({})
	return Mod390Config.from(m["cfg"])
