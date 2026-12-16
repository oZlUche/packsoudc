## QA-Hunt-Split（验收 hunt-events，修复线）：实战分标第二档的战记按本场实际写（改拆、回退各一句，中英）；
## 发现只认改拆后副目标实扣为正（不足 1 点的残甲也算，空甲零变化不算；同一结果再交不重记）；
## 狩猎三阶的掉落偏向按「本方、这一场到了第二档」只加一次：专拆、改拆、回退（两条记录）都是同一份，没到第二档不加。
extends RefCounted

const R := preload("res://tests/run/test_p07_hunt_run.gd")


static func run_split_lines(t: TestCase) -> void:
	t.begin("QA-Hunt-Split · 分标战记按本场实际：改拆写副目标和实际值、主目标第一档；回退写副目标失效、继续拆主目标和本档变化")
	var was := UiText.lang
	var swap := {"kind": "replace", "main": "armor", "main_value": 0, "main_empty": true, "main_exact": 0.0, "second": "tempo", "target": "tempo", "value": 9, "empty": false, "exact": 9.0}
	var back := {"kind": "original", "main": "armor", "main_value": 10, "main_empty": false, "second": "regen", "target": "armor", "value": 10, "empty": false, "exact": 10.0, "why": "secondary_gone"}
	var back_empty := back.duplicate()
	back_empty.merge({"value": 0, "empty": true, "exact": 0.0}, true)
	UiText.lang = "zh"
	t.eq(HuntDismantle.split_text(swap), "第二档改拆攻击节奏，攻击速度 −9%。主目标护甲已空，第一档未削减。", "改拆（裁定例句，数值单位沿用第一档线索）")
	t.eq(HuntDismantle.split_text(back), "副目标恢复已失效，第二档继续拆护甲，护甲 −10。", "回退：副目标失效、继续拆主目标、本档实际")
	t.eq(HuntDismantle.split_text(back_empty), "副目标恢复已失效，第二档继续拆护甲，护甲已空，本档未削减。", "回退：主目标护甲已空")
	UiText.lang = "en"
	t.eq(HuntDismantle.split_text(swap), "Stage 2 switched to attack tempo. Attack speed −9%. Armor was already depleted at stage 1.", "英文改拆（裁定原文）")
	t.eq(HuntDismantle.split_text(back), "The second target (recovery) is gone. Stage 2 stays on Armor. Armor −10.", "英文回退（草稿）")
	t.eq(HuntDismantle.split_text(back_empty), "The second target (recovery) is gone. Stage 2 stays on Armor. Armor depleted. No armor removed this stage.", "英文回退空甲：句号不重叠")
	UiText.lang = was


static func run_set_line(t: TestCase) -> void:
	t.begin("QA-Hunt-Split · 确认后那句按验收定稿：目标名随选择替换（中文【】、英文冒号后首字母大写）")
	var was := UiText.lang
	UiText.lang = "zh"
	t.eq([P07HuntRun.set_line("tempo"), P07HuntRun.set_line("regen")], ["本场已选【攻击节奏】为副目标，开战时锁定。", "本场已选【恢复】为副目标，开战时锁定。"], "中文")
	UiText.lang = "en"
	t.eq([P07HuntRun.set_line("tempo"), P07HuntRun.set_line("armor")],
		["Second target for this battle: Attack tempo. Locked when battle starts.", "Second target for this battle: Armor. Locked when battle starts."], "英文（裁定原文）")
	UiText.lang = was


static func run_discovery(t: TestCase) -> void:
	t.begin("QA-Hunt-Split · 发现：改拆后副目标实扣为正才记（残甲 0.4 也算），空甲零变化、回退不记；非本方不收；同一结果再交不重记")
	for c in [["零变化", {"value": 0, "empty": true, "exact": 0.0}, "replace", 0, false], ["残甲 0.4", {"value": 0, "empty": false, "exact": 0.4}, "replace", 0, true],
			["实扣 2", {"value": 2, "exact": 2.0}, "replace", 0, true], ["回退", {"value": 10, "exact": 10.0}, "original", 0, false], ["非本方", {"value": 2, "exact": 2.0}, "replace", 1, false]]:
		var run := R._hunt_run(143)
		if run == null:
			t.check(false, "开局")
			return
		P07HuntRun.start(run)
		var res := BattleResult.new()
		var payload := {"effect": SkillMomentum.MECHANIC, "key": HuntDismantle.SPLIT_KEY, "kind": c[2], "main": "regen", "second": "armor", "target": "armor"}
		payload.merge(c[1], true)
		res.log.append(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 1000, int(c[3]), payload))
		P07HuntRun.receive(run, res, "k1")
		P07HuntRun.receive(run, res, "k1")
		t.eq([run.hunt_run["discovered"], run.hunt_run["found"], run.hunt_run["splits"]], [c[4], "k1" if c[4] else "", 0 if int(c[3]) != 0 else 1],
			"%s：%s，分标记一次" % [c[0], "记发现" if c[4] else "不记发现"])
		run.dispose()


static func run_loot_once(t: TestCase) -> void:
	t.begin("QA-Hunt-Split · 三阶掉落偏向：本方到了第二档只加一次（专拆、改拆、回退两条记录同一份），没到第二档不加；实战改拆真打一场")
	var perk := HuntDismantlePerk.new()
	perk.part = 3
	var want := {&"beast_part": perk.loot_bias, &"material": perk.loot_bias, &"component": perk.loot_bias}
	var solo := BattleSim.run(R._me(true), R._foe(100.0, 20.0, true), R._rng(5), 10.0)
	var swap := BattleSim.run(R._me_split(&"regen"), R._foe(100.0, 20.0, true), R._rng(5), 10.0)
	for c in [["专拆（真打）", _tally(solo), want], ["改拆（真打）", _tally(swap), want], ["回退：到档 + 解释各一条", {"hunt_stage2": 1, HuntDismantle.SPLIT_KEY: 1}, want],
			["只到第一档", {"hunt_stage1": 1}, {}], ["什么都没到", {}, {}]]:
		var ctx := LootContext.new()
		ctx.battle_notes = c[1]
		perk.modify_loot(ctx, &"battle")
		t.eq(ctx.category_bias, c[2], "%s：%s" % [c[0], "偏一份" if not (c[2] as Dictionary).is_empty() else "不偏"])


## 本方机制次数（和 [method RunState.battle_summary] 同口径）
static func _tally(res: BattleResult) -> Dictionary:
	var out := {}
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and String(e.payload.get("effect", "")) == SkillMomentum.MECHANIC:
			var k := String(e.payload.get("key", ""))
			out[k] = int(out.get(k, 0)) + int(e.payload.get("count", 1))
	return out
