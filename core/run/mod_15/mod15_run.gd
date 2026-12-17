## MOD-15：本趟冻结配置的存取，以及交一线的两版宿主接线点。
##
## 快照记在 run.module_inputs["mod15"]。两版的 RunState.to_dict 都不存 module_inputs：存读要宿主在本趟存档里带上 [method save_of]、
## 读档后交 [method load_into]。旧档没有快照 = 按默认（开），source 记 missing：不替旧档补写、不改旧档里已有的账。
## 存档所有者：账本 run.battle_receipt 仍归 [code]P07BattleReceipt[/code]（L1-15）；身家没有存档；本层只拥有 module_inputs["mod15"]。
class_name Mod15Run
extends RefCounted

const INPUT := "mod15"

## 一线接线时改的地方（本卡不改宿主）：版本、调用点 → 换成的开关层入口
const HOST_POINTS := [
	{"base": "L1-14", "at": "map screen wealth_on / enemy_wealth (ui/game/map_screen.gd)", "use": "Mod15Wealth.view(run, id, path, cfg)"},
	{"base": "L1-14", "at": "map screen wealth_line", "use": "Mod15Wealth.line(run, id, path, cfg)"},
	{"base": "L1-14", "at": "map screen summary line, enemy_reward", "use": "Mod15Wealth.summary_reward(run, node, cfg)"},
	{"base": "L1-14", "at": "pinned wealth tip signature / board (ui/game/p07_enemy_wealth_pin.gd)", "use": "Mod15Wealth.signature(run, id, path, cfg); no board when it is empty"},
	{"base": "L1-15", "at": "GameFlow.begin, P07BattleReceipt.start", "use": "Mod15Receipt.start(run, slot, cfg)"},
	{"base": "L1-15", "at": "RunState battle_finished hook, P07BattleReceipt.open", "use": "Mod15Receipt.open(run, node, last_battle, cfg)"},
	{"base": "L1-15", "at": "RunState battle_paid hook, P07BattleReceipt.pay", "use": "Mod15Receipt.pay(run, node, paid) (no switch: settles an existing row only)"},
	{"base": "L1-15", "at": "GameFlow loot page receipt / leave", "use": "Mod15Receipt.page_id(run, cfg) / Mod15Receipt.leave(run, id)"},
	{"base": "L1-15", "at": "battle and container screens, receipt row (mine / view / light)", "use": "Mod15Receipt.view(run, id, cfg) / light(run, id, cfg)"},
	{"base": "L1-15", "at": "map log amount, P07BattleReceipt.log_amount", "use": "Mod15Receipt.log_amount(run, node, fallback, cfg)"},
	{"base": "both", "at": "GameFlow.begin (frozen once)", "use": "Mod15Run.stamp(run, cfg)"},
	{"base": "both", "at": "RunState.to_dict / from_dict (module_inputs not saved)", "use": "d['mod15'] = Mod15Run.save_of(run); Mod15Run.load_into(run, d.get('mod15'))"},
]


static func stamp(run: RunState, cfg: Mod15Config) -> void:
	if run != null and cfg != null:
		run.module_inputs[INPUT] = cfg.to_dict()


static func save_of(run: RunState) -> Dictionary:
	var d: Variant = run.module_inputs.get(INPUT, null) if run != null else null
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}


static func load_into(run: RunState, d: Variant) -> void:
	if run != null and d is Dictionary and not (d as Dictionary).is_empty():
		run.module_inputs[INPUT] = (d as Dictionary).duplicate(true)


## 本趟的配置：有快照按快照；没有（旧档）= 默认，sources 全记 missing
static func config_of(run: RunState) -> Mod15Config:
	var d: Variant = run.module_inputs.get(INPUT, null) if run != null else null
	if d is Dictionary and not (d as Dictionary).is_empty():
		return Mod15Config.from_dict(d)
	var c := Mod15Config.from({})
	for key in Mod15Keys.ORDER:
		c.sources[key] = "missing"
	return c
