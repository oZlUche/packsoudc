## MAP05-F：冰封渡口的三则事件（设计 docs/plans/2026-12-23-map-05-frozen-ford.md「三则事件」）。
## 渡船（倒计时换木料 / 体力换稀有以上一件）、灶（木料换体力 / 倒计时换口粮）、钓线（倒计时换熏鱼与布料 / 一半一半赌一把）；
## 缺木料、体力置灰写原因；读档结果不变；只在冰封渡口出现，每图最多一次
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const CHAPTER := "frozen_ford"
const IDS: Array[StringName] = [&"event_ford_ferry", &"event_ford_hearth", &"event_ford_line"]
const SUBS: Array[StringName] = [&"event_ford_line_hook", &"event_ford_line_slip"]
## 渡船拆下来的、钓线上拴着的
const PLANK := &"seasoned_timber"
const DOWN := &"linen_bolt"


static func run_content(t: TestCase) -> void:
	t.begin("MAP05-F · 事件导进来了，中英文齐，第三项不带条件也没有得失；每图上限 1；只登记在冰封渡口")
	var c := E._content(CHAPTER)
	var table: Dictionary = c.chapter.chapter_events.get("event", {})
	for eid in IDS + SUBS:
		var def: EventDef = c.events.get(eid, null)
		t.check(def != null, "%s 在" % eid)
		if def == null:
			continue
		t.check(def.titles.has("en") and def.texts.has("en"), "%s 中英文标题正文" % eid)
		for opt in def.options:
			t.check((opt as EventOption).labels.has("en"), "%s「%s」有英文" % [eid, opt.label])
		t.eq(table.has(String(eid)), IDS.has(eid), "%s %s事件表" % [eid, "在" if IDS.has(eid) else "是后续，不进"])
	for eid in IDS:
		var last := (c.events[eid] as EventDef).options[2] as EventOption
		t.check(last.requires.is_empty() and last.outcomes.is_empty(), "%s 第三项什么都不花也不给" % eid)
		t.eq(int((c.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)


static func run_distribution(t: TestCase) -> void:
	t.begin("MAP05-F · 渡口 40 张图：每则都出过、每图最多一处；另外四张图没有登记")
	var seeds: Array = []
	for i in 40:
		seeds.append(i + 1)
	var c := E._content(CHAPTER)
	var r := EventDistribution.survey(c.chapter, c.items, c.enemies, seeds)
	t.eq(int(r["failed"]), 0, "40 张图都开得出")
	for eid in IDS:
		t.check((r["events"] as Dictionary).has(String(eid)), "出过 %s" % eid)
		t.check(int((r["events"] as Dictionary).get(String(eid), {"max": 99})["max"]) <= 1, "%s 一张图最多一处" % eid)
	for other in ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine"]:
		var table: Dictionary = E._content(other).chapter.chapter_events.get("event", {})
		for eid in IDS:
			t.check(not table.has(String(eid)), "%s 不在 %s" % [eid, other])


static func _labels(t: TestCase, s: RunState, i: int, parts: Array) -> void:
	for lang in ["", "en"]:
		var text := M4._label(s, i, lang)
		t.check(not text.contains("{"), "没有剩下占位符：%s" % text)
		for p in parts:
			t.check(text.contains(String(p)), "写出 %s：%s" % [p, text])


static func run_ferry(t: TestCase) -> void:
	t.begin("MAP05-F · 渡船：拆船板倒计时 −2、木料 ×2；撬货舱体力 −1、稀有以上一件；体力 1 时撬灰掉写原因")
	var c := E._content(CHAPTER)
	M4._try(t, c, IDS[0], 0, 0, 2, {PLANK: 2})
	M4._try(t, c, IDS[0], 1, 1, 0, {}, 1)
	M4._try(t, c, IDS[0], 2, 0, 0, {})
	var def: EventDef = c.events[IDS[0]]
	t.eq((M4._out(def, 1, GiveRandomItem) as GiveRandomItem).rarity_floor, 2, "保底稀有")
	var s: RunState = M4._at(c, IDS[0])
	_labels(t, s, 0, ["2"])
	_labels(t, s, 1, ["1"])
	# 换 60 个随机种子：件件都是稀有以上
	var node := s.events.pending_node()
	var ctx: EventContext = s.events._event_ctx(node)
	var low := 0
	var kinds := {}
	for i in 60:
		ctx.rng = RandomNumberGenerator.new()
		ctx.rng.seed = i + 1
		ctx.items_given.clear()
		M4._out(def, 1, GiveRandomItem).apply(ctx)
		if ctx.items_given.size() != 1 or c.items.get_def(ctx.items_given[0]).rarity < 2:
			low += 1
		else:
			kinds[ctx.items_given[0]] = true
	t.eq(low, 0, "60 次都恰好一件、都不低于稀有")
	t.check(kinds.size() > 5, "不是固定那一件（%d 种）" % kinds.size())
	s.vitality.spend(s.vitality.current - 1, &"test")
	var st: Dictionary = s.events.option_state(1)
	t.check(not bool(st["ok"]) and String(st["why"]) != "", "体力 1：撬灰掉并写原因（%s）" % st["why"])
	s.dispose()


static func run_hearth(t: TestCase) -> void:
	t.begin("MAP05-F · 灶：交最不值钱的一件木材料，体力 +1；别的材料、木头武器、锁住的不算；没木料、体力满灰掉写原因")
	var c := E._content(CHAPTER)
	M4._try(t, c, IDS[1], 1, 0, 1, {&"ration": 1})
	M4._try(t, c, IDS[1], 2, 0, 0, {})
	var s: RunState = M4._at(c, IDS[1])
	if s == null:
		t.check(false, "开得出事件")
		return
	_labels(t, s, 1, ["1"])
	s.vitality.spend(1, &"test")
	for inst in s.storage.items().duplicate():
		s.storage.remove((inst as ItemInstance).uid)
	for inst in s.board.items().duplicate():
		s.board.remove((inst as ItemInstance).uid)
	E._give(s, c, &"iron_ore", 1)
	E._give(s, c, &"club", 1)
	var locked: Array[ItemInstance] = E._give(s, c, &"wooden_stick", 1)
	locked[0].set_locked(true)
	var st: Dictionary = s.events.option_state(0)
	t.check(not bool(st["ok"]) and String(st["why"]) != "", "铁矿石、棍棒、锁住的木棍都不算：灰（%s）" % st["why"])
	var plank: Array[ItemInstance] = E._give(s, c, &"hardwood_plank", 1)
	var stick: Array[ItemInstance] = E._give(s, c, &"seasoned_timber", 1)
	t.check(bool(s.events.option_state(0)["ok"]), "有木料：能选")
	t.check(M4._label(s, 0).contains(Names.of(stick[0].def)), "写出会交哪一件：%s" % M4._label(s, 0))
	var v: int = s.vitality.current
	var clock: int = s.travel.clock.total
	t.check(s.events.choose(0), "添木料")
	t.eq(s.vitality.current, v + 1, "体力 +1")
	t.eq(s.travel.clock.total, clock, "倒计时不动")
	t.check(not s.storage.has_item(stick[0].uid) and s.storage.has_item(plank[0].uid) and s.storage.has_item(locked[0].uid), "只交了最不值钱、没锁的那件")
	s.dispose()
	var full: RunState = M4._at(c, IDS[1])
	E._give(full, c, &"seasoned_timber", 1)
	var fs: Dictionary = full.events.option_state(0)
	t.check(not bool(fs["ok"]) and String(fs["why"]) != "", "体力满：灰掉并写原因，不白交木料（%s）" % fs["why"])
	full.dispose()


static func run_line(t: TestCase) -> void:
	t.begin("MAP05-F · 钓线：慢慢收倒计时 −2、熏鱼 ×1、布料 ×1；一把扯一半 +20、一半体力 −1；割断什么都不动")
	var c := E._content(CHAPTER)
	M4._try(t, c, IDS[2], 0, 0, 2, {&"smoked_fish": 1, DOWN: 1})
	M4._try(t, c, IDS[2], 2, 0, 0, {})
	var s: RunState = M4._at(c, IDS[2])
	_labels(t, s, 0, ["2", "1"])
	_labels(t, s, 1, [])
	var roll := M4._out(c.events[IDS[2]], 1, NextEventRandom) as NextEventRandom
	t.eq(roll.events.values().map(func(x: Variant) -> int: return int(x)), [1, 1], "两种结果各占一半")
	s.vitality.spend(s.vitality.current - 1, &"test")
	var st: Dictionary = s.events.option_state(1)
	t.check(not bool(st["ok"]) and String(st["why"]) != "", "体力 1：扯灰掉并写原因")
	s.dispose()
	for pair in [[SUBS[0], 20, 0], [SUBS[1], 0, 1]]:
		var r: RunState = M4._at(c, pair[0])
		if r == null:
			t.check(false, "开得出 %s" % pair[0])
			continue
		_labels(t, r, 0, ["20" if pair[1] > 0 else "1"])
		var gold: int = r.wallet.balance
		var v: int = r.vitality.current
		t.check(r.events.choose(0), "%s 收下" % pair[0])
		t.eq([r.wallet.balance - gold, v - r.vitality.current], [pair[1], pair[2]], "%s 钱 +%d、体力 −%d" % pair)
		r.dispose()


static func _reload(c: TestSupport.Content, saved: Dictionary) -> RunState:
	var back: RunState = RunState.from_dict(saved, c.chapter, c.items, c.enemies, c.sets)
	back.event_defs = c.events.duplicate()
	return back


static func run_reload(t: TestCase) -> void:
	t.begin("MAP05-F · 读档：撬货舱得到同一件；扯线掷出同一种结果")
	var c := E._content(CHAPTER)
	var s: RunState = M4._at(c, IDS[0])
	var saved: Dictionary = s.to_dict()
	s.events.choose(1)
	var back := _reload(c, saved)
	t.eq(back.events.pending_event().id, IDS[0], "读档后还挂着渡船")
	back.events.choose(1)
	t.eq(M4._ground(back), M4._ground(s), "撬出来的一样")
	back.dispose()
	s.dispose()
	var l: RunState = M4._at(c, IDS[2])
	var lsaved: Dictionary = l.to_dict()
	l.events.choose(1)
	var got: StringName = l.events.pending_event().id
	t.check(SUBS.has(got), "接到两种结果之一")
	var lb := _reload(c, lsaved)
	lb.events.choose(1)
	t.eq(lb.events.pending_event().id, got, "读档再扯：同一种结果")
	lb.dispose()
	l.dispose()
