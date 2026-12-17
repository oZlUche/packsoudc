## MOD-17：本趟冻结配置的存取，以及交一线的两版宿主接线点。
##
## 快照记在 run.module_inputs["mod17"]（L1-20 / L1-21 的 RunState.to_dict 都不存 module_inputs：存读要宿主带上 [method save_of]、
## 读档后交 [method load_into]）。协防的这一局标记仍归原服务（run 上的冻结字段，旧档没有 = 原规则关）；预测没有存档。
## 旧档没有快照 = 按默认（未配置沿用旧设置，读档时宿主不再交旧设置 → 原默认关），source 记 missing，不补写。
class_name Mod17Run
extends RefCounted

const INPUT := "mod17"

const HOST_POINTS := [
	{"base": "L1-20", "at": "GameFlow.begin, P07MarcusGuardRun.start(state, settings.marcus_guard, tutorial)", "use": "Mod17Guard.start(state, cfg, tutorial)"},
	{"base": "L1-20", "at": "RunState.compile_player, P07MarcusGuardRun.attach", "use": "Mod17Guard.attach(run, spec) (frozen flag, no config read)"},
	{"base": "L1-20", "at": "bag note and prebattle column (ui/game/p07_marcus_guard_run_note.gd), view_of", "use": "Mod17Guard.view(spec)"},
	{"base": "L1-21", "at": "inventory panel drag start (ui/game/inventory_panel.gd), P07MarcusHonorRun.begin", "use": "Mod17Honor.begin(run, uid, cfg)"},
	{"base": "L1-21", "at": "inventory panel hover on a legal / illegal cell, predict", "use": "Mod17Honor.predict(drag, run, at, legal, cfg)"},
	{"base": "L1-21", "at": "drag hint line and note rows", "use": "Mod17Honor.line(drag, cfg); rows / marks only when predict gave a result"},
	{"base": "L1-21", "at": "drop / cancel", "use": "Mod17Honor.finish(drag)"},
	{"base": "L1-21", "at": "map screen enable_honor_preview (settings.honor_preview)", "use": "Mod17Config.from(raw, {\"honor_preview\": settings.honor_preview}).on(Mod17Keys.HONOR)"},
	{"base": "both", "at": "GameFlow.begin (frozen once)", "use": "Mod17Run.stamp(run, cfg)"},
	{"base": "both", "at": "RunState.to_dict / from_dict (module_inputs not saved)", "use": "d['mod17'] = Mod17Run.save_of(run); Mod17Run.load_into(run, d.get('mod17'))"},
]


static func stamp(run: RunState, cfg: Mod17Config) -> void:
	if run != null and cfg != null:
		run.module_inputs[INPUT] = cfg.to_dict()


static func save_of(run: RunState) -> Dictionary:
	var d: Variant = run.module_inputs.get(INPUT, null) if run != null else null
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}


static func load_into(run: RunState, d: Variant) -> void:
	if run != null and d is Dictionary and not (d as Dictionary).is_empty():
		run.module_inputs[INPUT] = (d as Dictionary).duplicate(true)


static func config_of(run: RunState) -> Mod17Config:
	var d: Variant = run.module_inputs.get(INPUT, null) if run != null else null
	if d is Dictionary and not (d as Dictionary).is_empty():
		return Mod17Config.from_dict(d)
	var c := Mod17Config.from({})
	for key in Mod17Keys.ORDER:
		c.sources[key] = "missing"
	return c
