## MOD-06 候选开局：不改宿主，用章节副本 + 包装的地图来源 + 既有开关输入走 [method RunState.start]，开局后按开关收尾。
##
## 四段：
## - 建图前：[Mod06MapSource] 把关掉的类型改成过路点；稀有点关了先摘掉稀有种类（不掷名额）。
## - 落点：宿主照常放敌人、事件、宝箱、付费撤离；本类收尾去掉关掉的那几项写进点里的东西（不掷随机数）。
## - 交互：节点事件换成 [Mod06RulesView] 的规则副本（随机点不揭成关掉的类型、搜索不遇敌、精英不留箱）。
## - 耗时：倒计时 / 猎手 / 侵蚀走宿主既有开关；负重关了章节副本不带负重规则；预算关了带入价值按 0 算。
## 宿主正式接线由 MOD-07 做，接线点见 [constant HOST_POINTS]。
class_name Mod06Run
extends RefCounted

const INPUT := &"mod06"

## 宿主接线时要查的位置（键 → 调用点）。候选这里用收尾代替的，接线后应改为调用前查询
const HOST_POINTS := {
	Mod06Keys.RARE: "RunState.start: RareNodes.roll",
	Mod06Keys.RESOURCE_MERGE: "RunState.start: ResourceNodes.unify",
	Mod06Keys.EVENTS: "RunState.start: EventPlacer.fill; NodeEvents.reveal",
	Mod06Keys.TRIALS: "GameFlow: JimiePath.plant",
	Mod06Keys.CHEST: "RunState.start: ChestPlacer.roll; NodeEvents.reveal",
	Mod06Keys.ELITE_CHEST: "NodeEvents._gets_elite_chest",
	Mod06Keys.SEARCH: "MapSource.resolve -> node types; NodeEvents.reveal",
	Mod06Keys.SEARCH_RISK: "NodeEvents._open_search (rules.search)",
	Mod06Keys.SHOP: "MapSource.resolve -> node types; NodeEvents.reveal",
	Mod06Keys.PAID_EXTRACT: "RunState.start: PaidExtracts.mark",
	Mod06Keys.HUNTERS: "RunState.install_modules (switch hunters)",
	Mod06Keys.EROSION: "RunState.install_modules (switch erosion)",
	Mod06Keys.ENCUMBRANCE: "RunState._resolve_rules: encumbrance",
	Mod06Keys.COUNTDOWN: "RunState.install_modules (switch countdown)",
	Mod06Keys.BUDGET: "CountdownModule input carry_value",
}


## [param args] 同 [method RunState.start] 的可选参数：kit、buff_defs、meta_buffs、character、layout、difficulty、
## hunter_defs、scale、module_inputs、carry_funds。返回 {run, chapter, rejected, report}；拒绝时 run 为 null
static func start(chapter: ChapterDef, p_seed: int, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase,
		cfg: Mod06Config, args: Dictionary = {}) -> Dictionary:
	var out := {"run": null, "chapter": null, "rejected": [], "report": {}}
	if chapter == null or cfg == null:
		return out
	var derived := chapter_for(chapter, cfg)
	out["chapter"] = derived
	var scale: StringName = args.get("scale", &"")
	var refusal := Mod06Check.refuse(derived, cfg, p_seed, scale)
	if not refusal.is_empty():
		out["rejected"] = refusal
		return out
	var inputs: Dictionary = (args.get("module_inputs", {}) as Dictionary).duplicate(true)
	inputs[RunState.SWITCH_INPUT] = cfg.legacy_switches(inputs.get(RunState.SWITCH_INPUT, {}) if inputs.get(RunState.SWITCH_INPUT) is Dictionary else {})
	if not cfg.on(Mod06Keys.BUDGET):
		var cd: Dictionary = (inputs.get(CountdownModule.ID, {}) as Dictionary).duplicate() if inputs.get(CountdownModule.ID) is Dictionary else {}
		cd["carry_value"] = 0
		inputs[CountdownModule.ID] = cd
	inputs[INPUT] = cfg.to_dict()
	var run := RunState.start(derived, p_seed, items, enemies, sets,
		args.get("kit", [] as Array[StringName]), args.get("buff_defs", {}), args.get("meta_buffs", [] as Array[StringName]),
		args.get("character", null), args.get("layout", []), args.get("difficulty", null), args.get("hunter_defs", {}),
		scale, inputs, int(args.get("carry_funds", 0)))
	if run == null:
		return out
	var report := settle(run, cfg)
	report["build"] = (derived.map_source as Mod06MapSource).edits.duplicate(true)
	out["run"] = run
	out["report"] = report
	return out


