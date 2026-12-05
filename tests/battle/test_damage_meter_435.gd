## 435（作者 12-05）：局内伤害统计 —— 我方造成的伤害按道具 / 元素反应 / 技能效果分，绝对值 + 百分比；每场追加进这一局的文件
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const Pipe := preload("res://tests/battle/test_damage_pipeline.gd")
const Route := preload("res://tests/battle/test_damage_route_411.gd")


static func _meter_of(ctx: BattleContext) -> DamageMeter:
	var m := DamageMeter.create(0)
	for e in ctx.log:
		m.feed(e as BattleEvent)
	return m


static func run_classify(t: TestCase) -> void:
	t.begin("435 · 伤害统计：武器 = 道具（按 uid）；对手身上跳的持续伤害 = 技能效果（按状态）；反应 = 元素反应；挨打的不算")
	var ctx := H._battle(Pipe._attacker(10.0), Pipe._defender())
	Pipe._run(ctx)
	var m := _meter_of(ctx)
	var items := m.rows(DamageMeter.ITEM)
	t.eq(items.size(), 1, "一件武器一行")
	t.eq(items[0]["key"], 1, "键 = 道具 uid")
	t.eq(m.total, m.kind_total(DamageMeter.ITEM), "全是道具打的")
	t.check(m.total > 0, "打出了伤害")
	t.eq(roundi(m.percent(m.total)), 100, "占比 100%")
	t.eq(DamageMeter.label(DamageMeter.ITEM, 1, {1: "火枪"}), "火枪", "道具名按 uid 查")
	t.eq((items[0]["types"] as Dictionary).keys(), ["physical"], "435 补充：每行按伤害类型分（这把只打物理）")
	t.eq(int(m.by_type.get("physical", 0)), m.total, "整场按类型的合计")
	var segs := DamageMeterWindow.bar_segments({"poison": 30, "physical": 10})
	t.eq(segs.size(), 2, "细条两段")
	t.eq(float(segs[0][0]), 0.75, "按量分比例")
	t.eq(segs[0][1], UiPalette.damage_color(&"poison"), "颜色 = 跳字的伤害色")

	var ctx2 := H._battle(Route._dot_attacker(5.0, DamageTypes.POISON), Pipe._defender())
	Pipe._start(ctx2)
	H._advance_to(ctx2, 2.5)
	var m2 := _meter_of(ctx2)
	var fx := m2.rows(DamageMeter.EFFECT)
	t.eq(fx.size(), 1, "持续伤害一行")
	t.eq(String(fx[0]["key"]), "buff:dot_411", "按状态分（出处 = buff:<id>）")
	t.eq(m2.kind_total(DamageMeter.ITEM), 0, "持续伤害不记到道具上")
	t.eq(StatMath.to_int(m2.total), 10, "跳了两下，每下 5")
	var enemy := DamageMeter.create(1)
	for e in ctx2.log:
		enemy.feed(e as BattleEvent)
	t.eq(enemy.total, 0, "对手那一方没有造成伤害（挂在它身上的毒是我方的）")

	var ctx3 := H._battle(Pipe._attacker(10.0), Pipe._defender())
	Pipe._start(ctx3)
	ctx3.reacting = 1
	ctx3.reaction = &"test_reaction"
	DamageResolver.resolve(ctx3, DamagePacket.create(DamageTypes.FIRE, StatMath.from_float(4.0), ctx3.sides[1], 0, 0))
	ctx3.reacting = 0
	var m3 := _meter_of(ctx3)
	var rx := m3.rows(DamageMeter.REACTION)
	t.eq(rx.size(), 1, "反应一行")
	t.eq(String(rx[0]["key"]), "test_reaction", "按反应 id 分")
	t.eq(StatMath.to_int(m3.kind_total(DamageMeter.REACTION)), 4, "反应那一下的量")

	var rx_ev := BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 0, 1, {"effect": ReactionResolver.EFFECT, "reaction": "quiet_reaction", "source_side": 0})
	var m5 := DamageMeter.create(0)
	m5.feed(rx_ev)
	m5.feed(rx_ev)
	m5.feed(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 0, 0, {"effect": ReactionResolver.EFFECT, "reaction": "enemy_one", "source_side": 1}))
	var silent := m5.silent_reactions()
	t.eq(silent.size(), 1, "435 补充：不扣血的反应单列（对手引发的不算）")
	t.eq(int(silent[0]["count"]), 2, "写触发次数")
	t.check(not m5.is_empty(), "只有不扣血的反应也不算空")
	for e in ctx3.log:
		m5.feed(e as BattleEvent)
	m5.feed(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 0, 1, {"effect": ReactionResolver.EFFECT, "reaction": "test_reaction", "source_side": 0}))
	t.eq(m5.silent_reactions().size(), 1, "打出了伤害的反应不进这一排")
	var p := DamagePacket.create(DamageTypes.PHYSICAL, StatMath.from_float(3.0), ctx3.sides[1], 0, 0)
	p.origin = "card:god_skill_soft"
	DamageResolver.resolve(ctx3, p)
	var m4 := _meter_of(ctx3)
	t.eq(StatMath.to_int(m4.kind_total(DamageMeter.EFFECT)), 3, "神牌直接打的 = 技能效果")
	t.check(DamageMeter.label(DamageMeter.EFFECT, "card:god_skill_soft") != "god_skill_soft", "神牌按牌名显示")
	t.eq(DamageMeter.label(DamageMeter.EFFECT, "fx:Nope"), UiText.t("meter.fx_other"), "认不出的效果写「其他效果」")
	var sum := 0.0
	for kind in DamageMeter.KINDS:
		sum += m4.percent(m4.kind_total(kind))
	t.eq(roundi(sum), 100, "三类占比加起来 100%")


