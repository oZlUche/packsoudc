extends RefCounted


## 仅在 NodeTooltip.text_for 后调用。读取原浮窗已经揭示的情报，不能再次触发侦察。
static func describe(run: RunState, node: MapNode) -> String:
	if run == null or node == null or node.type != &"core" or node.is_visited():
		return ""
	if not EnemyKit.has_enemy(node.content) or run.chapter == null or run.items == null:
		return ""
	if run.difficulty != null and run.difficulty.intel_range > 0 and run.chapter.profile == &"" and not run.intel_seen.has(node.id):
		return ""
	var spec := EnemyKit.spec_of(node.content, run.enemies, run.pool, run.items, true)
	if spec == null:
		return ""
	if spec.snatcher:
		spec.snatch_aim = run.snatch_aim()     # RIDGE-BOSS-02：按此刻的背包现算
	if spec.snares:     # MAP06-D：同上
		var snared := BranchSnare.target_of(run.battle_board(), run.compile_player(true))
		spec.snare_aim = Names.of_item(run.board.get_item(snared)) if snared > 0 else ""
	run.hooks.prepare_foe(spec)     # MAP07-D：司锚人砸哪一列、哪几把会泡水，按此刻的背包现算
	var lines: Array[String] = []
	const Signs := preload("res://ui/game/core_signs.gd")
	var stage := Signs.stage(run, node)
	if stage > 0:
		var clue := Signs.message(run, node, stage, spec)
		if clue != "":
			lines.append(clue)
	for line in [defenses(spec), GuardianReserve.display_text(spec, node.content), ClockVentStation.intel_text(run, node), MagusLamp.intel(spec) if MagusLamp._identity_public(run,node.id) or run.current_node() == node else "", reinforcement(run, node, spec), FoeTrick.intel(spec)]:
		if line != "" and not "\n".join(lines).contains(line):
			lines.append(line)
	var pendulum := pendulum_rule(spec)
	if pendulum != "":
		lines.append(pendulum)
	for ridge: String in [ThunderFall.intel(spec), FeatherSnatch.intel(spec), BranchSnare.intel(spec), HiveSwarm.intel(spec), FoeTrick.intel(spec)]:
		if ridge != "":
			lines.append(ridge)
	if run.chapter.id == &"free_mode" and node.content.get("enemy") == "grand_magus":
		var cycle: Array[String] = []
		for entry in RuinsCore.crystals(spec, run.items):
			var crystal := run.items.get_def(entry.id)
			if crystal != null:
				var title := UiText.pick(crystal.display_names, crystal.display_name)
				cycle.append("%s → %s" % [title, DamageTypes.name_of(entry.type)])
		if not cycle.is_empty():
			lines.append(UiText.pick({"zh":"大魔导杖依次发动：", "en":"Grand Magus Staff cycles: "}) + " · ".join(cycle))
	return "\n".join(lines)


static func pendulum_rule(spec: CombatantSpec) -> String:
	if spec == null or spec.pendulum_cut <= 0:
		return ""
	if spec.pendulum_reverse:
		return UiText.pick({"zh":"每 4 秒换向。开场反摆，每段首次直击加 6；4 秒后转正摆，每次直击减 %d。均在格挡前结算，真实伤害除外。", "en":"Switches every 4s. Opens reverse: +6 on the first direct hit of each reverse window; forward after 4s: −%d per direct hit. Before block, excluding true damage."}) % spec.pendulum_cut
	return UiText.pick({"zh":"每 4 秒换向。先正摆，每次直击减 %d。反摆每段首次直击加 6。均在格挡前结算，真实伤害除外。", "en":"Switches every 4s. Starts forward: −%d per direct hit. Reverse: +6 on the first direct hit of each window. Before block, excluding true damage."}) % spec.pendulum_cut


static func defenses(spec: CombatantSpec) -> String:
	if spec == null:
		return ""
	var lines: Array[String] = []
	var runtime := CombatantRuntime.from_spec(spec, 1)
	var block := runtime.stat(BattleStats.BLOCK)
	if block > 0:
		lines.append(UiText.pick({"zh": "开场格挡：每次物理攻击最多减免 %s 点", "en": "Opening block: up to %s per physical hit"}) % str(StatMath.to_float(block)))
	var immune: Array[String] = []
	if spec.immune_buffs.has(&"poison"):
		immune.append(UiText.pick({"zh": "中毒", "en": "Poison"}))
	if spec.immune_buffs.has(&"bleed"):
		immune.append(UiText.pick({"zh": "流血", "en": "Bleed"}))
	if not immune.is_empty():
		lines.append(UiText.pick({"zh": "状态免疫：", "en": "Status immunity: "}) + UiText.pick({"zh": "、", "en": ", "}).join(immune))
	return "\n".join(lines)


static func reinforcement(run: RunState, node: MapNode, spec: CombatantSpec) -> String:
	if not DifficultyMap.reinforced(run.map, node.content):
		return ""
	var buff := EnemyKit.reinforce_buff(node.content[EnemyKit.REINFORCE_KEY])
	if buff == null or buff.rules.size() != 1:
		return ""
	var rule := buff.rules[0]
	if rule == null or not spec.set_rules.has(rule) or rule.effects.size() != 1:
		return ""
	var trig := rule.trigger as OnResourceBelow
	if trig == null or not trig.on_self or trig.resource_key != BattleStats.RES_HP:
		return ""
	if trig.direction != OnResourceBelow.Direction.BELOW or trig.full or trig.percent != 50 or trig.absolute != 0:
		return ""
	var cost := rule.costs[0] as UsesCost if rule.costs.size() == 1 else null
	if cost == null or cost.max_uses != 1:
		return ""
	var effect := rule.effects[0]
	if buff.id == &"guard_horn" and effect is ChangeResource:
		var heal := effect as ChangeResource
		if heal.target != CombatEffect.Target.SELF or heal.resource_key != BattleStats.RES_HP:
			return ""
		if heal.amount <= 0 or heal.amount_stat != &"" or heal.per_stack or heal.percent_of_damage != 0:
			return ""
		return UiText.pick({
			"zh": "首领生命≤50%% 时最多回复 %s 点生命一次。先击败守卫可取消。",
			"en": "Boss at ≤50%% HP: heals up to %s HP once. Defeat the guard first to prevent it."
		}) % str(heal.amount)
	if buff.id == &"guard_mainspring" and effect is ApplyStatus:
		var apply := effect as ApplyStatus
		var status := apply.buff
		if apply.target != CombatEffect.Target.SELF or status == null or status.id != &"guard_aegis":
			return ""
		if status.duration_sec <= 0 or status.mods.size() != 1:
			return ""
		var mod := status.mods[0]
		if mod == null or mod.stat != BattleStats.MAX_ARMOR or mod.is_mult() or mod.amount <= 0:
			return ""
		return UiText.pick({
			"zh": "首领生命≤50%% 时护甲上限 +%s，持续 %s 秒，仅一次。先击败守卫可取消。",
			"en": "Boss at ≤50%% HP: +%s max armor for %ss once. Defeat the guard first to prevent it."
		}) % [str(mod.amount), str(status.duration_sec)]
	return ""
