## MOD-325 宿主接点。只存开关（"mod325" = {cfg}）；猎手位置、领地、冷却在 HunterSystem.to_dict、随机序号在 run.rng 里跟存档走；明细现算，不进存档。
class_name Mod325Run
extends RefCounted

const KEY := "mod325"

const HOST_POINTS := [
	{"at": "core/run/hunters/behaviors/*.gd next_node", "use": "只读照用：五类行动逻辑一行不改；接线时（开发面板、猎手悬浮）调 Mod325Move.pick / plan 给能走的邻点、感知、周期、掷数与选点"},
	{"at": "core/run/hunters/hunter_system.gd allowed_moves / _move / _step / on_player_step", "use": "只读：能走的邻点、速度几步、没走成就停；Mod325Move.act 直接调 _move 比落点与随机序号"},
	{"at": "core/run/run_state.gd _arrival_gate（travel.arrival_gate）", "use": "Mod325Move.step 在原闸门外临时包一层（玩家落点之后、猎手回合之前现算），原闸门原样调用、走完换回；正式接线由一线放进 HunterSystem 的查询"},
	{"at": "core/run/run_rng.gd next / index_of", "use": "只读：hunters 流序号"},
	{"at": "save / load", "use": "Mod325Run.save / restore（开关）"},
]


static func save(cfg: Mod325Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod325Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod325Config.from({})
	return Mod325Config.from(m["cfg"])