static func run_armor_and_heal_cut(t: TestCase) -> void:
	t.begin("435 补充 · 削掉的护甲、阻止的治疗也记进统计，只记实际生效的部分")
	var m := DamageMeter.create(0)
	m.feed(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 0, 0, {"effect": "change_resource", "uid": 0, "target_side": 1, "key": "armor", "amount": -StatMath.from_float(15.0), "reaction": "fire_ice"}))
	m.feed(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 0, 0, {"effect": "change_resource", "uid": 0, "target_side": 0, "key": "stamina", "amount": -StatMath.from_float(5.0)}))
	m.feed(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 0, 1, {"effect": "change_resource", "uid": 0, "target_side": 0, "key": "armor", "amount": -StatMath.from_float(9.0)}))
	t.eq(StatMath.to_int(m.kind_total(DamageMeter.REACTION)), 15, "淬裂削掉的护甲记到反应上；自己扣耐力、对手削我的护甲都不算")
	t.eq(String(m.types_of(DamageMeter.REACTION, "fire_ice").keys()[0]), "armor", "类型 = 护甲")

	var ctx := H._battle(Pipe._attacker(10.0), Pipe._defender())
	Pipe._start(ctx)
	var foe := ctx.sides[1]
	var cut := BuffDef.new()
	cut.id = &"heal_cut_test"
	cut.is_debuff = true
	cut.heal_cut = 50
	foe.apply_buff(cut, 1, ctx.now)
	foe.resources.change(BattleStats.RES_HP, -StatMath.from_float(6.0), BattleEvent.REASON_DAMAGE)
	t.eq(StatMath.to_int(foe.heal(ctx, StatMath.from_float(20.0))), 6, "截一半剩 10，缺 6 点只回 6")
	var m2 := DamageMeter.create(0)
	for e in ctx.log:
		m2.feed(e as BattleEvent)
	t.eq(StatMath.to_int(m2.kind_total(DamageMeter.EFFECT)), 0, "满了的那部分截不截都回不上：不算")
	foe.resources.change(BattleStats.RES_HP, -StatMath.from_float(30.0), BattleEvent.REASON_DAMAGE)
	foe.heal(ctx, StatMath.from_float(20.0))
	var m3 := DamageMeter.create(0)
	for e in ctx.log:
		m3.feed(e as BattleEvent)
	t.eq(StatMath.to_int(m3.kind_total(DamageMeter.EFFECT)), 10, "缺 30 时治疗 20 截一半：阻止了 10")
	t.eq(String(m3.rows(DamageMeter.EFFECT)[0]["key"]), "buff:heal_cut_test", "按截治疗的状态分")
	t.eq(DamageMeter.type_label(DamageMeter.HEAL_CUT_TYPE), UiText.t("meter.type_heal_cut"), "图例写「阻止治疗」")


