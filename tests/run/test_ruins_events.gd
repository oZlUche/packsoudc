## RUINS-EVENT-01：废墟的三则事件（设计 docs/plans/2026-12-23-ruins-events.md）。
## 深洞边的桶、两张马扎、坐着的铠甲：每个选项的得失、钱 / 食物 / 体力不够时置灰写原因、读档结果不变、只在废墟出现
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const IDS: Array[StringName] = [&"event_ruin_well", &"event_ruin_toll", &"event_ruin_armor"]
const SUBS: Array[StringName] = [&"event_ruin_armor_grip", &"event_ruin_armor_wake"]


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


static func _ground(s: RunState) -> Array:
	var out: Array = []
	for inst in s.storage.items():
		out.append(String((inst as ItemInstance).def.id))
	out.sort()
	return out


static func _label(s: RunState, i: int, lang: String = "") -> String:
	var node := s.events.pending_node()
	var opt := s.events.pending_event().options[i] as EventOption
	var octx := TextTemplate.option_context(TextTemplate.context_for(s, node, {}), opt, node)
	octx.merge(s.events.option_params(i), true)
	return TextTemplate.plain(opt.label_for(lang), octx)


static func _detail(s: RunState) -> Array:
	var got: Array = []
	s.events.event_resolved.connect(func(_n: MapNode, _o: StringName, d: Dictionary): got.append(d))
	return got


static func run_content(t: TestCase) -> void:
	t.begin("RUINS-EVENT-01 · 三则事件和铠甲的两个结果都导进来了，中英文齐；每则都有不带条件的离开；引用的池都在；有插图键")
	var c := E._content()
	var pools := RewardPool.load_all()
	for eid in IDS + SUBS:
		var def: EventDef = c.events.get(eid, null)
		t.check(def != null, "%s 在" % eid)
		if def == null:
			continue
		t.check(def.titles.has("en") and def.texts.has("en"), "%s 中英文标题正文" % eid)
		var free := false
		for opt in def.options:
			t.check((opt as EventOption).labels.has("en"), "%s「%s」有英文" % [eid, opt.label])
			free = free or (opt as EventOption).requires.is_empty()
			for o in (opt as EventOption).outcomes:
				if o is GivePoolItem:
					t.check(pools.has((o as GivePoolItem).pool), "%s 的池 %s 在" % [eid, (o as GivePoolItem).pool])
		t.check(free, "%s 有不带条件的选项" % eid)
		t.check(EventArt.key_for(eid) != &"", "%s 有插图键" % eid)
	for eid in IDS:
		var last := (c.events[eid] as EventDef).options[-1] as EventOption
		t.check(last.requires.is_empty() and last.outcomes.is_empty(), "%s 最后一项离开不花不给" % eid)


