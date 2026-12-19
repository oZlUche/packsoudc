## MOD-565 宿主接点。只存开关（"mod565" = {cfg}）；记录现算，不进存档；只读，不改宿主。
class_name Mod565Run
extends RefCounted

const KEY := "mod565"

const HOST_POINTS := [
	{"at": "ui/game/game_director.gd _on_screen_changed", "use": "每次请求先清空挂起、令牌 +1；叠层、没有叠层开着、底屏 arrival_busy 为真 → 挂起，否则当场开"},
	{"at": "ui/game/game_director.gd _hold_screen", "use": "挂起 = [screen, payload]（后到的覆盖旧的）；落地信号上一次性连 _try_release（已连着就不再连）"},
	{"at": "ui/game/game_director.gd _try_release / _process", "use": "底屏不忙才开挂起的那一屏；_process 每帧再试一次"},
	{"at": "ui/game/map_screen.gd arrival_busy", "use": "棋子还在跳 / 落地中，或这一步新升的级弹出的选牌还开着 = 忙；第一次发现这一步升了级时顺手弹选牌"},
	{"at": "ui/game/map_screen.gd step / close_level_pick / level_pick_panel choose", "use": "走一步前记下欠几次选牌；收起或选完撤掉选牌窗"},
	{"at": "ui/map/map_view.gd hop_from / _process / settled", "use": "动画开：跳 + 落地 LAND_SEC 后发 settled；动画关：不跳、不发"},
	{"at": "save / load", "use": "Mod565Run.save / restore（开关）"},
]


static func save(cfg: Mod565Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod565Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod565Config.from({})
	return Mod565Config.from(m["cfg"])
