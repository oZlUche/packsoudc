## MOD-569 宿主接点。只存开关（"mod569" = {cfg}）；记录现算，不进存档；只读，不改宿主。
class_name Mod569Run
extends RefCounted

const KEY := "mod569"

const HOST_POINTS := [
	{"at": "ui/game/setup_screen.gd reveal_payload / _go_now", "use": "出发时把第三页预览此刻的圆心（center）、墨化中心（mask_center）、化开半径、圈距 × 微放大、环数、矩形框半边（rect_half）、出生点印记位置交给 flow.map_reveal，begin 完就清"},
	{"at": "core/run/game_flow.gd 出发进图", "use": "map_reveal 有东西就作为 payload.reveal 交给地图屏"},
	{"at": "ui/game/game_director.gd 换底屏", "use": "带 reveal 的载荷不叠换屏淡入"},
	{"at": "ui/game/map_screen.gd open / reveal_allowed", "use": "有圈距、换屏淡入开着、视图有画布、环图或格阵 → begin_reveal 且先不放 _after_open；否则直接 _after_open"},
	{"at": "ui/game/map_screen.gd begin_reveal", "use": "视图没尺寸先等 resized；缩放 = 圈距 ÷ RING_STEP，画布中心落在预览圆心；纸的洞开在墨化中心，半径从预览半径到最远角 × 1.3 + 两倍墨边（矩形按短边比例放大）；建 1.4 s 的补间，末尾回调 finish_reveal"},
	{"at": "ui/game/map_screen.gd apply_reveal / reveal_target", "use": "按秒数插纸半径、镜头（按倍数插缩放）、节点生长、装饰、读数；终点视角每次按平时进图现算"},
	{"at": "ui/game/map_screen.gd finish_reveal / _input", "use": "到头或转场中任意按下：停补间、落到平时进图视角、画全、撤纸、清转场，再 _after_open；转场中的按下吃掉（set_input_as_handled），转场完不再拦"},
	{"at": "ui/game/map_screen.gd _after_open", "use": "规则卡、欠着的选牌、发掘、地图教程（后三个 call_deferred）"},
	{"at": "save / load", "use": "Mod569Run.save / restore（开关）"},
]


static func save(cfg: Mod569Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod569Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod569Config.from({})
	return Mod569Config.from(m["cfg"])