## 章节副本：地图来源换成包装（建图前），负重关了不带负重规则。原章节不动
static func chapter_for(chapter: ChapterDef, cfg: Mod06Config) -> ChapterDef:
	var c := chapter.duplicate(false) as ChapterDef
	var src := Mod06MapSource.wrap(chapter.map_source, cfg)
	src.rules = load_node_rules(chapter)
	c.map_source = src
	if not cfg.on(Mod06Keys.ENCUMBRANCE):
		c.encumbrance_rules = &""
	return c


static func load_node_rules(chapter: ChapterDef) -> NodeRules:
	if chapter == null or chapter.node_rules == &"":
		return null
	var r := ContentPaths.load_asset("node_rules", String(chapter.node_rules)) as NodeRules
	return r.with_chapter_events(chapter.chapter_events) if r != null else null


## 落点后、玩家动手前的收尾（开局和读档都调；幂等，不掷随机数）。返回 {removed: {键: [点号]}, dead: [点号]}
static func settle(run: RunState, cfg: Mod06Config) -> Dictionary:
	var removed := {}
	if run == null or run.map == null or cfg == null:
		return {"removed": removed, "dead": []}
	pass_off(run, cfg)     # 读档：旧档里选点后冒出来的关项也收掉
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not cfg.on(Mod06Keys.RESOURCE_MERGE) and ResourceNodes.is_resource(node) and node.content.has(ResourceNodes.KEY):
			if (node.content[ResourceNodes.KEY] as Array) != [String(node.content["search_kind"])]:
				node.content[ResourceNodes.KEY] = [String(node.content["search_kind"])]
				_note(removed, Mod06Keys.RESOURCE_MERGE, id)
		if not cfg.on(Mod06Keys.PAID_EXTRACT) and node.content.has("fee"):
			node.content.erase("fee")
			_note(removed, Mod06Keys.PAID_EXTRACT, id)
		if not cfg.on(Mod06Keys.EVENTS) and (node.content.has("event") or node.content.has("event_group")):
			node.content.erase("event")
			node.content.erase("event_group")
			_note(removed, Mod06Keys.EVENTS, id)
	var view := Mod06RulesView.node_rules(run.node_rules, cfg)
	run.node_rules = view
	if run.events != null:
		run.events.rules = view
		run.events.drop_rule = Mod06RulesView.drop_rule(run.events.drop_rule, cfg)
	run.drop_rule = Mod06RulesView.drop_rule(run.drop_rule, cfg)
	var dead := Mod06Check.sweep_dead(run)
	run.module_inputs[INPUT] = cfg.to_dict()
	return {"removed": removed, "dead": dead}


## 建图后才改出来的类型（选点时没挑的入口、两头图同侧撤离点变成搜索点）按本趟开关再改成过路点。
## 不掷随机数、可重复调；开着的类型与已是过路点的不动。返回改了的点号
static func pass_off(run: RunState, cfg: Mod06Config) -> Array[int]:
	var out: Array[int] = []
	if run == null or run.map == null or cfg == null:
		return out
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		var key := Mod06Keys.key_of_type(node.type)
		if key != &"" and not cfg.on(key) and not Mod06MapSource.is_pass_through(node):
			Mod06MapSource.pass_through(node, key, String(cfg.reasons.get(key, "disabled")))
			out.append(id)
	return out


## 选点之后（[method RunState.pick_spawn]）：本趟有地图开关快照就按快照收尾。返回改成过路点的点号
static func after_spawn(run: RunState) -> Array[int]:
	var snap: Variant = run.module_inputs.get(INPUT) if run != null else null
	if not (snap is Dictionary) or (snap as Dictionary).is_empty():
		return [] as Array[int]
	return pass_off(run, Mod06Config.from_dict(snap))


## 读档后：宿主按章节 id 重新载入规则，所以要用本趟快照再收尾一次（图上的过路点跟着存档，不用重做）
static func restore(run: RunState, snapshot: Dictionary) -> Mod06Config:
	var cfg := Mod06Config.from_dict(snapshot)
	settle(run, cfg)
	return cfg


## 特殊试炼（寂灭）：宿主在局外状态接上后调 [method JimiePath.plant]；关了不种、不掷
static func plant_trial(run: RunState, cfg: Mod06Config) -> int:
	if cfg != null and not cfg.on(Mod06Keys.TRIALS):
		return -1
	return JimiePath.plant(run)


static func _note(removed: Dictionary, key: StringName, id: int) -> void:
	if not removed.has(String(key)):
		removed[String(key)] = []
	(removed[String(key)] as Array).append(id)
