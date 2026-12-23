## HOUR-EVENT-01：沙漏的四则事件（设计 docs/plans/2026-12-23-hourglass-content.md §二）。
## 卡在齿间的学徒、投币人偶、写着名字的小柜、上弦的盒子：每个选项的得失、不够时灰掉并写原因、读档结果不变、只在沙漏出现
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const IDS: Array[StringName] = [&"event_clock_pinned", &"event_clock_vendor", &"event_clock_lockers", &"event_clock_windup"]
const SUBS: Array[StringName] = [&"event_clock_windup_gift", &"event_clock_windup_snap"]


static func _at(c: TestSupport.Content, eid: StringName, seed_from: int = 1) -> RunState:
	for seed_ in range(seed_from, seed_from + 80):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather", &"shortsword", &"knife"] as Array[StringName])
		if s == null:
			continue
		for entry in s.map.entry_ids:
			for nid in s.map.neighbors(entry):
				if s.map.get_node(nid).type == &"event":
					s.event_defs = c.events.duplicate()
					s.pick_spawn(entry)
					s.map.get_node(nid).content["event"] = String(eid)
					s.step_to(nid)
					return s
		s.dispose()
	return null


static func _detail(s: RunState) -> Array:
	var got: Array = []
	s.events.event_resolved.connect(func(_n: MapNode, _o: StringName, d: Dictionary): got.append(d))
	return got


static func _out(def: EventDef, opt: int, kind: Variant) -> EventOutcome:
	for o in (def.options[opt] as EventOption).outcomes:
		if is_instance_of(o, kind):
			return o
	return null


static func _ground_ids(s: RunState) -> Array:
	var out: Array = []
	for inst in s.storage.items():
		out.append(String((inst as ItemInstance).def.id))
	out.sort()
	return out


static func run_content(t: TestCase) -> void:
	t.begin("HOUR-EVENT-01 · 四则事件和拧两圈的两个结果都导进来了，中英文齐；每则都有不带条件的离开；引用的池都在")
	var c := E._content()
	var pools := RewardPool.load_all()
	for eid in IDS + SUBS:
		var def: EventDef = c.events.get(eid, null)
		t.check(def != null, "%s 在" % eid)
		if def == null:
			continue
		t.check(def.title != "" and def.titles.has("en") and def.text != "" and def.texts.has("en"), "%s 中英文标题正文" % eid)
		var free := false
		for opt in def.options:
			t.check((opt as EventOption).labels.has("en"), "%s「%s」有英文" % [eid, opt.label])
			free = free or (opt as EventOption).requires.is_empty()
			for o in (opt as EventOption).outcomes:
				if o is GivePoolItem:
					t.check(pools.has((o as GivePoolItem).pool), "%s 的池 %s 在" % [eid, (o as GivePoolItem).pool])
		t.check(free, "%s 有不带条件的选项" % eid)
	for eid in IDS:
		t.eq((c.events[eid] as EventDef).options.size(), 3, "%s 三个选项" % eid)
	for eid in IDS + SUBS:
		t.check(EventArt.key_for(eid) != &"", "%s 有插图键（暂无图走回退）" % eid)


