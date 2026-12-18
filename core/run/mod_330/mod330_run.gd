## MOD-330 宿主接点。只存开关（"mod330" = {cfg}）；棋盘缺格原样在角色 board_mask 里，拼件每次现算，不进存档。
class_name Mod330Run
extends RefCounted

const KEY := "mod330"

const HOST_POINTS := [
	{"at": "core/inventory/board_contour.gd pieces / pinch_points / is_blocked", "use": "只读照用：拼件、对角相接顶点；Mod330Contour.check 拿同一份可用格独立还原后逐件对照"},
	{"at": "ui/widgets/board_frame.gd _draw", "use": "只读：界面按 k = cell / CELL 缩放平移拼件；Mod330Contour.seams 照这个缩放核接缝"},
	{"at": "core/authoring/content_importer.gd _check_character_board", "use": "只读照用：缺格出界 / 重复 / 整盘挖空 / 对角相接报错；Mod330Contour.board_cells 数对角那几条"},
	{"at": "core/run/character_def.gd shape_board", "use": "只读：缺格 set_blocked；框认的可用格 = 能放东西的格"},
	{"at": "save / load", "use": "Mod330Run.save / restore（开关）"},
]


static func save(cfg: Mod330Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod330Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod330Config.from({})
	return Mod330Config.from(m["cfg"])
