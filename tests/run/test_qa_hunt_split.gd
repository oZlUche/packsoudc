## QA-Hunt-Split（P07-L1-03 狩猎拆解战记）：护甲真的是 0 时，第一档线索和分标那一句不写「护甲 −0」，写「护甲已空，本档未削减」
## （英文 Armor depleted. No armor removed this stage.）；零值照记（value 0）、其余可拆目标与第一档线索照旧。满甲、少量甲、
## 空甲、残甲 0.4（显示为 0 但没空：按精度写 −0.4）对照：只量拆解这一截，这一下被护甲吸收的伤害不算进去；
## 没有空甲标记的旧线索没拆到时写「本档未削减护甲」，不断言已空。
extends RefCounted

const H := preload("res://tests/run/test_p07_hunt_run.gd")


## 把对手当前护甲摆到 [param v]（显示单位）
static func _set_armor(rt: CombatantRuntime, v: float) -> void:
	var now := rt.resources.current(BattleStats.RES_ARMOR)
	rt.resources.change(BattleStats.RES_ARMOR, StatMath.from_float(v) - now, BattleEvent.REASON_DAMAGE)


static func run_armor_cases(t: TestCase) -> void:
	t.begin("QA-Hunt-Split · 护甲上限 100、第一档拆 10%：满甲拆 10、少量甲（3）拆 3、空甲拆 0 并标已空、残甲 0.4 不算已空（按精度拆 0.4）；战记按此写；旧线索不断言已空")
	var was := UiText.lang
	UiText.lang = "zh"
	var e := HuntDismantle.new()
	for c in [[100.0, 10, false, 90.0, "护甲 −10"], [3.0, 3, false, 0.0, "护甲 −3"], [0.0, 0, true, 0.0, "护甲已空，本档未削减"], [0.4, 0, false, 0.0, "护甲 −0.4"]]:
		var rt := CombatantRuntime.from_spec(H._foe(100.0, 0.0, false), 1)
		_set_armor(rt, float(c[0]))
		var st := {}
		var done := e._land(null, rt, HuntDismantle.ARMOR, st, 10, 10)
		var after := StatMath.to_float(rt.resources.current(BattleStats.RES_ARMOR))
		t.eq([done, bool(st.get("armor_was_empty", false))], [c[1], c[2]], "护甲 %s：实际拆掉 %d，%s" % [c[0], c[1], "已空" if c[2] else "未空"])
		t.check(absf(after - float(c[3])) < 0.001, "护甲 %s：拆后剩 %s（只少拆掉的这一截）" % [c[0], c[3]])
		var p := {"mark": "armor", "value": done, "empty": bool(st.get("armor_was_empty", false)), "exact": float(st.get("armor_exact", 0.0)), "others": ["regen"]}
		var want := "拆解第一档：%s。对手还有恢复可拆" % c[4]
		t.eq(HuntDismantle.clue_text(p), want, "护甲 %s：战记「%s」" % [c[0], want])
	UiText.lang = "en"
	t.eq(HuntDismantle.clue_text({"mark": "armor", "value": 0, "empty": true, "exact": 0.0, "others": []}),
		"Dismantle stage 1: Armor depleted. No armor removed this stage. This foe has nothing else to take apart", "英文（验收定稿），句号不重叠")
	t.eq(HuntDismantle.clue_text({"mark": "armor", "value": 0, "others": []}),
		"Dismantle stage 1: No armor removed this stage. This foe has nothing else to take apart", "英文旧线索：不断言已空")
	t.eq(HuntDismantle.clue_text({"mark": "armor", "value": 12, "empty": false, "others": ["tempo"]}).begins_with("Dismantle stage 1: Armor −12."), true, "英文：拆到了照写数值")
	UiText.lang = "zh"
	# 没有空甲标记的旧线索（本修复前存下的）：没拆到只说本档未削减护甲，拆到了照写
	t.eq(HuntDismantle.clue_text({"mark": "armor", "value": 0, "others": []}), "拆解第一档：本档未削减护甲。这名对手没有第二种可拆的本领", "旧线索护甲 0：不断言已空")
	t.eq(HuntDismantle.clue_text({"mark": "armor", "value": 5, "others": []}), "拆解第一档：护甲 −5。这名对手没有第二种可拆的本领", "旧线索护甲 5：照写")
	# 别的目标不受影响
	t.eq(HuntDismantle.clue_text({"mark": "tempo", "value": 9, "empty": false, "others": []}), "拆解第一档：攻击速度 −9%。这名对手没有第二种可拆的本领", "攻击节奏照旧")
	# 分标那一句：主目标、副目标哪一边护甲已空都这样写
	t.eq(HuntDismantle.split_text({"kind": "replace", "target": "regen", "value": 2, "empty": false, "main": "armor", "main_value": 0, "main_empty": true}),
		"分标第二档：每秒恢复 −2（副目标第一档）。主目标停在第一档：护甲已空，本档未削减", "分标：主目标护甲已空")
	t.eq(HuntDismantle.split_text({"kind": "replace", "target": "armor", "value": 0, "empty": true, "main": "regen", "main_value": 2, "main_empty": false}),
		"分标第二档：护甲已空，本档未削减（副目标第一档）。主目标停在第一档：每秒恢复 −2", "分标：副目标护甲已空")
	t.eq(HuntDismantle.split_text({"kind": "replace", "target": "regen", "value": 2, "main": "armor", "main_value": 7}),
		"分标第二档：每秒恢复 −2（副目标第一档）。主目标停在第一档：护甲 −7", "分标旧载荷：主目标拆到了照写")
	t.eq(HuntDismantle.split_text({"kind": "replace", "target": "regen", "value": 2, "main": "armor", "main_value": 0}),
		"分标第二档：每秒恢复 −2（副目标第一档）。主目标停在第一档：本档未削减护甲", "分标旧载荷：主目标没拆到也不断言已空")
	t.eq(HuntDismantle.split_text({"kind": "replace", "target": "regen", "value": 2, "main": "armor", "main_value": 0, "main_empty": false, "main_exact": 0.4}),
		"分标第二档：每秒恢复 −2（副目标第一档）。主目标停在第一档：护甲 −0.4", "分标：主目标残甲按精度写")
	UiText.lang = was


