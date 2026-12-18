## MOD-12：本趟冻结配置的存取，以及交 MOD-14 的宿主接线点。
##
## 快照记在 run.module_inputs["mod12"]。本版（L1-22）RunState.to_dict 不存 module_inputs：存读要宿主在本趟存档里带上
## [method save_of] 的结果、读档后交 [method load_into]（接线点见 [constant HOST_POINTS]）。旧档没有快照 = 全部按默认（开），source 记 missing：
## 不替旧档补写、不改变旧档里已有的遭遇记录。
class_name Mod12Run
extends RefCounted

const INPUT := "mod12"

## 一线接线时改的地方（本卡不改宿主）：调用点 → 换成的开关层入口
const HOST_POINTS := [
	{"at": "GameFlow.escape_view", "use": "Mod12Gate.escape_view(run, cfg)"},
	{"at": "GameFlow.escape_battle", "use": "Mod12Gate.escape(run, cfg, view)"},
	{"at": "GameFlow.rechallenge", "use": "Mod12Gate.rechallenge(run, cfg)"},
	{"at": "GameFlow.steal_view", "use": "Mod12Gate.steal_view(run, cfg)"},
	{"at": "GameFlow.steal", "use": "Mod12Gate.steal(run, cfg, v)"},
	{"at": "GameFlow.steal_pick", "use": "Mod12Gate.pick(run, cfg, key) (a paid offer always settles)"},
	{"at": "RunState hooks won_corpse (run_state.gd P07-L1-17)", "use": "Mod12Gate.won_corpse(run, cfg, node, corpse)"},
	{"at": "the prebattle page, four-second panel for_page (ui/game/p07_four_second_panel.gd)", "use": "Mod12Gate.four_second(run, cfg, node)"},
	{"at": "GameFlow.begin (after P07EncounterActions.start)", "use": "Mod12Run.stamp(run, cfg)"},
	{"at": "RunState.to_dict / from_dict (this base does not save module_inputs)", "use": "d['mod12'] = Mod12Run.save_of(run); Mod12Run.load_into(run, d.get('mod12'))"},
]


static func stamp(run: RunState, cfg: Mod12Config) -> void:
	if run != null and cfg != null:
		run.module_inputs[INPUT] = cfg.to_dict()


## 给宿主存档带上的那一份（没有 = 空）
static func save_of(run: RunState) -> Dictionary:
	var d: Variant = run.module_inputs.get(INPUT, null) if run != null else null
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}


## 读档后放回；空 / 坏值 = 不放（按旧档处理）
static func load_into(run: RunState, d: Variant) -> void:
	if run != null and d is Dictionary and not (d as Dictionary).is_empty():
		run.module_inputs[INPUT] = (d as Dictionary).duplicate(true)


## 本趟的配置：有快照按快照；没有（旧档）= 默认，sources 全记 missing
static func config_of(run: RunState) -> Mod12Config:
	var d: Variant = run.module_inputs.get(INPUT, null) if run != null else null
	if d is Dictionary:
		return Mod12Config.from_dict(d)
	var c := Mod12Config.from({})
	for key in Mod12Keys.ORDER:
		c.sources[key] = "missing"
	return c