static func run_distribution(t: TestCase) -> void:
	t.begin("RUINS-EVENT-01 · 只登记在废墟，权重同铸槽，每图上限 1；废墟 40 张图都出过；沙漏、雷鸣山径一处没有")
	var seeds: Array = []
	for i in 40:
		seeds.append(i + 1)
	var fm := E._content()
	var table: Dictionary = fm.chapter.chapter_events.get("event", {})
	for eid in IDS:
		t.eq(float(table.get(String(eid), 0)), float(table.get("event_cracked_foundry", -1)), "%s 权重同铸槽" % eid)
		t.eq(int((fm.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)
	for pair in [["free_mode", true], ["clockwork_hourglass", false], ["thunder_ridge", false]]:
		var c := E._content(pair[0])
		var r := EventDistribution.survey(c.chapter, c.items, c.enemies, seeds)
		t.eq(int(r["failed"]), 0, "%s 40 张图都开得出" % pair[0])
		for eid in IDS + SUBS:
			var seen := (r["events"] as Dictionary).has(String(eid))
			t.eq(seen, pair[1] and IDS.has(eid), "%s %s %s" % [pair[0], "出过" if seen else "不出", eid])
			if seen:
				t.check(int(r["events"][String(eid)]["max"]) <= 1, "%s 一张图最多一处" % eid)


static func run_well(t: TestCase) -> void:
	t.begin("RUINS-EVENT-01 · 深洞边的桶：摇上来倒计时 −1、食物补给 ×1；下去体力 −1、倒计时 −1、金属旧物和药品各一；体力 1 时下去置灰")
	var c := E._content()
	var s: RunState = _at(c, &"event_ruin_well")
	if s == null:
		t.check(false, "开得出事件")
		return
	var food := EventRewards.frozen(s.events.pending_node(), &"food_supply")
	var clock: int = s.travel.clock.total
	var g: Array = _ground(s)
	t.check(s.events.choose(0), "摇上来")
	t.eq(s.travel.clock.total, clock + 1, "倒计时 −1")
	t.eq(_ground(s).size(), g.size() + 1, "一件落地")
	t.check(_ground(s).has(String(food[0])), "是冻结的食物补给")
	s.dispose()
	var s2: RunState = _at(c, &"event_ruin_well")
	var n := s2.events.pending_node()
	var curio := EventRewards.frozen(n, &"curio")
	var med := EventRewards.frozen(n, &"medicine")
	t.eq(curio.size(), 1, "金属旧物冻结一件")
	t.eq(med.size(), 1, "药品冻结一件")
	var v: int = s2.vitality.current
	var c2: int = s2.travel.clock.total
	var got := _detail(s2)
	t.check(s2.events.choose(1), "下去")
	t.eq(s2.vitality.current, v - 1, "体力 −1")
	t.eq(s2.travel.clock.total, c2 + 1, "倒计时 −1")
	var items: Array = (got[0] as Dictionary).get("items", [])
	items.sort()
	var want := [String(curio[0]), String(med[0])]
	want.sort()
	t.eq(items, want, "得到冻结的金属旧物和药品")
	s2.dispose()
	var s3: RunState = _at(c, &"event_ruin_well")
	s3.vitality.spend(s3.vitality.current - 1, &"test")
	var st: Dictionary = s3.events.option_state(1)
	t.check(not bool(st["ok"]) and String(st["why"]) != "", "体力 1：下去置灰并写原因")
	t.check(bool(s3.events.option_state(0)["ok"]) and bool(s3.events.option_state(2)["ok"]), "另两项能选")
	var g3: Array = _ground(s3)
	t.check(s3.events.choose(2), "放回去")
	t.eq(_ground(s3), g3, "放回去什么也不给")
	s3.dispose()


static func run_toll(t: TestCase) -> void:
	t.begin("RUINS-EVENT-01 · 两张马扎：15 金买药；交出最不值钱的一件食物换药品和轻便材料，选项写出交哪件；钱不够 / 没食物置灰写原因；掀碗当场打一场")
	var c := E._content()
	var s: RunState = _at(c, &"event_ruin_toll")
	if s == null:
		t.check(false, "开得出事件")
		return
	s.wallet.spend(s.wallet.balance, &"test")
	s.wallet.earn(14, &"test")
	var st: Dictionary = s.events.option_state(0)
	t.check(not bool(st["ok"]) and String(st["why"]) != "", "14 金：买药置灰写原因")
	var sf: Dictionary = s.events.option_state(1)
	t.check(not bool(sf["ok"]), "没食物：换置灰")
	t.check(String(sf["why"]).contains(Glossary.tag_name(&"food")), "原因写出食物：%s" % sf["why"])
	t.check(not _label(s, 1).contains("{"), "没食物时选项也没剩占位符：%s" % _label(s, 1))
	s.wallet.earn(1, &"test")
	var med := EventRewards.frozen(s.events.pending_node(), &"medicine")
	t.check(s.events.choose(0), "买药")
	t.eq(s.wallet.balance, 0, "扣 15")
	t.check(_ground(s).has(String(med[0])), "药落地")
	s.dispose()
	# 拿吃的换：两件食物，交出便宜的那件
	var s2: RunState = _at(c, &"event_ruin_toll")
	var foods: Array[StringName] = []
	for id in c.items.ids():
		var d: ItemDef = c.items.get_def(id)
		if d.has_tag(&"food") and not d.has_tag(&"bag"):
			foods.append(id)
	foods.sort_custom(func(a: StringName, b: StringName): return ItemValue.of(c.items.get_def(a)) < ItemValue.of(c.items.get_def(b)))
	var cheap: ItemInstance = E._give(s2, c, foods[0])[0]
	var dear: ItemInstance = E._give(s2, c, foods[-1])[0]
	t.check(ItemValue.of(cheap.def) < ItemValue.of(dear.def), "两件价钱不同")
	t.check(bool(s2.events.option_state(1)["ok"]), "有食物：能换")
	t.check(_label(s2, 1).contains(Names.of(cheap.def)), "选项写出交的是%s：%s" % [Names.of(cheap.def), _label(s2, 1)])
	var n := s2.events.pending_node()
	var want := [String(EventRewards.frozen(n, &"medicine")[0]), String(EventRewards.frozen(n, &"light")[0])]
	want.sort()
	var got := _detail(s2)
	var gold: int = s2.wallet.balance
	t.check(s2.events.choose(1), "拿吃的换")
	t.check(not s2.storage.has_item(cheap.uid), "便宜的那件交出去了")
	t.check(s2.storage.has_item(dear.uid), "贵的还在")
	t.eq(s2.wallet.balance, gold, "不花钱")
	var items: Array = (got[0] as Dictionary).get("items", [])
	items.sort()
	t.eq(items, want, "得药品和轻便材料")
	t.eq((got[0] as Dictionary).get("items_lost", []), [Names.of(cheap.def)], "结果页写交出了它")
	s2.dispose()
	# 锁着的食物不算
	var s3: RunState = _at(c, &"event_ruin_toll")
	var locked: ItemInstance = E._give(s3, c, foods[0])[0]
	locked.set_locked(true)
	t.check(not bool(s3.events.option_state(1)["ok"]), "锁着的食物不算")
	# 掀碗
	var fought: Array = []
	s3.events.battle_finished.connect(func(_n: MapNode, _r: BattleResult, won: bool): fought.append(won))
	s3.events.battle_pending.connect(func(_n: MapNode, _ty: StringName, ct: Dictionary): fought.append(ct))
	t.check(s3.events.choose(2), "掀碗")
	t.eq(fought.size(), 1, "当场打了一场")
	t.check(s3.storage.has_item(locked.uid), "打架不拿走东西")
	s3.dispose()


static func run_armor(t: TestCase) -> void:
	t.begin("RUINS-EVENT-01 · 坐着的铠甲：拆肩甲倒计时 −2、金属材料 ×2；扳开手各五成接金属旧物或当场打一场，按这个点的随机数定，读档重来一样")
	var c := E._content()
	var def: EventDef = c.events[&"event_ruin_armor"]
	var nr := (def.options[1] as EventOption).outcomes[0] as NextEventRandom
	t.eq(int(nr.events.get("event_ruin_armor_grip", 0)), int(nr.events.get("event_ruin_armor_wake", -1)), "两个结果权重一样")
	t.check(_label(_at(c, &"event_ruin_armor"), 1).contains("五成"), "概率写在选项上")
	var s: RunState = _at(c, &"event_ruin_armor")
	var metal := EventRewards.frozen(s.events.pending_node(), &"metal_salvage")
	t.eq(metal.size(), 2, "金属材料冻结两件")
	var clock: int = s.travel.clock.total
	var g: Array = _ground(s)
	t.check(s.events.choose(0), "拆肩甲")
	t.eq(s.travel.clock.total, clock + 2, "倒计时 −2")
	t.eq(_ground(s).size(), g.size() + 2, "两件落地")
	s.dispose()
	var tally := {&"event_ruin_armor_grip": 0, &"event_ruin_armor_wake": 0}
	for k in 30:
		var r: RunState = _at(c, &"event_ruin_armor", 1 + k * 7)
		if r == null:
			continue
		var saved: Dictionary = r.to_dict()
		t.check(r.events.choose(1), "扳开手")
		var sub := r.events.pending_event()
		t.check(sub != null and SUBS.has(sub.id), "接上两个结果之一")
		if sub == null:
			r.dispose()
			continue
		tally[sub.id] += 1
		var back: RunState = RunState.from_dict(saved, c.chapter, c.items, c.enemies, c.sets)
		back.event_defs = c.events.duplicate()
		if back.events.pending_event() != null:
			back.events.choose(1)
			t.eq(back.events.pending_event().id if back.events.pending_event() != null else &"", sub.id, "读档重来结果一样")
		back.dispose()
		var fought: Array = []
		r.events.battle_finished.connect(func(_n: MapNode, _r: BattleResult, won: bool): fought.append(won))
		r.events.battle_pending.connect(func(_n: MapNode, _ty: StringName, ct: Dictionary): fought.append(ct))
		var g2: Array = _ground(r)
		t.check(r.events.choose(0), "收下结果")
		if sub.id == &"event_ruin_armor_grip":
			t.eq(fought.size(), 0, "拿到东西：不打")
			t.eq(_ground(r).size(), g2.size() + 1, "一件金属旧物落地")
		else:
			t.eq(fought.size(), 1, "当场打一场")
		r.dispose()
	t.check(tally[&"event_ruin_armor_grip"] > 0 and tally[&"event_ruin_armor_wake"] > 0, "两种结果都出过：%s" % [tally])


static func run_labels(t: TestCase) -> void:
	t.begin("RUINS-EVENT-01 · 选项照事件屏的拼法拼出来：占位符都填上，写出得失的数（中英文）")
	var c := E._content()
	var want := {
		&"event_ruin_well": [["1"], ["1"], []],
		&"event_ruin_toll": [["15", "1"], [], [], []],
		&"event_ruin_armor": [["2"], [], []],
	}
	for eid in IDS:
		var s: RunState = _at(c, eid)
		var def := s.events.pending_event()
		for i in def.options.size():
			for lang in ["", "en"]:
				var text := _label(s, i, lang)
				t.check(not text.contains("{") and not text.contains("}"), "%s[%d]%s 没剩占位符：%s" % [eid, i, lang, text])
				for num in want[eid][i]:
					t.check(text.contains(num), "%s[%d]%s 写出 %s：%s" % [eid, i, lang, num, text])
		s.dispose()