static func run_file(t: TestCase) -> void:
	t.begin("435 · 每场追加进这一局的文件：一局一个 JSON，battles 按先后排，行带名字、绝对值、百分比")
	var ctx := H._battle(Pipe._attacker(10.0), Pipe._defender())
	Pipe._run(ctx)
	var r := BattleResult.new()
	r.log.assign(ctx.log)
	r.winner = 0
	var dir := "user://test_435"
	var path := DamageStatsLog.path_of(dir, "run_x")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	t.check(DamageStatsLog.append_battle(path, "run_x", r, {"node": "n1", "won": true}, {1: "火枪"}), "第一场写了")
	t.check(DamageStatsLog.append_battle(path, "run_x", r, {"node": "n2", "won": true}, {1: "火枪"}), "第二场写了")
	t.check(not DamageStatsLog.append_battle(path, "run_x", BattleResult.new(), {}, {}), "空回放（秒杀）不记")
	var doc := DamageStatsLog.read(path)
	t.eq(String(doc.get("run_id", "")), "run_x", "文件记着局标识")
	var battles: Array = doc.get("battles", [])
	t.eq(battles.size(), 2, "两场")
	t.eq(int(battles[1]["index"]), 2, "第二场编号 2")
	var row: Dictionary = (battles[0]["item"]["rows"] as Array)[0]
	t.eq(String(row["name"]), "火枪", "道具行写名字")
	t.eq(float(row["percent"]), 100.0, "百分比")
	t.check(float(row["amount"]) > 0.0, "绝对值")
	t.check((row["types"] as Dictionary).has("physical"), "435 补充：行里写按伤害类型分的量")
	t.check((battles[0]["by_type"] as Dictionary).has("physical"), "整场按伤害类型的合计")
	t.eq(String(battles[0]["node"]), "n1", "这场的信息也写上")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func run_settings(t: TestCase) -> void:
	t.begin("435 · 悬浮窗默认展开；拖到的位置和收起与否存进设置")
	var s := GameSettings.new()
	t.check(s.damage_meter_open, "默认展开")
	t.eq(s.damage_meter_pos, Vector2(-1, -1), "默认没拖过")
	s.damage_meter_open = false
	s.damage_meter_pos = Vector2(40, 120)
	var back := GameSettings.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.check(not back.damage_meter_open, "收起记住了")
	t.eq(back.damage_meter_pos, Vector2(40, 120), "位置记住了")


static func run_window(t: TestCase) -> void:
	t.begin("435 · 悬浮窗：标题写合计与每秒，三节按类、每行名字 | 绝对值 | 百分比；收起只剩标题")
	var ctx := H._battle(Pipe._attacker(10.0), Pipe._defender())
	Pipe._run(ctx)
	var view := BattleView.new()
	for e in ctx.log:
		view.meter.feed(e as BattleEvent)
	var w := DamageMeterWindow.new()
	w.item_names = {1: "火枪"}
	w.attach(view)
	w.refresh()
	var texts := _texts(w)
	t.check(texts.has(UiText.t("meter.item")), "道具一节")
	t.check(texts.has("火枪"), "行名")
	t.check(texts.has("100.0%"), "百分比")
	t.check(not texts.has(UiText.t("meter.reaction")), "没有反应伤害：那一节不显示")
	w.set_open(false)
	w.refresh()
	t.check(not _texts(w).has("火枪"), "收起后行不显示")
	w.free()
	view.free()


static func _texts(n: Node) -> Array[String]:
	var out: Array[String] = []
	for c in n.get_children():
		if c is Label and (c as Control).is_visible_in_tree() == false and not _shown(c as Control):
			continue
		if c is Label:
			out.append((c as Label).text)
		out.append_array(_texts(c))
	return out


## 不在树里时看自己和祖先的 visible
static func _shown(c: Control) -> bool:
	var n: Node = c
	while n != null:
		if n is CanvasItem and not (n as CanvasItem).visible:
			return false
		n = n.get_parent()
	return true
