## EVENT-MORE-01：沙漏、矿井、渡口各两则事件（docs/plans/2026-12-23-more-map-events.md）。
## 每个选项各点一遍；付不起置灰写原因；一半对一半；下一场敌人先有 20 护甲、只管一场；读档结果不变；只在本图出现，每图最多一次
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const WHERE := {
	"clockwork_hourglass": [&"event_clock_choir", &"event_clock_ledger"],
	"sunken_mine": [&"event_mine_lunch", &"event_mine_bell"],
	"frozen_ford": [&"event_ford_sled", &"event_ford_mark"],
}
const SUBS := {
	"clockwork_hourglass": [],
	"sunken_mine": [&"event_mine_lunch_good", &"event_mine_lunch_bad"],
	"frozen_ford": [&"event_ford_mark_safe", &"event_ford_mark_crack"],
}


static func run_content(t: TestCase) -> void:
	t.begin("EVENT-MORE-01 · 中英文齐、没有剩下的占位符；最后一项不花也不给；每图上限 1；只登记在自己那张图、权重一致")
	for ch in WHERE:
		var c := E._content(ch)
		var table: Dictionary = c.chapter.chapter_events.get("event", {})
		for eid in WHERE[ch] + SUBS[ch]:
			var def: EventDef = c.events.get(eid, null)
			t.check(def != null, "%s 在" % eid)
			if def == null:
				continue
			t.check(def.titles.has("en") and def.texts.has("en"), "%s 中英文标题正文" % eid)
			t.eq(table.has(String(eid)), (WHERE[ch] as Array).has(eid), "%s 在不在事件表" % eid)
			var s: RunState = M4._at(c, eid)
			for i in def.options.size():
				t.check((def.options[i] as EventOption).labels.has("en"), "%s[%d] 有英文" % [eid, i])
				for lang in ["", "en"]:
					t.check(not M4._label(s, i, lang).contains("{"), "没有占位符：%s" % M4._label(s, i, lang))
			s.dispose()
		for eid in WHERE[ch]:
			var options := (c.events[eid] as EventDef).options
			var last := options[options.size() - 1] as EventOption     # 角色专属的那一项插在它前面（EVENT-ROLE-01）
			t.check(last.requires.is_empty() and last.outcomes.is_empty(), "%s 最后一项什么都不花也不给" % eid)
			t.eq(int((c.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)
			t.eq(table.values().map(func(x: Variant) -> float: return float(x)).max(), float(table[String(eid)]), "%s 权重和同图的一样" % eid)
			M4._try(t, c, eid, options.size() - 1, 0, 0, {})
			for other in ["free_mode", "thunder_ridge"] + WHERE.keys():
				if other != ch:
					t.check(not (E._content(other).chapter.chapter_events.get("event", {}) as Dictionary).has(String(eid)), "%s 不在 %s" % [eid, other])


static func run_distribution(t: TestCase) -> void:
	t.begin("EVENT-MORE-01 · 三张图各 40 局：每则都出过、每图最多一处")
	var seeds: Array = []
	for i in 40:
		seeds.append(i + 1)
	for ch in WHERE:
		var c := E._content(ch)
		var r := EventDistribution.survey(c.chapter, c.items, c.enemies, seeds)
		t.eq(int(r["failed"]), 0, "%s 40 张图都开得出" % ch)
		for eid in WHERE[ch]:
			t.check((r["events"] as Dictionary).has(String(eid)), "%s 出过 %s" % [ch, eid])
			t.check(int((r["events"] as Dictionary).get(String(eid), {"max": 99})["max"]) <= 1, "%s 一张图最多一处" % eid)


## 选第 [param i] 项，对 [钱, 体力, 倒计时, 落地]；按钮上写的数也对
static func _pick(t: TestCase, c: TestSupport.Content, eid: StringName, i: int, money: int, vit: int, actions: int, items: Dictionary, says: Array = []) -> void:
	var s: RunState = M4._at(c, eid)
	s.vitality.spend(1, &"test")     # 留一点，加体力看得出来
	for p in says:
		t.check(M4._label(s, i).contains(String(p)), "按钮写着 %s：%s" % [p, M4._label(s, i)])
	var g: int = s.wallet.balance
	var v: int = s.vitality.current
	var clock: int = s.travel.clock.total
	var before: Array = M4._ground(s)
	t.check(s.events.choose(i), "%s 选 %d" % [eid, i + 1])
	t.eq([s.wallet.balance - g, s.vitality.current - v, s.travel.clock.total - clock], [money, vit, actions], "%s[%d] 钱、体力、倒计时" % [eid, i + 1])
	var got := M4._ground(s)
	for x in before:
		got.erase(x)
	var want: Array = []
	for id in items:
		for n in int(items[id]):
			want.append(String(id))
	want.sort()
	t.eq(got, want, "%s[%d] 落地的东西" % [eid, i + 1])
	s.dispose()


static func _grey(t: TestCase, s: RunState, i: int, what: String) -> void:
	var st: Dictionary = s.events.option_state(i)
	t.check(not bool(st["ok"]) and String(st["why"]) != "", "%s：灰掉并写原因（%s）" % [what, st["why"]])


static func run_hourglass(t: TestCase) -> void:
	t.begin("EVENT-MORE-01 · 沙漏：敲齐 −2 换主发条 ×3；按住打一场；签名 −1 换 45；撕页给布和 15 金，下一场敌人先有 20 护甲、打完就没")
	var c := E._content("clockwork_hourglass")
	_pick(t, c, &"event_clock_choir", 0, 0, 0, 2, {&"mainspring": 3}, ["2", "3"])
	_pick(t, c, &"event_clock_ledger", 0, 45, 0, 1, {}, ["1", "45"])
	_fights(t, c, &"event_clock_choir", 1)
	_pick(t, c, &"event_clock_ledger", 1, 15, 0, 0, {&"linen_bolt": 1}, ["1", "二十"])
	var s: RunState = M4._at(c, &"event_clock_ledger")
	s.buff_defs = RunBuffs.load_all()
	t.check(s.events.choose(1), "撕走")
	var bm := BuffModule.of(s)
	t.check(bm.has(&"late_book"), "记上了")
	var rules := RunBuffs.combat_rules(bm.defs())
	t.eq(rules.size(), 1, "一条战斗规则")
	var eff := (rules[0] as AbilityRule).effects[0] as GainArmor
	t.eq([eff.amount, eff.target], [20.0, CombatEffect.Target.OPPONENT], "对手 20 护甲，和按钮上写的「二十」一样")
	bm.tick()
	t.check(bm.has(&"late_book"), "走路不会没")
	var back: RunState = RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	back.buff_defs = s.buff_defs
	t.check(BuffModule.of(back).has(&"late_book"), "读档还在")
	back.events.battle_finished.emit(back.map.get_node(back.travel.current_id), null, false)
	t.check(not BuffModule.of(back).has(&"late_book"), "打完一场就没（输了也算）")
	back.dispose()
	s.dispose()


## 选了就开打；对手从这张图的敌人池里来
static func _fights(t: TestCase, c: TestSupport.Content, eid: StringName, i: int) -> void:
	var s: RunState = M4._at(c, eid)
	s.buff_defs = RunBuffs.load_all()
	var fought: Array = []
	s.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _won: bool): fought.append(r))
	t.check(s.hooks.grant_map_buff(&"late_book"), "先记一笔迟到")
	t.check(s.events.choose(i), "%s 选 %d" % [eid, i + 1])
	t.eq(fought.size(), 1, "%s 立刻打了一场" % eid)
	t.check(s.events.pending_event() == null, "事件结束")
	if fought.size() == 1:
		var gains: Array = (fought[0] as BattleResult).log.filter(func(e: BattleEvent) -> bool:
			return e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")) == String(BattleStats.RES_ARMOR) and int(e.payload.get("target_side", -1)) == 1)
		t.check(gains.any(func(e: BattleEvent) -> bool: return int(e.payload["amount"]) == StatMath.from_float(20.0)), "那一场对手真的多了 20 护甲")
		t.check(not BuffModule.of(s).has(&"late_book"), "打完就没了")
	s.dispose()


static func run_mine(t: TestCase) -> void:
	t.begin("EVENT-MORE-01 · 矿井：饭盒一半 +2 一半 −1；口粮换铜锭 ×2，没口粮置灰；拉铃 +1 再打；割绳换麻绳、不花倒计时")
	var c := E._content("sunken_mine")
	var roll := M4._out(c.events[&"event_mine_lunch"], 0, NextEventRandom) as NextEventRandom
	t.eq(roll.events.values().map(func(x: Variant) -> int: return int(x)), [1, 1], "两种结果各占一半")
	_pick(t, c, &"event_mine_lunch_good", 0, 0, 1, 0, {}, ["2"])     # 只差一格，加二也只回一格
	_pick(t, c, &"event_mine_lunch_bad", 0, 0, -1, 0, {}, ["1"])
	_pick(t, c, &"event_mine_bell", 1, 0, 0, 0, {&"rope_coil": 1}, ["1"])
	var s: RunState = M4._at(c, &"event_mine_lunch")
	for inst in s.storage.items().duplicate():
		s.storage.remove((inst as ItemInstance).uid)
	for inst in s.board.items().duplicate():
		if (inst as ItemInstance).def.id == &"ration":
			s.board.remove((inst as ItemInstance).uid)
	_grey(t, s, 1, "没有口粮")
	var food: Array[ItemInstance] = E._give(s, c, &"ration", 1)
	t.check(bool(s.events.option_state(1)["ok"]), "有口粮：能换")
	t.check(M4._label(s, 1).contains("2"), "写着两块：%s" % M4._label(s, 1))
	t.check(s.events.choose(1), "换")
	t.check(not s.storage.has_item(food[0].uid), "口粮交出去了")
	t.eq(M4._ground(s), ["copper_ingot", "copper_ingot"], "两块铜锭落地")
	s.dispose()
	var low: RunState = M4._at(c, &"event_mine_lunch")
	low.vitality.spend(low.vitality.current - 1, &"test")
	_grey(t, low, 0, "体力 1 不能赌")
	low.dispose()
	var b: RunState = M4._at(c, &"event_mine_bell")
	b.vitality.spend(1, &"test")
	var v: int = b.vitality.current
	var lost := [0]
	b.events.battle_finished.connect(func(_n: MapNode, _r: BattleResult, won: bool): lost[0] = 0 if won else int(b.node_rules.loss_cost.get("battle", 1)))
	t.check(b.events.choose(0), "拉三下")
	t.eq(b.vitality.current, v + 1 - int(lost[0]), "战前体力 +1（输了照常再扣）")
	b.dispose()
	_fights(t, c, &"event_mine_bell", 0)


static func run_ford(t: TestCase) -> void:
	t.begin("EVENT-MORE-01 · 渡口：解绳 −2 换稀有以上一件；拆雪橇体力 −1 换木料与绒；沿桩 −1 换熏鱼和 40；直线一半 60，一半 40、体力 −1")
	var c := E._content("frozen_ford")
	_pick(t, c, &"event_ford_sled", 1, 0, -1, 0, {&"slowburn_wood": 2, &"snow_down": 1}, ["1", "2", "一份"])
	_pick(t, c, &"event_ford_mark", 0, 40, 0, 1, {&"smoked_fish": 1}, ["1", "40"])
	_pick(t, c, &"event_ford_mark_safe", 0, 60, 0, 0, {}, ["60"])
	_pick(t, c, &"event_ford_mark_crack", 0, 40, -1, 0, {}, ["40", "1"])
	M4._try(t, c, &"event_ford_sled", 0, 0, 2, {}, 1)
	t.eq((M4._out(c.events[&"event_ford_sled"], 0, GiveRandomItem) as GiveRandomItem).rarity_floor, 2, "保底稀有")
	var roll := M4._out(c.events[&"event_ford_mark"], 1, NextEventRandom) as NextEventRandom
	t.eq(roll.events.values().map(func(x: Variant) -> int: return int(x)), [1, 1], "两种结果各占一半")
	for pair in [[&"event_ford_sled", 1], [&"event_ford_mark", 1]]:
		var s: RunState = M4._at(c, pair[0])
		s.vitality.spend(s.vitality.current - 1, &"test")
		_grey(t, s, pair[1], "%s 体力 1" % pair[0])
		s.dispose()


static func run_reload(t: TestCase) -> void:
	t.begin("EVENT-MORE-01 · 读档：停在选项上、停在后续上都原样；重掷不出别的结果")
	for row in [["sunken_mine", &"event_mine_lunch", 0], ["frozen_ford", &"event_ford_mark", 1], ["frozen_ford", &"event_ford_sled", 0]]:
		var c := E._content(row[0])
		var s: RunState = M4._at(c, row[1])
		s.vitality.spend(1, &"test")
		var saved: Dictionary = s.to_dict()
		s.events.choose(row[2])
		var back := _reload(c, saved)
		t.eq(back.events.pending_event().id, row[1], "%s 还挂着" % row[1])
		back.events.choose(row[2])
		t.eq(M4._ground(back), M4._ground(s), "%s 落地一样" % row[1])
		var next := s.events.pending_event()
		t.eq(back.events.pending_event().id if back.events.pending_event() != null else &"", next.id if next != null else &"", "%s 同一种结果" % row[1])
		if next != null:
			var mid := _reload(c, s.to_dict())
			t.eq(mid.events.pending_event().id, next.id, "停在后续上读档：还是它")
			var before := [s.wallet.balance, s.vitality.current]
			mid.events.choose(0)
			s.events.choose(0)
			t.eq([mid.wallet.balance, mid.vitality.current], [s.wallet.balance, s.vitality.current], "再选结果一样")
			t.check(before != [s.wallet.balance, s.vitality.current], "确实有得失")
			mid.dispose()
		back.dispose()
		s.dispose()


static func _reload(c: TestSupport.Content, saved: Dictionary) -> RunState:
	var back: RunState = RunState.from_dict(saved, c.chapter, c.items, c.enemies, c.sets)
	back.event_defs = c.events.duplicate()
	return back