static func run_armor_battles(t: TestCase) -> void:
	t.begin("QA-Hunt-Split · 实战：空甲对手线索写已空、零值照记，此前被护甲吃掉的命中不算拆解；护甲没破的对手不到第一档；分标那场主目标标已空")
	var was := UiText.lang
	UiText.lang = "zh"
	var empty := BattleSim.run(H._me(true), H._foe(100.0, 20.0, true), H._rng(4), 10.0)
	var c := H._clues(empty)
	t.eq(c.size(), 1, "空甲对手：一条线索")
	if c.size() == 1:
		var p: Dictionary = (c[0] as BattleEvent).payload
		t.eq([p["value"], p["empty"], p["others"]], [0, true, ["regen", "tempo"]], "护甲早已打空：值 0、标已空、还有恢复和攻击节奏")
		var said := false
		for l in BattleNarrator.lines(empty, ["我", "对手"]):
			said = said or BattleNarrator.plain(l).contains("拆解第一档：护甲已空，本档未削减。对手还有恢复、攻击节奏可拆")
		t.check(said, "战记里写「护甲已空，本档未削减」，不写「护甲 −0」")
	# 拆解只在命中真的伤到血时攒点：护甲没打空之前的命中全被护甲吃掉，不攒点，所以实战里第一档落下时护甲已空。
	# 这一场在第一档之前有几下全被护甲吃掉；线索照样记 0，吸收的那些不算进拆解
	var absorbed := 0
	var clue_at := -1
	for raw in empty.log:
		var ev := raw as BattleEvent
		if ev.name == BattleEvent.EFFECT_RESOLVED and String(ev.payload.get("key", "")) == HuntDismantle.CLUE_KEY:
			clue_at = ev.time
			break
		if ev.name == BattleEvent.DAMAGE and ev.side == 1 and ev.get_int(&"amount") <= 0:
			absorbed += 1
	t.check(clue_at >= 0 and absorbed > 0, "第一档之前有 %d 下被护甲整个吃掉，线索仍是 0（吸收的伤害不算拆解）" % absorbed)
	var full := BattleSim.run(H._me(true), H._foe(100000.0, 20.0, true), H._rng(4), 10.0)
	t.eq(H._clues(full).size(), 0, "护甲上限 100000：10 秒内命中全被护甲吃掉，不攒点、不到第一档，也就没有线索")
	var split := BattleSim.run(H._me_split(&"regen"), H._foe(100.0, 20.0, true), H._rng(5), 10.0)
	var lines := H._keyed(split, HuntDismantle.SPLIT_KEY)
	t.eq([lines[0]["main_value"], lines[0]["main_empty"], lines[0]["main_exact"], lines[0]["empty"]] if lines.size() == 1 else [], [0, true, 0.0, false],
		"分标那场：主目标护甲第一档值 0、标已空、精确值 0；副目标恢复未空")
	UiText.lang = was