static func run_distribution(t: TestCase) -> void:
	t.begin("HOUR-EVENT-01 · 只登记在沙漏，权重和上油工一样，每张图最多一处；废墟 40 张图一处没有，沙漏 40 张图四则都出过")
	var seeds: Array = []
	for i in 40:
		seeds.append(i + 1)
	var hg := E._content("clockwork_hourglass")
	var table: Dictionary = hg.chapter.chapter_events.get("event", {})
	for eid in IDS:
		t.eq(float(table.get(String(eid), 0)), float(table.get("event_clock_oiler", -1)), "%s 权重和上油工一样" % eid)
		t.eq(int((hg.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)
	for eid in SUBS:
		t.check(not table.has(String(eid)), "%s 不单独抽" % eid)
	for pair in [["clockwork_hourglass", true], ["free_mode", false]]:
		var c := E._content(pair[0])
		var r := EventDistribution.survey(c.chapter, c.items, c.enemies, seeds)
		t.eq(int(r["failed"]), 0, "%s 40 张图都开得出" % pair[0])
		for eid in IDS:
			var seen := (r["events"] as Dictionary).has(String(eid))
			t.eq(seen, pair[1], "%s %s %s" % [pair[0], "出过" if pair[1] else "不出", eid])
			if seen:
				t.check(int(r["events"][String(eid)]["max"]) <= 1, "%s 一张图最多一处" % eid)
		for eid in SUBS:
			t.check(not (r["events"] as Dictionary).has(String(eid)), "%s 不在图上单独出现" % eid)


static func run_labels(t: TestCase) -> void:
	t.begin("HOUR-EVENT-01 · 选项照事件屏的拼法拼出来：占位符都填上，写出得失的数（中英文）")
	var c := E._content()
	var want := {
		&"event_clock_pinned": [["1", "15"], ["2"], []],
		&"event_clock_vendor": [["20"], [], []],
		&"event_clock_lockers": [[], ["3"], []],
		&"event_clock_windup": [["10"], [], []],
	}
	for eid in IDS:
		var s := _at(c, eid)
		if s == null:
			t.check(false, "%s 开得出" % eid)
			continue
		var node := s.events.pending_node()
		var def := s.events.pending_event()
		var ctx := TextTemplate.context_for(s, node, {})
		for i in def.options.size():
			var opt := def.options[i] as EventOption
			var octx := TextTemplate.option_context(ctx, opt, node)
			octx.merge(s.events.option_params(i), true)
			for lang in ["", "en"]:
				var text := TextTemplate.plain(opt.label_for(lang), octx)
				t.check(not text.contains("{") and not text.contains("}"), "%s[%d]%s 没有剩下占位符：%s" % [eid, i, lang, text])
				for n in want[eid][i]:
					t.check(text.contains(n), "%s[%d]%s 写出 %s：%s" % [eid, i, lang, n, text])
		s.dispose()


static func run_pinned(t: TestCase) -> void:
	t.begin("HOUR-EVENT-01 · 学徒：硬拽体力 −1、机关零件 ×1 落地、+15；卸齿轮倒计时 −2、固定件材料 ×2；体力只剩 1 时硬拽灰掉")
	var c := E._content()
	var def: EventDef = c.events[&"event_clock_pinned"]
	var s := _at(c, &"event_clock_pinned")
	if s == null:
		t.check(false, "开得出事件")
		return
	var n := s.events.pending_node()
	var parts := EventRewards.frozen(n, &"mechanism_parts")
	t.eq(parts.size(), 1, "机关零件冻结一件")
	t.check(bool(s.events.option_state(0)["ok"]), "体力够：硬拽能选")
	t.eq(int((_out(def, 0, ChangeMoney) as ChangeMoney).amount), 15, "定义写 +15")
	var v := s.vitality.current
	var gold := s.wallet.balance
	var ground := _ground_ids(s)
	var got := _detail(s)
	t.check(s.events.choose(0), "硬拽")
	t.eq(s.vitality.current, v - 1, "体力 −1")
	t.eq(s.wallet.balance, gold + 15, "+15")
	var after := _ground_ids(s)
	t.eq(after.size(), ground.size() + 1, "多一件落在地上")
	t.check(after.has(String(parts[0])), "落地的是冻结的机关零件")
	t.check(c.items.get_def(parts[0]).has_tag(&"component") or c.items.get_def(parts[0]).has_tag(&"part"), "是零件")
	t.eq((got[0] as Dictionary).get("items", []), [String(parts[0])], "结果页写获得")
	s.dispose()
	# 卸齿轮
	var s2 := _at(c, &"event_clock_pinned")
	var fast := EventRewards.frozen(s2.events.pending_node(), &"mechanism_fasteners")
	var pt := _out(def, 1, PassTime) as PassTime
	t.eq(int(pt.actions), 2, "定义写倒计时 2")
	t.eq(int((_out(def, 1, GivePoolItem) as GivePoolItem).count), 2, "定义写固定件 ×2")
	var clock := s2.travel.clock.total
	var v2 := s2.vitality.current
	var g2 := _ground_ids(s2)
	t.check(s2.events.choose(1), "卸齿轮")
	t.eq(s2.travel.clock.total, clock + 2, "倒计时 −2")
	t.eq(s2.vitality.current, v2, "体力不动")
	t.eq(_ground_ids(s2).size(), g2.size() + 2, "两件落地")
	t.eq(fast.size(), 2, "冻结两件固定件")
	s2.dispose()
	# 体力只剩 1：硬拽会耗光体力，灰掉并写原因；其余能选
	var s3 := _at(c, &"event_clock_pinned")
	s3.vitality.spend(s3.vitality.current - 1, &"test")
	var st := s3.events.option_state(0)
	t.check(not bool(st["ok"]), "体力 1：硬拽灰掉")
	t.check(String(st["why"]) != "", "写了原因")
	t.check(bool(s3.events.option_state(1)["ok"]) and bool(s3.events.option_state(2)["ok"]), "另外两个能选")
	t.check(not s3.events.choose(0), "灰掉的选不了")
	var g3 := _ground_ids(s3)
	t.check(s3.events.choose(2), "离开")
	t.eq(_ground_ids(s3), g3, "离开什么都不给")
	s3.dispose()


static func run_vendor(t: TestCase) -> void:
	t.begin("HOUR-EVENT-01 · 投币人偶：投 20 金得机关零件；钱不够灰掉写原因；撬钱箱当场打一场（敌人来自本图敌人池）")
	var c := E._content("clockwork_hourglass")
	var def: EventDef = c.events[&"event_clock_vendor"]
	t.eq(-int((_out(def, 0, ChangeMoney) as ChangeMoney).amount), 20, "定义写 20 金")
	var s := _at(c, &"event_clock_vendor")
	if s == null:
		t.check(false, "开得出事件")
		return
	s.wallet.spend(s.wallet.balance, &"test")
	s.wallet.earn(19, &"test")
	var st := s.events.option_state(0)
	t.check(not bool(st["ok"]), "19 金：投币灰掉")
	t.check(String(st["why"]) != "", "写了原因")
	t.check(not s.events.choose(0), "灰掉的选不了")
	s.wallet.earn(1, &"test")
	t.check(bool(s.events.option_state(0)["ok"]), "20 金：能投")
	var part := EventRewards.frozen(s.events.pending_node(), &"mechanism_parts")
	var g := _ground_ids(s)
	t.check(s.events.choose(0), "投币")
	t.eq(s.wallet.balance, 0, "扣 20")
	t.check(_ground_ids(s).has(String(part[0])) and _ground_ids(s).size() == g.size() + 1, "机关零件落地")
	s.dispose()
	# 撬钱箱
	var s2 := _at(c, &"event_clock_vendor")
	var fought: Array = []
	s2.events.battle_finished.connect(func(_n: MapNode, _r: BattleResult, won: bool): fought.append(won))
	var pend: Array = []
	s2.events.battle_pending.connect(func(_n: MapNode, _ty: StringName, ct: Dictionary): pend.append(ct))
	var gold := s2.wallet.balance
	t.check(s2.events.choose(1), "撬钱箱")
	t.eq(fought.size() + pend.size(), 1, "打了（或挂起）一场")
	t.check(s2.wallet.balance >= gold, "撬钱箱不扣钱")
	t.check(s2.events.pending_event() == null, "事件结束")
	s2.dispose()


static func run_lockers(t: TestCase) -> void:
	t.begin("HOUR-EVENT-01 · 小柜：交一枚黄铜齿轮换金属旧物；没有齿轮灰掉写出要什么；锁着的不算；慢慢撬倒计时 −3、加工材料 ×1")
	var c := E._content()
	var def: EventDef = c.events[&"event_clock_lockers"]
	var s := _at(c, &"event_clock_lockers")
	if s == null:
		t.check(false, "开得出事件")
		return
	var st := s.events.option_state(0)
	t.check(not bool(st["ok"]), "没齿轮：灰掉")
	t.check(String(st["why"]).contains(Names.of(c.items.get_def(&"brass_gear"))), "原因写出黄铜齿轮")
	var gears := E._give(s, c, &"brass_gear", 2)
	gears[0].set_locked(true)
	gears[1].set_locked(true)
	t.check(not bool(s.events.option_state(0)["ok"]), "锁着的齿轮不算")
	gears[1].set_locked(false)
	t.check(bool(s.events.option_state(0)["ok"]), "有一枚能交")
	var curio := EventRewards.frozen(s.events.pending_node(), &"metal_curios")
	var got := _detail(s)
	t.check(s.events.choose(0), "装回去")
	t.check(not s.storage.has_item(gears[1].uid) and not s.board.has_item(gears[1].uid), "交出没锁的那枚")
	t.check(s.storage.has_item(gears[0].uid), "锁着的那枚还在")
	t.eq((got[0] as Dictionary).get("items", []), [String(curio[0])], "得冻结的金属旧物")
	t.check(_ground_ids(s).has(String(curio[0])), "落在地上")
	s.dispose()
	var s2 := _at(c, &"event_clock_lockers")
	t.eq(int((_out(def, 1, PassTime) as PassTime).actions), 3, "定义写倒计时 3")
	var sup := EventRewards.frozen(s2.events.pending_node(), &"workshop_supplies")
	var clock := s2.travel.clock.total
	t.check(s2.events.choose(1), "慢慢撬")
	t.eq(s2.travel.clock.total, clock + 3, "倒计时 −3")
	t.check(_ground_ids(s2).has(String(sup[0])), "加工材料落地")
	s2.dispose()


static func run_windup(t: TestCase) -> void:
	t.begin("HOUR-EVENT-01 · 上弦盒：拧一圈 +10；拧两圈按这个点的随机数六成得金属旧物、四成体力 −1；同一点读档重选结果一样；体力 1 时也能拧，打伤就战败")
	var c := E._content()
	var def: EventDef = c.events[&"event_clock_windup"]
	var nr := _out(def, 1, NextEventRandom) as NextEventRandom
	t.eq(int(nr.events.get("event_clock_windup_gift", 0)), 6, "得物权重 6")
	t.eq(int(nr.events.get("event_clock_windup_snap", 0)), 4, "打伤权重 4")
	var s := _at(c, &"event_clock_windup")
	if s == null:
		t.check(false, "开得出事件")
		return
	var gold := s.wallet.balance
	t.check(s.events.choose(0), "拧一圈")
	t.eq(s.wallet.balance, gold + 10, "+10")
	s.dispose()
	var tally := {&"event_clock_windup_gift": 0, &"event_clock_windup_snap": 0}
	for k in 40:
		var r := _at(c, &"event_clock_windup", 1 + k * 7)
		if r == null:
			continue
		var saved := r.to_dict()
		t.check(r.events.choose(1), "拧两圈")
		var sub := r.events.pending_event()
		t.check(sub != null and SUBS.has(sub.id), "接上两个结果之一")
		if sub == null:
			r.dispose()
			continue
		tally[sub.id] += 1
		var back := RunState.from_dict(saved, c.chapter, c.items, c.enemies, c.sets)
		back.event_defs = c.events.duplicate()
		if back.events.pending_event() != null:
			t.check(back.events.choose(1), "读档重拧")
			t.eq(back.events.pending_event().id if back.events.pending_event() != null else &"", sub.id, "读档重拧结果一样")
		back.dispose()
		var v := r.vitality.current
		var g := _ground_ids(r)
		t.check(r.events.choose(0), "收下结果")
		if sub.id == &"event_clock_windup_gift":
			t.eq(r.vitality.current, v, "得物：体力不动")
			t.eq(_ground_ids(r).size(), g.size() + 1, "得物：一件落地")
		else:
			t.eq(r.vitality.current, v - 1, "打伤：体力 −1")
			t.eq(_ground_ids(r).size(), g.size(), "打伤：什么也不给")
		r.dispose()
	t.check(tally[&"event_clock_windup_gift"] > 0 and tally[&"event_clock_windup_snap"] > 0, "两种结果都出过：%s" % [tally])
	t.check(tally[&"event_clock_windup_gift"] > tally[&"event_clock_windup_snap"], "得物比打伤多")
	# 体力 1：拧两圈不灰（标签写明风险），打伤就体力耗光
	for k in 40:
		var r := _at(c, &"event_clock_windup", 1 + k * 7)
		if r == null:
			continue
		r.vitality.spend(r.vitality.current - 1, &"test")
		t.check(bool(r.events.option_state(1)["ok"]), "体力 1 时拧两圈也能选")
		r.events.choose(1)
		if r.events.pending_event() != null and r.events.pending_event().id == &"event_clock_windup_snap":
			var lost: Array = []
			r.events.defeated.connect(func(why: StringName): lost.append(why))
			r.events.choose(0)
			t.eq(lost, [&"vitality_depleted"], "体力耗光 → 战败")
			r.dispose()
			return
		r.dispose()
	t.check(false, "找到一个打伤的种子")