static func run_altar_text(t: TestCase) -> void:
	t.begin("QA-Hunt-Split · 神坛说明：不再写「一半第一档」；攻击节奏写明按层折算（10% → 3 层 = 实际 −9%，20% → 7 层 = 实际共 −21%），和实战的层数一致；战斗参数不动")
	var was := UiText.lang
	var perk := HuntDismantlePerk.new()
	t.eq([perk.weaken1, perk.weaken2, perk.exposed1, perk.exposed2, perk.stage1, perk.stage2], [10, 20, 5, 10, 3, 6], "战斗参数照旧")
	UiText.lang = "zh"
	perk.part = 0
	var base := perk._summary()
	t.check(base.contains("到 3 点拆到第一档") and not base.contains("一半"), "基础说明：到 3 点拆到第一档（%s）" % base)
	perk.part = 1
	t.eq(perk._summary(), "拆解到 3 点：标记的那项削弱 10%（攻击节奏按每层 3% 折成 3 层，实际 −9%；暴露：受到的伤害 +5%）", "第一档说明")
	perk.part = 2
	t.eq(perk._summary(), "拆解到 6 点：第二档，总计削弱 20%（攻击节奏折成 7 层，实际共 −21%；暴露 10%）", "第二档说明")
	UiText.lang = "en"
	perk.part = 0
	t.check(perk._summary().contains("3 points reach the first stage") and not perk._summary().contains("half"), "英文基础说明")
	perk.part = 1
	t.eq(perk._summary(), "At 3 Dismantle, the marked strength is cut by 10% (attack tempo goes in 3% steps: 3 steps, −9% in effect; Exposed: +5% damage taken)", "英文第一档（草稿）")
	perk.part = 2
	t.eq(perk._summary(), "At 6 Dismantle, the second stage: 20% in total (attack tempo: 7 steps, −21% in effect; Exposed 10%)", "英文第二档（草稿）")
	UiText.lang = was
	# 实战：只会打人的对手，攻击节奏第一档 3 层（−9%），第二档再加 4 层，共 7 层（−21%）
	var res := BattleSim.run(H._me(true), H._foe(0.0, 0.0, true), H._rng(3), 10.0)
	var c := H._clues(res)
	t.eq([(c[0] as BattleEvent).payload["value"]] if c.size() == 1 else [], [9], "实战第一档：攻击节奏 −9%（3 层）")
	t.eq([H._keyed(res, "hunt_stage2").size(), H._axis(res, StatAxes.ATTACK_SPEED)], [1, -7], "实战第二档：减速轴共 −7 层（−21%）")
